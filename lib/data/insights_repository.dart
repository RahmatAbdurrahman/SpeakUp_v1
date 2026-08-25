import 'supabase_client.dart';

/// Ringkasan konsistensi latihan (PRD 6.8: "XP/Streak/Quest/Badge") — dihitung
/// dari hari-hari berbeda yang punya sesi sudah selesai dianalisis (ada baris
/// `simulation_feedback`), bukan cuma `simulations` yang mungkin belum pernah
/// direkam. Bagian XP/Quest dari spec 6.8 belum ada UI-nya di mana pun di app
/// ini — sengaja tidak diimplementasikan di sini juga, supaya tidak
/// menciptakan formula tanpa ada yang menampilkannya.
class StreakSummary {
  const StreakSummary({required this.streakCount, required this.weekDone, required this.totalSessions, required this.bestSkor});
  final int streakCount;

  /// Senin..Minggu minggu berjalan, index 0 = Senin.
  final List<bool> weekDone;
  final int totalSessions;
  final int? bestSkor;
}

class InsightsRepository {
  String get _uid => supabase.auth.currentUser!.id;

  Future<StreakSummary> streak() async {
    final rows = await supabase
        .from('simulation_feedback')
        .select('created_at, skor, simulation_sessions!inner(simulation_id, simulations!inner(user_id))')
        .eq('simulation_sessions.simulations.user_id', _uid)
        .order('created_at', ascending: false);

    final practiceDates = <DateTime>{};
    int? bestSkor;
    for (final r in rows) {
      final dt = DateTime.parse(r['created_at'] as String).toLocal();
      practiceDates.add(DateTime(dt.year, dt.month, dt.day));
      final skor = (r['skor'] as num?)?.toInt();
      if (skor != null && (bestSkor == null || skor > bestSkor)) bestSkor = skor;
    }

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    // Streak = hari berturut-turut sampai hari ini (atau sampai kemarin
    // kalau belum praktik hari ini — bolongnya baru "resmi" besok, bukan
    // langsung 0 di tengah hari sebelum sempat latihan).
    var streakCount = 0;
    var cursor = practiceDates.contains(todayDate) ? todayDate : todayDate.subtract(const Duration(days: 1));
    while (practiceDates.contains(cursor)) {
      streakCount++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final monday = todayDate.subtract(Duration(days: todayDate.weekday - 1));
    final weekDone = List.generate(7, (i) => practiceDates.contains(monday.add(Duration(days: i))));

    return StreakSummary(streakCount: streakCount, weekDone: weekDone, totalSessions: rows.length, bestSkor: bestSkor);
  }

  /// TASK-A3: kelemahan sesi terakhir kalau ada, fallback ke tantangan terbesar
  /// dari onboarding kalau belum pernah ada sesi selesai.
  Future<String?> aiCoachSuggestion() async {
    final latest = await supabase
        .from('simulation_feedback')
        .select('saran, simulation_sessions!inner(simulation_id, simulations!inner(user_id))')
        .eq('simulation_sessions.simulations.user_id', _uid)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    final saran = (latest?['saran'] as List?)?.cast<String>();
    if (saran != null && saran.isNotEmpty) return saran.first;

    final profile = await supabase.from('profiles').select('ketakutan_utama').eq('id', _uid).maybeSingle();
    final takut = profile?['ketakutan_utama'] as String?;
    if (takut != null) return 'Mulai dari tantangan terbesarmu: "$takut" — yuk coba latihan hari ini.';
    return null;
  }

  Future<Map<String, dynamic>?> latestSpeakingDna() async {
    return await supabase
        .from('speaking_dna_history')
        .select()
        .eq('user_id', _uid)
        .order('tanggal_snapshot', ascending: false)
        .limit(1)
        .maybeSingle();
  }

  Future<List<Map<String, dynamic>>> recentFeedback({int limit = 10}) async {
    return await supabase
        .from('simulation_feedback')
        .select('skor, saran, sub_scores, created_at, simulation_sessions!inner(simulation_id, simulations!inner(user_id, kategori))')
        .eq('simulation_sessions.simulations.user_id', _uid)
        .order('created_at', ascending: false)
        .limit(limit);
  }
}
