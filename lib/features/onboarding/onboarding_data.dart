enum QuestionType { text, single, multi, scale, yesNoText }

class OnboardingQuestion {
  const OnboardingQuestion({
    required this.id,
    required this.type,
    required this.label,
    this.placeholder,
    this.hint,
    this.options,
  });

  final String id;
  final QuestionType type;
  final String label;
  final String? placeholder;
  final String? hint;
  final List<String>? options;
}

/// Tahap 1 — wajib, 5 pertanyaan. Lihat docs/PRD.md Bagian 6.
const stage1Questions = <OnboardingQuestion>[
  OnboardingQuestion(
    id: 'nama',
    type: QuestionType.text,
    label: 'Siapa nama panggilanmu?',
    placeholder: 'Nama panggilan',
  ),
  OnboardingQuestion(
    id: 'usia',
    type: QuestionType.single,
    label: 'Berapa usiamu?',
    options: [
      '< 13 tahun',
      '13–15 tahun',
      '16–17 tahun',
      '18–24 tahun',
      '25–34 tahun',
      '35+ tahun',
    ],
  ),
  OnboardingQuestion(
    id: 'status',
    type: QuestionType.single,
    label: 'Status kamu saat ini?',
    options: [
      'Mahasiswa',
      'Siswa SMP/SMA',
      'Karyawan/profesional',
      'Fresh graduate',
      'Lainnya',
    ],
  ),
  OnboardingQuestion(
    id: 'bidang',
    type: QuestionType.text,
    label: 'Bidang atau jurusan kamu?',
    placeholder: 'mis. Teknik Industri',
  ),
  OnboardingQuestion(
    id: 'minat',
    type: QuestionType.multi,
    label: 'Minat atau hobi kamu?',
    hint: 'Pilih beberapa, boleh dilewati',
    options: [
      'Teknologi',
      'Olahraga',
      'Seni & Musik',
      'Bisnis',
      'Sosial & Volunteer',
      'Gaming',
    ],
  ),
];

/// Under-18 usia options — dipakai TASK-A2 untuk menandai `is_minor`.
const minorAgeOptions = ['< 13 tahun', '13–15 tahun', '16–17 tahun'];

/// Tahap 2 — bisa di-skip per pertanyaan, 8 pertanyaan.
const stage2Questions = <OnboardingQuestion>[
  OnboardingQuestion(
    id: 'gugup',
    type: QuestionType.scale,
    label: 'Dari skala 1–10, seberapa gugup kamu saat harus bicara di depan orang lain?',
  ),
  OnboardingQuestion(
    id: 'takut',
    type: QuestionType.single,
    label: 'Apa yang paling kamu takutkan saat bicara di depan umum?',
    options: [
      'Takut dinilai orang lain',
      'Lupa materi',
      'Ditertawakan',
      'Nggak tau harus mulai dari mana',
      'Dapat pertanyaan sulit',
    ],
  ),
  OnboardingQuestion(
    id: 'gejala',
    type: QuestionType.multi,
    label: 'Apa yang biasanya terjadi pada tubuhmu saat gugup?',
    options: [
      'Tangan gemetar',
      'Suara bergetar',
      'Blank',
      'Jantung berdebar',
      'Berkeringat',
    ],
  ),
  OnboardingQuestion(
    id: 'situasi',
    type: QuestionType.multi,
    label: 'Situasi mana yang paling bikin kamu cemas?',
    hint: 'Bisa lebih dari satu — jadi sinyal buat kami juga',
    options: [
      'Presentasi kelas/kuliah',
      'Rapat kantor',
      'Ngobrol di acara sosial',
      'Pitching lomba',
      'Interview kerja/beasiswa',
      'Tampil di kamera/medsos',
    ],
  ),
  OnboardingQuestion(
    id: 'pengalaman',
    type: QuestionType.yesNoText,
    label: 'Pernah punya pengalaman buruk saat tampil di depan umum yang masih membekas?',
  ),
  OnboardingQuestion(
    id: 'target',
    type: QuestionType.single,
    label: 'Apa targetmu dalam 30 hari ke depan?',
    options: [
      'Lebih tenang presentasi kerja',
      'Berani speak up di rapat',
      'Percaya diri di kamera',
      'Lainnya',
    ],
  ),
  OnboardingQuestion(
    id: 'preferensi',
    type: QuestionType.single,
    label: 'Kamu lebih suka latihan seperti apa?',
    options: [
      'Rekam video sendiri',
      'Latihan vokal',
      'Simulasi tanya-jawab',
      'Latihan depan audiens virtual',
    ],
  ),
  OnboardingQuestion(
    id: 'durasi',
    type: QuestionType.single,
    label: 'Berapa lama waktu latihan yang realistis buat kamu per hari?',
    options: ['5 menit', '10–15 menit', '20–30 menit', 'Fleksibel'],
  ),
];
