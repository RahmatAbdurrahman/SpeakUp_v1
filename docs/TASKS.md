# Tasks — SpeakUp

Task dari backlog Fase 1 sebelumnya dipertahankan apa adanya (Given/When/Then lengkap ada di `speakup-fase1-backlog.md`), ditambah task baru yang muncul dari `speakup_mvp_spec.md` + `speakup_wireframes.jsx`. ❓ menandai task yang tersentuh Open Question di `PRD.md` — jangan diimplementasikan sampai dijawab.

## Status implementasi (2026-08-25)

Semua Open Question di §9 PRD.md sudah dijawab, jadi hampir seluruh task di bawah ini **sudah dikerjakan** (lihat `SPEC.md` §2 untuk status per fitur, bukan per task-ID). Yang masih terbuka:
- **XP/Quest** — belum dikerjakan sama sekali (disebut di PRD §4 sebagai bagian mekanik konsistensi, tidak ada TASK-ID khusus di bawah — perlu ditambah sebagai task baru kalau mau dikerjakan)
- **TASK-D3** (aset 3D) — model sudah tersourcing & terpasang, tapi kredit CC BY belum ada di UI (halaman Credits), baru di komentar kode
- Fake-door paywall (TASK-H3) — belum diverifikasi statusnya di sesi terakhir

Task individual di bawah **tidak** di-checklist ulang satu-satu di sini — untuk detail teknis apa yang berubah dari rencana awal (model Gemini, 3D engine, Match Partner invite), lihat `SPEC.md` §6.

**Requirement lintas-task:** semua output Gemini yang user-facing (Notes, feedback, pertanyaan Q&A) HARUS Bahasa Indonesia — tegaskan ini di system prompt tiap Edge Function (lihat AGENTS.md), jangan cuma diuji lewat SPIKE-2 tanpa requirement eksplisit di kode.

## Sudah ada dari backlog Fase 1
- **TASK-B0** — Sign up & login *(sekarang depends on TASK-A0 — Splash & Welcome ada di alur sebelum ini)*
- **TASK-A1** — Onboarding minat & bidang *(di-refine oleh TASK-A2 di bawah)*
- **TASK-C0** — Prep & uji mic/kamera
- **TASK-C1** — Sesi simulasi kategori Spontan
- **TASK-D1** — Analisis sesi otomatis *(catatan risiko/spike masih berlaku)*
- **TASK-E1** — Sesi tanya-jawab dari AI
- **TASK-F1** — Feedback akhir

## Task baru

### TASK-A0: Splash & Welcome
- **Depends on:** none (paling awal di alur app)
- **Description:** Splash screen (logo, auto-lanjut ±1,5 detik) diikuti 3 slide Welcome yang memperkenalkan value proposition SpeakUp, sebelum Login/Signup.
- **Acceptance criteria:**
  - [ ] Splash tampil otomatis saat app dibuka, lanjut ke Welcome tanpa perlu tap user
  - [ ] Welcome: 3 slide, tiap slide bisa di-skip langsung ke Login/Signup
  - [ ] Slide terakhir tombolnya "Mulai" (bukan "Lanjut"), lanjut ke Login/Signup
- **Out of scope:** logic apapun yang butuh backend — ini murni UI statis

### TASK-A2: Onboarding — 13 pertanyaan, 2 tahap, swipeable card
- **Depends on:** TASK-A1
- **Description:** Onboarding direvisi jadi 2 tahap (lihat PRD.md Bagian 6) — Tahap 1 wajib (5 pertanyaan: nama, usia, status, bidang, minat), Tahap 2 asesmen kecemasan yang bisa di-skip per pertanyaan (8 pertanyaan: skala gugup, ketakutan utama, gejala fisik, situasi cemas, pengalaman buruk, target 30 hari, preferensi latihan, durasi realistis).
- **Acceptance criteria:**
  - [ ] Tahap 1: 5 pertanyaan wajib, tidak bisa lanjut tanpa mengisi (kecuali minat, boleh 0 dipilih)
  - [ ] Pilihan/input usia punya opsi eksplisit di bawah 18 tahun (bukan cuma rentang dewasa) — jawaban di bawah 18 otomatis menandai `is_minor: true` di `profiles`
  - [ ] Given `is_minor = true`, When user coba akses Live Rooms atau Match Partner, Then akses diblokir dengan pesan yang jelas — bukan silent fail
  - [ ] Tahap 2: tiap pertanyaan bisa di-skip individual, transisi swipe/tap
  - [ ] Field cerita pengalaman buruk (free text) tidak wajib diisi meski user pilih "Ya" di pertanyaan sebelumnya
  - [ ] Semua 13 jawaban tersimpan ke `profiles` sesuai skema di ARCHITECTURE.md
- **Out of scope:** verifikasi usia selain self-attestation
- **Sensitif:** field cerita pengalaman buruk — lihat NFR_SECURITY.md sebelum implementasi (jangan kirim ke Gemini tanpa alasan produk yang jelas, jangan bikin copy yang mendorong user cerita lebih detail dari yang mereka nyaman bagikan)

### TASK-A3: AI Coach Recommendation (Tab Beranda)
- **Depends on:** TASK-F1 (butuh riwayat feedback), TASK-A2 (butuh tantangan terbesar dari onboarding)
- **Description:** Kartu saran singkat di Beranda, berbasis kelemahan sesi terakhir + tantangan terbesar yang dipilih user saat onboarding. *(Item ini ada di spec & wireframe tapi kelewat tercatat sebagai task terpisah sampai ditemukan saat review.)*
- **Acceptance criteria:**
  - [ ] Given user punya minimal 1 sesi selesai, When buka Beranda, Then muncul 1 kalimat saran yang merujuk kelemahan spesifik dari sesi/feedback terakhir
  - [ ] Given user belum ada sesi selesai, When buka Beranda, Then saran fallback merujuk ke tantangan terbesar dari onboarding (bukan kartu kosong)

### TASK-A4: Last-Minute Prep (Tab Beranda)
- **Depends on:** TASK-E2 (reuse alur simulasi kategori)
- **Description:** Shortcut latihan intensif untuk situasi yang akan dihadapi user dalam waktu dekat (mis. interview besok). *(Item ini luput dari wireframe juga, bukan cuma dari TASKS.md — perlu desain layar baru, bukan cuma logic.)*
- **Acceptance criteria:**
  - [ ] User bisa pilih kategori + urgensi ("besok", "minggu ini") dari Beranda
  - [ ] Sesi yang dihasilkan reuse alur TASK-E2, bukan pipeline terpisah
- **Open questions:** belum ada wireframe untuk ini — perlu dirancang sebelum dikerjakan, bukan diasumsikan dari deskripsi 1 baris di spec

### TASK-D2: Setup threading — Isolate ML + Raster 3D
- **Depends on:** none (foundational — kerjakan sebelum TASK-C1 kalau environment 3D langsung dipakai dari awal)
- **Description:** Setup 4 lapis independen: UI thread, Isolate (MediaPipe + ML Kit), Raster/GPU thread (`flutter_scene`), Native layer (camera + encoder).
- **Acceptance criteria:**
  - [ ] ML (gaze+pose) jalan di isolate terpisah, throttle 5–10fps, tidak nge-block UI thread
  - [ ] Render 3D tetap >30fps saat kamera+mic aktif bersamaan
  - [ ] Diverifikasi di device Android kelas menengah asli, bukan cuma flagship/emulator
- **Out of scope:** optimasi di luar 4 lapis ini
- **Open questions:** none — arsitektur ini keputusan eksplisit di spec 7.1

### TASK-D3: Sourcing & integrasi aset 3D Sketchfab
- **Depends on:** none
- **Description:** Cari/beli model glTF untuk environment kelas, auditorium, ruang wawancara, dan avatar audiens. Decimate/optimasi untuk mobile.
- **Acceptance criteria:**
  - [ ] Tidak ada model berlisensi CC BY-ND (larangan modifikasi menghalangi proses decimate)
  - [ ] Model CC BY yang dipakai tercatat di halaman Credits (nama kreator + link Sketchfab)
  - [ ] Model teroptimasi jalan tanpa drop FPS signifikan di device kelas menengah (terhubung ke TASK-D2)
- **Out of scope:** aset 3D custom (non-Sketchfab)

### TASK-D4: Migrasi skema tabel `reports`
- **Depends on:** none
- **Description:** Tambah tabel yang belum ada di skema awal (ditemukan sebagai gap saat cross-check ARCHITECTURE.md vs wireframe) — `reports (id, reporter_id, reported_user_id, room_id, reason, status, created_at)`.
- **Acceptance criteria:**
  - [ ] Migration reversible (down migration ditulis bareng up migration, lihat OPERATIONS.md)
  - [ ] Foreign key ke `profiles` dan `live_rooms` benar
- **Out of scope:** dashboard admin untuk review (lihat TASK-G1 & Open Question #6)

### TASK-B1: Upload materi (PDF presentasi ATAU CV/portofolio, tergantung kategori)
- **Depends on:** none
- **Acceptance criteria:**
  - [ ] Validasi ukuran file di Flutter sebelum upload — asumsi kerja maks 10MB (❓ konfirmasi kalau beda)
  - [ ] Deteksi file korup/bukan PDF sebelum upload
  - [ ] File tersimpan ke Supabase Storage, path tercatat di `simulation_materials`
  - [ ] Copy layar upload berbeda untuk kategori Interview ("Upload CV/portofolio kamu") vs Kelas/Lomba ("Upload PDF materi kamu") — lihat `speakup_full_mockup.jsx`
- **Out of scope:** OCR untuk PDF hasil scan gambar (asumsi PDF berbasis teks)

### TASK-B2: Generate Notes dari PDF via Gemini (kategori Kelas & Lomba)
- **Depends on:** TASK-B1
- **Acceptance criteria:**
  - [ ] Given PDF valid, When diproses, Then Notes tersimpan ke `simulation_materials.generated_notes`
  - [ ] Given Gemini gagal ekstrak teks (PDF hasil scan/gambar), When response 422, Then Flutter tampilkan text-area manual (edge case 11.1) — sesi TIDAK dibatalkan
- **Out of scope:** kategori Interview — pakai TASK-B3, mekanismenya beda (lihat ARCHITECTURE.md)

### TASK-B3: Analisis CV/portofolio via Gemini (kategori Interview)
- **Depends on:** TASK-B1
- **Description:** Edge Function `analyze-cv` (lihat api-contract.yaml). CV/portofolio TIDAK jadi notes yang dibaca user — jadi konteks yang dipakai `generate-live-questions` supaya pertanyaan wawancara personal sesuai pengalaman user.
- **Acceptance criteria:**
  - [ ] Given CV/portofolio valid, When diproses, Then hasil tersimpan ke `simulation_materials.candidate_context`
  - [ ] `candidate_context` TIDAK ditampilkan ke user di layar manapun — beda perlakuan dari `generated_notes`
  - [ ] Given Gemini gagal ekstrak teks, When response 422, Then Flutter tampilkan text-area manual (pola sama seperti TASK-B2)

### TASK-E2: Kategori Kelas / Lomba / Interview (extend loop dari TASK-C1)
- **Depends on:** TASK-B0, TASK-C0, TASK-D2, TASK-D3, TASK-B2 (Kelas/Lomba) atau TASK-B3 (Interview)
- **Description:** Dipicu dari tab Skenario, bukan FAB (lihat PRD.md Bagian 5). Reuse pola TASK-C1 untuk 3 kategori, masing-masing dengan environment 3D sendiri.
- **Acceptance criteria:**
  - [ ] Environment 3D sesuai kategori (kelas/auditorium/ruang wawancara) ter-load
  - [ ] Kelas/Lomba: Notes dari PDF tersedia/terlihat selama sesi. Interview: `candidate_context` TIDAK ditampilkan, cuma dipakai backend saat generate pertanyaan
  - [ ] Rekaman + timer sama seperti TASK-C1, tanpa batas keras 3–5 menit (kategori ini tidak sekaku Spontan)

### TASK-G1: Report/Block di Live Room
- **Depends on:** TASK-D4
- **Acceptance criteria:**
  - [ ] Tombol report menyimpan entry ke tabel `reports` (reporter, reported user, room, alasan)
  - [ ] Tombol block mencegah user yang di-block muncul lagi di Live Room pengguna yang nge-block
- **Out of scope:** moderasi otomatis / dashboard admin
- **Keputusan:** pemilik produk (atau tim kecil) review manual, SLA 48 jam (lihat NFR_SECURITY.md) — ini komitmen operasional yang harus benar-benar dijalankan begitu app live, bukan cuma didokumentasikan

### TASK-G2: Live Rooms — broadcast & viewer count
- **Depends on:** TASK-E2, integrasi LiveKit/Agora
- **Acceptance criteria:**
  - [ ] Sesi default **privat**; user harus toggle "Go Live" eksplisit sebelum sesi jadi joinable oleh user lain
  - [ ] Given tidak ada viewer asli terdeteksi setelah durasi presentasi habis, When dicek, Then trigger AI Q&A fallback (edge case 11.3)
  - [ ] Viewer count di-broadcast real-time via Supabase Realtime

### TASK-G3: Match Partner — matching logic
- **Depends on:** TASK-A2 (data minat/Speaking DNA)
- **Acceptance criteria:**
  - [x] Match berdasarkan level Speaking DNA, bukan random murni
  - [x] **[2026-08-25]** Invite langsung by username (RPC `invite_partner_by_username`) — lihat `SPEC.md` §6
- **Keputusan (direvisi 2026-08-25):** invite-teman langsung tadinya digeser ke Fase 2, sekarang sudah diimplementasikan lebih awal untuk kebutuhan user testing

### TASK-G5: Match Partner — mekanika sesi "duet"
- **Depends on:** TASK-G3, TASK-G2
- **Description:** Apa yang terjadi secara teknis setelah 2 user matched. Sebelumnya tidak ada di dokumen manapun — sekarang diputuskan bergantian (turn-based), lihat ARCHITECTURE.md.
- **Acceptance criteria:**
  - [ ] Kedua user yang matched masuk 1 room LiveKit/Agora yang sama, keduanya berperan `broadcaster`
  - [ ] Giliran presentasi bergantian — user yang tidak sedang presentasi otomatis berperan "audiens" dan bisa nanya lewat `live_questions`
  - [ ] SpeakScore & feedback dihitung terpisah per orang; masing-masing `simulation_sessions` punya `paired_session_id` yang saling merujuk

### TASK-G4: Leaderboard mingguan
- **Depends on:** TASK-H1 (perlu SpeakScore & streak dulu)
- **Acceptance criteria:**
  - [ ] Ranking berdasarkan konsistensi (streak/XP) + SpeakScore, diperbarui mingguan

### TASK-H1: Kalkulasi SpeakScore & Speaking DNA
- **Description:** Formula per spec 6.8 — fluency (filler word + pace), gaze%, kesesuaian materi, stabilitas intonasi → SpeakScore 0–100. Speaking DNA = rata-rata beberapa sesi terakhir.
- **Acceptance criteria:**
  - [ ] Bobot per sub-skor didokumentasikan di kode (bukan hardcode tanpa catatan)
  - [ ] Speaking DNA jadi basis pressure level adaptif (naik tiap kelipatan 5 sesi dengan SpeakScore di atas ambang tertentu)
- **Open questions:** angka ambang & bobot pasti belum final di spec — boleh mulai dari starting point yang wajar, tapi tandai eksplisit di kode sebagai placeholder yang akan di-tuning pakai data pemakaian asli

### TASK-H2: Sesi terinterupsi (background/connectivity)
- **Description:** Pola gabungan per spec 11.4.
- **Acceptance criteria:**
  - [ ] `AppLifecycleState.paused` ATAU kehilangan koneksi (`connectivity_plus`) → hentikan timer, putus stream ke isolate ML, finalisasi rekaman parsial
  - [ ] File parsial di-cache ke temporary directory (`path_provider`)
  - [ ] Auto-upload trigger begitu online lagi, notifikasi user
  - [ ] Edge Function terima flag `session_status: interrupted` + durasi terekam; prompt Gemini disesuaikan supaya tidak menghukum ketiadaan penutup
  - [ ] Layar `PartialScreen` (sudah ada di wireframe) muncul dengan skor parsial + tombol "Selesai & Simpan" / "Ulangi"
- **Open questions:** none — pola ini sudah cukup spesifik di spec, tinggal diimplementasikan

### TASK-H3: Fake-door paywall screen
- **Acceptance criteria:**
  - [ ] Menampilkan harga acuan riset (Rp15–50rb/bulan) sebagai starting point tampilan
  - [ ] Tap "upgrade" TIDAK memproses pembayaran — event tap-nya yang ditrack untuk validasi minat
- **Out of scope:** payment gateway sungguhan

### TASK-H4: Notifikasi reminder streak
- **Depends on:** TASK-H1 (butuh data streak)
- **Description:** Push notification pengingat sebelum streak putus. *(Tidak disebut di 8 dokumen manapun sebelum review ini — tanpa ini, mekanik streak gaya Duolingo kemungkinan besar tidak seefektif yang dimaksud di spec 6.8.)*
- **Acceptance criteria:**
  - [ ] Setup Firebase Cloud Messaging (lihat ARCHITECTURE.md) + permintaan izin notifikasi (khususnya iOS/Android versi baru yang butuh opt-in eksplisit)
  - [ ] Reminder terkirim mendekati akhir hari kalau user belum latihan & streak-nya berisiko putus
  - [ ] User bisa matikan reminder ini di Pengaturan
- **Out of scope:** notifikasi lain di luar streak (mis. ada viewer baru di Live Room) — bisa jadi task terpisah kalau dibutuhkan

## Spike (perlu prototipe kecil dulu, jangan diestimasi seperti task biasa)
- **SPIKE-1:** Latensi & konsistensi kualitas Gemini menganalisis audio (fluency, filler word, kesesuaian materi) — hasilnya menentukan estimasi riil TASK-D1
- **SPIKE-2:** Akurasi Gemini untuk Bahasa Indonesia campur gaul/Inggris (to-do eksplisit di spec 7.3) — pakai sample rekaman asli, bukan teks bersih
