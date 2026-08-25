import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_mesh_detection/google_mlkit_face_mesh_detection.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Hasil akumulasi satu sesi — dikirim sebagai `on_device_metrics` ke
/// `analyze-session` (lihat api-contract.yaml). Field null kalau detector
/// gagal/tidak pernah jalan (mis. kamera tidak tersedia) — TIDAK dipaksa
/// jadi 0, supaya server tidak menilai "0% eye contact" padahal sebenarnya
/// tidak terukur sama sekali.
class OnDeviceMlResult {
  const OnDeviceMlResult({this.eyeContactPct, this.gestureCount});
  final double? eyeContactPct;
  final int? gestureCount;

  Map<String, dynamic> toJson() => {
        'eye_contact_pct': eyeContactPct,
        'gesture_count': gestureCount,
      };
}

/// TASK-D2: gaze (proxy "menghadap kamera") + gesture, dihitung on-device dari
/// stream frame `CameraController` yang sama dipakai preview — TIDAK ada
/// `startImageStream` kedua. Video mentah tidak pernah diupload (ARCHITECTURE.md);
/// controller ini cuma menghasilkan angka ringkas.
///
/// Throttle: hanya proses 1 frame dalam-penerbangan sekaligus (flag `_busy`),
/// jadi kecepatan efektif otomatis menyesuaikan kecepatan inferensi device
/// (umumnya jatuh ke ~5-10fps di device kelas menengah, sesuai target
/// ARCHITECTURE.md 7.1) tanpa perlu isolate terpisah — kerja berat ML Kit
/// sendiri sudah di native thread, bukan di Dart UI isolate.
///
/// Catatan akurasi: `google_mlkit_face_mesh_detection` cuma expose 468 titik
/// dasar (tanpa refinement iris terpisah), beda dari "478 landmark + iris"
/// yang disebut ARCHITECTURE.md untuk MediaPipe asli. Jadi `eyeContactPct` di
/// sini adalah proxy "wajah menghadap kamera" (simetri jarak mata-ke-hidung),
/// bukan true gaze-tracking dari posisi iris. Placeholder yang wajar sampai
/// ada kebutuhan produk untuk akurasi lebih tinggi — bukan bug.
class OnDeviceMlController {
  PoseDetector? _poseDetector;
  FaceMeshDetector? _faceMeshDetector;
  CameraController? _camera;
  bool _busy = false;
  bool _running = false;

  int _faceFrames = 0;
  int _eyeContactFrames = 0;
  int _gestureCount = 0;
  bool _inGesture = false;
  PoseLandmark? _lastLeftWrist;
  PoseLandmark? _lastRightWrist;

  // Dicatat terpisah dari _running (yang di-reset di stop()) supaya stop()
  // masih tahu detector mana yang benar-benar sempat jalan, demi bedakan
  // "0 sungguhan" vs "tidak pernah terukur" (lihat komentar OnDeviceMlResult).
  bool _poseReady = false;
  bool _faceMeshReady = false;

  bool get isRunning => _running;

  Future<void> start(CameraController camera) async {
    if (_running) return;
    if (!camera.value.isInitialized) return;

    _camera = camera;
    _faceFrames = 0;
    _eyeContactFrames = 0;
    _gestureCount = 0;
    _inGesture = false;
    _lastLeftWrist = null;
    _lastRightWrist = null;
    _poseReady = false;
    _faceMeshReady = false;

    try {
      _poseDetector = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));
      _poseReady = true;
    } catch (_) {
      _poseDetector = null;
    }
    try {
      _faceMeshDetector = FaceMeshDetector(option: FaceMeshDetectorOptions.faceMesh);
      _faceMeshReady = true;
    } catch (_) {
      _faceMeshDetector = null;
    }
    if (_poseDetector == null && _faceMeshDetector == null) return;

    final rotation = InputImageRotationValue.fromRawValue(camera.description.sensorOrientation) ??
        InputImageRotation.rotation0deg;

    try {
      await camera.startImageStream((image) {
        if (!_running || _busy) return;
        _busy = true;
        unawaited(_processFrame(image, rotation).whenComplete(() => _busy = false));
      });
      _running = true;
    } catch (_) {
      // Device/emulator tidak dukung image stream bersamaan preview — sesi
      // tetap lanjut tanpa metrik on-device, bukan gagal total.
      _running = false;
      _poseReady = false;
      _faceMeshReady = false;
    }
  }

  Future<void> _processFrame(CameraImage image, InputImageRotation rotation) async {
    final inputImage = _toInputImage(image, rotation);
    if (inputImage == null) return;

    if (_poseDetector != null) {
      try {
        final poses = await _poseDetector!.processImage(inputImage);
        if (poses.isNotEmpty) _updateGesture(poses.first);
      } catch (_) {
        // Lewati frame ini, jangan hentikan seluruh sesi karena satu frame gagal.
      }
    }
    if (_faceMeshDetector != null) {
      try {
        final meshes = await _faceMeshDetector!.processImage(inputImage);
        if (meshes.isNotEmpty) {
          _faceFrames++;
          if (_isFacingCamera(meshes.first)) _eyeContactFrames++;
        }
      } catch (_) {
        // Sama seperti di atas.
      }
    }
  }

  InputImage? _toInputImage(CameraImage image, InputImageRotation rotation) {
    final group = image.format.group;
    final InputImageFormat format;
    if (group == ImageFormatGroup.nv21) {
      format = InputImageFormat.nv21;
    } else if (group == ImageFormatGroup.bgra8888) {
      format = InputImageFormat.bgra8888;
    } else {
      // Format tak didukung ML Kit langsung (mis. yuv420 mentah tanpa
      // konversi) — lewati frame ini daripada kirim data yang salah.
      return null;
    }
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  void _updateGesture(Pose pose) {
    const movementThreshold = 40.0; // pixel — ambang kasar, di-tuning nanti pakai data pemakaian asli.
    final left = pose.landmarks[PoseLandmarkType.leftWrist];
    final right = pose.landmarks[PoseLandmarkType.rightWrist];

    bool moved = false;
    if (left != null && _lastLeftWrist != null) {
      if (_distance(left.x, left.y, _lastLeftWrist!.x, _lastLeftWrist!.y) > movementThreshold) moved = true;
    }
    if (right != null && _lastRightWrist != null) {
      if (_distance(right.x, right.y, _lastRightWrist!.x, _lastRightWrist!.y) > movementThreshold) moved = true;
    }

    // Hitung tepi-naik gerakan (diam -> gerak), bukan tiap frame yang
    // bergerak — supaya satu gestur panjang tidak dihitung berkali-kali.
    if (moved && !_inGesture) {
      _gestureCount++;
      _inGesture = true;
    } else if (!moved) {
      _inGesture = false;
    }
    if (left != null) _lastLeftWrist = left;
    if (right != null) _lastRightWrist = right;
  }

  double _distance(double x1, double y1, double x2, double y2) => math.sqrt(math.pow(x2 - x1, 2) + math.pow(y2 - y1, 2));

  bool _isFacingCamera(FaceMesh mesh) {
    final leftEye = mesh.contours[FaceMeshContourType.leftEye];
    final rightEye = mesh.contours[FaceMeshContourType.rightEye];
    final noseBridge = mesh.contours[FaceMeshContourType.noseBridge];
    if (leftEye == null || leftEye.isEmpty || rightEye == null || rightEye.isEmpty || noseBridge == null || noseBridge.isEmpty) {
      return false;
    }
    final leftCenter = _centroidX(leftEye);
    final rightCenter = _centroidX(rightEye);
    final noseCenter = _centroidX(noseBridge);
    final dLeft = (leftCenter - noseCenter).abs();
    final dRight = (rightCenter - noseCenter).abs();
    if (dLeft == 0 || dRight == 0) return false;
    final ratio = math.min(dLeft, dRight) / math.max(dLeft, dRight);
    // Simetri tinggi (mendekati 1) = wajah lurus menghadap kamera. Ambang
    // 0.72 adalah starting point yang wajar, bukan angka final — tandai
    // sebagai placeholder yang akan di-tuning pakai data pemakaian asli
    // (pola yang sama seperti bobot SpeakScore di TASK-H1).
    return ratio > 0.72;
  }

  double _centroidX(List<FaceMeshPoint> points) {
    var sum = 0.0;
    for (final p in points) {
      sum += p.x;
    }
    return sum / points.length;
  }

  /// Hentikan stream + tutup detector, kembalikan hasil akumulasi. Aman
  /// dipanggil walau [start] tidak pernah berhasil (mis. kamera tidak ada).
  Future<OnDeviceMlResult> stop() async {
    _running = false;
    try {
      if (_camera != null && _camera!.value.isStreamingImages) {
        await _camera!.stopImageStream();
      }
    } catch (_) {
      // Controller kemungkinan sudah di-dispose duluan — abaikan.
    }
    await _poseDetector?.close();
    await _faceMeshDetector?.close();
    _poseDetector = null;
    _faceMeshDetector = null;

    return OnDeviceMlResult(
      eyeContactPct: _faceMeshReady && _faceFrames > 0 ? (_eyeContactFrames / _faceFrames) * 100 : null,
      gestureCount: _poseReady ? _gestureCount : null,
    );
  }
}

/// Platform mana yang dukung ML Kit langsung tanpa konversi manual —
/// dipakai [RecordingController] saat set up `CameraController`.
ImageFormatGroup preferredMlImageFormatGroup() {
  if (Platform.isIOS) return ImageFormatGroup.bgra8888;
  return ImageFormatGroup.nv21;
}
