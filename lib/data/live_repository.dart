import 'supabase_client.dart';

class LiveRepository {
  String get _uid => supabase.auth.currentUser!.id;

  /// Room dibuat privat by default (PRD #1) — "Go Live" adalah toggle
  /// eksplisit terpisah lewat [setLive], bukan otomatis saat sesi mulai.
  Future<String> createRoom(String sessionId) async {
    final row = await supabase
        .from('live_rooms')
        .insert({'session_id': sessionId, 'host_id': _uid, 'status': 'private'})
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> setLive(String roomId, bool live) async {
    await supabase.from('live_rooms').update({'status': live ? 'live' : 'private'}).eq('id', roomId);
  }

  /// Dipanggil saat sesi berakhir (normal maupun terinterupsi) — room yang
  /// masih 'live' harus di-ended, bukan dibiarkan menggantung selamanya di
  /// daftar Live Sekarang orang lain.
  Future<void> endRoom(String roomId) async {
    await supabase.from('live_rooms').update({'status': 'ended'}).eq('id', roomId);
  }

  Future<List<String>> _blockedUserIds() async {
    final rows = await supabase.from('blocks').select('blocked_id').eq('blocker_id', _uid);
    return rows.map((r) => r['blocked_id'] as String).toList();
  }

  /// Room 'live' + nama host + kategori, dengan host yang di-block user ini
  /// disaring keluar (TASK-G1: "block mencegah user muncul lagi di Live
  /// Room"). host_id cuma FK ke auth.users, bukan langsung ke profiles, jadi
  /// nama diambil lewat query terpisah lalu digabung di client.
  Future<List<Map<String, dynamic>>> listLiveRooms() async {
    final blocked = await _blockedUserIds();
    final rooms = await supabase
        .from('live_rooms')
        .select('id, host_id, viewer_count, created_at, simulation_sessions!inner(simulation_id, simulations!inner(kategori))')
        .eq('status', 'live')
        .order('created_at', ascending: false);

    final visible = rooms.where((r) => !blocked.contains(r['host_id'])).toList();
    if (visible.isEmpty) return [];

    final hostIds = visible.map((r) => r['host_id'] as String).toSet().toList();
    final profiles = await supabase.from('profiles').select('id, nama_panggilan, bidang').inFilter('id', hostIds);
    final profileById = {for (final p in profiles) p['id'] as String: p};

    return visible.map((r) {
      final profile = profileById[r['host_id']];
      final kategori = (r['simulation_sessions'] as Map)['simulations']?['kategori'] as String? ?? 'spontan';
      return {
        'id': r['id'],
        'host_id': r['host_id'],
        'viewer_count': r['viewer_count'],
        'kategori': kategori,
        'nama_panggilan': profile?['nama_panggilan'] as String? ?? 'Pengguna',
        'bidang': profile?['bidang'] as String?,
      };
    }).toList();
  }

  /// TASK-G4. Agregat lintas-user lewat SECURITY DEFINER function (RLS tabel
  /// sumber sengaja owner-only) — cuma expose nama panggilan + rata-rata skor
  /// 7 hari terakhir, akun is_minor dikecualikan. Lihat migration terkait.
  Future<List<Map<String, dynamic>>> weeklyLeaderboard() async {
    final res = await supabase.rpc('get_weekly_leaderboard');
    return List<Map<String, dynamic>>.from(res as List);
  }

  /// Realtime — begitu fitur join-as-viewer ada, viewer_count di baris ini
  /// akan naik/turun dan pemakai stream ini otomatis dapat update tanpa
  /// polling (TASK-G2: "Viewer count di-broadcast real-time via Supabase Realtime").
  Stream<int> watchViewerCount(String roomId) {
    return supabase
        .from('live_rooms')
        .stream(primaryKey: ['id'])
        .eq('id', roomId)
        .map((rows) => rows.isEmpty ? 0 : (rows.first['viewer_count'] as int? ?? 0));
  }

  /// Naik/turun viewer_count lewat RPC (bukan update langsung — viewer bukan
  /// host, ditahan RLS live_rooms_update_own, lihat migration terkait).
  Future<void> incrementViewerCount(String roomId, int delta) async {
    await supabase.rpc('increment_viewer_count', params: {'p_room_id': roomId, 'delta': delta});
  }

  /// Pertanyaan viewer sungguhan (bukan fallback AI) — TASK-G2/E1. RLS sudah
  /// izinkan siapa pun non-minor insert dengan asker_id = dirinya sendiri.
  Future<void> sendQuestion({required String roomId, required String text}) async {
    await supabase.from('live_questions').insert({'room_id': roomId, 'pertanyaan': text});
  }

  /// Host dengar pertanyaan viewer masuk secara live selama sesi broadcast.
  Stream<List<Map<String, dynamic>>> watchQuestions(String roomId) {
    return supabase.from('live_questions').stream(primaryKey: ['id']).eq('room_id', roomId).order('created_at');
  }

  Future<Map<String, dynamic>> getLiveToken({required String roomId, required String role}) async {
    final res = await supabase.functions.invoke('get-live-token', body: {'room_id': roomId, 'role': role});
    if (res.status != 200) {
      throw Exception((res.data as Map?)?['error'] as String? ?? 'Gagal mengambil token live (${res.status})');
    }
    return res.data as Map<String, dynamic>;
  }

  Future<List<String>> requestLiveQuestions({required String sessionId, required String kategori}) async {
    final res = await supabase.functions.invoke(
      'generate-live-questions',
      body: {'session_id': sessionId, 'kategori': kategori},
    );
    if (res.status != 200) {
      throw Exception((res.data as Map?)?['error'] as String? ?? 'Gagal mengambil pertanyaan (${res.status})');
    }
    return List<String>.from((res.data as Map)['questions'] as List);
  }

  /// TASK-G1: report tersimpan untuk review manual SLA 48 jam (PRD #6).
  Future<void> reportUser({required String reportedUserId, String? roomId, required String reason}) async {
    await supabase.from('reports').insert({
      'reporter_id': _uid,
      'reported_user_id': reportedUserId,
      'room_id': roomId,
      'reason': reason,
    });
  }

  /// TASK-G1: block ditegakkan di get-live-token (server-side), bukan cuma filter UI.
  Future<void> blockUser(String blockedUserId) async {
    await supabase.from('blocks').insert({'blocker_id': _uid, 'blocked_id': blockedUserId});
  }

  Future<void> unblockUser(String blockedUserId) async {
    await supabase.from('blocks').delete().eq('blocker_id', _uid).eq('blocked_id', blockedUserId);
  }

  /// TASK-G3 — coba cari partner sekarang (matched:true kalau ada yang
  /// sudah nunggu), atau masuk antrean nunggu (matched:false, dengar lewat
  /// [watchMyQueueRow] sampai ada yang match-in ke kita).
  Future<Map<String, dynamic>> joinMatchQueue() async {
    final res = await supabase.rpc('join_match_queue');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> leaveMatchQueue() async {
    await supabase.from('match_queue').delete().eq('user_id', _uid);
  }

  /// Undang partner spesifik lewat username (di luar random matching by
  /// Speaking DNA). Room/sesi dibuat langsung, dan match_queue milik target
  /// di-upsert status 'matched' — kalau target sedang buka layar Match
  /// Partner, dia auto ke-route lewat [watchMyQueueRow] seperti biasa.
  Future<Map<String, dynamic>> invitePartnerByUsername(String username) async {
    final res = await supabase.rpc('invite_partner_by_username', params: {'p_username': username});
    return Map<String, dynamic>.from(res as Map);
  }

  Stream<Map<String, dynamic>?> watchMyQueueRow() {
    return supabase
        .from('match_queue')
        .stream(primaryKey: ['user_id'])
        .eq('user_id', _uid)
        .map((rows) => rows.isEmpty ? null : rows.first);
  }

  /// TASK-G5 — giliran presentasi sesi duet, dibaca kedua peserta real-time.
  Stream<String?> watchPresenter(String roomId) {
    return supabase
        .from('live_rooms')
        .stream(primaryKey: ['id'])
        .eq('id', roomId)
        .map((rows) => rows.isEmpty ? null : rows.first['current_presenter_id'] as String?);
  }

  Future<void> switchDuetTurn({required String roomId, required String nextPresenterId}) async {
    await supabase.rpc('switch_duet_turn', params: {'p_room_id': roomId, 'p_next_presenter': nextPresenterId});
  }
}
