import 'package:flutter/material.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/common.dart';
import '../../../data/insights_repository.dart';
import '../../../data/on_device_ml_controller.dart';
import '../../edge_cases/permission_screen.dart';
import '../../edge_cases/partial_screen.dart';
import '../../paywall/paywall_screen.dart';
import '../../settings/settings_screen.dart';

/// Ambang badge — starting point yang wajar, belum final (pola sama seperti
/// bobot SpeakScore di TASK-H1). Dihitung LIVE dari data saat ini, bukan
/// status "pernah dicapai" yang tersimpan permanen — kalau streak putus,
/// badge "Streak 3 Hari" ikut kembali abu-abu. Badge permanen butuh tabel
/// pencapaian terpisah, di luar scope pass ini.
class _BadgeDef {
  const _BadgeDef(this.icon, this.label, this.earned);
  final IconData icon;
  final String label;
  final bool earned;
}

class ProgresTab extends StatefulWidget {
  const ProgresTab({super.key});

  @override
  State<ProgresTab> createState() => _ProgresTabState();
}

class _ProgresTabState extends State<ProgresTab> {
  final _repo = InsightsRepository();
  late final Future<_ProgresData> _data = _load();

  Future<_ProgresData> _load() async {
    final dna = await _repo.latestSpeakingDna();
    final recent = await _repo.recentFeedback();
    final streak = await _repo.streak();
    final latestSub = recent.isNotEmpty ? Map<String, dynamic>.from(recent.first['sub_scores'] as Map? ?? const {}) : null;
    return _ProgresData(
      avgScore: (dna?['agregat_skor'] as num?)?.round(),
      subScores: latestSub == null
          ? const []
          : [
              ('Fluency', (latestSub['fluency'] as num?)?.toInt() ?? 0),
              ('Eye Contact', (latestSub['eye_contact'] as num?)?.toInt() ?? 0),
              ('Kesesuaian Materi', (latestSub['kesesuaian_materi'] as num?)?.toInt() ?? 0),
              ('Intonasi', (latestSub['intonasi'] as num?)?.toInt() ?? 0),
            ],
      recent: recent,
      streak: streak,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ProgresData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Progres & Profil', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.deep)),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: AppColors.card, shape: BoxShape.circle, border: Border.all(color: AppColors.border)),
                    child: const Icon(Icons.settings_rounded, size: 18, color: AppColors.deep),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.purple, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  Text('SpeakScore rata-rata', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85))),
                  const SizedBox(height: 4),
                  Text(
                    data?.avgScore?.toString() ?? '—',
                    style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  Text(
                    data == null || data.avgScore == null ? 'Belum ada sesi selesai' : 'Speaking DNA: Percaya diri bertumbuh',
                    style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
            if (data != null && data.subScores.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
                child: Column(
                  children: data.subScores.map((s) => AnimatedMetricBar(label: s.$1, value: s.$2)).toList(),
                ),
              ),
            ],
            const SizedBox(height: 28),
            const SectionTitle('Koleksi Badge'),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1,
              children: [
                _BadgeDef(Icons.emoji_events_rounded, 'Sesi pertama', (data?.streak.totalSessions ?? 0) >= 1),
                _BadgeDef(Icons.local_fire_department_rounded, 'Streak 3 hari', (data?.streak.streakCount ?? 0) >= 3),
                _BadgeDef(Icons.star_rounded, 'Skor 80+', (data?.streak.bestSkor ?? 0) >= 80),
                _BadgeDef(Icons.mic_rounded, '5 sesi', (data?.streak.totalSessions ?? 0) >= 5),
              ].asMap().entries.map((e) => _Badge(def: e.value, delay: e.key * 100)).toList(),
            ),
            const SizedBox(height: 28),
            const SectionTitle('Laporan Evaluasi AI'),
            if (data == null || data.recent.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Belum ada sesi yang selesai dianalisis.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              )
            else
              ...data.recent.map((r) {
                final kategori = (r['simulation_sessions']?['simulations']?['kategori'] as String?) ?? 'Sesi';
                final saranCount = (r['saran'] as List?)?.length ?? 0;
                return ListRow(
                  icon: Icons.description_rounded,
                  iconBg: AppColors.mint,
                  title: kategori[0].toUpperCase() + kategori.substring(1),
                  subtitle: 'SpeakScore ${r['skor']} • $saranCount saran perbaikan',
                );
              }),
            const SizedBox(height: 28),
            const SectionTitle('Pengaturan & Pratinjau'),
            ListRow(
              icon: Icons.workspace_premium_rounded,
              iconBg: AppColors.gold,
              title: 'SpeakUp Premium',
              subtitle: 'Fake-door paywall',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen())),
            ),
            ListRow(
              icon: Icons.videocam_off_rounded,
              iconBg: AppColors.purple,
              title: 'Izin kamera/mic ditolak',
              subtitle: 'Pratinjau edge case 11.2',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PermissionScreen())),
            ),
            ListRow(
              icon: Icons.signal_wifi_off_rounded,
              iconBg: AppColors.muted,
              title: 'Sesi terinterupsi',
              subtitle: 'Pratinjau edge case 11.4',
              // Pratinjau UI saja — audioFile null bikin "Selesai & Simpan" jadi
              // no-op aman (tidak ada sessionId asli untuk diupload).
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const PartialScreen(
                  sessionId: '',
                  kategori: 'spontan',
                  audioFile: null,
                  durationSeconds: 0,
                  onDeviceMetrics: OnDeviceMlResult(),
                  isDaily: true,
                ),
              )),
            ),
          ],
        );
      },
    );
  }
}

class _ProgresData {
  const _ProgresData({required this.avgScore, required this.subScores, required this.recent, required this.streak});
  final int? avgScore;
  final List<(String, int)> subScores;
  final List<Map<String, dynamic>> recent;
  final StreakSummary streak;
}

class _Badge extends StatelessWidget {
  const _Badge({required this.def, required this.delay});
  final _BadgeDef def;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + delay),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(scale: t.clamp(0, 1.2), child: child),
      child: Tooltip(
        message: def.earned ? def.label : '${def.label} (belum tercapai)',
        child: Container(
          decoration: BoxDecoration(
            color: def.earned ? AppColors.goldBg : AppColors.border.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(def.icon, size: 20, color: def.earned ? AppColors.gold : AppColors.muted),
        ),
      ),
    );
  }
}
