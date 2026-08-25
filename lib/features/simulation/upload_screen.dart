import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/simulation_repository.dart';
import '../shell/categories.dart';
import 'analyzing_screen.dart';
import 'manual_material_screen.dart';
import 'notes_preview_screen.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key, required this.category});
  final SimCategory category;

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _repo = SimulationRepository();
  PlatformFile? _picked;
  Uint8List? _bytes;
  bool _picking = false;
  String? _pickError;

  bool get _isInterview => widget.category.key == 'interview';

  Future<void> _pickFile() async {
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
      if (file == null) return;
      final length = await file.length();
      if (length > 10 * 1024 * 1024) {
        setState(() => _pickError = 'File maksimal 10MB');
        return;
      }
      final bytes = await file.readAsBytes();
      setState(() {
        _picked = file;
        _bytes = bytes;
      });
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _next() {
    final file = _picked;
    final bytes = _bytes;
    if (file == null || bytes == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnalyzingScreen(
          label: _isInterview
              ? 'AI Coach lagi baca CV/portofolio kamu...'
              : 'Gemini lagi bikin Notes dari materi kamu...',
          task: () async {
            final simulationId = await _repo.createSimulation(widget.category.key);
            final content = await _repo.uploadMaterialAndAnalyze(
              simulationId: simulationId,
              fileBytes: bytes,
              fileName: file.name,
              isInterview: _isInterview,
            );
            _resultSimulationId = simulationId;
            _resultContent = content;
          },
          onDone: (ctx) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(
              builder: (_) => NotesPreviewScreen(
                category: widget.category,
                simulationId: _resultSimulationId!,
                content: _resultContent!,
              ),
            ),
          ),
          onError: (ctx, error) {
            if (error is MaterialParseException && _resultSimulationId != null) {
              Navigator.of(ctx).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => ManualMaterialScreen(
                    category: widget.category,
                    simulationId: _resultSimulationId!,
                    reason: error.message,
                  ),
                ),
              );
            } else {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(content: Text('Gagal memproses file: $error')),
              );
            }
          },
        ),
      ),
    );
  }

  // Ditulis dari dalam AnalyzingScreen.task() supaya AnalyzingScreen tetap
  // generik (cuma tahu Future, bukan detail state upload).
  String? _resultSimulationId;
  String? _resultContent;

  @override
  Widget build(BuildContext context) {
    final uploaded = _picked != null;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopBar(title: widget.category.label, onBack: () => Navigator.of(context).pop()),
              if (_isInterview)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Beda dari kategori lain — di sini kamu upload CV/portofolio, bukan materi presentasi. AI Coach bakal baca ini buat nentuin pertanyaan wawancara yang relevan sama pengalamanmu.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                  ),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: !uploaded
                      ? GestureDetector(
                          key: const ValueKey('dropzone'),
                          onTap: _picking ? null : _pickFile,
                          child: DottedDropzone(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_picking)
                                  const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.muted),
                                  )
                                else
                                  const Icon(Icons.upload_rounded, size: 28, color: AppColors.muted),
                                const SizedBox(height: 12),
                                Text(
                                  _isInterview ? 'Upload CV/portofolio kamu' : 'Upload PDF materi kamu',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.deep),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _pickError ?? 'Maks 10MB, format PDF',
                                  style: TextStyle(fontSize: 11, color: _pickError != null ? const Color(0xFFE5484D) : AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Column(
                          key: const ValueKey('uploaded'),
                          children: [
                            ListRow(
                              icon: Icons.description_rounded,
                              iconBg: AppColors.primary,
                              title: _picked!.name,
                              subtitle: '${(_bytes!.length / 1024 / 1024).toStringAsFixed(1)} MB · siap diunggah',
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),
              PressableButton(
                onPressed: uploaded ? _next : null,
                disabled: !uploaded,
                child: const Text('Lanjut', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DottedDropzone extends StatelessWidget {
  const DottedDropzone({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 220),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));
    final path = Path()..addRRect(rrect);
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      const dashWidth = 6.0, gapWidth = 5.0;
      while (distance < metric.length) {
        dashed.addPath(metric.extractPath(distance, distance + dashWidth), Offset.zero);
        distance += dashWidth + gapWidth;
      }
    }
    canvas.drawPath(dashed, Paint()..color = AppColors.border..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
