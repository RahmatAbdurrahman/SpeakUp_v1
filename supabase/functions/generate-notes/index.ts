// generate-notes: PDF materi (Kelas/Lomba) -> Notes ditampilkan ke user selama simulasi.
// Kontrak: docs/api-contract.yaml. Aturan wajib: docs/AGENTS.md.
// - Gemini HANYA dipanggil dari sini, tidak pernah dari client.
// - Output user-facing WAJIB Bahasa Indonesia (ditegaskan di system instruction).
// - PDF gagal diparse -> 422, client fallback ke text-area manual, sesi TIDAK dibatalkan.
import { createClient } from "npm:@supabase/supabase-js@2";
import { encodeBase64 } from "jsr:@std/encoding@1/base64";

const BAHASA_INSTRUCTION =
  "PENTING: Seluruh output HARUS Bahasa Indonesia yang natural dan sopan, apa pun bahasa input yang diberikan (termasuk campuran Indonesia-Inggris/gaul). Jangan pernah membalas dalam Bahasa Inggris.";

// Hardcoded, bukan dari secret GEMINI_MODEL_FLASH — secret itu sempat berisi
// "gemini-2.5-flash" yang sudah di-retire Google (404 utk user baru), diam-diam
// meng-override default kode ini. Model tier "frequent/murah" per AGENTS.md.
// gemini-3.7-flash rilis 2026-08-13, menggantikan 3.6 — cek AI Studio kalau
// ada 404 lagi, penamaan model Gemini berubah cepat.
const FLASH_MODEL = "gemini-3.7-flash";

function cors() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  };
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", ...cors() },
  });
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

// TASK-quota: free tier gemini-3.7-flash cuma 5 RPM / 20 RPD PER KEY —
// terlalu sempit kalau dibagi ke semua fungsi Gemini sekaligus lewat satu
// GEMINI_API_KEY. 7 key individual (GEMINI_API_KEY1..7) dibagi 2-2-3 ke 3
// skenario: PREP (generate-notes + analyze-cv) = key1-2, SIMULASI
// (analyze-session/generate-feedback/generate-live-questions non-spontan) =
// key3-4, SPONTAN (sama tiga fungsi itu, kategori spontan, paling sering
// dipakai) = key5-7. Fallback ke GEMINI_API_KEY tunggal kalau belum di-set.
function apiKeyPool(indices: number[]): string[] {
  const keys = indices.map((i) => Deno.env.get(`GEMINI_API_KEY${i}`)).filter((k): k is string => Boolean(k));
  if (keys.length > 0) return keys;
  const fallback = Deno.env.get("GEMINI_API_KEY");
  if (!fallback) throw new Error(`GEMINI_API_KEY${indices.join("/")} (atau GEMINI_API_KEY) belum di-set di Supabase Edge Function secrets.`);
  return [fallback];
}

// Coba tiap key di pool berurutan. 429 (kuota key ini habis) -> langsung
// lanjut ke key berikutnya TANPA delay (bukan quota key itu yang direstart,
// jadi retry di key lain sia-sia nunggu). 503 (model high-demand, umum persis
// setelah rilis model baru) -> retry dengan backoff, tapi tetap di key yang
// sama dulu sebelum pindah. Baru gagal total kalau SEMUA key di pool 429.
async function callGeminiText(apiKeys: string[], model: string, systemInstruction: string, parts: unknown[]) {
  const body = JSON.stringify({
    system_instruction: { parts: [{ text: systemInstruction }] },
    contents: [{ role: "user", parts }],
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
        break; // ke key berikutnya di pool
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
      return (data.candidates?.[0]?.content?.parts ?? [])
        .map((p: { text?: string }) => p.text ?? "")
        .join("")
        .trim();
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
    if (!pdfBase64) {
      return json({ error: "PDF tidak ditemukan atau gagal diunduh dari storage" }, 422);
    }

    let notes: string;
    try {
      notes = await callGeminiText(
        apiKeyPool([1, 2]),
        FLASH_MODEL,
        `${BAHASA_INSTRUCTION}\n\nKamu adalah asisten public speaking coach. Baca materi presentasi (PDF) yang diberikan lalu buat "Notes" ringkas berupa 3-6 poin contekan yang membantu pembicara mengingat alur & poin kunci saat presentasi live (bukan rangkuman akademis, tapi cheat-sheet praktis). Format sebagai daftar poin singkat, tiap poin 1 kalimat.`,
        [{ inline_data: { mime_type: "application/pdf", data: pdfBase64 } }],
      );
    } catch (e) {
      const status = (e as { status?: number }).status;
      if (status === 429) return json({ error: "Kuota Gemini tercapai, coba lagi nanti" }, 429);
      if (status === 503) return json({ error: "Server AI lagi sibuk (demand tinggi), coba lagi sebentar lagi" }, 503);
      throw e;
    }

    if (!notes) {
      // Gemini gagal ekstrak teks (mis. PDF hasil scan gambar) -> edge case 11.1
      return json({ error: "Gagal mengekstrak teks dari PDF (kemungkinan hasil scan gambar)" }, 422);
    }

    const { error: upsertError } = await supabase
      .from("simulation_materials")
      .upsert({ simulation_id, pdf_url: pdf_storage_path, generated_notes: notes }, { onConflict: "simulation_id" });
    if (upsertError) return json({ error: upsertError.message }, 500);

    return json({ notes });
  } catch (e) {
    console.error("generate-notes error:", (e as Error).message);
    return json({ error: "Terjadi kesalahan internal" }, 500);
  }
});
