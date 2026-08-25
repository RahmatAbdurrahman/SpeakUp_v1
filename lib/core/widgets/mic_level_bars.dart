import 'package:flutter/material.dart';
import 'package:record/record.dart';
import '../theme/colors.dart';

/// Visualisasi level mic dari [amplitudeStream] sungguhan (dB, biasanya
/// -160 diam s/d 0 paling keras) — bukan animasi sinus palsu.
class MicLevelBars extends StatefulWidget {
  const MicLevelBars({super.key, required this.amplitudeStream, this.barCount = 10, this.color = AppColors.mint});

  final Stream<Amplitude> amplitudeStream;
  final int barCount;
  final Color color;

  @override
  State<MicLevelBars> createState() => _MicLevelBarsState();
}

class _MicLevelBarsState extends State<MicLevelBars> {
  final List<double> _levels = [];

  @override
  void initState() {
    super.initState();
    _levels.addAll(List.filled(widget.barCount, 0.08));
    widget.amplitudeStream.listen((a) {
      // Normalisasi dB (-45 dianggap diam, 0 paling keras) ke 0..1.
      final norm = ((a.current + 45) / 45).clamp(0.06, 1.0);
      if (!mounted) return;
      setState(() {
        _levels.removeAt(0);
        _levels.add(norm);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        children: List.generate(_levels.length, (i) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == _levels.length - 1 ? 0 : 3),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.08, end: _levels[i]),
                duration: const Duration(milliseconds: 150),
                builder: (context, h, child) => FractionallySizedBox(
                  heightFactor: h,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
                child: Container(decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(999))),
              ),
            ),
          );
        }),
      ),
    );
  }
}
