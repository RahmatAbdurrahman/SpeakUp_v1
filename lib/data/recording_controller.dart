import 'dart:io';

import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'on_device_ml_controller.dart';

/// Kamera dan/atau mic ditolak — dilempar dari [RecordingController.initialize],
/// client HARUS route ke `PermissionScreen` (edge case 11.2).
class RecordingPermissionDenied implements Exception {}

/// Mengelola kamera (preview lokal saja, TIDAK direkam ke disk) + rekaman
/// audio (yang benar-benar diupload & dikirim ke Gemini). Sesuai
/// ARCHITECTURE.md: "video mentah tidak dikirim ke Gemini" — video cuma jadi
/// preview + nantinya (TASK-D2, belum dibangun) input on-device ML gaze/pose.
///
/// Alur pakai: [initialize] sekali di `PrepScreen` → [startTestRecording]
/// untuk indikator level mic yang nyata selama uji mic → [discardTestRecording]
/// + [startRealRecording] begitu pindah ke `LiveSimulationScreen` →
/// [finishRealRecording] saat user tekan "Selesai Bicara" → [dispose].
class RecordingController {
  CameraController? camera;
  final AudioRecorder _recorder = AudioRecorder();
  final OnDeviceMlController ml = OnDeviceMlController();
  bool _cameraAvailable = false;

  bool get hasCameraPreview => _cameraAvailable && (camera?.value.isInitialized ?? false);

  Future<void> initialize() async {
    final micOk = await _recorder.hasPermission();
    if (!micOk) throw RecordingPermissionDenied();

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final lens = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      // imageFormatGroup dipilih supaya frame dari stream langsung kompatibel
      // ML Kit (TASK-D2) tanpa konversi manual YUV->NV21 — lihat on_device_ml_controller.dart.
      final controller = CameraController(
        lens,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: preferredMlImageFormatGroup(),
      );
      await controller.initialize();
      camera = controller;
      _cameraAvailable = true;
    } on CameraException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('denied') || code.contains('permission')) {
        throw RecordingPermissionDenied();
      }
      // Kamera tidak tersedia (mis. emulator tanpa kamera) — tetap lanjut
      // audio-only, jangan blokir seluruh sesi karena ini.
      _cameraAvailable = false;
    }
  }

  /// Level mic real-time (dB, biasanya -160..0) untuk indikator visual.
  Stream<Amplitude> get amplitudeStream => _recorder.onAmplitudeChanged(const Duration(milliseconds: 150));

  Future<void> startTestRecording() async {
    final dir = await getTemporaryDirectory();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: '${dir.path}/speakup_miccheck.m4a',
    );
  }

  Future<void> discardTestRecording() async {
    if (await _recorder.isRecording()) await _recorder.cancel();
  }

  Future<void> startRealRecording(String sessionId) async {
    final dir = await getTemporaryDirectory();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: '${dir.path}/speakup_session_$sessionId.m4a',
    );
    if (hasCameraPreview) {
      // Gagal-aman: kalau ML Kit gagal start (device tidak dukung, dsb),
      // rekaman audio tetap jalan — TASK-D2 cuma bonus data, bukan syarat sesi.
      await ml.start(camera!);
    }
  }

  /// Berhenti rekam + kumpulkan metrik on-device sekaligus, supaya urutan
  /// stop-nya benar (image stream dihentikan sebelum audio file difinalisasi).
  Future<(File?, OnDeviceMlResult)> finishRealRecording() async {
    final mlResult = await ml.stop();
    final path = await _recorder.stop();
    return (path == null ? null : File(path), mlResult);
  }

  /// Lepas kamera lokal supaya LiveKit (flutter_webrtc) bisa ambil alih akses
  /// eksklusif hardware kamera — dua plugin kamera TIDAK bisa berbagi sesi
  /// kamera yang sama di kebanyakan device Android. Dipanggil sekali saat
  /// "Go Live" pertama kali diaktifkan; kamera TIDAK diambil alih lagi untuk
  /// sisa sesi (menghindari race re-acquire setelah LiveKit melepasnya), jadi
  /// preview lokal & on-device ML (TASK-D2) berhenti permanen begitu live
  /// dimulai — audio tetap direkam terus lewat _recorder yang independen.
  Future<void> releaseCameraForLiveKit() async {
    if (ml.isRunning) await ml.stop();
    await camera?.dispose();
    camera = null;
    _cameraAvailable = false;
  }

  Future<void> dispose() async {
    if (await _recorder.isRecording()) await _recorder.cancel();
    if (ml.isRunning) await ml.stop();
    await _recorder.dispose();
    await camera?.dispose();
  }
}
