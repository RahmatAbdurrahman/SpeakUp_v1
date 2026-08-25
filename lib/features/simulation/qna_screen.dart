import 'dart:io';

import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/on_device_ml_controller.dart';
import '../../data/simulation_repository.dart';
import 'analyzing_screen.dart';
import 'feedback_screen.dart';

class QnaScreen extends StatefulWidget {
  const QnaScreen({
    super.key,
    required this.sessionId,
    required this.kategori,
    required this.audioFile,
    required this.durationSeconds,
    required this.onDeviceMetrics,
    this.realQuestions = const [],
  });

  final String sessionId;
  final String kategori;
  final File? audioFile;
  final int durationSeconds;
  final OnDeviceMlResult onDeviceMetrics;

  /// Pertanyaan sungguhan dari viewer LiveKit selama sesi (lihat
  /// LiveSimulationScreen._realQuestions). Kalau ada isinya, TASK-G2's
  /// acceptance criteria terpenuhi: fallback AI cuma dipakai "kalau tidak
  /// ada viewer asli terdeteksi" — jadi ini didahulukan, AI cuma jalan
  /// kalau list ini kosong.
  final List<String> realQuestions;

  @override
  State<QnaScreen> createState() => _QnaScreenState();
}

class _QnaScreenState extends State<QnaScreen> {
  final _repo = SimulationRepository();
  bool _holding = false;
  bool _loadingQuestion = true;
  String? _question;
  bool get _fromRealViewer => widget.realQuestions.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_fromRealViewer) {
      _question = widget.realQuestions.first;
      _loadingQuestion = false;
    } else {
      _loadQuestion();
    }
  }

  Future<void> _loadQuestion() async {
    try {
      final questions = await _repo.fetchLiveQuestions(sessionId: widget.sessionId, kategori: widget.kategori);
      if (!mounted) return;
      setState(() {
        _question = questions.isNotEmpty ? questions.first : null;
        _loadingQuestion = false;
      });
    } catch (_) {
      // Gagal generate pertanyaan bukan alasan buat memblokir sesi selesai —
      // tampilkan fallback generik, tetap lanjut.
      if (!mounted) return;
      setState(() {
        _question = 'Coba ceritakan lagi poin utama yang tadi kamu sampaikan.';
        _loadingQuestion = false;
      });
    }
  }

  void _finishSession() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnalyzingScreen(
          label: 'Gemini lagi menganalisis sesi kamu...',
          task: () async {
            final file = widget.audioFile;
            if (file == null) throw Exception('Rekaman audio tidak tersedia');
            await _repo.uploadAudioAndAnalyze(
              sessionId: widget.sessionId,
              audioFile: file,
              durationRecordedSeconds: widget.durationSeconds,
              onDeviceMetrics: widget.onDeviceMetrics,
            );
            _resultFeedback = await _repo.generateFeedback(widget.sessionId);
          },
          onDone: (ctx) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(builder: (_) => FeedbackScreen(feedback: _resultFeedback!)),
          ),
          onError: (ctx, error) {
            Navigator.of(ctx).pop();
            ScaffoldMessenger.of(ctx).showSnackBar(
              SnackBar(content: Text('Gagal menganalisis sesi: $error')),
            );
          },
        ),
      ),
    );
  }

  Map<String, dynamic>? _resultFeedback;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TopBar(title: 'Sesi Tanya-Jawab'),
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: AppColors.purpleBg, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(
                        _fromRealViewer ? Icons.groups_rounded : Icons.auto_awesome_rounded,
                        size: 14,
                        color: _fromRealViewer ? AppColors.mint : AppColors.purple,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _fromRealViewer ? 'Pertanyaan dari Viewer' : 'Pertanyaan dari AI Coach',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: _fromRealViewer ? AppColors.mint : AppColors.purple),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    _loadingQuestion
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.purple),
                          )
                        : Text('"$_question"', style: const TextStyle(fontSize: 13, color: AppColors.deep)),
                  ],
                ),
              ),
              GestureDetector(
                onTapDown: (_) => setState(() => _holding = true),
                onTapCancel: () => setState(() => _holding = false),
                onTapUp: (_) => setState(() => _holding = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: _holding ? AppColors.primary : AppColors.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.primary, width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.mic_rounded, size: 16, color: _holding ? Colors.white : AppColors.primary),
                      const SizedBox(width: 8),
                      Text('Tahan untuk jawab', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: _holding ? Colors.white : AppColors.primary)),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              PressableButton(
                onPressed: _finishSession,
                child: const Text('Selesai Sesi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
