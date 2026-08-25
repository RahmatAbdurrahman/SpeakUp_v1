# SpeakUp — Product Requirements Document

**Status:** v1.1, dikompilasi dari riset (survei 175 responden + analisis kompetitor), `speakup_mvp_spec.md`, dan `speakup_wireframes.jsx`. Bagian 9 sebelumnya berisi 9 Open Question — semua sudah diputuskan pemilik produk (lihat Bagian 9), jadi TASKS.md sekarang bebas blocker ❓.

**Dokumen ini requirement/keputusan produk, bukan status implementasi terkini** — sejak ditulis, beberapa keputusan berubah saat implementasi (3D engine, Match Partner, model Gemini). Untuk kondisi sebenarnya hari ini, lihat `SPEC.md`.

## 1. Latar Belakang & Masalah
- 64,6% responden pernah menghindari kesempatan (lomba/interview/presentasi) karena takut public speaking
- 92,6% tertarik coba aplikasi latihan bila tersedia — tapi 82,9% belum pernah keluar uang buat ini, dan cuma 3,4% pernah pakai aplikasi apapun untuk tujuan ini
- Trigger gugup terbesar: pertanyaan mendadak/tak terskrip, bukan materi yang udah dihafal (fitur simulasi pertanyaan mendadak = paling diminati, 72%)
- Kompetitor ada (Orai, Speeko, Skillsta, Stimuler, dst) tapi masing-masing cover satu aspek — belum ada yang integrasikan speech analysis + simulasi audiens + exposure bertahap + konteks Indonesia dalam satu perjalanan

## 2. Target Pengguna
Primer: mahasiswa tingkat akhir & fresh graduate, 18–25 tahun, Indonesia (basis riset: dominan Jabodetabek). Sekunder: profesional muda & peserta lomba/kompetisi yang butuh pitching.

## 3. Tujuan Produk & Metrik Sukses
- **Metrik utama:** perubahan skor self-report kecemasan/kepercayaan diri per user dari waktu ke waktu (Tab Progres). Baseline kalibrasi dari riset: rata-rata skor gugup awal 5,9/10.
- **Metrik pendukung:** retensi — apakah user balik latihan lagi setelah sesi pertama (pertanyaan produk paling penting yang belum terjawab); completion rate onboarding; % sesi yang diselesaikan penuh vs drop di tengah.

## 4. Lingkup MVP

**Catatan penyelarasan (baca dulu):** diskusi sebelumnya sempat menyarankan fitur Live/Komunitas ditunda ke fase terpisah, karena infra-nya (LiveKit/Agora) lebih mahal dan berisiko sepi kalau user masih sedikit di awal. Spec & wireframe saat ini memasukkan Live/Komunitas sebagai bagian MVP, bukan ditunda — dokumen ini mengikuti arah tersebut sebagai lingkup resmi. Rekomendasi urutan pengerjaan (lihat TASKS.md) tetap mulai dari loop solo (kategori Spontan) lebih dulu — itu urutan *build*, bukan pemotongan *scope*.

Penyelarasan kedua: environment 3D awalnya direkomendasikan foto 360°/panorama dulu (lebih ringan buat device kelas menengah). Spec sekarang memilih model 3D penuh via Sketchfab. Ini diterima sebagai keputusan sekarang — mitigasinya ada di NFR (wajib test di device kelas menengah asli), bukan dihindari dengan environment yang lebih ringan. **Revisi implementasi:** render-nya pakai `model_viewer_plus` (WebView-based), bukan `flutter_scene` seperti rencana awal — `flutter_scene` butuh Flutter channel master (Impeller/Flutter GPU experimental) dan proyek ini sengaja tetap di stable channel. Lihat `SPEC.md` §1 dan `ARCHITECTURE.md`.

### Termasuk di MVP
- Onboarding 13 pertanyaan, 2 tahap, format swipeable card (detail: Bagian 6)
- 4 kategori simulasi: Spontan, Presentasi Kelas, Pitching Lomba, Interview Kerja/Beasiswa
- Environment 3D (Sketchfab + `flutter_scene`) untuk 3 kategori berbasis PDF (Spontan tanpa environment 3D)
- Upload materi → Gemini: PDF materi → Notes (Kelas/Lomba); CV/portofolio → konteks pertanyaan wawancara (Interview) — dua mekanisme berbeda, lihat ARCHITECTURE.md
- Rekaman + analisis (fluency, gaze/eye-contact, kesesuaian materi, stabilitas intonasi) — audio dikirim ke Gemini, bukan video (lihat ARCHITECTURE.md)
- Viewer count (simulasi atau live asli) + sesi Q&A (viewer asli tak terbatas / fallback AI: 1–2 pertanyaan utk Spontan, 3–5 utk kategori lain)
- SpeakScore (kualitas, per sesi) + XP/Streak/Quest/Badge (konsistensi) + Speaking DNA (tren) — lihat spec 6.8
- Pressure level adaptif otomatis, tanpa picker manual
- AI Coach Recommendation (Tab Beranda) — saran berbasis kelemahan sesi terakhir + tantangan terbesar dari onboarding *(sempat hilang dari TASKS.md — lihat TASK-A3)*
- Last-Minute Prep (Tab Beranda) — latihan intensif untuk situasi yang akan dihadapi user, mis. interview/presentasi besok *(sempat kelewat dibangun di wireframe juga — lihat TASK-A4)*
- Live Rooms: Explore, Match Partner (termasuk mekanisme sesi "duet" begitu 2 user matched — lihat ARCHITECTURE.md), Leaderboard mingguan
- Fake-door paywall (tampilan upgrade, tanpa payment gateway sungguhan)
- Baseline trust & safety: age gate self-attested + tombol report/block
- 4 edge case: PDF gagal parse, izin kamera/mic ditolak, live room kosong, sesi terinterupsi (background/sinyal putus)
- iOS & Android sejak awal, satu codebase Flutter

### Di luar lingkup MVP
- Payment gateway sungguhan & feature-gating
- Kebijakan trust & safety komprehensif / moderasi otomatis
- Environment 3D custom (non-Sketchfab)
- Verifikasi usia yang lebih kuat dari self-attestation — **keputusan:** tetap self-attested untuk MVP, dimitigasi lewat lockout fitur Live/Match Partner untuk akun yang mengaku di bawah 18 tahun (lihat Bagian 9 #7), bukan verifikasi pihak ketiga

## 5. Alur Utama
Rujuk `speakup_wireframes.jsx` dan `speakup_full_mockup.jsx` untuk detail visual. Alur awal: **Splash** (logo, auto-lanjut ±1,5 detik) → **Welcome** (3 slide perkenalan value proposition, bisa di-skip) → **Login/Signup** → **Onboarding** (13 pertanyaan, 2 tahap — Bagian 6) → masuk ke **4 tab utama**: Beranda, Skenario, Live, Progres & Profil.

Titik masuk simulasi ada dua jalur terpisah (revisi dari desain awal — FAB sebelumnya juga punya opsi "Simulasi Baru", sekarang dipindah ke tab):
- **FAB tengah** → langsung mulai **Daily Spontaneous Speak** (refleks 3–5 menit, topik acak, tanpa kategori/environment/upload)
- **Tab Skenario** → pilih salah satu dari 3 kategori (Presentasi Kelas, Pitching Lomba, Interview Kerja/Beasiswa) → upload materi → prep/uji mic → simulasi on mic+cam → Q&A → feedback

**Kategori Interview beda di langkah upload:** user upload **CV/portofolio**, bukan materi presentasi. AI Coach memakainya untuk menyusun pertanyaan wawancara yang relevan dengan pengalaman user — bukan jadi notes yang dibaca user selama simulasi seperti 2 kategori lain (mekanisme teknis: lihat ARCHITECTURE.md).

## 6. Onboarding — 2 tahap, 13 pertanyaan
Direvisi dari 8 pertanyaan awal — beberapa diganti (bukan ditambah dobel) dengan versi yang lebih presisi dan selaras skala riset, plus pertanyaan baru untuk asesmen kecemasan yang lebih dalam (mendekati konsep "Fear Scan" dari riset awal).

**Tahap 1 — wajib, sebelum masuk app (5 pertanyaan):**
Nama panggilan → usia (dengan opsi eksplisit di bawah 18, lihat catatan mekanis di bawah) → status saat ini → bidang/jurusan → minat/hobi (chip multi-pilih)

**Tahap 2 — langsung nyambung tanpa jeda, tapi tiap pertanyaan bisa di-skip individual (8 pertanyaan):**
Skala gugup 1–10 *(gantikan "level kenyamanan" — konstruknya sama, sekarang konsisten dengan baseline riset 5,9/10 di Bagian 3)* → apa yang paling ditakutkan (takut dinilai / lupa materi / ditertawakan / tidak tahu harus mulai dari mana / pertanyaan sulit) → gejala fisik saat gugup (tangan gemetar / suara bergetar / blank / jantung berdebar / berkeringat) → situasi yang paling bikin cemas *(lihat catatan mismatch di bawah)* → pernah punya pengalaman buruk saat tampil di depan umum? (ya/tidak — cerita singkat opsional, lihat catatan sensitivitas di NFR_SECURITY.md) → target 30 hari ke depan *(gantikan "tujuan utama" — konstruknya sama, sekarang time-bound & lebih actionable)* → preferensi jenis latihan (rekam video sendiri / latihan vokal / simulasi tanya-jawab / audiens virtual) → durasi latihan realistis per hari (5 menit / 10–15 menit / 20–30 menit / fleksibel)

**Requirement mekanis untuk field usia:** harus bisa membedakan pengguna di bawah 18 tahun secara struktural — kalau pakai rentang pilihan, sertakan opsi eksplisit di bawah 18 (mis. "< 13", "13–15", "16–17", "18–24", dst), bukan cuma rentang dewasa. Rentang dewasa-saja bikin age gate tidak berfungsi secara mekanis sama sekali.

**Catatan penting — mismatch kapasitas produk:** opsi "situasi yang paling bikin cemas" sengaja mencakup situasi di luar 4 kategori simulasi yang ada sekarang (rapat kantor, ngobrol santai/networking, tampil di kamera/media sosial) — ini justru selaras dengan temuan riset kamu sendiri (networking 62,9%, rapat kantor 29,1% dari 175 responden, keduanya lebih sering disebut daripada Interview yang cuma 6,3% tapi SUDAH jadi kategori resmi). Untuk MVP: AI Coach Recommendation (TASK-A3) harus fallback ke kategori terdekat yang ADA kalau user pilih situasi yang belum ada environment-nya — jangan janjikan kategori yang belum dibangun. Jawaban ini jadi sinyal roadmap kuat untuk kategori ke-5 ("Networking/Ngobrol Santai") di fase berikutnya, bukan cuma dibuang begitu saja. Preferensi jenis latihan dapat perlakuan serupa: dipakai untuk kalibrasi level pressure/intensitas audiens virtual di sesi (mis. user yang pilih "latihan vokal" dapat pressure level awal lebih rendah), bukan untuk membuat mode terpisah dari simulasi yang sudah ada.

## 7. Requirement Non-Fungsional (ringkas — detail lengkap di NFR_SECURITY.md)
- Device Android kelas menengah **wajib** masuk pengujian, bukan cuma flagship/emulator — kombinasi 3D + on-device ML + rekaman itu berat
- Semua secret (Gemini, LiveKit/Agora) hanya boleh ada di Supabase Edge Function

## 8. Dokumen Terkait
| Dokumen | Isi |
|---|---|
| `SPEC.md` | **As-built** — kondisi kode/infra sekarang, termasuk penyimpangan dari dokumen lain. Baca ini duluan kalau butuh tahu "apa yang jalan hari ini" |
| `ARCHITECTURE.md` | Stack, data flow, keputusan teknis & alasannya, skema data |
| `api-contract.yaml` | Kontrak Edge Function (boundary Flutter ↔ backend) |
| `TASKS.md` | Daftar tugas & acceptance criteria yang bisa langsung dites |
| `AGENTS.md` | Aturan wajib untuk AI coding agent yang implementasi |
| `TEST_PLAN.md` | Skenario test & Definition of Done per fitur |
| `NFR_SECURITY.md` | Performa, auth, perlindungan data, kepatuhan |
| `OPERATIONS.md` | Environment, CI/CD, monitoring, rollback |
| `speakup_wireframes.jsx` | Desain visual (diupload user) |

## 9. Keputusan atas Open Questions
Sebelumnya 9 Open Question — semua sudah diputuskan pemilik produk. Task terkait di TASKS.md yang tadinya ditandai ❓ sekarang bebas dikerjakan.

1. **Go Live:** default **privat**, ada toggle eksplisit "Go Live" — bukan otomatis live begitu Simulasi Baru dimulai.
2. **Filter Live Rooms berdasarkan minat:** dipakai, versi simpel (filter bidang/minat sama), bukan algoritma rekomendasi.
3. **Match Partner:** random berdasarkan Speaking DNA saja untuk MVP; invite-teman langsung digeser ke Fase 2. **Revisi 2026-08-25:** invite-teman langsung by username diminta lebih awal untuk kebutuhan user testing dan sudah diimplementasikan (RPC `invite_partner_by_username`) — tidak lagi menunggu Fase 2, lihat `SPEC.md`.
4. **Dashboard Progres:** breakdown sub-metrik eksplisit (fluency, eye-contact, kesesuaian materi, intonasi), bukan cuma SpeakScore + jumlah saran.
5. **Penghapusan akun penuh:** PII + seluruh rekaman dihapus permanen. `live_questions` yang pernah dikirim ke room orang lain di-anonymize (asker_id → null), bukan cascade-delete, demi integritas sesi orang lain.
6. **Proses Report/Block:** pemilik produk (atau tim kecil) review manual, SLA 48 jam — komitmen operasional nyata, bukan cuma dokumentasi, mengingat ini juga syarat Google Play & Apple App Store untuk app dengan fitur live/UGC.
7. **Age gate:** tetap self-attested saat signup (verifikasi pihak ketiga belum realistis di tahap ini); akun yang mengaku di bawah 18 tahun otomatis dikunci ke mode solo-only — Live Rooms dan Match Partner tidak bisa diakses.
8. **Retensi rekaman default:** audio mentah auto-delete 90 hari kalau tidak dihapus manual oleh user; `simulation_feedback` tetap tersimpan.
9. **Mekanisme sesi duet (Match Partner):** bergantian (turn-based), bukan bersamaan — lihat ARCHITECTURE.md untuk detail flow.
