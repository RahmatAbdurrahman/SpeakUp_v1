// generate-live-questions: fallback Q&A dari AI kalau tidak ada viewer asli.
// Kategori interview WAJIB tarik candidate_context (bukan generated_notes) supaya
// pertanyaan personal sesuai pengalaman kandidat, bukan generic (lihat ARCHITECTURE.md).
import { createClient } from "npm:@supabase/supabase-js@2";

const BAHASA_INSTRUCTION =
  "PENTING: Seluruh output HARUS Bahasa Indonesia yang natural. Jangan pernah membalas dalam Bahasa Inggris.";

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

const RESPONSE_SCHEMA = {
  type: "OBJECT",
  properties: { questions: { type: "ARRAY", items: { type: "STRING" } } },
  required: ["questions"],
};

// TASK-quota: lihat catatan di generate-notes/index.ts — 7 key individual
// (GEMINI_API_KEY1..7) dibagi 2-2-3. Fungsi ini dipanggil utk SEMUA kategori
// (fallback Q&A + topik banner Spontan): 'spontan' paling sering dipakai
// (topik banner + Q&A tiap sesi harian) jadi dapat key5-7, kategori lain
// (kelas/lomba/interview) pakai key3-4 bareng analyze-session & generate-feedback.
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

const VALID_KATEGORI = ["spontan", "kelas", "lomba", "interview"] as const;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors() });
  try {
    const { session_id, kategori } = await req.json();
    if (!session_id || !VALID_KATEGORI.includes(kategori)) {
      return json({ error: "session_id dan kategori (spontan|kelas|lomba|interview) wajib diisi" }, 400);
    }

    const supabase = userClient(req);
    const { data: session, error: sessionErr } = await supabase
      .from("simulation_sessions")
      .select("id, transcript, simulations!inner(simulation_materials(generated_notes, candidate_context))")
      .eq("id", session_id)
      .single();
    if (sessionErr || !session) return json({ error: "Sesi tidak ditemukan" }, 404);

    const materials = (session.simulations as unknown as {
      simulation_materials: { generated_notes: string | null; candidate_context: string | null } | null;
    }).simulation_materials;

    const count = kategori === "spontan" ? "1-2" : "3-5";
    let contextText: string;
    if (kategori === "interview") {
      // WAJIB pakai candidate_context, bukan generated_notes — beda mekanisme dari kategori lain.
      contextText = materials?.candidate_context
        ? `Konteks kandidat (dari CV/portofolio): ${materials.candidate_context}`
        : "Tidak ada konteks kandidat tersedia — buat pertanyaan wawancara umum yang tetap relevan.";
    } else {
      contextText = materials?.generated_notes
        ? `Notes materi: ${materials.generated_notes}`
        : "Tidak ada notes materi tersedia.";
    }

    let result: { questions: string[] };
    try {
      result = await callGeminiJson(
        apiKeyPool(kategori),
        FLASH_MODEL,
        `${BAHASA_INSTRUCTION}\n\nKamu berperan sebagai audiens/pewawancara AI dalam simulasi kategori "${kategori}". Buat ${count} pertanyaan spontan yang relevan dengan konteks yang diberikan, untuk diajukan ke pembicara secara live. ${
          kategori === "interview"
            ? "Ini sesi interview — pertanyaan harus personal, merujuk pengalaman spesifik kandidat di konteks, bukan pertanyaan interview generic."
            : "Pertanyaan harus terasa seperti pertanyaan audiens sungguhan, bukan generic."
        }`,
        [{ text: contextText }, { text: `Transkrip presentasi sejauh ini (kalau ada): ${session.transcript ?? "(belum ada)"}` }],
      );
    } catch (e) {
      const status = (e as { status?: number }).status;
      if (status === 429) return json({ error: "Kuota Gemini tercapai, coba lagi nanti" }, 429);
      if (status === 503) return json({ error: "Server AI lagi sibuk (demand tinggi), coba lagi sebentar lagi" }, 503);
      throw e;
    }

    return json({ questions: result.questions });
  } catch (e) {
    console.error("generate-live-questions error:", (e as Error).message);
    return json({ error: "Terjadi kesalahan internal" }, 500);
  }
});
