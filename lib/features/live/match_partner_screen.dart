import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/widgets/mascot.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/live_repository.dart';
import 'duet_session_screen.dart';

/// TASK-G3 — cari partner random berdasarkan Speaking DNA (PRD #3).
class MatchPartnerScreen extends StatefulWidget {
  const MatchPartnerScreen({super.key});

  @override
  State<MatchPartnerScreen> createState() => _MatchPartnerScreenState();
}

class _MatchPartnerScreenState extends State<MatchPartnerScreen> {
  final _repo = LiveRepository();
  final _usernameCtrl = TextEditingController();
  StreamSubscription<Map<String, dynamic>?>? _sub;
  bool _searching = false;
  bool _inviting = false;
  String? _error;
  String? _inviteError;

  @override
  void initState() {
    super.initState();
    // Dengar match_queue kita SEJAK layar ini dibuka (bukan cuma pas klik
    // "Cari Partner") — supaya kalau teman undang kita duluan lewat
    // invitePartnerByUsername, kita otomatis ke-route ke sesi duet tanpa
    // perlu ikut antre random dulu.
    _sub = _repo.watchMyQueueRow().listen((row) {
      if (row != null && row['status'] == 'matched') {
        _sub?.cancel();
        _navigateToDuet(row);
      }
    });
  }

  Future<void> _startSearch() async {
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final result = await _repo.joinMatchQueue();
      if (result['matched'] == true) {
        _navigateToDuet(result);
      }
      // Kalau belum matched, listener dari initState (sudah aktif) yang
      // akan menangkap begitu match_queue kita berubah jadi 'matched'.
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = '$e';
      });
    }
  }

  Future<void> _inviteByUsername() async {
    final username = _usernameCtrl.text.trim();
    if (username.isEmpty) return;
    setState(() {
      _inviting = true;
      _inviteError = null;
    });
    try {
      final result = await _repo.invitePartnerByUsername(username);
      _navigateToDuet(result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _inviteError = _friendlyInviteError(e));
    } finally {
      if (mounted) setState(() => _inviting = false);
    }
  }

  String _friendlyInviteError(Object e) {
    final msg = e.toString();
    if (msg.contains('Username tidak ditemukan')) return 'Username tidak ditemukan';
    if (msg.contains('mengundang diri sendiri')) return 'Tidak bisa mengundang diri sendiri';
    if (msg.contains('memblokir') || msg.contains('mengundang pengguna ini')) return 'Tidak bisa mengundang pengguna ini';
    if (msg.contains('di bawah 18 tahun')) return 'Akun di bawah 18 tahun tidak bisa Match Partner';
    return 'Gagal mengundang: $msg';
  }

  void _navigateToDuet(Map<String, dynamic> data) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => DuetSessionScreen(
          roomId: data['room_id'] as String,
          sessionId: data['session_id'] as String,
          partnerId: data['partner_id'] as String,
          partnerNama: data['partner_nama'] as String? ?? 'Partner',
          goesFirst: data['goes_first'] as bool? ?? false,
        ),
      ),
    );
  }

  Future<void> _cancelSearch() async {
    // _sub SENGAJA tidak di-cancel di sini — tetap dengar match_queue kita
    // (initState) supaya undangan langsung dari teman lewat username masih
    // bisa masuk walau random search dibatalkan.
    try {
      await _repo.leaveMatchQueue();
    } catch (_) {
      // Best-effort — tidak fatal kalau baris antrean sudah tidak ada.
    }
    if (mounted) setState(() => _searching = false);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _usernameCtrl.dispose();
    if (_searching) {
      // Best-effort, fire-and-forget — widget sudah dibuang, tidak bisa await.
      unawaited(_repo.leaveMatchQueue());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: AppColors.card, shape: BoxShape.circle, border: Border.all(color: AppColors.border)),
                      child: const Icon(Icons.arrow_back_rounded, size: 16, color: AppColors.deep),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Match Partner', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.deep)),
                ],
              ),
              const Spacer(),
              if (_searching) ...[
                const SizedBox(
                  width: 56,
                  height: 56,
                  child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.purple),
                ),
                const SizedBox(height: 20),
                const Text('Mencari partner...', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.deep)),
                const SizedBox(height: 8),
                const Text(
                  'Kami cocokkan kamu dengan pengguna lain yang levelnya mirip (Speaking DNA).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                ),
              ] else ...[
                const Mascot(size: 90),
                const SizedBox(height: 20),
                const Text('Latihan Duet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.deep)),
                const SizedBox(height: 8),
                const Text(
                  'Ketemu partner random sesuai Speaking DNA-mu — gantian presentasi, saling jadi audiens.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFFE5484D))),
                ],
                const SizedBox(height: 28),
                Row(
                  children: [
                    const Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('atau', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                    ),
                    const Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Undang teman lewat username',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.deep),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usernameCtrl,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _inviting ? null : _inviteByUsername(),
                        decoration: InputDecoration(
                          hintText: 'username teman',
                          hintStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.border, width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.border, width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 44,
                      child: PressableButton(
                        onPressed: _inviting ? null : _inviteByUsername,
                        disabled: _inviting,
                        child: _inviting
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Undang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                      ),
                    ),
                  ],
                ),
                if (_inviteError != null) ...[
                  const SizedBox(height: 10),
                  Text(_inviteError!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFFE5484D))),
                ],
              ],
              const Spacer(),
              PressableButton(
                onPressed: _searching ? _cancelSearch : _startSearch,
                color: _searching ? AppColors.muted : AppColors.primary,
                shadowColor: _searching ? const Color(0xFF6E6478) : AppColors.primaryDark,
                child: Text(
                  _searching ? 'Batalkan' : 'Cari Partner',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
