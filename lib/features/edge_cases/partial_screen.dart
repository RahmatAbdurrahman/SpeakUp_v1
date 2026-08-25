import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/widgets/mascot.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/on_device_ml_controller.dart';
import '../../data/simulation_repository.dart';
import '../shell/categories.dart';
import '../simulation/feedback_screen.dart';
import '../simulation/live_simulation_screen.dart';
import '../simulation/prep_screen.dart';

enum _UploadState { idle, waitingForConnectivity, uploading, error }

/// Edge case 11.4 — sesi terinterupsi (background/sinyal putus), TASK-H2.
/// Rekaman parsial SUDAH ada (difinalisasi oleh LiveSimulationScreen sebelum
/// mendorong ke sini) — layar ini cuma menawarkan simpan-apa-adanya atau
/// ulangi, bukan menampilkan skor palsu (skor asli baru ada setelah
/// analyze-session + generate-feedback benar-benar jalan).
class PartialScreen extends StatefulWidget {
  const PartialScreen({
    super.key,
    required this.sessionId,
    required this.kategori,
    required this.audioFile,
    required this.durationSeconds,
    required this.onDeviceMetrics,
    required this.isDaily,
    this.category,
    this.simulationId,
    this.notes,
  });

  final String sessionId;
  final String kategori;
  final File? audioFile;
  final int durationSeconds;
  final OnDeviceMlResult onDeviceMetrics;
  final bool isDaily;

  /// Null untuk kategori Spontan — dipakai buat rekonstruksi alur "Ulangi".
  final SimCategory? category;
  final String? simulationId;
  final String? notes;

  @override
  State<PartialScreen> createState() => _PartialScreenState();
}

class _PartialScreenState extends State<PartialScreen> {
  final _repo = SimulationRepository();
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  _UploadState _state = _UploadState.idle;
  String? _error;

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> _onSaveTap() async {
    final file = widget.audioFile;
    if (file == null) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    final results = await Connectivity().checkConnectivity();
    if (results.contains(ConnectivityResult.none)) {
      setState(() => _state = _UploadState.waitingForConnectivity);
      // TASK-H2: "auto-upload begitu online lagi" — nunggu di layar ini,
      // bukan retry manual. Kalau app benar-benar ditutup total (bukan cuma
      // di-background) sebelum online lagi, upload TIDAK jalan otomatis di
      // background OS — di luar scope MVP ini (butuh WorkManager/background
      // fetch native, tidak dijanjikan di dokumen manapun).
      _connSub?.cancel();
      _connSub = Connectivity().onConnectivityChanged.listen((r) {
        if (!r.contains(ConnectivityResult.none) && mounted && _state == _UploadState.waitingForConnectivity) {
          _connSub?.cancel();
          _runUpload(file);
        }
      });
      return;
    }
    await _runUpload(file);
  }

  Future<void> _runUpload(File file) async {
    setState(() {
      _state = _UploadState.uploading;
      _error = null;
    });
    try {
      await _repo.uploadAudioAndAnalyze(
        sessionId: widget.sessionId,
        audioFile: file,
        onDeviceMetrics: widget.onDeviceMetrics,
        sessionStatus: 'interrupted',
        durationRecordedSeconds: widget.durationSeconds,
      );
      final feedback = await _repo.generateFeedback(widget.sessionId);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => FeedbackScreen(feedback: feedback)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _UploadState.error;
        _error = '$e';
      });
    }
  }

  Future<void> _onRetry() async {
    final file = widget.audioFile;
    if (file != null) await _runUpload(file);
  }

  void _onRepeat() {
    try {
      widget.audioFile?.deleteSync();
    } catch (_) {
      // Best-effort cleanup — file temp sementara, tidak fatal kalau gagal.
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PrepScreen(
          category: widget.category,
          onNext: (ctx, ctrl) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(
              builder: (_) => LiveSimulationScreen(
                category: widget.category,
                isDaily: widget.isDaily,
                controller: ctrl,
                simulationId: widget.simulationId,
                notes: widget.notes,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _durationLabel {
    final m = (widget.durationSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (widget.durationSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final saving = _state == _UploadState.uploading;
    final waiting = _state == _UploadState.waitingForConnectivity;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              const Mascot(expression: MascotExpression.supportive, size: 96),
              const SizedBox(height: 16),
              const Text('Nggak apa-apa!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: AppColors.deep)),
              const SizedBox(height: 8),
              Text(
                widget.audioFile == null
                    ? 'Sesi terputus sebelum sempat merekam apa pun.'
                    : 'Sesi sempat terputus, tapi bagian yang berhasil terekam tetap bisa dinilai.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 24),
              if (widget.audioFile != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(color: AppColors.mintBg, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Rekaman parsial', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                      Text(_durationLabel, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 32, color: AppColors.deep)),
                      Text(
                        waiting
                            ? 'Menunggu koneksi untuk mengunggah otomatis...'
                            : saving
                                ? 'Menganalisis & menghitung skor...'
                                : 'Skor dihitung setelah kamu simpan',
                        style: const TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFFE5484D))),
                ),
              Row(
                children: [
                  Expanded(
                    child: PressableButton(
                      color: AppColors.muted,
                      shadowColor: const Color(0xFF6E6478),
                      disabled: saving || waiting,
                      onPressed: _state == _UploadState.error ? _onRetry : _onSaveTap,
                      child: (saving || waiting)
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(
                              _state == _UploadState.error ? 'Coba Lagi' : 'Selesai & Simpan',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PressableButton(
                      disabled: saving,
                      onPressed: _onRepeat,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.replay_rounded, size: 14, color: Colors.white),
                          SizedBox(width: 6),
                          Text('Ulangi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
