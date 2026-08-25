import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/theme/colors.dart';

/// Layar transisi merepresentasikan Edge Function yang sedang memproses (mis.
/// generate-notes/analyze-cv ke Gemini) — pakai animasi Lottie radar-ping
/// supaya "AI sedang mikir" terasa hidup, bukan spinner generik. Menjalankan
/// [task] sungguhan (bukan timer palsu) dan merutekan ke [onDone]/[onError].
class AnalyzingScreen extends StatefulWidget {
  const AnalyzingScreen({
    super.key,
    required this.label,
    required this.task,
    required this.onDone,
    required this.onError,
  });

  final String label;
  final Future<void> Function() task;
  final void Function(BuildContext context) onDone;
  final void Function(BuildContext context, Object error) onError;

  @override
  State<AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> {
  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final started = DateTime.now();
    try {
      await widget.task();
      final elapsed = DateTime.now().difference(started);
      const minDuration = Duration(milliseconds: 900);
      if (elapsed < minDuration) await Future.delayed(minDuration - elapsed);
      if (mounted) widget.onDone(context);
    } catch (e) {
      if (mounted) widget.onError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: Lottie.asset('assets/lottie/ai_thinking.json', repeat: true),
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.deep),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
