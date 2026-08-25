import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../data/profile_repository.dart';
import '../simulation/upload_screen.dart';
import '../simulation/prep_screen.dart';
import '../simulation/live_simulation_screen.dart';
import 'categories.dart';
import 'tabs/beranda_tab.dart';
import 'tabs/skenario_tab.dart';
import 'tabs/live_tab.dart';
import 'tabs/progres_tab.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.isMinor = false});

  /// Akun yang mengaku di bawah 18 saat onboarding dikunci ke mode
  /// solo-only — Live Rooms & Match Partner tidak bisa diakses
  /// (PRD.md Bagian 9 #7, TASK-A2).
  final bool isMinor;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // TASK-H4 — sekali per kunjungan ke shell utama; best-effort, tidak
    // memblokir apa pun kalau Firebase belum dikonfigurasi atau izin ditolak
    // (lihat ProfileRepository.registerForStreakReminders).
    ProfileRepository().registerForStreakReminders();
  }

  static const _tabs = [
    (Icons.home_rounded, 'Beranda'),
    (Icons.menu_book_rounded, 'Skenario'),
    (Icons.groups_rounded, 'Live'),
    (Icons.trending_up_rounded, 'Progres'),
  ];

  void _pickCategory(SimCategory c) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => UploadScreen(category: c)));
  }

  void _startDaily() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PrepScreen(
          onNext: (ctx, controller) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(
              builder: (_) => LiveSimulationScreen(category: null, isDaily: true, controller: controller),
            ),
          ),
        ),
      ),
    );
  }

  void _openFab() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(999))),
              ListRow(
                icon: Icons.mic_rounded,
                iconBg: AppColors.primary,
                title: 'Daily Spontaneous Speak',
                subtitle: 'Refleks 3–5 menit, topik acak',
                onTap: _startDaily,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: [
            BerandaTab(onPickCategory: _pickCategory, onStartToday: _startDaily),
            SkenarioTab(onPickCategory: _pickCategory),
            widget.isMinor ? const _MinorLockedLiveTab() : const LiveTab(),
            const ProgresTab(),
          ],
        ),
      ),
      floatingActionButton: _Fab(onTap: _openFab),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 10,
        color: Colors.white,
        elevation: 8,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _navItem(0),
              _navItem(1),
              const SizedBox(width: 56),
              _navItem(2),
              _navItem(3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i) {
    final (icon, label) = _tabs[i];
    final active = i == _index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _index = i),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: active ? AppColors.primary : AppColors.muted),
              duration: const Duration(milliseconds: 200),
              builder: (context, color, _) => Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: active ? AppColors.primary : AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _Fab extends StatefulWidget {
  const _Fab({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_Fab> createState() => _FabState();
}

class _FabState extends State<_Fab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primaryDark, width: _pressed ? 0 : 4),
            boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: AnimatedRotation(
            turns: _pressed ? 0.06 : 0,
            duration: const Duration(milliseconds: 120),
            child: const Icon(Icons.mic_rounded, color: Colors.white, size: 26),
          ),
        ),
      ),
    );
  }
}

/// Pesan blokir untuk akun under-18 — eksplisit, bukan silent fail
/// (acceptance criteria TASK-A2).
class _MinorLockedLiveTab extends StatelessWidget {
  const _MinorLockedLiveTab();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: AppColors.purpleBg, shape: BoxShape.circle),
              child: const Icon(Icons.lock_rounded, size: 28, color: AppColors.purple),
            ),
            const SizedBox(height: 16),
            const Text(
              'Live Rooms & Match Partner belum bisa diakses',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.deep),
            ),
            const SizedBox(height: 8),
            const Text(
              'Akun dengan usia di bawah 18 tahun dikunci ke mode latihan solo demi keamanan. Kamu tetap bisa pakai semua fitur simulasi lainnya.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
