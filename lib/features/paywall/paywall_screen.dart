import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable_button.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _tapped = false;

  static const _perks = [
    'Sesi simulasi tanpa batas harian',
    'Semua environment 3D & kategori',
    'Riwayat & grafik progres lengkap',
    'Prioritas antrian Live Rooms',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TopBar(title: '', onBack: () => Navigator.of(context).pop()),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 500),
                curve: Curves.elasticOut,
                builder: (context, t, child) => Transform.scale(scale: t.clamp(0, 1.3), child: child),
                child: const Center(child: Icon(Icons.workspace_premium_rounded, size: 40, color: AppColors.gold)),
              ),
              const SizedBox(height: 12),
              const Text('SpeakUp Premium', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: AppColors.deep)),
              const SizedBox(height: 4),
              const Text('Latihan tanpa batas + analisis lebih dalam', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 24),
              ..._perks.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      const Icon(Icons.check_rounded, size: 16, color: AppColors.mint),
                      const SizedBox(width: 8),
                      Expanded(child: Text(t, style: const TextStyle(fontSize: 13, color: AppColors.deep))),
                    ]),
                  )),
              Container(
                margin: const EdgeInsets.symmetric(vertical: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.goldBg, borderRadius: BorderRadius.circular(18)),
                child: const Center(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'Rp29.000', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.deep)),
                      TextSpan(text: ' /bulan', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    ]),
                  ),
                ),
              ),
              PressableButton(
                color: AppColors.gold,
                shadowColor: const Color(0xFFB87D14),
                onPressed: () => setState(() => _tapped = true),
                child: const Text('Upgrade Sekarang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: _tapped
                    ? const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'Fitur pembayaran masih dalam uji coba — belum ada transaksi sungguhan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: AppColors.muted),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Nanti saja', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
