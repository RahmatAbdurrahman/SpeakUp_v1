// analyze-session: audio + transcript(dari Gemini) + on-device ML metrics (dikirim
// client, TIDAK dihitung ulang di sini) -> simulation_metrics. Audio saja yang
// dikirim ke Gemini, bukan video mentah (lihat ARCHITECTURE.md).
import { createClient } from "npm:@supabase/supabase-js@2";
import { encodeBase64 } from "jsr:@std/encoding@1/base64";

const BAHASA_INSTRUCTION =
  "PENTING: Seluruh output HARUS Bahasa Indonesia yang natural, apa pun bahasa input yang diberikan. Jangan pernah membalas dalam Bahasa Inggris.";

// Hardcoded — lihat catatan di generate-notes/index.ts soal secret GEMINI_MODEL_FLASH
// yang sempat berisi model retired. gemini-3.7-flash rilis 2026-08-13.
const FLASH_MODEL = "gemini-3.7-flash";

function cors() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  };
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json", ...cors() } });
}

function userClient(req: Request) {
  return createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
  );
}

async function downloadAsBase64(supabase: ReturnType<typeof createClient>, bucket: string, path: string) {
  const { data, error } = await supabase.storage.from(bucket).download(path);
  if (error || !data) return null;
  const mime = data.type || "audio/mp4";
  const buf = new Uint8Array(await data.arrayBuffer());
  return { base64: encodeBase64(buf), mime };
}

const RESPONSE_SCHEMA = {
  type: "OBJECT",
  properties: {
    transcript: { type: "STRING" },
    filler_word_count: { type: "INTEGER" },
    pace_wpm: { type: "NUMBER" },
    content_relevance_score: { type: "NUMBER", description: "0-100" },
  },
  required: ["transcript", "filler_word_count", "pace_wpm", "content_relevance_score"],
};

// TASK-quota: lihat catatan di generate-notes/index.ts — 7 key individual
// (GEMINI_API_KEY1..7) dibagi 2-2-3. analyze-session jalan utk SEMUA kategori
// tiap akhir sesi — dipisah pool per kategori sama seperti generate-feedback
// (fungsi ini nggak nerima kategori dari client, jadi di-lookup dulu lewat
// session_id sebelum panggil Gemini, lihat Deno.serve).
function apiKeyPool(kategori: string): string[] {
  const indices = kategori === "spontan" ? [5, 6, 7] : [3, 4];
  const keys = indices.map((i) => Deno.env.get(`GEMINI_API_KEY${i}`)).filter((k): k is string => Boolean(k));
  if (keys.length > 0) return keys;
  const fallback = Deno.env.get("GEMINI_API_KEY");
  if (!fallback) throw new Error(`GEMINI_API_KEY${indices.join("/")} (atau GEMINI_API_KEY) belum di-set di Supabase Edge Function secrets.`);
  return [fallback];
}

// Coba tiap key di pool berurutan — 429 di satu key langsung lanjut ke key
// berikutnya (tanpa delay), 503 diretry backoff di key yang sama dulu.
async function callGeminiJson(apiKeys: string[], model: string, systemInstruction: string, parts: unknown[]) {
  const body = JSON.stringify({
    system_instruction: { parts: [{ text: systemInstruction }] },
    contents: [{ role: "user", parts }],
    generationConfig: { responseMimeType: "application/json", responseSchema: RESPONSE_SCHEMA },
  });

  let lastQuotaError: (Error & { status?: number }) | null = null;
  for (const apiKey of apiKeys) {
    const maxAttempts = 3;
    for (let attempt = 0; attempt < maxAttempts; attempt++) {
      const res = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`,
        { method: "POST", headers: { "Content-Type": "application/json" }, body },
      );
      if (res.status === 429) {
        lastQuotaError = Object.assign(new Error("gemini_quota"), { status: 429 });
        break;
      }
      if (res.status === 503) {
        if (attempt < maxAttempts - 1) {
          await new Promise((r) => setTimeout(r, 1000 * 2 ** attempt));
          continue;
        }
        throw Object.assign(new Error("gemini_overloaded"), { status: 503 });
      }
      if (!res.ok) throw new Error(`Gemini error ${res.status}: ${await res.text()}`);
      const data = await res.json();
      const text = (data.candidates?.[0]?.content?.parts ?? []).map((p: { text?: string }) => p.text ?? "").join("");
      return JSON.parse(text);
    }
  }
  throw lastQuotaError ?? new Error("unreachable");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors() });
  try {
    const {
      session_id,
      audio_storage_path,
      on_device_metrics,
      session_status = "completed",
      duration_recorded_seconds,
    } = await req.json();
    if (!session_id || !audio_storage_path || !on_device_metrics) {
      return json({ error: "session_id, audio_storage_path, on_device_metrics wajib diisi" }, 400);
    }
    if (session_status === "interrupted" && !duration_recorded_seconds) {
      return json({ error: "duration_recorded_seconds wajib diisi kalau session_status = interrupted" }, 400);
    }

    const supabase = userClient(req);
    const audio = await downloadAsBase64(supabase, "audio", audio_storage_path);
    if (!audio) return json({ error: "Audio tidak ditemukan atau gagal diunduh dari storage" }, 422);

    // Cuma buat pilih pool key (lihat apiKeyPool) — bukan bagian dari prompt.
    // Default 'spontan' kalau lookup gagal (pool-nya paling besar, 3 key).
    const { data: sessionRow } = await supabase
      .from("simulation_sessions")
      .select("simulations!inner(kategori)")
      .eq("id", session_id)
      .single();
    const kategori = (sessionRow?.simulations as unknown as { kategori: string } | undefined)?.kategori ?? "spontan";

    const interruptedNote = session_status === "interrupted"
      ? `\n\nCATATAN: Sesi ini terinterupsi (sinyal terputus/app di-background) dan hanya terekam ${duration_recorded_seconds} detik. JANGAN menghukum ketiadaan penutup/kesimpulan — nilai murni dari bagian yang berhasil terekam.`
      : "";

    let analysis: { transcript: string; filler_word_count: number; pace_wpm: number; content_relevance_score: number };
    try {
      analysis = await callGeminiJson(
        apiKeyPool(kategori),
        FLASH_MODEL,
        `${BAHASA_INSTRUCTION}\n\nKamu menganalisis rekaman audio public speaking. Tugas: (1) transkrip audio apa adanya, (2) hitung jumlah filler word (mis. "eee", "anu", "kayak", "gitu"), (3) estimasi kecepatan bicara (kata per menit), (4) nilai kesesuaian isi dengan konteks yang diberikan (skor 0-100). Metrik on-device dari client (gaze/gesture) diberikan sebagai konteks tambahan, JANGAN dihitung ulang.${interruptedNote}`,
        [
          { inline_data: { mime_type: audio.mime, data: audio.base64 } },
          { text: `Metrik on-device dari client (referensi, jangan dihitung ulang): ${JSON.stringify(on_device_metrics)}` },
        ],
      );
    } catch (e) {
      const status = (e as { status?: number }).status;
      if (status === 429) return json({ error: "Kuota Gemini tercapai, coba lagi nanti" }, 429);
      if (status === 503) return json({ error: "Server AI lagi sibuk (demand tinggi), coba lagi sebentar lagi" }, 503);
      throw e;
    }

    const { error: sessionErr } = await supabase
      .from("simulation_sessions")
      .update({
        transcript: analysis.transcript,
        session_status,
        duration_recorded_seconds: duration_recorded_seconds ?? null,
        ended_at: new Date().toISOString(),
      })
      .eq("id", session_id);
    if (sessionErr) return json({ error: sessionErr.message }, 500);

    const { error: metricsErr } = await supabase.from("simulation_metrics").upsert(
      {
        session_id,
        filler_word_count: analysis.filler_word_count,
        pace_wpm: analysis.pace_wpm,
        content_relevance_score: analysis.content_relevance_score,
        eye_contact_pct: on_device_metrics.eye_contact_pct ?? null,
        gesture_count: on_device_metrics.gesture_count ?? null,
      },
      { onConflict: "session_id" },
    );
    if (metricsErr) return json({ error: metricsErr.message }, 500);

    return json({ status: "ok" });
  } catch (e) {
    console.error("analyze-session error:", (e as Error).message);
    return json({ error: "Terjadi kesalahan internal" }, 500);
  }
});
