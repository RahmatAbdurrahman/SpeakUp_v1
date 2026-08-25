/// Kredensial Supabase project "SpeakUp" (ap-southeast-1).
///
/// `anonKey` aman ditaruh di client — dilindungi RLS di setiap tabel (lihat
/// migrations di project Supabase). Secret sungguhan (Gemini, LiveKit) HANYA
/// hidup di Supabase Edge Function secrets, tidak pernah di sini (AGENTS.md).
class SupabaseConfig {
  SupabaseConfig._();

  static const url = 'https://srtgacuiwtqlmayiqlbt.supabase.co';
  static const publishableKey = 'sb_publishable_OdR94Y11nDS1SBJlBoRaeg_B2861rrE';
}
