# Architecture — SpeakUp

**Catatan:** dokumen ini masih berisi keputusan yang belakangan diganti saat implementasi (ditandai di tempatnya). Untuk stack & skema data yang benar-benar jalan sekarang, lihat `SPEC.md`.

## Stack
- **Frontend:** Flutter, Android (iOS belum di-setup), satu codebase. 3D render: ~~`flutter_scene` (Impeller-based, GPU-accelerated)~~ **`model_viewer_plus`** (WebView-based `<model-viewer>`) — `flutter_scene` butuh Flutter channel master (Impeller/Flutter GPU experimental), proyek ini sengaja tetap di stable channel. Gaze & body language: ~~`mediapipe_face_mesh`~~ **`google_mlkit_face_mesh_detection`** + `google_mlkit_pose_detection` (33 titik skeletal), jalan di isolate terpisah, throttle 5–10fps. Kamera & rekaman: package `camera` (preview via `Texture`, rekam via `startVideoRecording()`, native encoder).
- **Backend:** Supabase — Auth, Postgres, Storage (PDF + audio + `environment-models` publik), Realtime (viewer count, presence, chat/Q&A), Edge Functions (satu-satunya pintu ke Gemini & penerbit token live).
- **Live audio/video:** **LiveKit Cloud** (final — sebelumnya "LiveKit atau Agora belum final"). Token JWT HS256 ditandatangani manual pakai Web Crypto di Edge Function `get-live-token`, bukan SDK `livekit-server-sdk` npm (risiko kompatibilitas Deno edge runtime).
- **AI:** Gemini API (`gemini-3.7-flash`, semua fungsi — lihat baris "Model tiering Gemini" di bawah), dipanggil eksklusif dari Edge Function. Kuota di-scale lewat pool multi-key lintas Google Cloud project, lihat `SPEC.md` §5.
- **Aset 3D:** Sketchfab (CC BY), diunduh & di-hosting sendiri di Supabase Storage bucket publik `environment-models` (bukan link langsung ke Sketchfab).
- **Push notification:** Firebase Cloud Messaging (FCM) — reminder streak (TASK-H4). JWT FCM HTTP v1 juga ditandatangani manual (pola sama seperti LiveKit token).

## Data flow (kategori Kelas/Lomba/Interview — titik masuk: tab Skenario)
1. User buka tab Skenario, pilih kategori → upload materi ke Supabase Storage:
   - **Kelas/Lomba:** upload PDF materi presentasi/pitch deck
   - **Interview:** upload CV/portofolio (bukan materi presentasi)
2. Edge Function memproses sesuai kategori:
   - **Kelas/Lomba:** `generate-notes` kirim PDF ke Gemini → hasil disimpan ke `simulation_materials.generated_notes` (ditampilkan ke user sebagai contekan selama simulasi)
   - **Interview:** `analyze-cv` kirim CV ke Gemini → hasil disimpan ke `simulation_materials.candidate_context` (TIDAK ditampilkan ke user — jadi input ke `generate-live-questions` supaya pertanyaan wawancara personal sesuai pengalaman user)
3. User lolos prep/uji mic & kamera → environment 3D sesuai kategori di-load via `flutter_scene` dari aset Sketchfab
4. Rekaman mulai: video lokal dipakai buat preview + input ML (isolate terpisah, gaze/pose); **audio** yang diupload ke Storage untuk analisis Gemini — video mentah tidak dikirim ke Gemini
5. Selama sesi: Supabase Realtime broadcast viewer count; kalau ada viewer asli lewat LiveKit/Agora, mereka kirim pertanyaan lewat Realtime channel
6. Sesi selesai → Edge Function `analyze-session` kirim audio + transcript + hasil ML on-device ke Gemini → hasil disimpan ke `simulation_metrics`
7. Edge Function `generate-feedback` kirim gabungan transcript + metrics + kategori ke Gemini (model lebih kuat) → hasil ke `simulation_feedback` (independen dari `audio_url`)
8. `speaking_dna_history` diperbarui (agregat) → basis pressure level adaptif sesi berikutnya

## Data flow (Match Partner — sesi "duet")
**Keputusan:** bergantian (turn-based), bukan bersamaan.
1. Kedua user yang matched masuk 1 room LiveKit/Agora yang sama (peran keduanya `broadcaster`, bukan salah satu jadi `viewer`)
2. Sesi berjalan bergantian — user A presentasi dulu selagi user B jadi audiens (bisa nanya lewat `live_questions`), lalu gantian
3. SpeakScore & feedback dihitung terpisah per orang, disimpan sebagai 2 baris `simulation_sessions` yang saling ter-link (butuh kolom baru `paired_session_id`)

Alasan turn-based: reuse infrastruktur rekaman single-slot yang sudah ada (tidak perlu 2 slot rekaman aktif sekaligus di client), dan pola ini mirip live-room Q&A yang sudah dirancang duluan (lihat TASK-G5).

## Key decisions

| Decision | Choice | Why | Alternatives considered |
|---|---|---|---|
| Kirim audio, bukan video, ke Gemini untuk analisis | Audio only | ~32 token/detik vs ~300 token/detik video — signifikan di scale; body language/gaze sudah dihandle on-device via MediaPipe+ML Kit | Kirim video penuh ke Gemini (lebih presisi tapi jauh lebih mahal) |
| Threading model | UI thread — Isolate (ML) — Raster/GPU thread (3D) — Native layer (kamera+encoder), berjalan independen | FPS nggak jatuh saat kamera+mic aktif bersamaan dengan render 3D | Semua di satu thread (lebih simpel, tapi nge-lag) |
| Semua panggilan Gemini lewat Edge Function | Ya, tanpa kecuali | API key nggak boleh ke-embed di build Flutter yang bisa direverse-engineer | Panggil Gemini langsung dari client (ditolak — risiko keamanan) |
| Live media (WebRTC) | LiveKit atau Agora, terpisah dari Supabase Realtime | Supabase Realtime bukan media relay — cocok buat data/signaling ringan, bukan streaming audio/video | Bangun SFU sendiri (jauh lebih mahal untuk tim kecil) |
| Rate limit Gemini | Berlaku per **project** Google Cloud, bukan per API key | Bikin banyak API key dari **1** project sama sekali tidak menambah kuota | Multiple key dalam 1 project (sempat jadi rencana awal, tidak efektif) |
| **[2026-08-25]** Scaling kuota Gemini untuk testing | 7 API key, masing-masing di project GCP **terpisah**, dibagi 3 pool (PREP/SIMULASI/SPONTAN) dengan failover otomatis di 429 | Baris di atas ("per-project") masih benar — solusinya bukan banyak key 1 project, tapi banyak PROJECT | Batching/caching (lebih rumit untuk kebutuhan testing jangka pendek) |
| Model tiering Gemini | ~~Flash untuk task frequent; model lebih kuat (Pro) khusus feedback akhir~~ **Flash untuk SEMUA fungsi, termasuk feedback akhir** | Pro tier jauh lebih mahal & lambat, padahal `generate-feedback` jalan sinkron di jalur yang user tunggu tiap akhir sesi; output sudah dikunci `responseSchema` JSON terstruktur jadi Flash cukup kuat | Pro tier khusus feedback (keputusan awal, diganti 2026-08-25 karena biaya & latensi) |
| Environment 3D | Model 3D penuh via Sketchfab, di-hosting sendiri di Supabase Storage | Keputusan spec saat ini — immersion lebih tinggi | Foto 360°/panorama dulu (direkomendasikan sebelumnya untuk MVP lebih ringan; diterima risikonya, dimitigasi lewat wajib-test device kelas menengah di NFR_SECURITY.md) |
| Render 3D | ~~`flutter_scene`~~ **`model_viewer_plus`** | `flutter_scene` butuh Flutter channel master (experimental), proyek tetap di stable channel | `flutter_scene` (rencana awal, ditolak alasan tooling) |
| Live video provider | ~~LiveKit atau Agora, belum final~~ **LiveKit Cloud** | Keputusan final saat implementasi | Agora |
| Match Partner — invite langsung | ~~Digeser ke Fase 2~~ **Ada di MVP** (`invite_partner_by_username`) | Diminta lebih awal untuk kebutuhan user testing | Tunda ke Fase 2 (keputusan awal PRD §9.3) |
| Titik masuk simulasi kategori | Tab Skenario, bukan FAB | FAB cuma untuk Daily Spontaneous Speak (aksi cepat, tanpa konteks); memilih kategori + upload butuh ruang eksplorasi yang lebih pas di tab daripada action-sheet | FAB dengan 2 aksi termasuk "Simulasi Baru" (desain awal, diubah setelah review UX) |
| Upload kategori Interview | CV/portofolio → `analyze-cv` → `candidate_context`, dipakai `generate-live-questions` | Interview menilai pengalaman kandidat, bukan materi yang dihafal — kebutuhan beda dari Kelas/Lomba | Perlakukan sama seperti Kelas/Lomba (`generate-notes`) — ditolak, salah secara konsep karena user tidak seharusnya "membaca notes" saat diwawancara |

## Data model / ERD
Mengikuti draft skema di `speakup_mvp_spec.md` Bagian 8:

```
profiles (extends auth.users)
  - nama_panggilan, usia, is_minor (bool, derived dari usia),
    status, bidang, minat[]
  - skala_gugup_awal (1-10), ketakutan_utama, gejala_fisik[],
    situasi_cemas[], pernah_pengalaman_buruk (bool),
    cerita_pengalaman_buruk (nullable, free text — lihat NFR_SECURITY.md),
    target_30_hari, preferensi_latihan, durasi_realistis
  - [2026-08-25] username (unique, case-insensitive, auto-generate saat
    signup) — dipakai fitur invite Match Partner by username
  - [2026-08-25] fcm_token, streak_reminders_enabled (TASK-H4)
  - [2026-08-25] onboarding_completed_at (nullable) — basis routing
    login-vs-onboarding di app.dart

simulations
  - id, user_id, kategori, status, created_at

simulation_materials
  - simulation_id, pdf_url (dipakai juga untuk CV/portofolio kategori Interview)
  - generated_notes (Kelas/Lomba — ditampilkan ke user)
  - candidate_context (Interview — TIDAK ditampilkan ke user, input ke generate-live-questions)

simulation_sessions
  - id, simulation_id, audio_url (nullable — bisa dihapus user),
    transcript, started_at, ended_at

simulation_metrics
  - session_id, filler_word_count, pace_wpm, eye_contact_pct,
    gesture_count, content_relevance_score

simulation_feedback
  - session_id, skor, saran, motivasi
  - (independen dari audio_url — tetap ada meski rekaman dihapus)

speaking_dna_history
  - user_id, tanggal_snapshot, agregat_skor

live_rooms
  - session_id, viewer_count, status

live_questions
  - room_id, asker_id (nullable → dari AI), pertanyaan

match_queue [2026-08-25, TASK-G3/G5]
  - user_id (PK), speaking_dna, status, room_id, session_id,
    partner_id, partner_nama, goes_first, joined_at
  - baris dihapus sendiri oleh client begitu match terbaca — bukan riwayat permanen
  - diisi juga oleh RPC invite_partner_by_username (undang langsung by
    username, di luar rencana awal PRD §9.3 — lihat SPEC.md §6)
```

`reports` dan `blocks` (di bawah) **sudah diimplementasikan penuh** — awalnya ditulis di sini sebagai gap yang ditemukan saat cross-check wireframe (TASK-D4), sekarang sudah jadi tabel produksi:

```
reports
  - id, reporter_id, reported_user_id, room_id, reason, status, created_at

blocks
  - blocker_id, blocked_id, created_at  (composite PK, blocker_id <> blocked_id)
```

`get-live-token` menolak penerbitan token viewer kalau `blocks` punya baris `(blocker_id = host_id, blocked_id = caller)` — jadi block ditegakkan di titik akses media, bukan cuma difilter di UI list.

**PII / data sensitif:** `nama_panggilan`, `usia` (dipakai juga sebagai age gate), `audio_url` (suara = data biometrik-adjacent). Mirror ke `NFR_SECURITY.md`.

## Out of scope
- Payment/billing infrastructure sungguhan
- Sistem moderasi otomatis (AI content moderation) — baseline MVP cuma report/block manual
- Dukungan web/desktop (mobile-only)
