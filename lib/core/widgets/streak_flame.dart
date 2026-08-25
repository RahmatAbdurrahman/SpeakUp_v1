import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// Ikon api streak yang berdenyut pelan — dipakai di header Beranda supaya
/// counter streak terasa "hidup", bukan cuma angka statis.
class StreakFlame extends StatefulWidget {
  const StreakFlame({super.key, required this.streak});
  final int streak;

  @override
  State<StreakFlame> createState() => _StreakFlameState();
}

class _StreakFlameState extends State<StreakFlame> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: AppColors.goldBg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_c.value);
              return Transform.scale(scale: 1 + t * 0.14, child: child);
            },
            child: const Icon(Icons.local_fire_department_rounded, size: 16, color: AppColors.gold),
          ),
          const SizedBox(width: 4),
          Text(
            '${widget.streak}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.gold),
          ),
        ],
      ),
    );
  }
}
