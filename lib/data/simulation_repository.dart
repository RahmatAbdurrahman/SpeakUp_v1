import 'dart:io';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'on_device_ml_controller.dart';
import 'supabase_client.dart';

/// PDF/CV gagal diparse Gemini (edge case 11.1) — client HARUS fallback ke
/// text-area manual, sesi TIDAK dibatalkan (lihat api-contract.yaml).
class MaterialParseException implements Exception {
  MaterialParseException(this.message);
  final String message;
}

class SimulationRepository {
  String get _uid => supabase.auth.currentUser!.id;

  Future<String> createSimulation(String kategori) async {
    final row = await supabase
        .from('simulations')
        .insert({'user_id': _uid, 'kategori': kategori})
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// Upload PDF/CV ke bucket `materials`, lalu panggil `generate-notes`
  /// (Kelas/Lomba) atau `analyze-cv` (Interview). Melempar [MaterialParseException]
  /// kalau Gemini gagal ekstrak teks (client tampilkan text-area manual).
  Future<String> uploadMaterialAndAnalyze({
    required String simulationId,
    required Uint8List fileBytes,
    required String fileName,
    required bool isInterview,
  }) async {
    final path = '$_uid/$simulationId/$fileName';
    await supabase.storage.from('materials').uploadBinary(
          path,
          fileBytes,
          fileOptions: const FileOptions(contentType: 'application/pdf', upsert: true),
        );

    final fn = isInterview ? 'analyze-cv' : 'generate-notes';
    final res = await supabase.functions.invoke(
      fn,
      body: {'simulation_id': simulationId, 'pdf_storage_path': path},
    );

    if (res.status == 422) {
      throw MaterialParseException((res.data as Map?)?['error'] as String? ?? 'Gagal memproses file');
    }
    if (res.status != 200) {
      throw Exception((res.data as Map?)?['error'] as String? ?? 'Gagal memproses file (${res.status})');
    }
    final data = res.data as Map;
    return (isInterview ? data['candidate_context'] : data['notes']) as String;
  }

  /// Simpan hasil edit manual user saat Gemini gagal ekstrak PDF (edge case 11.1) —
  /// tidak lewat Gemini lagi, langsung ke kolom yang sesuai kategori.
  Future<void> saveManualMaterial({
    required String simulationId,
    required String text,
    required bool isInterview,
  }) async {
    await supabase.from('simulation_materials').upsert({
      'simulation_id': simulationId,
      if (isInterview) 'candidate_context': text else 'generated_notes': text,
    }, onConflict: 'simulation_id');
  }

  Future<String> startSession(String simulationId) async {
    final row = await supabase
        .from('simulation_sessions')
        .insert({'simulation_id': simulationId})
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// Upload audio hasil rekaman ke bucket `audio`, lalu panggil `analyze-session`
  /// (transcript + metrics dari Gemini, audio saja — bukan video, lihat
  /// ARCHITECTURE.md). `onDeviceMetrics` (TASK-D2, gaze/gesture) dihitung
  /// client-side di on_device_ml_controller.dart — field-nya null kalau
  /// detector tidak sempat jalan, bukan 0 palsu.
  Future<void> uploadAudioAndAnalyze({
    required String sessionId,
    required File audioFile,
    required OnDeviceMlResult onDeviceMetrics,
    String sessionStatus = 'completed',
    int? durationRecordedSeconds,
  }) async {
    final path = '$_uid/$sessionId.m4a';
    final bytes = await audioFile.readAsBytes();
    await supabase.storage.from('audio').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'audio/mp4', upsert: true),
        );

    final res = await supabase.functions.invoke('analyze-session', body: {
      'session_id': sessionId,
      'audio_storage_path': path,
      'on_device_metrics': onDeviceMetrics.toJson(),
      'session_status': sessionStatus,
      'duration_recorded_seconds': ?durationRecordedSeconds,
    });
    if (res.status != 200 && res.status != 202) {
      throw Exception((res.data as Map?)?['error'] as String? ?? 'Gagal analisis sesi (${res.status})');
    }
  }

  /// Panggil `generate-feedback` (sinkron, model lebih kuat — lihat AGENTS.md),
  /// lalu baca balik baris `simulation_feedback` yang baru ditulis.
  Future<Map<String, dynamic>> generateFeedback(String sessionId) async {
    final res = await supabase.functions.invoke('generate-feedback', body: {'session_id': sessionId});
    if (res.status != 200) {
      throw Exception((res.data as Map?)?['error'] as String? ?? 'Gagal membuat feedback (${res.status})');
    }
    return await supabase.from('simulation_feedback').select().eq('session_id', sessionId).single();
  }

  /// Fallback Q&A dari AI (kategori interview otomatis pakai candidate_context
  /// di server — lihat generate-live-questions/index.ts & ARCHITECTURE.md).
  Future<List<String>> fetchLiveQuestions({required String sessionId, required String kategori}) async {
    final res = await supabase.functions.invoke('generate-live-questions', body: {
      'session_id': sessionId,
      'kategori': kategori,
    });
    if (res.status != 200) {
      throw Exception((res.data as Map?)?['error'] as String? ?? 'Gagal membuat pertanyaan (${res.status})');
    }
    return List<String>.from((res.data as Map)['questions'] as List);
  }

  /// PRD #8 — retensi rekaman: audio auto-delete 90 hari lewat cron kecuali
  /// `keep_audio`. Layar Pengaturan pakai ini utk kelola manual.
  Future<List<Map<String, dynamic>>> sessionsWithAudio() async {
    return await supabase
        .from('simulation_sessions')
        .select('id, audio_url, keep_audio, started_at, simulations!inner(user_id, kategori)')
        .eq('simulations.user_id', _uid)
        .not('audio_url', 'is', null)
        .order('started_at', ascending: false);
  }

  Future<void> setKeepAudio(String sessionId, bool keep) async {
    await supabase.from('simulation_sessions').update({'keep_audio': keep}).eq('id', sessionId);
  }

  /// Hapus manual sebelum 90 hari (PRD #8: "kalau tidak dihapus manual oleh
  /// user"). `simulation_feedback` TIDAK ikut terhapus — cuma kolom audio_url
  /// (lihat AGENTS.md, komentar kolom di migration awal).
  Future<void> deleteAudioNow(String sessionId, String audioPath) async {
    await supabase.storage.from('audio').remove([audioPath]);
    await supabase.from('simulation_sessions').update({'audio_url': null, 'keep_audio': false}).eq('id', sessionId);
  }
}
