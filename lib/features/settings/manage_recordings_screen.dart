import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../data/simulation_repository.dart';
import '../shell/categories.dart';

/// PRD #8 — kelola retensi rekaman audio (auto-delete 90 hari kecuali
/// ditandai "simpan lebih lama", atau dihapus manual sekarang).
class ManageRecordingsScreen extends StatefulWidget {
  const ManageRecordingsScreen({super.key});

  @override
  State<ManageRecordingsScreen> createState() => _ManageRecordingsScreenState();
}

class _ManageRecordingsScreenState extends State<ManageRecordingsScreen> {
  final _repo = SimulationRepository();
  late Future<List<Map<String, dynamic>>> _future = _repo.sessionsWithAudio();

  void _refresh() => setState(() => _future = _repo.sessionsWithAudio());

  String _kategoriLabel(String key) {
    for (final c in categories) {
      if (c.key == key) return c.label;
    }
    return 'Spontan';
  }

  String _dateLabel(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  Future<void> _toggleKeep(String sessionId, bool value) async {
    try {
      await _repo.setKeepAudio(sessionId, value);
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  Future<void> _deleteNow(Map<String, dynamic> session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus rekaman ini?'),
        content: const Text('Audio akan dihapus permanen sekarang. Skor & feedback sesi ini tetap tersimpan, cuma audionya yang hilang.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await _repo.deleteAudioNow(session['id'] as String, session['audio_url'] as String);
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
    }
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
              TopBar(title: 'Kelola Rekaman', onBack: () => Navigator.of(context).pop()),
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text(
                  'Rekaman audio otomatis terhapus 90 hari setelah sesi, kecuali kamu tandai "Simpan lebih lama". Skor & feedback tetap tersimpan selamanya.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                ),
              ),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final sessions = snapshot.data!;
                    if (sessions.isEmpty) {
                      return const Center(
                        child: Text('Belum ada rekaman audio tersimpan.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      );
                    }
                    return ListView.builder(
                      itemCount: sessions.length,
                      itemBuilder: (context, i) {
                        final s = sessions[i];
                        final kategori = (s['simulations'] as Map?)?['kategori'] as String? ?? 'spontan';
                        final keep = s['keep_audio'] as bool? ?? false;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_kategoriLabel(kategori), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.deep)),
                                        Text(_dateLabel(s['started_at'] as String), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _deleteNow(s),
                                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.liveRed),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Simpan lebih lama', style: TextStyle(fontSize: 12, color: AppColors.deep)),
                                  Switch(
                                    value: keep,
                                    activeThumbColor: AppColors.primary,
                                    onChanged: (v) => _toggleKeep(s['id'] as String, v),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
