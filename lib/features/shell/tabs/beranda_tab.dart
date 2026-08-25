import 'package:flutter/material.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/streak_flame.dart';
import '../../../data/insights_repository.dart';
import '../../../data/profile_repository.dart';
import '../categories.dart';

class BerandaTab extends StatefulWidget {
  const BerandaTab({super.key, required this.onPickCategory, required this.onStartToday});
  final void Function(SimCategory) onPickCategory;
  final VoidCallback onStartToday;

  @override
  State<BerandaTab> createState() => _BerandaTabState();
}

class _BerandaTabState extends State<BerandaTab> {
  static const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  late final Future<(String?, String?, StreakSummary)> _data = _load();

  Future<(String?, String?, StreakSummary)> _load() async {
    final profile = await ProfileRepository().getProfile();
    final insights = InsightsRepository();
    final coach = await insights.aiCoachSuggestion();
    final streak = await insights.streak();
    return (profile?['nama_panggilan'] as String?, coach, streak);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(String?, String?, StreakSummary)>(
      future: _data,
      builder: (context, snapshot) {
        final nama = snapshot.data?.$1 ?? '...';
        final coachTip = snapshot.data?.$2;
        final streak = snapshot.data?.$3;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Halo,', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    Text(nama, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.deep)),
                  ],
                ),
                StreakFlame(streak: streak?.streakCount ?? 0),
              ],
            ),
            const SizedBox(height: 24),
            _TodayCard(onTap: widget.onStartToday),
            const SizedBox(height: 16),
            // TASK-A3: kelemahan sesi terakhir, fallback ke tantangan onboarding
            // kalau belum ada sesi selesai. Kartu disembunyikan (bukan kosong
            // kelihatan aneh) selama belum ada saran sama sekali.
            if (coachTip != null) ...[
              _AiCoachCard(tip: coachTip),
              const SizedBox(height: 12),
            ],
            ListRow(
              icon: Icons.description_rounded,
              iconBg: AppColors.mint,
              title: 'Last-Minute Prep',
              subtitle: 'Ada interview besok? Latihan intensif di sini',
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(_days.length, (i) {
                final done = streak?.weekDone[i] ?? false;
                return Expanded(
                  child: Column(
                    children: [
                      Text(_days[i], style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                      const SizedBox(height: 6),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: done ? 1 : 0),
                        duration: Duration(milliseconds: 300 + i * 80),
                        curve: Curves.easeOutBack,
                        builder: (context, t, child) => Transform.scale(scale: 0.7 + 0.3 * t, child: child),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: done ? AppColors.primary : AppColors.border,
                            shape: BoxShape.circle,
                          ),
                          child: done ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: 28),
            const SectionTitle('Pilih Skenario'),
            ListRow(
              icon: Icons.school_rounded,
              iconBg: AppColors.primary,
              title: 'Presentasi Kuliah',
              onTap: () => widget.onPickCategory(categories[0]),
            ),
            ListRow(
              icon: Icons.work_rounded,
              iconBg: AppColors.mint,
              title: 'Interview Kerja',
              onTap: () => widget.onPickCategory(categories[2]),
            ),
          ],
        );
      },
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: const Icon(Icons.mic_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Latihan hari ini', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 4),
                Text('Daily Spontaneous Speak • 3–5 menit', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: const Text('Mulai', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AiCoachCard extends StatelessWidget {
  const _AiCoachCard({required this.tip});
  final String tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.purpleBg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.star_rounded, size: 20, color: AppColors.purple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Saran AI Coach', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.purple)),
                const SizedBox(height: 2),
                Text(tip, style: const TextStyle(fontSize: 12, color: AppColors.deep)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
