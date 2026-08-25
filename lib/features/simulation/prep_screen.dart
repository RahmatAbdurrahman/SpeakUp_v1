import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mic_level_bars.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/recording_controller.dart';
import '../edge_cases/permission_screen.dart';
import '../shell/categories.dart';

class PrepScreen extends StatefulWidget {
  const PrepScreen({super.key, this.category, required this.onNext});
  final SimCategory? category;
  final void Function(BuildContext context, RecordingController controller) onNext;

  @override
  State<PrepScreen> createState() => _PrepScreenState();
}

class _PrepScreenState extends State<PrepScreen> {
  final _controller = RecordingController();
  bool _ready = false;
  bool _starting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _controller.initialize();
      await _controller.startTestRecording();
      if (!mounted) return;
      setState(() => _ready = true);
    } on RecordingPermissionDenied {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PermissionScreen()));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal menyiapkan kamera/mic: $e');
    }
  }

  Future<void> _start() async {
    if (_starting) return;
    setState(() => _starting = true);
    await _controller.discardTestRecording();
    if (!mounted) return;
    widget.onNext(context, _controller);
  }

  @override
  void dispose() {
    // Kalau user keluar dari layar ini tanpa lanjut (tombol back), buang
    // rekaman uji & lepas kamera — kontrolernya cuma diteruskan ke layar
    // berikutnya lewat widget.onNext, jadi di sini aman untuk dispose kalau
    // belum sempat lanjut.
    if (!_starting) {
      _controller.discardTestRecording();
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopBar(title: 'Uji Mic & Kamera', onBack: () => Navigator.of(context).pop()),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 170,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  color: AppColors.deep,
                  child: _controller.hasCameraPreview
                      ? FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox(
                            width: _controller.camera!.value.previewSize?.height ?? 170,
                            height: _controller.camera!.value.previewSize?.width ?? 170,
                            child: CameraPreview(_controller.camera!),
                          ),
                        )
                      : Center(
                          child: Icon(Icons.camera_alt_rounded, size: 32, color: Colors.white.withValues(alpha: 0.4)),
                        ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, style: const TextStyle(fontSize: 12, color: Color(0xFFE5484D))),
                )
              else
                MicLevelBars(amplitudeStream: _controller.amplitudeStream),
              const SizedBox(height: 12),
              _CheckLine(label: 'Mic terdeteksi', ok: _ready),
              const SizedBox(height: 6),
              _CheckLine(label: 'Kamera terdeteksi', ok: _controller.hasCameraPreview),
              const Spacer(),
              PressableButton(
                onPressed: _ready ? _start : null,
                disabled: !_ready || _starting,
                child: _starting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Mulai Simulasi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine({required this.label, required this.ok});
  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(ok ? Icons.check_rounded : Icons.hourglass_bottom_rounded, size: 14, color: ok ? AppColors.mint : AppColors.muted),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.deep)),
      ],
    );
  }
}
