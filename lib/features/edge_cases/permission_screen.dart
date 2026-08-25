import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/pressable_button.dart';

/// Edge case 11.2 — izin kamera/mic ditolak.
class PermissionScreen extends StatelessWidget {
  const PermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  builder: (context, t, child) => Transform.scale(scale: t.clamp(0, 1), child: child),
                  child: const _PermissionIllustration(),
                ),
                const SizedBox(height: 20),
                const Text('Izin kamera & mic dibutuhkan', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: AppColors.deep)),
                const SizedBox(height: 8),
                const Text(
                  'SpeakUp menilai bahasa tubuh, arah pandangan, dan suaramu lewat dua sensor ini — tanpa akses, feedback AI-nya nggak bisa dihitung.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
                ),
                const SizedBox(height: 24),
                PressableButton(
                  onPressed: openAppSettings,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.settings_rounded, size: 16, color: Colors.white),
                      SizedBox(width: 8),
                      Text('Buka Pengaturan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Kembali', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionIllustration extends StatelessWidget {
  const _PermissionIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 150,
      child: CustomPaint(painter: _PermissionPainter()),
    );
  }
}

class _PermissionPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    void poly(List<Offset> pts, Color color, {double opacity = 1}) {
      final path = Path()..addPolygon(pts, true);
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: opacity));
    }

    poly([const Offset(75, 25), const Offset(130, 55), const Offset(75, 85), const Offset(20, 55)], AppColors.coralBg);
    poly([const Offset(20, 55), const Offset(75, 85), const Offset(75, 135), const Offset(20, 105)], AppColors.purpleBg);
    poly([const Offset(130, 55), const Offset(75, 85), const Offset(75, 135), const Offset(130, 105)], AppColors.purple, opacity: 0.85);

    canvas.drawCircle(const Offset(75, 80), 22, Paint()..color = AppColors.gold);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(66, 76, 18, 14), const Radius.circular(3)),
      Paint()..color = AppColors.deep,
    );
    final stroke = Paint()
      ..color = AppColors.deep
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(69, 76)
        ..lineTo(69, 70)
        ..arcToPoint(const Offset(81, 70), radius: const Radius.circular(6), clockwise: true)
        ..lineTo(81, 76),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
