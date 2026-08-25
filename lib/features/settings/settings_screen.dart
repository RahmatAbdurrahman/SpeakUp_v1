import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/auth_repository.dart';
import '../../data/profile_repository.dart';
import 'manage_recordings_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _auth = AuthRepository();
  final _profileRepo = ProfileRepository();
  bool _busy = false;
  bool? _remindersEnabled;
  String? _username;

  @override
  void initState() {
    super.initState();
    _profileRepo.getProfile().then((profile) {
      if (mounted) {
        setState(() {
          _remindersEnabled = profile?['streak_reminders_enabled'] as bool? ?? true;
          _username = profile?['username'] as String?;
        });
      }
    });
  }

  void _copyUsername() {
    if (_username == null) return;
    Clipboard.setData(ClipboardData(text: _username!));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Username disalin')));
  }

  Future<void> _toggleReminders(bool value) async {
    setState(() => _remindersEnabled = value);
    try {
      await _profileRepo.setStreakRemindersEnabled(value);
    } catch (e) {
      if (!mounted) return;
      setState(() => _remindersEnabled = !value);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  /// Restart seluruh widget tree dari SpeakUpApp — SplashScreen ->
  /// _resolveInitialRoute otomatis lempar ke Welcome karena sesi sudah tidak
  /// ada, tanpa duplikasi logic routing yang sudah ada di app.dart.
  void _restartToWelcome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SpeakUpApp()),
      (route) => false,
    );
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _auth.signOut();
    if (!mounted) return;
    _restartToWelcome();
  }

  Future<void> _deleteAccountFlow() async {
    final confirmedIntent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus akun?'),
        content: const Text(
          'Semua data profil, riwayat sesi, skor, dan rekaman akan dihapus permanen. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lanjutkan', style: TextStyle(color: Color(0xFFE5484D))),
          ),
        ],
      ),
    );
    if (!mounted || confirmedIntent != true) return;

    final typed = await _typeToConfirmDialog();
    if (!mounted || typed != true) return;

    setState(() => _busy = true);
    try {
      await _auth.deleteAccount();
      if (!mounted) return;
      _restartToWelcome();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun berhasil dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus akun: $e')));
    }
  }

  /// Ketik-untuk-konfirmasi — standar utk aksi destruktif permanen, mencegah
  /// tap tidak sengaja pada tindakan yang tidak bisa dibatalkan.
  Future<bool?> _typeToConfirmDialog() {
    final controller = TextEditingController();
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final canConfirm = controller.text.trim().toUpperCase() == 'HAPUS';
          return AlertDialog(
            title: const Text('Ketik HAPUS untuk konfirmasi'),
            content: TextField(
              controller: controller,
              autofocus: true,
              onChanged: (_) => setDialogState(() {}),
              decoration: const InputDecoration(hintText: 'HAPUS'),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
              TextButton(
                onPressed: canConfirm ? () => Navigator.pop(dialogContext, true) : null,
                child: const Text('Hapus Akun Saya', style: TextStyle(color: Color(0xFFE5484D))),
              ),
            ],
          );
        },
      ),
    );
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
              TopBar(title: 'Pengaturan', onBack: () => Navigator.of(context).pop()),
              // Username buat dibagikan ke teman — dipakai fitur "Undang teman
              // lewat username" di Match Partner (invite_partner_by_username).
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: AppColors.purple, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.badge_rounded, size: 18, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Username kamu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted)),
                          Text(
                            _username ?? '...',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.deep),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.muted),
                      onPressed: _username == null ? null : _copyUsername,
                    ),
                  ],
                ),
              ),
              ListRow(
                icon: Icons.mic_rounded,
                iconBg: AppColors.mint,
                title: 'Kelola Rekaman',
                subtitle: 'Retensi audio, simpan atau hapus manual',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManageRecordingsScreen())),
              ),
              // TASK-H4 acceptance criteria: "User bisa matikan reminder ini di Pengaturan".
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.local_fire_department_rounded, size: 18, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Reminder Streak', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.deep)),
                    ),
                    Switch(
                      value: _remindersEnabled ?? true,
                      activeThumbColor: AppColors.primary,
                      onChanged: _remindersEnabled == null ? null : _toggleReminders,
                    ),
                  ],
                ),
              ),
              ListRow(
                icon: Icons.logout_rounded,
                iconBg: AppColors.muted,
                title: 'Keluar',
                onTap: _busy ? null : _signOut,
              ),
              const SizedBox(height: 24),
              const Text('Zona Berbahaya', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFFE5484D))),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFFFE9E9), borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Menghapus akun akan menghilangkan semua data kamu secara permanen, termasuk riwayat sesi dan rekaman.',
                      style: TextStyle(fontSize: 12, color: AppColors.deep, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    PressableButton(
                      color: const Color(0xFFE5484D),
                      shadowColor: const Color(0xFFB33A3E),
                      disabled: _busy,
                      onPressed: _deleteAccountFlow,
                      child: _busy
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Hapus Akun', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
