# AGENTS.md

Single source of truth untuk AI coding agent yang kerja di repo SpeakUp. File tool-specific (CLAUDE.md, .cursorrules, dst) sebaiknya menunjuk ke sini, bukan menduplikasi isinya.

## Project summary
SpeakUp adalah aplikasi mobile Flutter (iOS & Android) untuk latihan public speaking lewat simulasi AI — environment 3D, analisis performa (on-device ML + Gemini), feedback personal, dan lapisan sosial (live viewing, matching). Target: mahasiswa Indonesia yang takut public speaking.

## Tech stack
Flutter · Supabase (Auth/Postgres/Storage/Realtime/Edge Functions) · Gemini API · LiveKit/Agora (live video, belum final) · `flutter_scene` (3D) · `mediapipe_face_mesh` + `google_mlkit_pose_detection` (gaze/pose) · Sketchfab (aset 3D). Alasan tiap pilihan: `ARCHITECTURE.md`.

## Conventions
- Nama fitur/kategori pakai istilah Bahasa Indonesia yang sudah dipakai di spec (Spontan/Kelas/Lomba/Interview) — jangan diterjemahkan ke Inggris di kode/UI-facing string
- Skema tabel ikuti `ARCHITECTURE.md` — butuh kolom baru, update dokumen itu juga, jangan cuma migration

## Commands
- Build: `flutter build apk` / `flutter build ios`
- Test: `flutter test`
- Run locally: `flutter run`
- Lint: `flutter analyze`

*(isi ulang kalau beda dari default Flutter — belum dikonfirmasi)*

## Explicitly forbidden
- **Jangan pernah panggil Gemini API langsung dari kode Flutter/client.** Harus lewat Edge Function (`api-contract.yaml`). Ini bukan preferensi gaya — API key yang ada di client APK bisa diekstrak lewat reverse engineering.
- **Jangan kirim video mentah ke Gemini untuk analisis.** Kirim audio + hasil on-device ML (MediaPipe/ML Kit) saja — video cuma dipakai lokal (preview + input ML), demi biaya token (~32 vs ~300 token/detik).
- **Jangan asumsikan menambah API key Gemini di project GCP yang SAMA menambah kuota.** Rate limit berlaku per-project, bukan per-key — banyak key dalam 1 project tetap 1 kuota. **Nuansa [2026-08-25]:** kalau butuh kuota lebih untuk testing, key dari project GCP yang BERBEDA-BEDA memang dapat kuota terpisah masing-masing — ini yang dipakai app sekarang (7 key lintas 7 project, dibagi pool, failover otomatis di 429, lihat `SPEC.md` §5). Jangan bikin banyak key dalam satu project mengira itu menambah kuota; kalau itu tujuannya, pakai batching/context caching/model tiering.
- **Jangan pakai aset 3D berlisensi CC BY-ND.** Larangan modifikasi menghalangi proses decimate/optimasi yang hampir pasti diperlukan.
- **Jangan hapus baris `simulation_feedback` saat user menghapus `audio_url`.** Dua hal ini sengaja independen (requirement 6.7).
- **Jangan implementasikan bagian manapun yang tersentuh Open Question di `PRD.md` Bagian 9** — terutama age-gate/verifikasi usia, penghapusan akun, proses report/block — sebelum item itu dijawab pemilik produk. Tandai dan berhenti, jangan menebak.
- **Jangan commit file `.env` atau print secret (Gemini key, LiveKit/Agora secret) ke log.**
- **Jangan pakai endpoint `generate-notes` untuk kategori Interview.** Interview pakai `analyze-cv` — skema input/output beda, dan hasilnya (`candidate_context`) tidak boleh ditampilkan ke user sebagai notes (lihat ARCHITECTURE.md & api-contract.yaml).

## Explicitly required
- **Semua output Gemini yang user-facing (Notes, feedback, pertanyaan Q&A) HARUS Bahasa Indonesia** — tegaskan ini di system prompt tiap Edge Function, jangan asumsikan Gemini otomatis konsisten berbahasa Indonesia hanya karena inputnya Bahasa Indonesia (SPIKE-2 menguji akurasi konten, bukan bahasa output).
- **`/generate-feedback` harus sinkron/cepat, BUKAN lewat Batch API.** Batch API Gemini SLO-nya 24 jam (bisa lebih cepat, tapi tidak dijamin), sementara user menunggu di layar hasil begitu sesi selesai. Batch API cocok untuk proses yang genuinely tidak real-time, misalnya agregasi `speaking_dna_history` mingguan — bukan untuk apapun yang user tunggu langsung (lihat NFR_SECURITY.md).

## Where the rest of the spec lives
- **As-built (baca duluan kalau butuh kondisi sekarang):** `SPEC.md`
- PRD: `PRD.md`
- Design: `speakup_wireframes.jsx`
- Architecture: `ARCHITECTURE.md`
- API contract: `api-contract.yaml`
- Tasks & acceptance criteria: `TASKS.md`
- Tests & Definition of Done: `TEST_PLAN.md` *(belum dibuat — lihat `SPEC.md` §7)*
- NFR & security: `NFR_SECURITY.md` *(belum dibuat — lihat `SPEC.md` §7)*
- Operations: `OPERATIONS.md` *(belum dibuat — lihat `SPEC.md` §7)*
