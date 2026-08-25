import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'data/supabase_client.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait-only, sesuai desain mockup — juga membuat kompensasi rotasi di
  // on_device_ml_controller.dart (TASK-D2) valid tanpa perlu melacak
  // device orientation secara live.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initSupabase();
  await _initFirebase();
  runApp(const SpeakUpApp());
}

/// TASK-H4 — reminder streak butuh Firebase Cloud Messaging. Config asli
/// (lib/firebase_options.dart) dibuat oleh `flutterfire configure`, project
/// speakup-2712a — bukan lagi placeholder manual. Tetap dibungkus try/catch:
/// firebase_messaging masih butuh FIREBASE_SERVICE_ACCOUNT_JSON di secret
/// Edge Function utk pengiriman push-nya (lihat send-streak-reminders), jadi
/// init di sisi client sengaja tidak boleh menghalangi app start walau ada
/// yang belum lengkap di sisi server.
Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {
    // Diam-diam skip — lihat alasan di komentar atas.
  }
}
