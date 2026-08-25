import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/colors.dart';

enum MascotExpression { default_, supportive }

/// Maskot SpeakUp yang benar-benar hidup: napas pelan, kedip berkala,
/// antena bergoyang, dan bereaksi kalau disentuh — semua digambar ulang
/// tiap frame lewat CustomPainter (bukan gambar statis), jadi murni animasi
/// vektor prosedural, tanpa aset eksternal.
class Mascot extends StatefulWidget {
  const Mascot({
    super.key,
    this.expression = MascotExpression.default_,
    this.size = 80,
    this.interactive = true,
  });

  final MascotExpression expression;
  final double size;
  final bool interactive;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(hours: 1),
  )..repeat();

  late final AnimationController _expression = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: widget.expression == MascotExpression.supportive ? 1 : 0,
  );

  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didUpdateWidget(covariant Mascot old) {
    super.didUpdateWidget(old);
    if (old.expression != widget.expression) {
      _expression.animateTo(
        widget.expression == MascotExpression.supportive ? 1 : 0,
        curve: Curves.easeOutBack,
      );
    }
  }

  void _onTap() {
    if (!widget.interactive) return;
    _tap.forward(from: 0);
  }

  @override
  void dispose() {
    _idle.dispose();
    _expression.dispose();
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_idle, _expression, _tap]),
        builder: (context, _) {
          final elapsed = _idle.value * 3600;
          // Bounce curve untuk reaksi tap: melompat lalu balik tenang.
          final tapT = Curves.elasticOut.transform(_tap.value.clamp(0, 1));
          final tapBounce = _tap.isAnimating ? math.sin(tapT * math.pi) * 0.16 : 0.0;
          final tapExpressionBoost =
              _tap.value > 0 && _tap.value < 1 ? (1 - _tap.value) : 0.0;

          return CustomPaint(
            size: Size.square(widget.size),
            painter: _MascotPainter(
              elapsedSeconds: elapsed,
              expressionT: math.max(_expression.value, tapExpressionBoost),
              breathBoost: tapBounce,
            ),
          );
        },
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({
    required this.elapsedSeconds,
    required this.expressionT,
    required this.breathBoost,
  });

  final double elapsedSeconds;
  final double expressionT; // 0 = default, 1 = supportive
  final double breathBoost;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 120;
    canvas.save();
    canvas.scale(scale);

    final breathe = 1 + 0.025 * math.sin(elapsedSeconds * 2 * math.pi / 2.6) + breathBoost;
    final antennaSway = 5 * math.sin(elapsedSeconds * 2 * math.pi / 3.4);

    // Kedip berkala: jendela pendek tiap ~3.6 detik.
    final blinkPhase = elapsedSeconds % 3.6;
    double blink = 0;
    if (blinkPhase < 0.22) {
      blink = math.sin((blinkPhase / 0.22) * math.pi).clamp(0, 1);
    }

    canvas.translate(60, 66);
    canvas.scale(breathe);
    canvas.translate(-60, -66);

    _shadow(canvas);
    _antenna(canvas, antennaSway);
    _arms(canvas, expressionT);
    _head(canvas);
    _face(canvas, expressionT, blink);

    canvas.restore();
  }

  void _shadow(Canvas canvas) {
    final paint = Paint()..color = AppColors.primaryDark.withValues(alpha: 0.15);
    canvas.drawOval(Rect.fromCenter(center: const Offset(60, 100), width: 56, height: 12), paint);
  }

  void _antenna(Canvas canvas, double sway) {
    canvas.save();
    canvas.translate(60, 20);
    canvas.rotate(sway * math.pi / 180);
    canvas.translate(-60, -20);

    final stroke = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(60, 24), const Offset(60, 13), stroke);
    canvas.drawCircle(const Offset(60, 9), 4, Paint()..color = AppColors.gold);

    final wisp = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(68, 11)
        ..quadraticBezierTo(75, 9, 74, 3),
      wisp,
    );
    canvas.drawPath(
      Path()
        ..moveTo(52, 11)
        ..quadraticBezierTo(45, 9, 46, 3),
      wisp,
    );
    canvas.restore();
  }

  void _arms(Canvas canvas, double t) {
    final armPaint = Paint()..color = AppColors.primary;

    // Lengan kiri: istirahat (default) -> terangkat mendukung (supportive).
    final leftCenter = Offset.lerp(const Offset(20, 72), const Offset(15, 48), t)!;
    final leftAngle = _lerpDeg(12, -40, t);
    canvas.save();
    canvas.translate(leftCenter.dx, leftCenter.dy);
    canvas.rotate(leftAngle * math.pi / 180);
    canvas.drawOval(const Rect.fromLTWH(-10, -14, 20, 28), armPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(100, 72);
    canvas.rotate(-12 * math.pi / 180);
    canvas.drawOval(const Rect.fromLTWH(-10, -14, 20, 28), armPaint);
    canvas.restore();
  }

  void _head(Canvas canvas) {
    canvas.drawCircle(const Offset(60, 62), 40, Paint()..color = AppColors.primary);
    canvas.drawOval(
      const Rect.fromLTWH(41, 65, 38, 30),
      Paint()..color = AppColors.skin,
    );
  }

  void _face(Canvas canvas, double t, double blink) {
    // Pipi.
    final cheek = Paint()..color = AppColors.mint.withValues(alpha: 0.5);
    canvas.drawOval(const Rect.fromLTWH(32, 63, 12, 8), cheek);
    canvas.drawOval(const Rect.fromLTWH(76, 63, 12, 8), cheek);

    // Mata "default": lingkaran, menyusut jadi lengkung tersenyum saat t -> 1
    // atau saat berkedip (blink -> 1). Crossfade dengan gerak vertikal kecil
    // biar transisinya terasa halus, bukan potong tiba-tiba.
    final closedAmount = math.max(t, blink);
    final openOpacity = (1 - closedAmount).clamp(0.0, 1.0);
    final closedOpacity = closedAmount.clamp(0.0, 1.0);

    if (openOpacity > 0.02) {
      final eyePaint = Paint()..color = AppColors.deep.withValues(alpha: openOpacity);
      final highlight = Paint()..color = Colors.white.withValues(alpha: openOpacity);
      final squash = (1 - closedAmount * 0.9).clamp(0.05, 1.0);
      for (final cx in [47.0, 73.0]) {
        canvas.save();
        canvas.translate(cx, 56);
        canvas.scale(1, squash);
        canvas.drawCircle(Offset.zero, 5, eyePaint);
        canvas.drawCircle(const Offset(1.5, -2), 1.5, highlight);
        canvas.restore();
      }
    }

    if (closedOpacity > 0.02) {
      final smileEye = Paint()
        ..color = AppColors.deep.withValues(alpha: closedOpacity)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(
        Path()
          ..moveTo(41, 57)
          ..quadraticBezierTo(46, 57 - 6 * closedOpacity, 51, 57),
        smileEye,
      );
      canvas.drawPath(
        Path()
          ..moveTo(69, 57)
          ..quadraticBezierTo(74, 57 - 6 * closedOpacity, 79, 57),
        smileEye,
      );
    }

    // Mulut: lerp kedalaman kurva antara senyum kecil dan senyum lebar.
    final mouthDepth = _lerp(8, 14, t);
    final mouthPaint = Paint()
      ..color = AppColors.deep
      ..strokeWidth = _lerp(3, 3.5, t)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(50, 70)
        ..quadraticBezierTo(60, 70 + mouthDepth, 70, 70),
      mouthPaint,
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;
  double _lerpDeg(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(covariant _MascotPainter old) {
    return old.elapsedSeconds != elapsedSeconds ||
        old.expressionT != expressionT ||
        old.breathBoost != breathBoost;
  }
}
