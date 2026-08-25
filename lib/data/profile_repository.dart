import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../features/onboarding/onboarding_data.dart';
import 'supabase_client.dart';

class ProfileRepository {
  Future<Map<String, dynamic>?> getProfile() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return null;
    return await supabase.from('profiles').select().eq('id', uid).maybeSingle();
  }

  /// Simpan seluruh 13 jawaban onboarding ke `profiles` (TASK-A2). Baris
  /// profiles sudah otomatis dibuat kosong oleh trigger handle_new_user saat
  /// sign up, jadi di sini cukup UPDATE.
  Future<void> saveOnboarding(Map<String, dynamic> answers) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) throw StateError('Belum login');

    final usia = answers['usia'] as String?;
    final pengalaman = answers['pengalaman'] as Map?;

    await supabase.from('profiles').update({
      'nama_panggilan': answers['nama'],
      'usia': usia,
      'is_minor': usia != null && minorAgeOptions.contains(usia),
      'status': answers['status'],
      'bidang': answers['bidang'],
      'minat': List<String>.from((answers['minat'] as List?) ?? const []),
      'skala_gugup_awal': answers['gugup'],
      'ketakutan_utama': answers['takut'],
      'gejala_fisik': List<String>.from((answers['gejala'] as List?) ?? const []),
      'situasi_cemas': List<String>.from((answers['situasi'] as List?) ?? const []),
      'pernah_pengalaman_buruk': pengalaman == null ? null : pengalaman['yn'] == 'Ya',
      'cerita_pengalaman_buruk': pengalaman?['story'],
      'target_30_hari': answers['target'],
      'preferensi_latihan': answers['preferensi'],
      'durasi_realistis': answers['durasi'],
      'onboarding_completed_at': DateTime.now().toIso8601String(),
    }).eq('id', uid);
  }

  /// TASK-H4 — minta izin notifikasi (sekaligus izin runtime Android 13+,
  /// ditangani firebase_messaging sendiri) & simpan FCM token ke profil.
  /// Aman dipanggil kapan pun: no-op diam-diam kalau Firebase gagal init
  /// (main.dart) atau user menolak izin — reminder streak murni bonus,
  /// tidak boleh mengganggu alur utama app.
  Future<void> registerForStreakReminders() async {
    if (Firebase.apps.isEmpty) return;
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return;
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await supabase.from('profiles').update({'fcm_token': token}).eq('id', uid);
    } catch (_) {
      // Best-effort — lihat alasan di komentar atas.
    }
  }

  Future<void> setStreakRemindersEnabled(bool enabled) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    await supabase.from('profiles').update({'streak_reminders_enabled': enabled}).eq('id', uid);
  }
}
