// analyze-cv: CV/portofolio (Interview) -> candidate_context, TIDAK ditampilkan ke
// user, jadi input generate-live-questions. Jangan disamakan dengan generate-notes
// (lihat ARCHITECTURE.md & AGENTS.md).
import { createClient } from "npm:@supabase/supabase-js@2";
import { encodeBase64 } from "jsr:@std/encoding@1/base64";

const BAHASA_INSTRUCTION =
  "PENTING: Seluruh output HARUS Bahasa Indonesia yang natural dan sopan, apa pun bahasa input yang diberikan. Jangan pernah membalas dalam Bahasa Inggris.";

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
  const buf = new Uint8Array(await data.arrayBuffer());
  return encodeBase64(buf);
}

// TASK-quota: lihat catatan di generate-notes/index.ts — 7 key individual
// (GEMINI_API_KEY1..7) dibagi 2-2-3. analyze-cv pakai pool PREP (key1-2) yang
// sama dengan generate-notes (sama-sama tahap "prep sebelum sesi").
function apiKeyPool(indices: number[]): string[] {
  const keys = indices.map((i) => Deno.env.get(`GEMINI_API_KEY${i}`)).filter((k): k is string => Boolean(k));
  if (keys.length > 0) return keys;
  const fallback = Deno.env.get("GEMINI_API_KEY");
  if (!fallback) throw new Error(`GEMINI_API_KEY${indices.join("/")} (atau GEMINI_API_KEY) belum di-set di Supabase Edge Function secrets.`);
  return [fallback];
}

// Coba tiap key di pool berurutan — 429 di satu key langsung lanjut ke key
// berikutnya (tanpa delay), 503 diretry backoff di key yang sama dulu.
async function callGeminiText(apiKeys: string[], model: string, systemInstruction: string, parts: unknown[]) {
  const body = JSON.stringify({ system_instruction: { parts: [{ text: systemInstruction }] }, contents: [{ role: "user", parts }] });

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
      return (data.candidates?.[0]?.content?.parts ?? []).map((p: { text?: string }) => p.text ?? "").join("").trim();
    }
  }
  throw lastQuotaError ?? new Error("unreachable");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors() });
  try {
    const { simulation_id, pdf_storage_path } = await req.json();
    if (!simulation_id || !pdf_storage_path) return json({ error: "simulation_id dan pdf_storage_path wajib diisi" }, 400);

    const supabase = userClient(req);
    const pdfBase64 = await downloadAsBase64(supabase, "materials", pdf_storage_path);
    if (!pdfBase64) return json({ error: "CV/portofolio tidak ditemukan atau gagal diunduh" }, 422);

    let candidateContext: string;
    try {
      candidateContext = await callGeminiText(
        apiKeyPool([1, 2]),
        FLASH_MODEL,
        `${BAHASA_INSTRUCTION}\n\nKamu adalah asisten interview coach. Baca CV/portofolio (PDF) berikut lalu ringkas jadi konteks kandidat: pengalaman & proyek relevan, skill utama, kesenjangan/transisi karier (kalau ada), dan bidang yang diincar. Tulis dalam 4-8 kalimat naratif. Konteks ini HANYA dipakai sistem untuk menyusun pertanyaan wawancara personal — TIDAK akan ditampilkan ke kandidat, jadi tidak perlu ditulis dengan gaya yang ramah-user.`,
        [{ inline_data: { mime_type: "application/pdf", data: pdfBase64 } }],
      );
    } catch (e) {
      const status = (e as { status?: number }).status;
      if (status === 429) return json({ error: "Kuota Gemini tercapai, coba lagi nanti" }, 429);
      if (status === 503) return json({ error: "Server AI lagi sibuk (demand tinggi), coba lagi sebentar lagi" }, 503);
      throw e;
    }

    if (!candidateContext) return json({ error: "Gagal mengekstrak teks dari CV/portofolio" }, 422);

    const { error: upsertError } = await supabase
      .from("simulation_materials")
      .upsert({ simulation_id, pdf_url: pdf_storage_path, candidate_context: candidateContext }, { onConflict: "simulation_id" });
    if (upsertError) return json({ error: upsertError.message }, 500);

    return json({ candidate_context: candidateContext });
  } catch (e) {
    console.error("analyze-cv error:", (e as Error).message);
    return json({ error: "Terjadi kesalahan internal" }, 500);
  }
});
