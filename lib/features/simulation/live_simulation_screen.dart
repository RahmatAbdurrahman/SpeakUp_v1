import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import '../../core/config/livekit_config.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/environment_3d_view.dart';
import '../../core/widgets/live_dot.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/live_repository.dart';
import '../../data/on_device_ml_controller.dart';
import '../../data/recording_controller.dart';
import '../../data/simulation_repository.dart';
import '../edge_cases/partial_screen.dart';
import '../shell/categories.dart';
import 'qna_screen.dart';

class LiveSimulationScreen extends StatefulWidget {
  const LiveSimulationScreen({
    super.key,
    required this.category,
    required this.isDaily,
    required this.controller,
    this.simulationId,
    this.notes,
  });

  final SimCategory? category;
  final bool isDaily;
  final RecordingController controller;

  /// Null untuk kategori Spontan (Daily) — `simulations` row dibuat di sini.
  /// Terisi untuk Kelas/Lomba/Interview (dibuat sejak UploadScreen).
  final String? simulationId;

  /// Kelas/Lomba saja — `generated_notes` (atau isian manual dari
  /// ManualMaterialScreen) supaya tetap "kelihatan selama simulasi" sesuai
  /// TASK-E2. Selalu null untuk Interview (candidate_context tidak boleh
  /// dibaca user, lihat ARCHITECTURE.md) dan untuk Spontan.
  final String? notes;

  @override
  State<LiveSimulationScreen> createState() => _LiveSimulationScreenState();
}

class _LiveSimulationScreenState extends State<LiveSimulationScreen> with WidgetsBindingObserver {
  final _repo = SimulationRepository();
  final _liveRepo = LiveRepository();
  bool _goLive = false;
  bool _connectingLive = false;
  int _viewers = 0;
  String? _roomId;
  Room? _liveKitRoom;
  StreamSubscription<int>? _viewerSub;
  StreamSubscription<List<Map<String, dynamic>>>? _questionSub;
  final List<String> _realQuestions = [];
  Timer? _clock;
  int _seconds = 0;
  bool _ready = false;
  bool _finishing = false;
  bool _notesOpen = false;
  String? _error;
  late String _sessionId;

  // Topik sesi Spontan (isDaily) — beda dari widget.notes (Kelas/Lomba) yang
  // datang dari materi upload. Di sini di-generate Gemini lewat
  // generate-live-questions kategori 'spontan' begitu sesi dibuat, supaya
  // user tahu apa yang harus dibahas (sebelumnya cuma string placeholder
  // yang salah kondisi render — lihat _buildStage).
  String? _topic;
  bool _loadingTopic = false;

  // TASK-H2: sesi terinterupsi (background/sinyal putus). _interrupted
  // di-set SYNCHRONOUS sebagai baris pertama _triggerInterruption supaya
  // dua sumber trigger (lifecycle + connectivity) yang datang nyaris
  // bersamaan tidak dobel-finalize.
  bool _interrupted = false;
  bool _appInForeground = true;
  (File?, OnDeviceMlResult)? _partialResult;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      if (results.contains(ConnectivityResult.none)) _triggerInterruption();
    });
    _startSession();
  }

  Future<void> _startSession() async {
    try {
      final simulationId = widget.simulationId ?? await _repo.createSimulation('spontan');
      _sessionId = await _repo.startSession(simulationId);
      await widget.controller.startRealRecording(_sessionId);
      if (!mounted) return;
      setState(() => _ready = true);
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
      if (widget.isDaily) unawaited(_loadTopic());
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal memulai sesi: $e');
    }
  }

  /// Generate topik spontan — best-effort, gagal generate TIDAK boleh
  /// memblokir/menghentikan sesi yang sudah berjalan (sama seperti fallback
  /// pertanyaan AI di QnaScreen).
  Future<void> _loadTopic() async {
    setState(() => _loadingTopic = true);
    try {
      final questions = await _liveRepo.requestLiveQuestions(sessionId: _sessionId, kategori: 'spontan');
      if (!mounted) return;
      setState(() {
        _topic = questions.isNotEmpty ? questions.first : null;
        _loadingTopic = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingTopic = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _appInForeground = false;
      _triggerInterruption();
    } else if (state == AppLifecycleState.resumed) {
      _appInForeground = true;
      if (_interrupted && _partialResult != null) _navigateToPartial();
    }
  }

  /// Dipicu app di-background ATAU koneksi hilang selagi sesi aktif. Hentikan
  /// timer, putus stream ML, finalisasi rekaman parsial (spec 11.4/TASK-H2).
  /// Kalau app sedang di-background, navigasi ke PartialScreen ditunda
  /// sampai `resumed` (tidak ada gunanya push route selagi UI tidak terlihat).
  Future<void> _triggerInterruption() async {
    if (_interrupted || _finishing || !_ready) return;
    _interrupted = true;
    _clock?.cancel();
    final result = await widget.controller.finishRealRecording();
    await widget.controller.dispose();
    await _endRoomIfLive();
    _partialResult = result;
    if (_appInForeground) _navigateToPartial();
  }

  Future<void> _endRoomIfLive() async {
    await _viewerSub?.cancel();
    await _questionSub?.cancel();
    try {
      await _liveKitRoom?.disconnect();
    } catch (_) {
      // Best-effort — sesi tetap harus lanjut ke feedback/partial walau ini gagal.
    }
    _liveKitRoom = null;
    if (_roomId != null) {
      try {
        await _liveRepo.endRoom(_roomId!);
      } catch (_) {
        // Best-effort — sesi tetap harus lanjut ke feedback/partial walau ini gagal.
      }
    }
  }

  void _navigateToPartial() {
    if (!mounted) return;
    final (file, mlResult) = _partialResult!;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PartialScreen(
          sessionId: _sessionId,
          kategori: widget.category?.key ?? 'spontan',
          audioFile: file,
          durationSeconds: _seconds,
          onDeviceMetrics: mlResult,
          isDaily: widget.isDaily,
          category: widget.category,
          simulationId: widget.simulationId,
          notes: widget.notes,
        ),
      ),
    );
  }

  /// TASK-G2: toggle eksplisit "Go Live" — room dibuat privat-by-default oleh
  /// LiveRepository.createRoom, baru jadi 'live' (bisa dilihat & di-join user
  /// lain di tab Live) begitu toggle ini di-ON (PRD #1).
  ///
  /// Koneksi LiveKit dibuat SEKALI (saat pertama kali ON) — publish kamera
  /// (`camera` package dilepas dulu, lihat RecordingController.releaseCameraForLiveKit,
  /// dua plugin kamera tidak bisa berbagi hardware sekaligus) + mic. Toggle
  /// berikutnya (ON/OFF) cuma enable/disable track di koneksi yang sama
  /// (lebih cepat daripada reconnect, dan viewer yang mungkin masih nyantol
  /// otomatis berhenti dapat frame baru). Room LiveKit benar-benar diputus
  /// hanya saat sesi selesai/terinterupsi (_endRoomIfLive).
  Future<void> _toggleLive(bool v) async {
    if (_connectingLive) return;
    final previous = _goLive;
    setState(() {
      _goLive = v;
      _connectingLive = true;
    });
    try {
      _roomId ??= await _liveRepo.createRoom(_sessionId);
      await _liveRepo.setLive(_roomId!, v);

      if (v) {
        if (_liveKitRoom == null) {
          final tokenData = await _liveRepo.getLiveToken(roomId: _roomId!, role: 'broadcaster');
          await widget.controller.releaseCameraForLiveKit();
          final room = Room(roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true));
          await room.connect(LiveKitConfig.wsUrl, tokenData['token'] as String);
          try {
            await room.localParticipant!.setCameraEnabled(true);
          } catch (_) {
            // Kamera mungkin tidak tersedia (emulator/simulator) — audio tetap publish.
          }
          await room.localParticipant!.setMicrophoneEnabled(true);
          if (!mounted) {
            await room.disconnect();
            return;
          }
          _liveKitRoom = room;
        } else {
          try {
            await _liveKitRoom!.localParticipant!.setCameraEnabled(true);
          } catch (_) {
            // Sama seperti di atas.
          }
          await _liveKitRoom!.localParticipant!.setMicrophoneEnabled(true);
        }
        _viewerSub?.cancel();
        _viewerSub = _liveRepo.watchViewerCount(_roomId!).listen((count) {
          if (mounted) setState(() => _viewers = count);
        });
        _questionSub?.cancel();
        _questionSub = _liveRepo.watchQuestions(_roomId!).listen((rows) {
          _realQuestions
            ..clear()
            ..addAll(rows.map((r) => r['pertanyaan'] as String));
        });
      } else {
        try {
          await _liveKitRoom?.localParticipant?.setCameraEnabled(false);
        } catch (_) {
          // Track mungkin belum pernah aktif — aman diabaikan.
        }
        await _liveKitRoom?.localParticipant?.setMicrophoneEnabled(false);
        await _viewerSub?.cancel();
        await _questionSub?.cancel();
        if (mounted) setState(() => _viewers = 0);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _goLive = previous);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal ubah status live: $e')));
    } finally {
      if (mounted) setState(() => _connectingLive = false);
    }
  }

  VideoTrack? get _localLiveKitVideoTrack {
    final room = _liveKitRoom;
    if (room == null || room.localParticipant == null) return null;
    final pubs = room.localParticipant!.videoTrackPublications;
    return pubs.isEmpty ? null : pubs.first.track;
  }

  Future<void> _finish() async {
    if (_finishing || _interrupted) return;
    setState(() => _finishing = true);
    _clock?.cancel();
    final duration = _seconds;
    final kategori = widget.category?.key ?? 'spontan';
    final (file, mlResult) = await widget.controller.finishRealRecording();
    await widget.controller.dispose();
    await _endRoomIfLive();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => QnaScreen(
          sessionId: _sessionId,
          kategori: kategori,
          audioFile: file,
          durationSeconds: duration,
          onDeviceMetrics: mlResult,
          realQuestions: List.of(_realQuestions),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    _viewerSub?.cancel();
    _questionSub?.cancel();
    _clock?.cancel();
    // Jaring pengaman — jalur normal (_finish/_triggerInterruption) sudah
    // memutus lewat _endRoomIfLive sebelum navigasi, ini cuma buat kasus
    // widget dibuang tanpa lewat jalur itu (mis. pop paksa).
    unawaited(_liveKitRoom?.disconnect());
    super.dispose();
  }

  /// Lapisan utama panggung. Spontan (isDaily) TIDAK punya environment 3D
  /// (PRD.md Bagian 4) — kamera sendiri tetap full-screen seperti sebelumnya.
  /// Kelas/Lomba/Interview sekarang environment 3D (TASK-D3) yang jadi
  /// tampilan utama; kamera sendiri pindah jadi PIP kecil lewat
  /// [_buildCameraPip] — user seharusnya "melihat" audiens/ruangan, bukan
  /// wajah sendiri, selama simulasi.
  Widget _buildStage() {
    if (widget.isDaily) {
      if (_localLiveKitVideoTrack != null) return Center(child: VideoTrackRenderer(_localLiveKitVideoTrack!));
      if (widget.controller.hasCameraPreview) return Center(child: CameraPreview(widget.controller.camera!));
      return Center(
        child: Icon(Icons.videocam_off_rounded, size: 40, color: Colors.white.withValues(alpha: 0.4)),
      );
    }
    return Environment3DView(
      kategori: widget.category!.key,
      envLabel: widget.category!.envLabel,
      icon: widget.category!.icon,
      tint: widget.category!.fg,
    );
  }

  /// Overlay topik Spontan — SELALU di atas kamera (bukan pengganti kamera
  /// seperti sebelumnya), supaya user tetap tahu apa yang harus dibahas
  /// walau kamera aktif normal.
  Widget? _buildTopicBanner() {
    if (!widget.isDaily) return null;
    if (!_loadingTopic && _topic == null) return null;
    return Positioned(
      top: 56,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(16)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.auto_awesome_rounded, size: 16, color: Colors.white.withValues(alpha: 0.85)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Topik hari ini', style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.65), fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  _loadingTopic
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          '"$_topic"',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white, height: 1.3),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _buildCameraPip() {
    if (widget.isDaily) return null; // kamera sudah full-screen di _buildStage
    final liveTrack = _localLiveKitVideoTrack;
    if (liveTrack == null && !widget.controller.hasCameraPreview) return null;
    return Positioned(
      top: 56,
      right: 16,
      child: Container(
        width: 90,
        height: 130,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white24)),
        child: liveTrack != null ? VideoTrackRenderer(liveTrack) : CameraPreview(widget.controller.camera!),
      ),
    );
  }

  String get _timeLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.deep)),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: AppColors.deep,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildStage(),
                    ?_buildCameraPip(),
                    ?_buildTopicBanner(),
                    Positioned(
                      top: 16,
                      left: 16,
                      child: _Pill(child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const LiveDot(size: 7),
                        const SizedBox(width: 6),
                        Text(_timeLabel, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.white)),
                      ])),
                    ),
                    if (!widget.isDaily)
                      Positioned(
                        top: 16,
                        right: 16,
                        child: _Pill(child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.visibility_rounded, size: 12, color: Colors.white),
                          const SizedBox(width: 6),
                          Text('${_goLive ? _viewers : 0}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.white)),
                        ])),
                      ),
                    Positioned(
                      bottom: 16,
                      right: 16,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), shape: BoxShape.circle),
                        child: const Icon(Icons.mic_rounded, size: 16, color: AppColors.primary),
                      ),
                    ),
                    if (widget.notes != null && widget.notes!.isNotEmpty)
                      Positioned(
                        bottom: 16,
                        left: 16,
                        child: GestureDetector(
                          onTap: () => setState(() => _notesOpen = !_notesOpen),
                          child: _Pill(
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(_notesOpen ? Icons.close_rounded : Icons.description_rounded, size: 14, color: Colors.white),
                              const SizedBox(width: 6),
                              const Text('Notes', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.white)),
                            ]),
                          ),
                        ),
                      ),
                    // Contekan ringan — "kelihatan selama simulasi" (TASK-E2),
                    // tap-to-glance biar nggak nutupin kamera terus-terusan.
                    if (widget.notes != null && widget.notes!.isNotEmpty)
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 64,
                        child: AnimatedSlide(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          offset: _notesOpen ? Offset.zero : const Offset(0, 0.15),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 220),
                            opacity: _notesOpen ? 1 : 0,
                            child: IgnorePointer(
                              ignoring: !_notesOpen,
                              child: Container(
                                constraints: const BoxConstraints(maxHeight: 220),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: SingleChildScrollView(
                                  child: Text(
                                    widget.notes!,
                                    style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Column(
                children: [
                  if (!widget.isDaily)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(children: [
                            Icon(Icons.podcasts_rounded, size: 16, color: _goLive ? AppColors.liveRed : AppColors.muted),
                            const SizedBox(width: 8),
                            Text(_goLive ? 'Sedang Live' : 'Privat (default)', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.deep)),
                          ]),
                          GestureDetector(
                            onTap: () => _toggleLive(!_goLive),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 42,
                              height: 24,
                              padding: const EdgeInsets.all(3),
                              alignment: _goLive ? Alignment.centerRight : Alignment.centerLeft,
                              decoration: BoxDecoration(color: _goLive ? AppColors.primary : AppColors.border, borderRadius: BorderRadius.circular(999)),
                              child: Container(width: 18, height: 18, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  PressableButton(
                    onPressed: _ready ? _finish : null,
                    disabled: !_ready || _finishing,
                    child: _finishing
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Selesai Bicara', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(999)),
      child: child,
    );
  }
}
