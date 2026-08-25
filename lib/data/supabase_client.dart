import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/supabase_config.dart';

Future<void> initSupabase() async {
  await Supabase.initialize(url: SupabaseConfig.url, publishableKey: SupabaseConfig.publishableKey);
}

SupabaseClient get supabase => Supabase.instance.client;
