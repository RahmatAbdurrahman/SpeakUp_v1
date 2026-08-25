import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_client.dart';

class AuthRepository {
  User? get currentUser => supabase.auth.currentUser;
  bool get isSignedIn => currentUser != null;
  Stream<AuthState> get onAuthStateChange => supabase.auth.onAuthStateChange;

  Future<void> signUp({required String email, required String password}) async {
    await supabase.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: 'speakup://login-callback',
    );
  }

  Future<void> signIn({required String email, required String password}) async {
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  /// Kirim ulang email konfirmasi signup — dipakai LoginScreen kalau user
  /// belum terima/kehilangan email pertama sebelum sempat konfirmasi.
  Future<void> resendConfirmationEmail(String email) async {
    await supabase.auth.resend(type: OtpType.signup, email: email);
  }

  /// Skema `speakup://login-callback` HARUS terdaftar di:
  /// - AndroidManifest.xml (intent-filter) & Info.plist (CFBundleURLTypes) —
  ///   sudah ditambahkan.
  /// - Supabase Dashboard > Authentication > URL Configuration > Redirect
  ///   URLs — WAJIB ditambahkan manual di sana, kalau tidak Supabase menolak
  ///   redirect balik ke app (proteksi open-redirect).
  /// Provider Google sendiri diaktifkan & diisi Client ID/Secret di
  /// Authentication > Providers > Google (dari Google Cloud Console OAuth
  /// consent screen) — dua-duanya di luar apa yang bisa diatur dari kode.
  /// Hasil sign-in TIDAK dari return value method ini — dengar
  /// [onAuthStateChange] (lihat LoginScreen).
  Future<void> signInWithGoogle() {
    return supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'speakup://login-callback',
    );
  }

  Future<void> signOut() => supabase.auth.signOut();

  /// PRD Bagian 9 #5 — hapus akun & seluruh PII/rekaman permanen. Lewat Edge
  /// Function (butuh service role utk Admin API + hapus Storage lintas-RLS,
  /// tidak pernah dari client — lihat AGENTS.md). Sign-out lokal dipanggil
  /// setelah sukses supaya sesi di device ini langsung berakhir juga.
  Future<void> deleteAccount() async {
    final res = await supabase.functions.invoke('delete-account');
    if (res.status != 200) {
      throw Exception((res.data as Map?)?['error'] as String? ?? 'Gagal menghapus akun (${res.status})');
    }
    await supabase.auth.signOut();
  }
}
