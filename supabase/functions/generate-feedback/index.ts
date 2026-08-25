// generate-feedback: gabungan transcript + metrics + kategori -> simulation_feedback.
// WAJIB sinkron (generateContent biasa), BUKAN Batch API — Batch API Gemini SLO-nya
// 24 jam sementara user menunggu di layar hasil begitu sesi selesai (lihat AGENTS.md).
// Independen dari audio_url: baris ini TIDAK ikut terhapus saat user hapus rekaman.
import { createClient } from "npm:@supabase/supabase-js@2";

const BAHASA_INSTRUCTION =
  "PENTING: Seluruh output HARUS Bahasa Indonesia yang natural, hangat, dan membangun. Jangan pernah membalas dalam Bahasa Inggris.";

// TASK-perf: sebelumnya "gemini-3.1-pro-preview" (Pro tier) — jauh lebih mahal
// & lebih lambat dari Flash, padahal ini SATU-SATUNYA pemanggilan Gemini yang
// jalan di jalur sinkron setiap akhir sesi (user nunggu di layar hasil).
// Output sudah dikunci lewat responseSchema JSON terstruktur (skor/saran/
// motivasi) — bukan free-form reasoning berat, jadi Flash tier (dipakai di
// SEMUA function Gemini lain di app ini) cukup kuat di sini juga. Kalau nanti
// kualitas feedback dirasa turun, opsi lain sebelum balik ke Pro: pertahankan
// Flash tapi naikkan reasoning via thinkingConfig.thinkingBudget di generationConfig.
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

const RESPONSE_SCHEMA = {
  type: "OBJECT",
  properties: {
    skor: { type: "INTEGER", description: "SpeakScore 0-100" },
    saran: { type: "ARRAY", items: { type: "STRING" }, description: "3-5 saran konkret" },
    motivasi: { type: "STRING", description: "1-2 kalimat penyemangat" },
    sub_scores: {
      type: "OBJECT",
      properties: {
        fluency: { type: "INTEGER" },
        eye_contact: { type: "INTEGER" },
        kesesuaian_materi: { type: "INTEGER" },
        intonasi: { type: "INTEGER" },
      },
      required: ["fluency", "eye_contact", "kesesuaian_materi", "intonasi"],
    },
  },
  required: ["skor", "saran", "motivasi", "sub_scores"],
};

// TASK-quota: lihat catatan di generate-notes/index.ts — 7 key individual
// (GEMINI_API_KEY1..7) dibagi 2-2-3. generate-feedback jalan utk SEMUA
// kategori tiap akhir sesi — dipisah pool per kategori sama seperti
// generate-live-questions: 'spontan' dapat key5-7, sisanya key3-4.
function apiKeyPool(kategori: string): string[] {
  const indices = kategori === "spontan" ? [5, 6, 7] : [3, 4];
  const keys = indices.map((i) => Deno.env.get(`GEMINI_API_KEY${i}`)).filter((k): k is string => Boolean(k));
  if (keys.length > 0) return keys;
  const fallback = Deno.env.get("GEMINI_API_KEY");
  if (!fallback) throw new Error(`GEMINI_API_KEY${indices.join("/")} (atau GEMINI_API_KEY) belum di-set di Supabase Edge Function secrets.`);
  return [fallback];
}

// Coba tiap key di pool berurutan — 429 di satu key langsung lanjut ke key
// berikutnya (tanpa delay), 503 diretry backoff di key yang sama dulu. Retry
// 503 penting karena generate-feedback WAJIB sinkron (AGENTS.md) — user
// sedang nunggu di layar hasil, jangan gagal karena spike demand sesaat.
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
    const { session_id } = await req.json();
    if (!session_id) return json({ error: "session_id wajib diisi" }, 400);

    const supabase = userClient(req);
    const { data: userData } = await supabase.auth.getUser();
    if (!userData.user) return json({ error: "Unauthorized" }, 401);

    const { data: session, error: sessionErr } = await supabase
      .from("simulation_sessions")
      .select("id, transcript, session_status, simulations!inner(kategori, simulation_materials(generated_notes))")
      .eq("id", session_id)
      .single();
    if (sessionErr || !session) return json({ error: "Sesi tidak ditemukan" }, 404);

    const { data: metrics } = await supabase
      .from("simulation_metrics")
      .select("*")
      .eq("session_id", session_id)
      .maybeSingle();

    const kategori = (session.simulations as unknown as { kategori: string }).kategori;
    const notes = (session.simulations as unknown as { simulation_materials: { generated_notes: string | null } | null })
      .simulation_materials?.generated_notes ?? null;

    let feedback: {
      skor: number;
      saran: string[];
      motivasi: string;
      sub_scores: { fluency: number; eye_contact: number; kesesuaian_materi: number; intonasi: number };
    };
    try {
      feedback = await callGeminiJson(
        apiKeyPool(kategori),
        FLASH_MODEL,
        `${BAHASA_INSTRUCTION}\n\nKamu adalah coach public speaking berpengalaman yang menilai sesi latihan kategori "${kategori}". Berdasarkan transkrip dan metrik yang diberikan, hasilkan: skor keseluruhan (SpeakScore 0-100), sub-skor breakdown (fluency, eye_contact, kesesuaian_materi, intonasi — masing-masing 0-100), 3-5 saran perbaikan yang KONKRET dan actionable (bukan generic), dan 1-2 kalimat motivasi yang tulus. Nada: suportif, tidak menghakimi, membangun rasa percaya diri.`,
        [
          { text: `Transkrip: ${session.transcript ?? "(tidak ada transkrip)"}` },
          { text: `Metrik: ${JSON.stringify(metrics ?? {})}` },
          { text: `Notes/materi acuan (kalau ada): ${notes ?? "(tidak ada)"}` },
          { text: `Status sesi: ${session.session_status}` },
        ],
      );
    } catch (e) {
      const status = (e as { status?: number }).status;
      if (status === 429) return json({ error: "Kuota Gemini tercapai, coba lagi nanti" }, 429);
      if (status === 503) return json({ error: "Server AI lagi sibuk (demand tinggi), coba lagi sebentar lagi" }, 503);
      throw e;
    }

    const { error: feedbackErr } = await supabase.from("simulation_feedback").upsert(
      {
        session_id,
        skor: feedback.skor,
        saran: feedback.saran,
        motivasi: feedback.motivasi,
        sub_scores: feedback.sub_scores,
      },
      { onConflict: "session_id" },
    );
    if (feedbackErr) return json({ error: feedbackErr.message }, 500);

    // Speaking DNA = rata-rata beberapa sesi terakhir (TASK-H1), snapshot harian.
    const { data: recentScores } = await supabase
      .from("simulation_feedback")
      .select("skor, simulation_sessions!inner(simulation_id, simulations!inner(user_id))")
      .eq("simulation_sessions.simulations.user_id", userData.user.id)
      .order("created_at", { ascending: false })
      .limit(5);
    if (recentScores && recentScores.length > 0) {
      const avg = recentScores.reduce((sum: number, r: { skor: number }) => sum + r.skor, 0) / recentScores.length;
      await supabase
        .from("speaking_dna_history")
        .upsert(
          { user_id: userData.user.id, tanggal_snapshot: new Date().toISOString().slice(0, 10), agregat_skor: avg },
          { onConflict: "user_id,tanggal_snapshot" },
        );
    }

    return json({ status: "ok" });
  } catch (e) {
    console.error("generate-feedback error:", (e as Error).message);
    return json({ error: "Terjadi kesalahan internal" }, 500);
  }
});
