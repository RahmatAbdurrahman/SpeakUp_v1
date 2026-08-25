import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// Padanan Flutter dari `Button3D` di mockup: tombol dengan "bibir" bawah
/// yang lebih gelap dan turun 4px + border-bottom hilang saat ditekan,
/// memberi kesan tombol fisik 3D yang ditekan sungguhan.
class PressableButton extends StatefulWidget {
  const PressableButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color = AppColors.primary,
    this.shadowColor = AppColors.primaryDark,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(vertical: 14),
    this.disabled = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Color color;
  final Color shadowColor;
  final double borderRadius;
  final EdgeInsets padding;
  final bool disabled;

  @override
  State<PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<PressableButton> {
  bool _pressed = false;

  bool get _enabled => !widget.disabled && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final lift = _pressed ? 0.0 : 4.0;
    return Opacity(
      opacity: widget.disabled ? 0.5 : 1,
      child: GestureDetector(
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTapUp: _enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onPressed?.call();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          margin: EdgeInsets.only(top: 4 - lift, bottom: lift),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: widget.shadowColor,
                offset: Offset(0, lift),
                blurRadius: 0,
              ),
            ],
          ),
          child: Padding(
            padding: widget.padding,
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}
