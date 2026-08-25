import React, { useState, useEffect } from 'react';
import {
  Home, Mic, TrendingUp, GraduationCap, BookOpen, Briefcase, Users, ChevronRight,
  Check, Flame, Landmark, FileText, Trophy, Settings, RotateCcw, Star, Mail, Lock,
  Upload, Sparkles, Camera, Radio, Crown, ArrowLeft, Eye,
} from 'lucide-react';

// Palet warna — identik dengan speakup_wireframes.jsx, biar konsisten
const C = {
  primary: '#FF7A45', primaryDark: '#D9611F', deep: '#2E1F45', muted: '#8B7E95',
  mint: '#1FAE85', mintBg: '#E3F7F0', gold: '#E29A1C', goldBg: '#FFF3DC',
  purple: '#7A5FA0', purpleBg: '#EFE9F7', coralBg: '#FFE9DD', bg: '#FFFCFA',
  card: '#FFFFFF', border: '#F0E4DC',
};

const Button3D = ({ children, onClick, className = '', style = {}, disabled = false }) => (
  <button
    onClick={disabled ? undefined : onClick}
    className={`font-bold rounded-2xl active:translate-y-1 active:border-b-0 transition-all ${className}`}
    style={{ ...style, opacity: disabled ? 0.5 : 1 }}
  >
    {children}
  </button>
);

// Maskot SpeakUp — sama persis dengan speakup_wireframes.jsx
const Mascot = ({ expression = 'default', size = 80 }) => {
  const supportive = expression === 'supportive';
  return (
    <svg width={size} height={size} viewBox="0 0 120 120">
      <ellipse cx="60" cy="100" rx="28" ry="6" fill={C.primaryDark} opacity="0.15" />
      <line x1="60" y1="24" x2="60" y2="13" stroke={C.gold} strokeWidth="3" strokeLinecap="round" />
      <circle cx="60" cy="9" r="4" fill={C.gold} />
      <path d="M 68 11 Q 75 9 74 3" stroke={C.gold} strokeWidth="2.5" fill="none" strokeLinecap="round" />
      <path d="M 52 11 Q 45 9 46 3" stroke={C.gold} strokeWidth="2.5" fill="none" strokeLinecap="round" />
      <ellipse
        cx={supportive ? 15 : 20} cy={supportive ? 48 : 72} rx="10" ry="14" fill={C.primary}
        transform={supportive ? 'rotate(-40 15 48)' : 'rotate(12 20 72)'}
      />
      <ellipse cx="100" cy="72" rx="10" ry="14" fill={C.primary} transform="rotate(-12 100 72)" />
      <circle cx="60" cy="62" r="40" fill={C.primary} />
      <ellipse cx="60" cy="80" rx="19" ry="15" fill="#FFC9A8" />
      {supportive ? (
        <>
          <path d="M 41 57 Q 46 51 51 57" stroke={C.deep} strokeWidth="3.5" fill="none" strokeLinecap="round" />
          <path d="M 69 57 Q 74 51 79 57" stroke={C.deep} strokeWidth="3.5" fill="none" strokeLinecap="round" />
        </>
      ) : (
        <>
          <circle cx="47" cy="56" r="5" fill={C.deep} />
          <circle cx="73" cy="56" r="5" fill={C.deep} />
          <circle cx="48.5" cy="54" r="1.5" fill="white" />
          <circle cx="74.5" cy="54" r="1.5" fill="white" />
        </>
      )}
      <ellipse cx="38" cy="67" rx="6" ry="4" fill={C.mint} opacity="0.5" />
      <ellipse cx="82" cy="67" rx="6" ry="4" fill={C.mint} opacity="0.5" />
      {supportive ? (
        <path d="M 47 71 Q 60 85 73 71" stroke={C.deep} strokeWidth="3.5" fill="none" strokeLinecap="round" />
      ) : (
        <path d="M 50 70 Q 60 78 70 70" stroke={C.deep} strokeWidth="3" fill="none" strokeLinecap="round" />
      )}
    </svg>
  );
};

const SectionTitle = ({ children }) => (
  <p className="font-bold text-lg mb-3" style={{ color: C.deep }}>{children}</p>
);

const ListRow = ({ icon: Icon, iconBg, title, subtitle, trailing, onClick }) => (
  <div onClick={onClick} className="flex items-center gap-3 p-3 rounded-2xl mb-3 cursor-pointer" style={{ backgroundColor: C.card, border: `1px solid ${C.border}` }}>
    <div className="w-10 h-10 rounded-xl flex items-center justify-center shrink-0" style={{ backgroundColor: iconBg }}>
      <Icon size={18} color="white" />
    </div>
    <div className="flex-1 min-w-0">
      <p className="font-bold truncate" style={{ fontSize: 14, color: C.deep }}>{title}</p>
      {subtitle && <p className="truncate" style={{ fontSize: 11, color: C.muted }}>{subtitle}</p>}
    </div>
    {trailing || <ChevronRight size={18} color={C.muted} />}
  </div>
);

// ---------- Helper baru: navigasi & onboarding ----------
const TopBar = ({ title, onBack }) => (
  <div className="flex items-center gap-2 mb-5">
    {onBack && (
      <button onClick={onBack} className="w-8 h-8 rounded-full flex items-center justify-center shrink-0" style={{ backgroundColor: C.card, border: `1px solid ${C.border}` }}>
        <ArrowLeft size={16} color={C.deep} />
      </button>
    )}
    <p className="font-bold" style={{ fontSize: 16, color: C.deep }}>{title}</p>
  </div>
);

const ProgressDots = ({ total, index }) => (
  <div className="flex gap-1.5 mb-5">
    {Array.from({ length: total }).map((_, i) => (
      <div key={i} className="rounded-full" style={{ height: 5, flex: 1, backgroundColor: i <= index ? C.primary : C.border }} />
    ))}
  </div>
);

const Chip = ({ label, selected, onClick }) => (
  <button
    onClick={onClick}
    className="rounded-full font-bold transition-all"
    style={{ padding: '8px 14px', fontSize: 12, backgroundColor: selected ? C.primary : C.card, color: selected ? 'white' : C.deep, border: `1.5px solid ${selected ? C.primary : C.border}` }}
  >
    {label}
  </button>
);

const OptionRow = ({ label, selected, onClick }) => (
  <button
    onClick={onClick}
    className="w-full text-left rounded-2xl mb-2.5 flex items-center justify-between"
    style={{ padding: '13px 16px', backgroundColor: selected ? C.coralBg : C.card, border: `1.5px solid ${selected ? C.primary : C.border}` }}
  >
    <span className="font-bold" style={{ fontSize: 13, color: C.deep }}>{label}</span>
    {selected && <Check size={16} color={C.primary} strokeWidth={3} />}
  </button>
);

// ---------- Data onboarding — 13 pertanyaan, 2 tahap (hasil finalisasi terakhir) ----------
const STAGE1_QUESTIONS = [
  { id: 'nama', type: 'text', label: 'Siapa nama panggilanmu?', placeholder: 'Nama panggilan' },
  { id: 'usia', type: 'single', label: 'Berapa usiamu?', options: ['< 13 tahun', '13–15 tahun', '16–17 tahun', '18–24 tahun', '25–34 tahun', '35+ tahun'] },
  { id: 'status', type: 'single', label: 'Status kamu saat ini?', options: ['Mahasiswa', 'Siswa SMP/SMA', 'Karyawan/profesional', 'Fresh graduate', 'Lainnya'] },
  { id: 'bidang', type: 'text', label: 'Bidang atau jurusan kamu?', placeholder: 'mis. Teknik Industri' },
  { id: 'minat', type: 'multi', label: 'Minat atau hobi kamu?', hint: 'Pilih beberapa, boleh dilewati', options: ['Teknologi', 'Olahraga', 'Seni & Musik', 'Bisnis', 'Sosial & Volunteer', 'Gaming'] },
];

const STAGE2_QUESTIONS = [
  { id: 'gugup', type: 'scale', label: 'Dari skala 1–10, seberapa gugup kamu saat harus bicara di depan orang lain?' },
  { id: 'takut', type: 'single', label: 'Apa yang paling kamu takutkan saat bicara di depan umum?', options: ['Takut dinilai orang lain', 'Lupa materi', 'Ditertawakan', 'Nggak tau harus mulai dari mana', 'Dapat pertanyaan sulit'] },
  { id: 'gejala', type: 'multi', label: 'Apa yang biasanya terjadi pada tubuhmu saat gugup?', options: ['Tangan gemetar', 'Suara bergetar', 'Blank', 'Jantung berdebar', 'Berkeringat'] },
  { id: 'situasi', type: 'multi', label: 'Situasi mana yang paling bikin kamu cemas?', hint: 'Bisa lebih dari satu — jadi sinyal buat kami juga', options: ['Presentasi kelas/kuliah', 'Rapat kantor', 'Ngobrol di acara sosial', 'Pitching lomba', 'Interview kerja/beasiswa', 'Tampil di kamera/medsos'] },
  { id: 'pengalaman', type: 'yesno-text', label: 'Pernah punya pengalaman buruk saat tampil di depan umum yang masih membekas?' },
  { id: 'target', type: 'single', label: 'Apa targetmu dalam 30 hari ke depan?', options: ['Lebih tenang presentasi kerja', 'Berani speak up di rapat', 'Percaya diri di kamera', 'Lainnya'] },
  { id: 'preferensi', type: 'single', label: 'Kamu lebih suka latihan seperti apa?', options: ['Rekam video sendiri', 'Latihan vokal', 'Simulasi tanya-jawab', 'Latihan depan audiens virtual'] },
  { id: 'durasi', type: 'single', label: 'Berapa lama waktu latihan yang realistis buat kamu per hari?', options: ['5 menit', '10–15 menit', '20–30 menit', 'Fleksibel'] },
];

const OnboardingScreen = ({ questions, stageLabel, skippable, onDone }) => {
  const [index, setIndex] = useState(0);
  const [answers, setAnswers] = useState({});
  const q = questions[index];
  const val = answers[q.id];

  const next = () => (index === questions.length - 1 ? onDone() : setIndex(index + 1));
  const setAns = (v) => setAnswers({ ...answers, [q.id]: v });
  const toggleMulti = (opt) => {
    const arr = val || [];
    setAns(arr.includes(opt) ? arr.filter((o) => o !== opt) : [...arr, opt]);
  };
  const canProceed = skippable || q.type === 'multi' || (val !== undefined && val !== '');

  return (
    <div className="flex-1 flex flex-col px-6 pt-3 pb-6">
      <p className="font-bold mb-2" style={{ fontSize: 10, color: C.muted, letterSpacing: 1 }}>{stageLabel.toUpperCase()} · {index + 1}/{questions.length}</p>
      <ProgressDots total={questions.length} index={index} />
      <p className="font-bold mb-5" style={{ fontSize: 17, color: C.deep, lineHeight: 1.3 }}>{q.label}</p>

      <div className="flex-1 overflow-y-auto">
        {q.type === 'text' && (
          <input
            value={val || ''}
            onChange={(e) => setAns(e.target.value)}
            placeholder={q.placeholder}
            className="w-full rounded-2xl outline-none"
            style={{ padding: '13px 16px', fontSize: 14, border: `1.5px solid ${C.border}`, color: C.deep }}
          />
        )}
        {q.type === 'single' && q.options.map((opt) => (
          <OptionRow key={opt} label={opt} selected={val === opt} onClick={() => setAns(opt)} />
        ))}
        {q.type === 'multi' && (
          <>
            {q.hint && <p className="mb-3" style={{ fontSize: 11, color: C.muted }}>{q.hint}</p>}
            <div className="flex flex-wrap gap-2">
              {q.options.map((opt) => (
                <Chip key={opt} label={opt} selected={(val || []).includes(opt)} onClick={() => toggleMulti(opt)} />
              ))}
            </div>
          </>
        )}
        {q.type === 'scale' && (
          <div className="flex gap-1 justify-between">
            {Array.from({ length: 10 }).map((_, i) => {
              const n = i + 1;
              return (
                <button
                  key={n} onClick={() => setAns(n)}
                  className="rounded-xl font-bold flex items-center justify-center shrink-0"
                  style={{ width: 27, height: 38, fontSize: 12, backgroundColor: val === n ? C.primary : C.card, color: val === n ? 'white' : C.deep, border: `1.5px solid ${val === n ? C.primary : C.border}` }}
                >
                  {n}
                </button>
              );
            })}
          </div>
        )}
        {q.type === 'yesno-text' && (
          <>
            <div className="flex gap-3 mb-3">
              {['Ya', 'Tidak'].map((opt) => (
                <button
                  key={opt}
                  onClick={() => setAns({ yn: opt, story: opt === 'Ya' ? val?.story : undefined })}
                  className="flex-1 rounded-2xl font-bold py-3"
                  style={{ backgroundColor: val?.yn === opt ? C.primary : C.card, color: val?.yn === opt ? 'white' : C.deep, border: `1.5px solid ${val?.yn === opt ? C.primary : C.border}`, fontSize: 13 }}
                >
                  {opt}
                </button>
              ))}
            </div>
            {val?.yn === 'Ya' && (
              <textarea
                value={val.story || ''}
                onChange={(e) => setAns({ ...val, story: e.target.value })}
                placeholder="Cerita singkat kalau kamu mau (opsional)"
                rows={3}
                className="w-full rounded-2xl outline-none"
                style={{ padding: '13px 16px', fontSize: 13, border: `1.5px solid ${C.border}`, color: C.deep, resize: 'none' }}
              />
            )}
          </>
        )}
      </div>

      <div className="flex gap-3 mt-4 items-center">
        {skippable && <button onClick={next} className="font-bold px-1 shrink-0" style={{ fontSize: 12, color: C.muted }}>Lewati</button>}
        <Button3D onClick={next} disabled={!canProceed} className="flex-1 border-b-4 py-3" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
          {index === questions.length - 1 ? 'Selesai' : 'Lanjut'}
        </Button3D>
      </div>
    </div>
  );
};

// ---------- Splash & Welcome (baru — sebelum login/signup) ----------
const SplashScreen = ({ onDone }) => {
  useEffect(() => {
    const t = setTimeout(onDone, 1600);
    return () => clearTimeout(t);
  }, [onDone]);
  return (
    <div className="flex-1 flex flex-col items-center justify-center">
      <Mascot size={100} />
      <p className="font-bold mt-4" style={{ fontSize: 24, color: C.deep }}>SpeakUp</p>
      <p style={{ fontSize: 12, color: C.muted }}>Dari takut jadi berani ngomong</p>
    </div>
  );
};

const WELCOME_SLIDES = [
  { icon: Mic, title: 'Dari takut jadi berani ngomong', body: 'SpeakUp bantu kamu melatih public speaking lewat simulasi AI, bertahap sesuai levelmu.' },
  { icon: Landmark, title: 'Simulasi audiens virtual yang terasa nyata', body: 'Latihan di ruang kelas, auditorium, sampai ruang wawancara — lengkap dengan tekanan yang bisa disesuaikan.' },
  { icon: Sparkles, title: 'Feedback personal dari AI, tiap sesi', body: 'Analisis kejelasan bicara, bahasa tubuh, sampai kesesuaian materi — supaya kamu tau persis apa yang perlu diperbaiki.' },
];

const WelcomeScreen = ({ onDone }) => {
  const [index, setIndex] = useState(0);
  const slide = WELCOME_SLIDES[index];
  const isLast = index === WELCOME_SLIDES.length - 1;
  return (
    <div className="flex-1 flex flex-col px-7 pt-10 pb-6">
      <div className="flex-1 flex flex-col items-center justify-center text-center">
        <div className="rounded-full flex items-center justify-center mb-6" style={{ width: 96, height: 96, backgroundColor: C.coralBg }}>
          <slide.icon size={40} color={C.primary} />
        </div>
        <p className="font-bold mb-2" style={{ fontSize: 19, color: C.deep, lineHeight: 1.3 }}>{slide.title}</p>
        <p style={{ fontSize: 13, color: C.muted, lineHeight: 1.5 }}>{slide.body}</p>
      </div>
      <div className="flex justify-center gap-2 mb-6">
        {WELCOME_SLIDES.map((_, i) => (
          <div key={i} className="rounded-full" style={{ width: i === index ? 20 : 6, height: 6, backgroundColor: i === index ? C.primary : C.border }} />
        ))}
      </div>
      <div className="flex items-center gap-3">
        {!isLast && <button onClick={onDone} className="font-bold px-1 shrink-0" style={{ fontSize: 13, color: C.muted }}>Lewati</button>}
        <Button3D onClick={() => (isLast ? onDone() : setIndex(index + 1))} className="flex-1 border-b-4 py-3" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
          {isLast ? 'Mulai' : 'Lanjut'}
        </Button3D>
      </div>
    </div>
  );
};

// ---------- Login / Signup ----------
const LoginScreen = ({ onDone }) => {
  const [mode, setMode] = useState('login');
  return (
    <div className="flex-1 flex flex-col justify-center px-7">
      <div className="flex justify-center mb-4"><Mascot size={72} /></div>
      <p className="font-bold text-center mb-1" style={{ fontSize: 22, color: C.deep }}>SpeakUp</p>
      <p className="text-center mb-8" style={{ fontSize: 12, color: C.muted }}>Dari takut jadi berani ngomong</p>

      <div className="rounded-2xl flex items-center gap-2 mb-3 px-4" style={{ border: `1.5px solid ${C.border}`, height: 46 }}>
        <Mail size={16} color={C.muted} />
        <input placeholder="Email" className="flex-1 outline-none" style={{ fontSize: 13, color: C.deep }} />
      </div>
      <div className="rounded-2xl flex items-center gap-2 mb-5 px-4" style={{ border: `1.5px solid ${C.border}`, height: 46 }}>
        <Lock size={16} color={C.muted} />
        <input type="password" placeholder="Kata sandi" className="flex-1 outline-none" style={{ fontSize: 13, color: C.deep }} />
      </div>

      <Button3D onClick={onDone} className="w-full border-b-4 py-3 mb-4" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
        {mode === 'login' ? 'Masuk' : 'Daftar'}
      </Button3D>

      <div className="flex items-center gap-3 mb-4">
        <div className="flex-1" style={{ height: 1, backgroundColor: C.border }} />
        <span style={{ fontSize: 11, color: C.muted }}>atau</span>
        <div className="flex-1" style={{ height: 1, backgroundColor: C.border }} />
      </div>

      <Button3D onClick={onDone} className="w-full border-b-4 py-3 mb-6" style={{ backgroundColor: 'white', borderColor: C.border, color: C.deep, fontSize: 13 }}>
        Lanjutkan dengan Google
      </Button3D>

      <p className="text-center" style={{ fontSize: 12, color: C.muted }}>
        {mode === 'login' ? 'Belum punya akun? ' : 'Sudah punya akun? '}
        <button onClick={() => setMode(mode === 'login' ? 'signup' : 'login')} className="font-bold" style={{ color: C.primary }}>
          {mode === 'login' ? 'Daftar' : 'Masuk'}
        </button>
      </p>
    </div>
  );
};

const CATEGORIES = [
  { key: 'kelas', label: 'Presentasi Kelas', shortLabel: 'Kelas', icon: GraduationCap, bg: C.coralBg, fg: C.primary },
  { key: 'lomba', label: 'Pitching Lomba', shortLabel: 'Lomba', icon: Landmark, bg: C.mintBg, fg: C.mint },
  { key: 'interview', label: 'Interview Kerja/Beasiswa', shortLabel: 'Interview', icon: Briefcase, bg: C.purpleBg, fg: C.purple },
];

// ---------- TAB 1: BERANDA ----------
const BerandaTab = ({ onPick }) => {
  const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  return (
    <>
      <div className="flex justify-between items-center mb-6">
        <div>
          <p className="m-0" style={{ fontSize: 13, color: C.muted }}>Halo,</p>
          <p className="text-xl font-bold m-0" style={{ color: C.deep }}>Rahmat</p>
        </div>
        <div className="flex items-center gap-1 px-3 py-1.5 rounded-full" style={{ backgroundColor: C.goldBg }}>
          <Flame size={16} color={C.gold} fill={C.gold} />
          <span className="font-bold" style={{ fontSize: 13, color: C.gold }}>12</span>
        </div>
      </div>

      <div className="rounded-2xl p-5 flex items-center gap-4 mb-4" style={{ backgroundColor: C.primary }}>
        <div className="w-12 h-12 rounded-full flex items-center justify-center" style={{ backgroundColor: 'rgba(255,255,255,0.2)' }}>
          <Mic size={24} color="white" />
        </div>
        <div className="flex-1">
          <p className="text-white font-bold mb-1" style={{ fontSize: 15 }}>Latihan hari ini</p>
          <p className="mb-3" style={{ fontSize: 12, color: 'rgba(255,255,255,0.8)' }}>5 menit • Sidang Skripsi</p>
          <button className="bg-white font-bold px-4 py-1.5 rounded-xl" style={{ fontSize: 13, color: C.primary }}>Mulai</button>
        </div>
      </div>

      <div className="rounded-2xl p-4 flex items-start gap-3 mb-4" style={{ backgroundColor: C.purpleBg }}>
        <Star size={20} color={C.purple} style={{ marginTop: 2, flexShrink: 0 }} />
        <div>
          <p className="font-bold mb-0.5" style={{ fontSize: 13, color: C.purple }}>Saran AI Coach</p>
          <p style={{ fontSize: 12, color: C.deep }}>Intonasimu agak datar kemarin — coba latihan Pitching hari ini.</p>
        </div>
      </div>

      <ListRow icon={FileText} iconBg={C.mint} title="Last-Minute Prep" subtitle="Ada interview besok? Latihan intensif di sini" />

      <div className="flex justify-between mb-8 mt-2">
        {days.map((d, i) => (
          <div key={i} className="flex flex-col items-center gap-1.5">
            <span style={{ fontSize: 10, color: C.muted }}>{d}</span>
            <div className="rounded-full flex items-center justify-center" style={{ width: 26, height: 26, backgroundColor: i < 5 ? C.primary : C.border }}>
              {i < 5 && <Check size={14} color="white" strokeWidth={3} />}
            </div>
          </div>
        ))}
      </div>

      <SectionTitle>Pilih Skenario</SectionTitle>
      <ListRow onClick={() => onPick(CATEGORIES[0])} icon={GraduationCap} iconBg={C.primary} title="Presentasi Kuliah" />
      <ListRow onClick={() => onPick(CATEGORIES[2])} icon={Briefcase} iconBg={C.mint} title="Interview Kerja" />
    </>
  );
};

// ---------- TAB 2: SKENARIO — sekarang jadi pintu masuk simulasi (bukan cuma preview) ----------
const SkenarioTab = ({ onPick }) => (
  <>
    <SectionTitle>Ruangan 3D</SectionTitle>
    <p className="mb-3" style={{ fontSize: 11, color: C.muted, marginTop: -8 }}>Pilih kategori untuk mulai simulasi baru</p>
    <div className="grid grid-cols-3 gap-2 mb-6">
      {CATEGORIES.map((c) => (
        <div key={c.key} onClick={() => onPick(c)} className="rounded-2xl p-3 flex flex-col items-center gap-2 cursor-pointer" style={{ backgroundColor: c.bg }}>
          <c.icon size={22} color={c.fg} />
          <span className="font-bold text-center" style={{ fontSize: 11, color: C.deep }}>{c.shortLabel}</span>
        </div>
      ))}
    </div>

    <SectionTitle>Perpustakaan PDF & Notes</SectionTitle>
    <ListRow icon={FileText} iconBg={C.primary} title="Sidang Skripsi - Bab 4" subtitle="Diunggah 2 hari lalu" />
    <ListRow icon={FileText} iconBg={C.mint} title="Pitch Deck Lomba KWU" subtitle="Diunggah minggu lalu" />
  </>
);

// ---------- TAB 3: KOMUNITAS & LIVE ----------
const KomunitasTab = () => (
  <>
    <SectionTitle>Live Sekarang</SectionTitle>
    <ListRow
      icon={Users} iconBg={C.primary} title="Nadia — Pitching Lomba" subtitle="Teknik Industri"
      trailing={
        <div className="flex items-center gap-1 px-2 py-1 rounded-full shrink-0" style={{ backgroundColor: '#FFE9E9' }}>
          <div className="rounded-full" style={{ width: 6, height: 6, backgroundColor: '#E5484D' }} />
          <span className="font-bold" style={{ fontSize: 11, color: '#E5484D' }}>34</span>
        </div>
      }
    />
    <ListRow
      icon={Users} iconBg={C.mint} title="Fajar — Interview Kerja" subtitle="Sistem Informasi"
      trailing={
        <div className="flex items-center gap-1 px-2 py-1 rounded-full shrink-0" style={{ backgroundColor: '#FFE9E9' }}>
          <div className="rounded-full" style={{ width: 6, height: 6, backgroundColor: '#E5484D' }} />
          <span className="font-bold" style={{ fontSize: 11, color: '#E5484D' }}>12</span>
        </div>
      }
    />

    <div className="rounded-2xl p-4 flex items-center gap-3 mb-6" style={{ backgroundColor: C.purpleBg }}>
      <Users size={22} color={C.purple} />
      <div className="flex-1">
        <p className="font-bold" style={{ fontSize: 13, color: C.deep }}>Match Partner</p>
        <p style={{ fontSize: 11, color: C.muted }}>Latihan duet sesuai Speaking DNA-mu</p>
      </div>
      <ChevronRight size={18} color={C.muted} />
    </div>

    <SectionTitle>Papan Peringkat</SectionTitle>
    {[{ n: 1, name: 'Bella', s: 92 }, { n: 2, name: 'Rahmat (kamu)', s: 88 }, { n: 3, name: 'Yoga', s: 85 }].map((r) => (
      <div key={r.n} className="flex items-center gap-3 p-3 rounded-2xl mb-2" style={{ backgroundColor: C.card, border: `1px solid ${C.border}` }}>
        <span className="font-bold text-center" style={{ fontSize: 13, color: C.muted, width: 20 }}>{r.n}</span>
        <span className="flex-1 font-bold" style={{ fontSize: 13, color: C.deep }}>{r.name}</span>
        <span className="font-bold" style={{ fontSize: 13, color: C.primary }}>{r.s}</span>
      </div>
    ))}
  </>
);

// ---------- TAB 4: PROGRES & PROFIL (sekarang dgn breakdown sub-metrik, sesuai keputusan #4) ----------
const SUBSCORES = [
  { label: 'Fluency', value: 78 },
  { label: 'Eye Contact', value: 65 },
  { label: 'Kesesuaian Materi', value: 88 },
  { label: 'Intonasi', value: 70 },
];

const ProgresTab = () => (
  <>
    <div className="rounded-2xl p-5 mb-4 text-center" style={{ backgroundColor: C.purple }}>
      <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.8)' }}>SpeakScore rata-rata</p>
      <p className="font-bold" style={{ fontSize: 36, color: 'white' }}>78</p>
      <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.8)' }}>Speaking DNA: Percaya diri bertumbuh</p>
    </div>

    <div className="rounded-2xl p-4 mb-6" style={{ backgroundColor: C.card, border: `1px solid ${C.border}` }}>
      {SUBSCORES.map((s) => (
        <div key={s.label} className="mb-2.5 last:mb-0">
          <div className="flex justify-between mb-1">
            <span style={{ fontSize: 11, color: C.deep }}>{s.label}</span>
            <span className="font-bold" style={{ fontSize: 11, color: C.primary }}>{s.value}</span>
          </div>
          <div className="rounded-full" style={{ height: 6, backgroundColor: C.border }}>
            <div className="rounded-full" style={{ height: 6, width: `${s.value}%`, backgroundColor: C.primary }} />
          </div>
        </div>
      ))}
    </div>

    <SectionTitle>Koleksi Badge</SectionTitle>
    <div className="grid grid-cols-4 gap-3 mb-6">
      {[Trophy, Flame, Star, Mic].map((Icon, i) => (
        <div key={i} className="rounded-2xl flex items-center justify-center" style={{ width: '100%', height: 60, backgroundColor: C.goldBg }}>
          <Icon size={20} color={C.gold} />
        </div>
      ))}
    </div>

    <SectionTitle>Laporan Evaluasi AI</SectionTitle>
    <ListRow icon={FileText} iconBg={C.mint} title="Sesi Spontan — Kemarin" subtitle="SpeakScore 74 • 5 saran perbaikan" />
    <ListRow icon={FileText} iconBg={C.purple} title="Interview Kerja — 3 hari lalu" subtitle="SpeakScore 81 • 3 saran perbaikan" />
  </>
);

// ---------- Alur Simulasi: pilih kategori langsung dari tab Skenario → upload → Notes ----------

const UploadPdfScreen = ({ category, onBack, onNext }) => {
  const [uploaded, setUploaded] = useState(false);
  const isInterview = category?.key === 'interview';
  return (
    <div className="flex-1 flex flex-col px-6 pt-3">
      <TopBar title={category?.label || 'Upload materi'} onBack={onBack} />
      {isInterview && (
        <p className="mb-4" style={{ fontSize: 12, color: C.muted, lineHeight: 1.5 }}>
          Beda dari kategori lain — di sini kamu upload CV/portofolio, bukan materi presentasi. AI Coach bakal baca ini buat nentuin pertanyaan wawancara yang relevan sama pengalamanmu.
        </p>
      )}
      {!uploaded ? (
        <button onClick={() => setUploaded(true)} className="flex-1 rounded-2xl flex flex-col items-center justify-center gap-3" style={{ border: `2px dashed ${C.border}`, backgroundColor: C.card, minHeight: 220 }}>
          <Upload size={28} color={C.muted} />
          <span className="font-bold" style={{ fontSize: 13, color: C.deep }}>{isInterview ? 'Upload CV/portofolio kamu' : 'Upload PDF materi kamu'}</span>
          <span style={{ fontSize: 11, color: C.muted }}>Maks 10MB</span>
        </button>
      ) : (
        <>
          <ListRow icon={FileText} iconBg={C.primary} title={isInterview ? 'CV_Rahmat.pdf' : 'Materi_Presentasi.pdf'} subtitle="2.4 MB · terunggah" />
          <div className="flex-1" />
        </>
      )}
      <Button3D onClick={onNext} disabled={!uploaded} className="w-full border-b-4 py-3 mt-4" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
        Lanjut
      </Button3D>
    </div>
  );
};

const NotesPreviewScreen = ({ category, onBack, onNext }) => {
  const isInterview = category?.key === 'interview';
  return (
    <div className="flex-1 flex flex-col px-6 pt-3">
      <TopBar title={isInterview ? 'AI Coach Siap' : 'Notes dari Gemini'} onBack={onBack} />
      <div className="rounded-2xl p-4 mb-4 flex items-start gap-2" style={{ backgroundColor: C.purpleBg }}>
        <Sparkles size={16} color={C.purple} style={{ marginTop: 2, flexShrink: 0 }} />
        <p style={{ fontSize: 11, color: C.deep, lineHeight: 1.5 }}>
          {isInterview
            ? 'AI Coach udah baca CV/portofolio kamu — pertanyaan wawancara nanti disesuaikan sama pengalamanmu, bukan dibaca dari notes.'
            : 'Dibuat otomatis dari PDF kamu — muncul sebagai contekan ringan selama simulasi.'}
        </p>
      </div>
      <div className="rounded-2xl p-4 flex-1" style={{ backgroundColor: C.card, border: `1px solid ${C.border}` }}>
        {(isInterview
          ? ['Pengalaman organisasi & proyek yang kamu tulis', 'Kesenjangan atau transisi karier (kalau ada)', 'Skill yang relevan sama posisi yang kamu incar']
          : ['Buka dengan latar belakang masalah — kenapa topik ini penting', 'Sampaikan 3 poin utama secara berurutan, jangan lompat', 'Tutup dengan ringkasan + ajakan bertanya']
        ).map((t, i) => (
          <div key={i} className="flex items-start gap-2 mb-3">
            <div className="rounded-full flex items-center justify-center font-bold shrink-0" style={{ width: 18, height: 18, fontSize: 10, backgroundColor: isInterview ? C.purpleBg : C.coralBg, color: isInterview ? C.purple : C.primary, marginTop: 1 }}>{i + 1}</div>
            <p style={{ fontSize: 12, color: C.deep, lineHeight: 1.4 }}>{t}</p>
          </div>
        ))}
      </div>
      <Button3D onClick={onNext} className="w-full border-b-4 py-3 mt-4" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
        Lanjut ke Persiapan
      </Button3D>
    </div>
  );
};

const PrepScreen = ({ onBack, onNext }) => (
  <div className="flex-1 flex flex-col px-6 pt-3">
    <TopBar title="Uji Mic & Kamera" onBack={onBack} />
    <div className="rounded-2xl flex items-center justify-center mb-4" style={{ backgroundColor: C.deep, height: 170 }}>
      <Camera size={32} color="rgba(255,255,255,0.4)" />
    </div>
    <div className="flex items-end gap-1 mb-3" style={{ height: 30 }}>
      {[40, 70, 55, 90, 60, 75, 45, 65, 50, 80].map((h, i) => (
        <div key={i} className="rounded-full flex-1" style={{ height: `${h}%`, backgroundColor: C.mint }} />
      ))}
    </div>
    <div className="flex items-center gap-2 mb-2">
      <Check size={14} color={C.mint} strokeWidth={3} />
      <span style={{ fontSize: 12, color: C.deep }}>Mic terdeteksi</span>
    </div>
    <div className="flex items-center gap-2 mb-6">
      <Check size={14} color={C.mint} strokeWidth={3} />
      <span style={{ fontSize: 12, color: C.deep }}>Kamera terdeteksi</span>
    </div>
    <div className="flex-1" />
    <Button3D onClick={onNext} className="w-full border-b-4 py-3" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
      Mulai Simulasi
    </Button3D>
  </div>
);

const ENV_LABELS = { kelas: 'Ruang Kelas', lomba: 'Auditorium', interview: 'Ruang Wawancara' };

const LiveSimulationScreen = ({ category, isDaily, onNext }) => {
  const [goLive, setGoLive] = useState(false);
  const [viewers, setViewers] = useState(0);
  const envLabel = isDaily ? null : ENV_LABELS[category?.key];

  useEffect(() => {
    if (!goLive) { setViewers(0); return; }
    const t = setInterval(() => setViewers((v) => Math.min(v + 1, 23)), 900);
    return () => clearInterval(t);
  }, [goLive]);

  return (
    <div className="flex-1 flex flex-col">
      <div className="flex-1 flex flex-col items-center justify-center relative" style={{ backgroundColor: C.deep }}>
        {envLabel ? (
          <>
            <Landmark size={48} color="rgba(255,255,255,0.25)" />
            <span className="font-bold mt-2" style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)' }}>Environment 3D: {envLabel}</span>
          </>
        ) : (
          <div className="rounded-2xl px-5 py-4" style={{ backgroundColor: 'rgba(255,255,255,0.08)', maxWidth: 220 }}>
            <p className="text-center" style={{ fontSize: 11, color: 'rgba(255,255,255,0.6)' }}>Topik hari ini</p>
            <p className="text-center font-bold" style={{ fontSize: 14, color: 'white' }}>"Teknologi yang paling mengubah hidupmu"</p>
          </div>
        )}

        <div className="absolute flex items-center gap-1.5 px-3 py-1.5 rounded-full" style={{ top: 16, left: 16, backgroundColor: 'rgba(0,0,0,0.4)' }}>
          <div className="rounded-full" style={{ width: 7, height: 7, backgroundColor: '#E5484D' }} />
          <span className="font-bold" style={{ fontSize: 11, color: 'white' }}>03:24</span>
        </div>

        {!isDaily && (
          <div className="absolute flex items-center gap-1.5 px-3 py-1.5 rounded-full" style={{ top: 16, right: 16, backgroundColor: 'rgba(0,0,0,0.4)' }}>
            <Eye size={12} color="white" />
            <span className="font-bold" style={{ fontSize: 11, color: 'white' }}>{goLive ? viewers : 0}</span>
          </div>
        )}

        <div className="absolute rounded-full flex items-center justify-center" style={{ bottom: 16, right: 16, width: 36, height: 36, backgroundColor: 'rgba(0,0,0,0.4)' }}>
          <Mic size={16} color={C.primary} />
        </div>
      </div>

      <div className="px-6 py-4" style={{ backgroundColor: C.bg }}>
        {!isDaily && (
          <div className="flex items-center justify-between mb-4 rounded-2xl p-3" style={{ backgroundColor: C.card, border: `1px solid ${C.border}` }}>
            <div className="flex items-center gap-2">
              <Radio size={16} color={goLive ? '#E5484D' : C.muted} />
              <span className="font-bold" style={{ fontSize: 12, color: C.deep }}>{goLive ? 'Sedang Live' : 'Privat (default)'}</span>
            </div>
            <button onClick={() => setGoLive(!goLive)} className="rounded-full transition-all" style={{ width: 42, height: 24, backgroundColor: goLive ? C.primary : C.border, position: 'relative' }}>
              <div className="rounded-full bg-white transition-all" style={{ width: 18, height: 18, position: 'absolute', top: 3, left: goLive ? 21 : 3 }} />
            </button>
          </div>
        )}
        <Button3D onClick={onNext} className="w-full border-b-4 py-3" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
          Selesai Bicara
        </Button3D>
      </div>
    </div>
  );
};

const QnAScreen = ({ hasLiveViewer, onNext }) => (
  <div className="flex-1 flex flex-col px-6 pt-3">
    <TopBar title="Sesi Tanya-Jawab" />
    <div className="rounded-2xl p-4 mb-4" style={{ backgroundColor: hasLiveViewer ? C.mintBg : C.purpleBg }}>
      <div className="flex items-center gap-2 mb-2">
        {hasLiveViewer ? <Users size={14} color={C.mint} /> : <Sparkles size={14} color={C.purple} />}
        <span className="font-bold" style={{ fontSize: 11, color: hasLiveViewer ? C.mint : C.purple }}>
          {hasLiveViewer ? 'Pertanyaan dari Nadia (viewer)' : 'Pertanyaan dari AI Coach'}
        </span>
      </div>
      <p style={{ fontSize: 13, color: C.deep }}>
        {hasLiveViewer ? '"Menurut kamu, bagian mana yang paling penting dari materi tadi?"' : '"Coba jelasin lagi poin ke-2 tadi pakai kata-katamu sendiri."'}
      </p>
    </div>
    <div className="rounded-2xl flex items-center justify-center gap-2 py-3 mb-4" style={{ backgroundColor: C.card, border: `1.5px solid ${C.primary}` }}>
      <Mic size={16} color={C.primary} />
      <span className="font-bold" style={{ fontSize: 13, color: C.primary }}>Tahan untuk jawab</span>
    </div>
    <div className="flex-1" />
    <Button3D onClick={onNext} className="w-full border-b-4 py-3" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
      Selesai Sesi
    </Button3D>
  </div>
);

const FeedbackScreen = ({ onDone }) => (
  <div className="flex-1 flex flex-col px-6 pt-3 pb-6 overflow-y-auto">
    <TopBar title="Hasil Sesi" />
    <div className="rounded-2xl p-5 mb-4 text-center" style={{ backgroundColor: C.purple }}>
      <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.8)' }}>SpeakScore</p>
      <p className="font-bold" style={{ fontSize: 40, color: 'white' }}>76</p>
    </div>

    {SUBSCORES.map((s) => (
      <div key={s.label} className="mb-3">
        <div className="flex justify-between mb-1">
          <span style={{ fontSize: 12, color: C.deep }}>{s.label}</span>
          <span className="font-bold" style={{ fontSize: 12, color: C.primary }}>{s.value}</span>
        </div>
        <div className="rounded-full" style={{ height: 8, backgroundColor: C.border }}>
          <div className="rounded-full" style={{ height: 8, width: `${s.value}%`, backgroundColor: C.primary }} />
        </div>
      </div>
    ))}

    <SectionTitle>Saran</SectionTitle>
    {['Kurangi filler word seperti "eee" dan "anu"', 'Coba lebih sering lihat ke arah kamera', 'Pertahankan struktur pembukaan yang jelas'].map((t, i) => (
      <div key={i} className="flex items-start gap-2 mb-2">
        <div className="rounded-full mt-1.5 shrink-0" style={{ width: 5, height: 5, backgroundColor: C.primary }} />
        <p style={{ fontSize: 12, color: C.deep }}>{t}</p>
      </div>
    ))}

    <div className="rounded-2xl p-4 flex items-start gap-3 my-4" style={{ backgroundColor: C.purpleBg }}>
      <Star size={18} color={C.purple} style={{ marginTop: 2, flexShrink: 0 }} />
      <p style={{ fontSize: 12, color: C.deep }}>Progresmu naik dari sesi kemarin — konsistensi kamu kelihatan. Terus latihan, ya!</p>
    </div>

    <Button3D onClick={onDone} className="w-full border-b-4 py-3" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
      Kembali ke Beranda
    </Button3D>
  </div>
);

const PaywallScreen = ({ onBack }) => {
  const [tapped, setTapped] = useState(false);
  return (
    <div className="flex-1 flex flex-col px-6 pt-3">
      <TopBar title="" onBack={onBack} />
      <div className="flex justify-center mb-3"><Crown size={40} color={C.gold} /></div>
      <p className="font-bold text-center mb-1" style={{ fontSize: 20, color: C.deep }}>SpeakUp Premium</p>
      <p className="text-center mb-6" style={{ fontSize: 12, color: C.muted }}>Latihan tanpa batas + analisis lebih dalam</p>

      {['Sesi simulasi tanpa batas harian', 'Semua environment 3D & kategori', 'Riwayat & grafik progres lengkap', 'Prioritas antrian Live Rooms'].map((t, i) => (
        <div key={i} className="flex items-center gap-2 mb-3">
          <Check size={16} color={C.mint} strokeWidth={3} />
          <span style={{ fontSize: 13, color: C.deep }}>{t}</span>
        </div>
      ))}

      <div className="rounded-2xl p-4 my-4 text-center" style={{ backgroundColor: C.goldBg }}>
        <p className="font-bold" style={{ fontSize: 24, color: C.deep }}>Rp29.000<span style={{ fontSize: 13, color: C.muted }}> /bulan</span></p>
      </div>

      <Button3D onClick={() => setTapped(true)} className="w-full border-b-4 py-3 mb-2" style={{ backgroundColor: C.gold, borderColor: '#B87D14', color: 'white', fontSize: 14 }}>
        Upgrade Sekarang
      </Button3D>
      {tapped && <p className="text-center" style={{ fontSize: 11, color: C.muted }}>Fitur pembayaran masih dalam uji coba — belum ada transaksi sungguhan.</p>}
      <button onClick={onBack} className="mt-2" style={{ fontSize: 12, color: C.muted }}>Nanti saja</button>
    </div>
  );
};

// ---------- EDGE CASE: IZIN KAMERA/MIC DITOLAK ----------
const PermissionScreen = ({ onBack }) => (
  <div className="flex-1 flex flex-col items-center justify-center px-8 text-center">
    <svg width="150" height="150" viewBox="0 0 150 150" style={{ marginBottom: 20 }}>
      <polygon points="75,25 130,55 75,85 20,55" fill={C.coralBg} />
      <polygon points="20,55 75,85 75,135 20,105" fill={C.purpleBg} />
      <polygon points="130,55 75,85 75,135 130,105" fill={C.purple} opacity="0.85" />
      <circle cx="75" cy="80" r="22" fill={C.gold} />
      <rect x="66" y="76" width="18" height="14" rx="3" fill={C.deep} />
      <path d="M 69 76 v -6 a 6 6 0 0 1 12 0 v 6" stroke={C.deep} strokeWidth="3.5" fill="none" strokeLinecap="round" />
    </svg>
    <p className="font-bold text-xl mb-2" style={{ color: C.deep }}>Izin kamera & mic dibutuhkan</p>
    <p className="mb-6" style={{ fontSize: 13, color: C.muted, lineHeight: 1.5 }}>
      SpeakUp menilai bahasa tubuh, arah pandangan, dan suaramu lewat dua sensor ini — tanpa akses, feedback AI-nya nggak bisa dihitung.
    </p>
    <Button3D className="w-full border-b-4 flex items-center justify-center gap-2 py-3" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}>
      <Settings size={16} color="white" /> Buka Pengaturan
    </Button3D>
    <button onClick={onBack} className="mt-3" style={{ fontSize: 12, color: C.muted }}>Kembali</button>
  </div>
);

// ---------- SESI PARSIAL (interupsi/sinyal putus) ----------
const PartialScreen = ({ onBack }) => (
  <div className="flex-1 flex flex-col items-center px-6 text-center" style={{ paddingTop: 40 }}>
    <Mascot expression="supportive" size={96} />
    <p className="font-bold text-xl mb-1" style={{ color: C.deep, marginTop: 16 }}>Nggak apa-apa!</p>
    <p className="mb-6" style={{ fontSize: 13, color: C.muted, lineHeight: 1.5 }}>
      Sinyal sempat putus, tapi bagian yang berhasil terekam tetap kami nilai.
    </p>
    <div className="rounded-2xl p-5 w-full mb-6" style={{ backgroundColor: C.mintBg }}>
      <p style={{ fontSize: 11, color: C.muted }}>SpeakScore (parsial)</p>
      <p className="font-bold" style={{ fontSize: 32, color: C.deep }}>64</p>
      <p style={{ fontSize: 11, color: C.muted }}>Berdasarkan 1:52 menit yang terekam</p>
    </div>
    <div className="flex gap-3 w-full">
      <Button3D className="flex-1 border-b-4 py-3" style={{ backgroundColor: C.muted, borderColor: '#6E6478', color: 'white', fontSize: 13 }}>
        Selesai & Simpan
      </Button3D>
      <Button3D className="flex-1 border-b-4 py-3 flex items-center justify-center gap-1.5" style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 13 }}>
        <RotateCcw size={14} color="white" /> Ulangi
      </Button3D>
    </div>
    <button onClick={onBack} className="mt-4" style={{ fontSize: 12, color: C.muted }}>← Kembali ke demo</button>
  </div>
);

// ---------- ROOT: seluruh alur SpeakUp, dari login sampai feedback ----------
export default function SpeakUpFullMockup() {
  const [screen, setScreen] = useState('splash');
  const [activeTab, setActiveTab] = useState(0);
  const [showFabSheet, setShowFabSheet] = useState(false);
  const [simMode, setSimMode] = useState(null); // 'daily' | 'baru'
  const [category, setCategory] = useState(null);
  const [qnaLive, setQnaLive] = useState(false);

  const tabs = [
    { icon: Home, label: 'Beranda', Content: BerandaTab },
    { icon: BookOpen, label: 'Skenario', Content: SkenarioTab },
    { icon: Users, label: 'Live', Content: KomunitasTab },
    { icon: TrendingUp, label: 'Progres', Content: ProgresTab },
  ];
  const ActiveContent = tabs[activeTab].Content;

  const startDaily = () => { setSimMode('daily'); setCategory(null); setShowFabSheet(false); setScreen('prep'); };
  const pickCategory = (c) => { setSimMode('baru'); setCategory(c); setScreen('upload'); };

  return (
    <div className="min-h-screen p-8 flex justify-center items-center bg-gray-50 font-sans">
      <div className="p-3 shadow-2xl relative flex flex-col" style={{ width: 340, height: 720, borderRadius: 42, backgroundColor: C.deep }}>
        <div className="flex-1 overflow-hidden flex flex-col relative" style={{ borderRadius: 32, backgroundColor: C.bg }}>
          <div className="flex justify-between items-center px-6 pt-4 pb-2 shrink-0">
            <span className="font-bold" style={{ fontSize: 13, color: C.deep }}>9:41</span>
            <div style={{ width: 18, height: 9, border: `1.5px solid ${C.deep}`, borderRadius: 2 }} />
          </div>

          {screen === 'splash' && <SplashScreen onDone={() => setScreen('welcome')} />}
          {screen === 'welcome' && <WelcomeScreen onDone={() => setScreen('login')} />}
          {screen === 'login' && <LoginScreen onDone={() => setScreen('onboarding1')} />}
          {screen === 'onboarding1' && <OnboardingScreen questions={STAGE1_QUESTIONS} stageLabel="Tahap 1 dari 2" skippable={false} onDone={() => setScreen('onboarding2')} />}
          {screen === 'onboarding2' && <OnboardingScreen questions={STAGE2_QUESTIONS} stageLabel="Tahap 2 dari 2" skippable={true} onDone={() => setScreen('main')} />}

          {screen === 'upload' && <UploadPdfScreen category={category} onBack={() => setScreen('main')} onNext={() => setScreen('notes')} />}
          {screen === 'notes' && <NotesPreviewScreen category={category} onBack={() => setScreen('upload')} onNext={() => setScreen('prep')} />}
          {screen === 'prep' && <PrepScreen onBack={() => setScreen(simMode === 'daily' ? 'main' : 'notes')} onNext={() => setScreen('live')} />}
          {screen === 'live' && <LiveSimulationScreen category={category} isDaily={simMode === 'daily'} onNext={() => setScreen('qna')} />}
          {screen === 'qna' && <QnAScreen hasLiveViewer={qnaLive} onNext={() => setScreen('feedback')} />}
          {screen === 'feedback' && <FeedbackScreen onDone={() => { setScreen('main'); setActiveTab(0); }} />}
          {screen === 'permission' && <PermissionScreen onBack={() => setScreen('main')} />}
          {screen === 'partial' && <PartialScreen onBack={() => setScreen('main')} />}
          {screen === 'paywall' && <PaywallScreen onBack={() => setScreen('main')} />}

          {screen === 'main' && (
            <>
              <div className="flex-1 overflow-y-auto px-6 pt-2 pb-24">
                <ActiveContent onPick={pickCategory} />
              </div>

              <div className="absolute bottom-0 w-full bg-white border-t flex justify-around items-end pb-6 pt-3 px-2" style={{ borderColor: C.border }}>
                {tabs.slice(0, 2).map((t, i) => (
                  <div key={t.label} onClick={() => setActiveTab(i)} className="flex flex-col items-center gap-1 cursor-pointer">
                    <t.icon size={22} color={activeTab === i ? C.primary : C.muted} />
                    <span className="font-medium" style={{ fontSize: 10, color: activeTab === i ? C.primary : C.muted }}>{t.label}</span>
                  </div>
                ))}
                <div className="relative -top-5">
                  <Button3D onClick={() => setShowFabSheet(true)} className="rounded-full flex items-center justify-center border-b-4" style={{ width: 60, height: 60, backgroundColor: C.primary, borderColor: C.primaryDark }}>
                    <Mic size={26} color="white" />
                  </Button3D>
                </div>
                {tabs.slice(2).map((t, i) => {
                  const idx = i + 2;
                  return (
                    <div key={t.label} onClick={() => setActiveTab(idx)} className="flex flex-col items-center gap-1 cursor-pointer">
                      <t.icon size={22} color={activeTab === idx ? C.primary : C.muted} />
                      <span className="font-medium" style={{ fontSize: 10, color: activeTab === idx ? C.primary : C.muted }}>{t.label}</span>
                    </div>
                  );
                })}
              </div>

              {showFabSheet && (
                <div className="absolute inset-0 flex items-end" style={{ backgroundColor: 'rgba(46,31,69,0.45)' }} onClick={() => setShowFabSheet(false)}>
                  <div className="w-full bg-white p-5" style={{ borderRadius: '28px 28px 0 0' }} onClick={(e) => e.stopPropagation()}>
                    <div className="rounded-full mx-auto mb-4" style={{ width: 40, height: 4, backgroundColor: C.border }} />
                    <ListRow onClick={startDaily} icon={Mic} iconBg={C.primary} title="Daily Spontaneous Speak" subtitle="Refleks 3–5 menit, topik acak" />
                  </div>
                </div>
              )}
            </>
          )}

          {screen === 'main' && (
            <div className="absolute flex flex-col gap-1.5" style={{ top: 56, right: 16, zIndex: 10 }}>
              <button onClick={() => setScreen('permission')} className="rounded-lg" style={{ fontSize: 9, padding: '4px 8px', backgroundColor: C.card, color: C.muted, border: `1px solid ${C.border}` }}>Demo: izin ditolak</button>
              <button onClick={() => setScreen('partial')} className="rounded-lg" style={{ fontSize: 9, padding: '4px 8px', backgroundColor: C.card, color: C.muted, border: `1px solid ${C.border}` }}>Demo: sesi parsial</button>
              <button onClick={() => setScreen('paywall')} className="rounded-lg" style={{ fontSize: 9, padding: '4px 8px', backgroundColor: C.card, color: C.muted, border: `1px solid ${C.border}` }}>Demo: paywall</button>
              <button onClick={() => setQnaLive(!qnaLive)} className="rounded-lg" style={{ fontSize: 9, padding: '4px 8px', backgroundColor: C.card, color: C.muted, border: `1px solid ${C.border}` }}>Toggle Q&A: {qnaLive ? 'live' : 'AI'}</button>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
