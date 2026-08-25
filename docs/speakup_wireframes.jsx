import React, { useState } from 'react';
import { Home, Mic, TrendingUp, GraduationCap, BookOpen, Briefcase, Users, ChevronRight, Check, Flame, Landmark, FileText, Trophy, Settings, RotateCcw, Star } from 'lucide-react';

// Palet warna — identik dengan mockup Beranda yang sudah dibangun
const C = {
  primary: '#FF7A45', primaryDark: '#D9611F', deep: '#2E1F45', muted: '#8B7E95',
  mint: '#1FAE85', mintBg: '#E3F7F0', gold: '#E29A1C', goldBg: '#FFF3DC',
  purple: '#7A5FA0', purpleBg: '#EFE9F7', coralBg: '#FFE9DD', bg: '#FFFCFA',
  card: '#FFFFFF', border: '#F0E4DC',
};

const Button3D = ({ children, onClick, className = '', style = {} }) => (
  <button
    onClick={onClick}
    className={`font-bold rounded-2xl active:translate-y-1 active:border-b-0 transition-all ${className}`}
    style={style}
  >
    {children}
  </button>
);

// Maskot SpeakUp — orisinal, motif microphone/soundwave di kepala.
// expression: 'default' | 'supportive'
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

const ListRow = ({ icon: Icon, iconBg, title, subtitle, trailing }) => (
  <div className="flex items-center gap-3 p-3 rounded-2xl mb-3" style={{ backgroundColor: C.card, border: `1px solid ${C.border}` }}>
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

// ---------- TAB 1: BERANDA (direplikasi dari mockup asli + kartu AI Coach) ----------
const BerandaTab = () => {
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

      <div className="rounded-2xl p-4 flex items-start gap-3 mb-6" style={{ backgroundColor: C.purpleBg }}>
        <Star size={20} color={C.purple} style={{ marginTop: 2, flexShrink: 0 }} />
        <div>
          <p className="font-bold mb-0.5" style={{ fontSize: 13, color: C.purple }}>Saran AI Coach</p>
          <p style={{ fontSize: 12, color: C.deep }}>Intonasimu agak datar kemarin — coba latihan Pitching hari ini.</p>
        </div>
      </div>

      <div className="flex justify-between mb-8">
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
      <ListRow icon={GraduationCap} iconBg={C.primary} title="Presentasi Kuliah" />
      <ListRow icon={Briefcase} iconBg={C.mint} title="Interview Kerja" />
    </>
  );
};

// ---------- TAB 2: SKENARIO ----------
const SkenarioTab = () => (
  <>
    <SectionTitle>Ruangan 3D</SectionTitle>
    <div className="grid grid-cols-3 gap-2 mb-6">
      {[
        { label: 'Kelas', icon: GraduationCap, bg: C.coralBg, fg: C.primary },
        { label: 'Auditorium', icon: Landmark, bg: C.mintBg, fg: C.mint },
        { label: 'Wawancara', icon: Briefcase, bg: C.purpleBg, fg: C.purple },
      ].map((r) => (
        <div key={r.label} className="rounded-2xl p-3 flex flex-col items-center gap-2" style={{ backgroundColor: r.bg }}>
          <r.icon size={22} color={r.fg} />
          <span className="font-bold text-center" style={{ fontSize: 11, color: C.deep }}>{r.label}</span>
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

// ---------- TAB 4: PROGRES & PROFIL ----------
const ProgresTab = () => (
  <>
    <div className="rounded-2xl p-5 mb-6 text-center" style={{ backgroundColor: C.purple }}>
      <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.8)' }}>SpeakScore rata-rata</p>
      <p className="font-bold" style={{ fontSize: 36, color: 'white' }}>78</p>
      <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.8)' }}>Speaking DNA: Percaya diri bertumbuh</p>
    </div>

    <div className="flex items-end justify-between gap-2 mb-6" style={{ height: 64 }}>
      {[40, 55, 50, 65, 72, 68, 78].map((h, i) => (
        <div key={i} className="rounded-md flex-1" style={{ height: `${h}%`, backgroundColor: i === 6 ? C.primary : C.coralBg }} />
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

// ---------- EDGE CASE 2: IZIN KAMERA/MIC DITOLAK ----------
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
    <Button3D
      className="w-full border-b-4 flex items-center justify-center gap-2 py-3"
      style={{ backgroundColor: C.primary, borderColor: C.primaryDark, color: 'white', fontSize: 14 }}
    >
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

export default function SpeakUpWireframes() {
  const [activeTab, setActiveTab] = useState(0);
  const [screen, setScreen] = useState('main'); // 'main' | 'permission' | 'partial'
  const [showFabSheet, setShowFabSheet] = useState(false);

  const tabs = [
    { icon: Home, label: 'Beranda', Content: BerandaTab },
    { icon: BookOpen, label: 'Skenario', Content: SkenarioTab },
    { icon: Users, label: 'Live', Content: KomunitasTab },
    { icon: TrendingUp, label: 'Progres', Content: ProgresTab },
  ];
  const ActiveContent = tabs[activeTab].Content;

  return (
    <div className="min-h-screen p-8 flex justify-center items-center bg-gray-50 font-sans">
      <div className="p-3 shadow-2xl relative flex flex-col" style={{ width: 340, height: 720, borderRadius: 42, backgroundColor: C.deep }}>
        <div className="flex-1 overflow-hidden flex flex-col relative" style={{ borderRadius: 32, backgroundColor: C.bg }}>
          <div className="flex justify-between items-center px-6 pt-4 pb-2">
            <span className="font-bold" style={{ fontSize: 13, color: C.deep }}>9:41</span>
            <div style={{ width: 18, height: 9, border: `1.5px solid ${C.deep}`, borderRadius: 2 }} />
          </div>

          {screen === 'main' && (
            <>
              <div className="flex-1 overflow-y-auto px-6 pt-2 pb-24">
                <ActiveContent />
              </div>

              <div className="absolute bottom-0 w-full bg-white border-t flex justify-around items-end pb-6 pt-3 px-2" style={{ borderColor: C.border }}>
                {tabs.slice(0, 2).map((t, i) => (
                  <div key={t.label} onClick={() => setActiveTab(i)} className="flex flex-col items-center gap-1 cursor-pointer">
                    <t.icon size={22} color={activeTab === i ? C.primary : C.muted} />
                    <span className="font-medium" style={{ fontSize: 10, color: activeTab === i ? C.primary : C.muted }}>{t.label}</span>
                  </div>
                ))}
                <div className="relative -top-5">
                  <Button3D
                    onClick={() => setShowFabSheet(true)}
                    className="rounded-full flex items-center justify-center border-b-4"
                    style={{ width: 60, height: 60, backgroundColor: C.primary, borderColor: C.primaryDark }}
                  >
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
                    <ListRow icon={Mic} iconBg={C.primary} title="Daily Spontaneous Speak" subtitle="Refleks 3–5 menit, topik acak" />
                    <ListRow icon={FileText} iconBg={C.mint} title="Simulasi Baru" subtitle="Upload PDF, pilih kategori" />
                  </div>
                </div>
              )}
            </>
          )}

          {screen === 'permission' && <PermissionScreen onBack={() => setScreen('main')} />}
          {screen === 'partial' && <PartialScreen onBack={() => setScreen('main')} />}

          {screen === 'main' && (
            <div className="absolute flex flex-col gap-1.5" style={{ top: 56, right: 16, zIndex: 10 }}>
              <button onClick={() => setScreen('permission')} className="rounded-lg" style={{ fontSize: 9, padding: '4px 8px', backgroundColor: C.card, color: C.muted, border: `1px solid ${C.border}` }}>Demo: izin ditolak</button>
              <button onClick={() => setScreen('partial')} className="rounded-lg" style={{ fontSize: 9, padding: '4px 8px', backgroundColor: C.card, color: C.muted, border: `1px solid ${C.border}` }}>Demo: sesi parsial</button>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
