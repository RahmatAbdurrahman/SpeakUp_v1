import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/config/livekit_config.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/auth_repository.dart';
import '../../data/live_repository.dart';
import '../../data/on_device_ml_controller.dart';
import '../../data/simulation_repository.dart';
import '../simulation/analyzing_screen.dart';
import '../simulation/feedback_screen.dart';

/// TASK-G5 — sesi duet Match Partner. Berbeda dari LiveSimulationScreen:
/// kedua peserta broadcaster SEJAK AWAL (ARCHITECTURE.md), jadi kamera lokal
/// (`camera` package) tidak pernah dipakai di sini sama sekali — LiveKit
/// langsung pegang kamera dari awal, tanpa fase prep/handoff. Audio untuk
/// Gemini direkam terus-menerus lewat `record` package selama sesi (baik
/// giliran bicara maupun jadi audiens) — penyederhanaan yang disengaja
/// dibanding start/stop per-giliran yang jauh lebih rumit & rawan race.
class DuetSessionScreen extends StatefulWidget {
  const DuetSessionScreen({
    super.key,
    required this.roomId,
    required this.sessionId,
    required this.partnerId,
    required this.partnerNama,
    required this.goesFirst,
  });

  final String roomId;
  final String sessionId;
  final String partnerId;
  final String partnerNama;
  final bool goesFirst;

  @override
  State<DuetSessionScreen> createState() => _DuetSessionScreenState();
}

class _DuetSessionScreenState extends State<DuetSessionScreen> {
  final _liveRepo = LiveRepository();
  final _simRepo = SimulationRepository();
  final _recorder = AudioRecorder();
  final _questionController = TextEditingController();
  final _myUid = AuthRepository().currentUser?.id;

  Room? _room;
  StreamSubscription<String?>? _presenterSub;
  String? _currentPresenterId;
  bool _connecting = true;
  bool _finishing = false;
  bool _sendingQuestion = false;
  String? _error;
  Timer? _clock;
  int _seconds = 0;

  bool get _isMyTurn => _currentPresenterId != null && _currentPresenterId == _myUid;

  @override
  void initState() {
    super.initState();
    _currentPresenterId = widget.goesFirst ? _myUid : widget.partnerId;
    _init();
  }

  Future<void> _init() async {
    try {
      final tokenData = await _liveRepo.getLiveToken(roomId: widget.roomId, role: 'broadcaster');
      final room = Room(roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true));
      await room.connect(LiveKitConfig.wsUrl, tokenData['token'] as String);
      try {
        await room.localParticipant!.setCameraEnabled(true);
      } catch (_) {
        // Device/emulator tanpa kamera fungsional — audio tetap publish.
      }
      await room.localParticipant!.setMicrophoneEnabled(true);

      final dir = await getTemporaryDirectory();
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: '${dir.path}/speakup_duet_${widget.sessionId}.m4a',
      );

      if (!mounted) {
        await room.disconnect();
        await _recorder.stop();
        return;
      }
      setState(() {
        _room = room;
        _connecting = false;
      });
      _presenterSub = _liveRepo.watchPresenter(widget.roomId).listen((presenterId) {
        if (mounted && presenterId != null) setState(() => _currentPresenterId = presenterId);
      });
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _connecting = false;
      });
    }
  }

  Future<void> _switchTurn() async {
    try {
      await _liveRepo.switchDuetTurn(roomId: widget.roomId, nextPresenterId: widget.partnerId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal ganti giliran: $e')));
    }
  }

  Future<void> _sendQuestion() async {
    final text = _questionController.text.trim();
    if (text.isEmpty || _sendingQuestion) return;
    setState(() => _sendingQuestion = true);
    try {
      await _liveRepo.sendQuestion(roomId: widget.roomId, text: text);
      _questionController.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal kirim: $e')));
    } finally {
      if (mounted) setState(() => _sendingQuestion = false);
    }
  }

  void _finish() {
    if (_finishing) return;
    setState(() => _finishing = true);
    _clock?.cancel();
    final duration = _seconds;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnalyzingScreen(
          label: 'Gemini lagi menganalisis sesi duet kamu...',
          task: () async {
            final path = await _recorder.stop();
            await _room?.disconnect();
            try {
              await _liveRepo.endRoom(widget.roomId);
            } catch (_) {
              // Best-effort — partner mungkin masih di room, tidak boleh gagalkan sesi sendiri.
            }
            if (path == null) throw Exception('Rekaman audio tidak tersedia');
            await _simRepo.uploadAudioAndAnalyze(
              sessionId: widget.sessionId,
              audioFile: File(path),
              durationRecordedSeconds: duration,
              // Kamera lokal (`camera` package) tidak pernah dipakai di layar
              // ini (lihat komentar kelas) — jadi tidak ada data on-device ML
              // sama sekali utk sesi duet, bukan bug.
              onDeviceMetrics: const OnDeviceMlResult(),
            );
            _resultFeedback = await _simRepo.generateFeedback(widget.sessionId);
          },
          onDone: (ctx) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(builder: (_) => FeedbackScreen(feedback: _resultFeedback!)),
          ),
          onError: (ctx, error) {
            Navigator.of(ctx).pop();
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Gagal menganalisis sesi: $error')));
          },
        ),
      ),
    );
  }

  Map<String, dynamic>? _resultFeedback;

  @override
  void dispose() {
    _presenterSub?.cancel();
    _clock?.cancel();
    _questionController.dispose();
    if (!_finishing) {
      unawaited(_recorder.isRecording().then((r) {
        if (r) _recorder.cancel();
      }));
      unawaited(_room?.disconnect());
    }
    unawaited(_recorder.dispose());
    super.dispose();
  }

  VideoTrack? get _partnerVideoTrack {
    final room = _room;
    if (room == null) return null;
    final participant = room.remoteParticipants[widget.partnerId];
    if (participant == null) return null;
    final pubs = participant.videoTrackPublications;
    return pubs.isEmpty ? null : pubs.first.track;
  }

  VideoTrack? get _myVideoTrack {
    final pubs = _room?.localParticipant?.videoTrackPublications;
    if (pubs == null || pubs.isEmpty) return null;
    return pubs.first.track;
  }

  String get _timeLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deep,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_connecting)
                    const Center(child: CircularProgressIndicator(color: Colors.white))
                  else if (_error != null)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 13)),
                      ),
                    )
                  else if (_partnerVideoTrack != null)
                    VideoTrackRenderer(_partnerVideoTrack!)
                  else
                    Center(
                      child: Text('Menunggu ${widget.partnerNama}...', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ),
                  if (_myVideoTrack != null)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        width: 90,
                        height: 130,
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white24)),
                        child: VideoTrackRenderer(_myVideoTrack!),
                      ),
                    ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: (_isMyTurn ? AppColors.mint : AppColors.purple).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _isMyTurn ? 'Giliranmu bicara' : 'Giliran ${widget.partnerNama}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(999)),
                      child: Text(_timeLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  if (_isMyTurn)
                    PressableButton(
                      color: AppColors.mint,
                      shadowColor: const Color(0xFF17886A),
                      onPressed: _connecting ? null : _switchTurn,
                      disabled: _connecting,
                      child: const Text('Selesai, Gantian', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _questionController,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Tanya ${widget.partnerNama}...',
                              hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.12),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _sendQuestion,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                            child: _sendingQuestion
                                ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 10),
                  PressableButton(
                    color: AppColors.muted,
                    shadowColor: const Color(0xFF6E6478),
                    onPressed: _connecting || _finishing ? null : _finish,
                    disabled: _connecting || _finishing,
                    child: const Text('Akhiri Sesi Duet', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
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
