import 'dart:async';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../core/config/livekit_config.dart';
import '../../core/theme/colors.dart';
import '../../data/live_repository.dart';

/// TASK-G2 — join sesungguhnya sebagai viewer lewat LiveKit. Kirim
/// pertanyaan sungguhan (bukan simulasi) yang muncul di layar Q&A host
/// (lihat QnaScreen.realQuestions & LiveSimulationScreen._realQuestions).
class WatchLiveScreen extends StatefulWidget {
  const WatchLiveScreen({super.key, required this.room});

  /// Baris dari LiveRepository.listLiveRooms().
  final Map<String, dynamic> room;

  @override
  State<WatchLiveScreen> createState() => _WatchLiveScreenState();
}

class _WatchLiveScreenState extends State<WatchLiveScreen> {
  final _liveRepo = LiveRepository();
  final _questionController = TextEditingController();
  Room? _room;
  bool _connecting = true;
  bool _sending = false;
  String? _error;
  bool _viewerCounted = false;

  String get _roomId => widget.room['id'] as String;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  Future<void> _connect() async {
    try {
      final tokenData = await _liveRepo.getLiveToken(roomId: _roomId, role: 'viewer');
      final room = Room(roomOptions: const RoomOptions(adaptiveStream: true));
      await room.connect(LiveKitConfig.wsUrl, tokenData['token'] as String);
      if (!mounted) {
        await room.disconnect();
        return;
      }
      setState(() {
        _room = room;
        _connecting = false;
      });
      _viewerCounted = true;
      unawaited(_liveRepo.incrementViewerCount(_roomId, 1));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _connecting = false;
      });
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    unawaited(_room?.disconnect());
    if (_viewerCounted) unawaited(_liveRepo.incrementViewerCount(_roomId, -1));
    super.dispose();
  }

  Future<void> _sendQuestion() async {
    final text = _questionController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _liveRepo.sendQuestion(roomId: _roomId, text: text);
      _questionController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pertanyaan terkirim ke host')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  VideoTrack? get _hostVideoTrack {
    final room = _room;
    if (room == null || room.remoteParticipants.isEmpty) return null;
    final host = room.remoteParticipants.values.first;
    final pubs = host.videoTrackPublications;
    return pubs.isEmpty ? null : pubs.first.track;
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
                  else if (_hostVideoTrack != null)
                    VideoTrackRenderer(_hostVideoTrack!)
                  else
                    const Center(
                      child: Text('Menunggu video host...', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        (widget.room['nama_panggilan'] as String?) ?? 'Host',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Tanya sesuatu ke host...',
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
                      child: _sending
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    ),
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
