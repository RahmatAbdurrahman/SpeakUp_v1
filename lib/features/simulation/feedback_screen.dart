import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mascot.dart';
import '../../core/widgets/pressable_button.dart';
import '../../core/widgets/speak_score_ring.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, required this.feedback});

  /// Baris nyata dari tabel `simulation_feedback` (hasil `generate-feedback`,
  /// lihat SimulationRepository.generateFeedback) — bukan lagi data demo.
  final Map<String, dynamic> feedback;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  late final ConfettiController _confetti = ConfettiController(
    duration: const Duration(milliseconds: 1400),
  );

  static const _subscoreLabels = {
    'fluency': 'Fluency',
    'eye_contact': 'Eye Contact',
    'kesesuaian_materi': 'Kesesuaian Materi',
    'intonasi': 'Intonasi',
  };

  int get _skor => (widget.feedback['skor'] as num?)?.round() ?? 0;
  String get _motivasi => widget.feedback['motivasi'] as String? ?? 'Terus latihan, kamu makin baik tiap sesi!';
  List<String> get _suggestions => List<String>.from((widget.feedback['saran'] as List?) ?? const []);

  List<(String, int)> get _subscores {
    final raw = (widget.feedback['sub_scores'] as Map?) ?? const {};
    return _subscoreLabels.entries
        .map((e) => (e.value, ((raw[e.key] as num?) ?? 0).round()))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _confetti.play();
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                const TopBar(title: 'Hasil Sesi'),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.purple,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(child: SpeakScoreRing(score: _skor)),
                ),
                ..._subscores.asMap().entries.map(
                  (e) =>
                      AnimatedMetricBar(label: e.value.$1, value: e.value.$2),
                ),
                const SizedBox(height: 16),
                const SectionTitle('Saran'),
                ..._suggestions.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6, right: 8),
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            t,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.deep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.purpleBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Mascot(
                        size: 48,
                        expression: MascotExpression.supportive,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _motivasi,
                          style: const TextStyle(fontSize: 12, color: AppColors.deep),
                        ),
                      ),
                    ],
                  ),
                ),
                PressableButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((r) => r.isFirst),
                  child: const Text(
                    'Kembali ke Beranda',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confetti,
                  blastDirection: math.pi / 2,
                  numberOfParticles: 24,
                  maxBlastForce: 16,
                  minBlastForce: 8,
                  gravity: 0.25,
                  colors: const [
                    AppColors.primary,
                    AppColors.mint,
                    AppColors.gold,
                    AppColors.purple,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
