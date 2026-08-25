import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, AuthState;

import '../../core/theme/colors.dart';
import '../../core/widgets/mascot.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthRepository();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscurePassword = true;
  String? _error;
  late final StreamSubscription<AuthState> _authSub;

  // true selagi menunggu user mengonfirmasi email hasil signup — dipakai
  // listener di bawah buat tahu apakah signedIn berikutnya harus munculkan
  // pop-up "Signup Berhasil" dulu (bukan langsung onDone seperti login biasa).
  bool _awaitingConfirmation = false;

  @override
  void initState() {
    super.initState();
    // Satu sumber navigasi untuk SEMUA jalur sign-in (email/password DAN
    // Google OAuth) — OAuth baru tahu berhasil lewat event ini (browser
    // eksternal + deep link balik, bukan return value langsung). Juga
    // menangkap kasus user klik link konfirmasi email dari signup (deep
    // link speakup://login-callback balik ke app lalu Supabase auto sign-in).
    _authSub = _auth.onAuthStateChange.listen((state) {
      if (state.event != AuthChangeEvent.signedIn || !mounted) return;
      if (_awaitingConfirmation) {
        _awaitingConfirmation = false;
        if (Navigator.of(context, rootNavigator: true).canPop()) {
          Navigator.of(context, rootNavigator: true).pop();
        }
        _showSignupSuccessDialog();
      } else {
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    _authSub.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String hint, IconData icon, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
      prefixIcon: Icon(icon, size: 16, color: AppColors.muted),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Email dan kata sandi wajib diisi');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isLogin) {
        await _auth.signIn(email: email, password: password);
        // Navigasi lewat listener onAuthStateChange (initState) — bukan di sini.
      } else {
        await _auth.signUp(email: email, password: password);
        if (!mounted) return;
        if (!_auth.isSignedIn) {
          // mailer_autoconfirm OFF di project ini — signUp tidak langsung
          // sign-in, user wajib klik link konfirmasi di email dulu.
          _awaitingConfirmation = true;
          _showConfirmEmailDialog(email, password);
        }
        // Kalau project pernah diubah ke auto-confirm, signedIn langsung
        // terpicu lewat listener di initState dengan _awaitingConfirmation
        // masih false — treated sebagai login biasa (langsung onDone).
      }
    } on Object catch (e) {
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      // Buka browser eksternal ke Google, lalu Supabase redirect balik lewat
      // deep link speakup://login-callback — hasilnya muncul lewat listener
      // onAuthStateChange, bukan langsung di sini.
      await _auth.signInWithGoogle();
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'Gagal membuka Google Sign-In: $e');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('Invalid login credentials')) return 'Email atau kata sandi salah';
    if (msg.contains('User already registered')) return 'Email sudah terdaftar — coba masuk';
    if (msg.contains('Password should be')) return 'Kata sandi minimal 6 karakter';
    return 'Terjadi kesalahan: $msg';
  }

  /// Muncul tepat setelah signUp() sukses tapi belum ada sesi (mailer
  /// konfirmasi wajib). "Sudah konfirmasi" mencoba sign-in manual sebagai
  /// fallback — jalur utamanya tetap klik link di email yang deep-link balik
  /// ke app dan otomatis kepicu lewat listener onAuthStateChange di initState.
  void _showConfirmEmailDialog(String email, String password) {
    bool checking = false;
    bool resending = false;
    String? dialogError;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocal) => AlertDialog(
          title: const Text('Confirm Your Email Address'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kami sudah kirim link konfirmasi ke $email. Buka email itu dan klik link-nya, lalu kembali ke sini.'),
              if (dialogError != null) ...[
                const SizedBox(height: 10),
                Text(dialogError!, style: const TextStyle(color: Color(0xFFE5484D), fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: resending
                  ? null
                  : () async {
                      setLocal(() => resending = true);
                      try {
                        await _auth.resendConfirmationEmail(email);
                        setLocal(() {
                          resending = false;
                          dialogError = 'Email konfirmasi dikirim ulang.';
                        });
                      } on Object catch (e) {
                        setLocal(() {
                          resending = false;
                          dialogError = 'Gagal kirim ulang: $e';
                        });
                      }
                    },
              child: Text(resending ? 'Mengirim...' : 'Kirim ulang'),
            ),
            TextButton(
              onPressed: checking
                  ? null
                  : () async {
                      setLocal(() => checking = true);
                      try {
                        // Kalau ini sukses, listener onAuthStateChange yang
                        // menutup dialog & memunculkan pop-up berikutnya.
                        await _auth.signIn(email: email, password: password);
                      } on Object catch (_) {
                        setLocal(() {
                          checking = false;
                          dialogError = 'Email belum dikonfirmasi. Cek inbox/spam kamu dulu.';
                        });
                      }
                    },
              child: checking
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Saya sudah konfirmasi'),
            ),
          ],
        ),
      ),
    ).then((_) => _awaitingConfirmation = false);
  }

  void _showSignupSuccessDialog() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Signup Berhasil'),
        content: const Text('Akun kamu sudah aktif. Yuk lengkapi profil singkat sebelum mulai latihan.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onDone();
            },
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Mascot(size: 72),
                  const SizedBox(height: 16),
                  const Text(
                    'SpeakUp',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: AppColors.deep),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Dari takut jadi berani ngomong',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _decoration('Email', Icons.mail_rounded),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: _decoration(
                      'Kata sandi',
                      Icons.lock_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    child: _error == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, color: Color(0xFFE5484D), fontWeight: FontWeight.w600),
                            ),
                          ),
                  ),
                  const SizedBox(height: 20),
                  PressableButton(
                    onPressed: _loading ? null : _submit,
                    disabled: _loading,
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(
                            _isLogin ? 'Masuk' : 'Daftar',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                  ),
                  const SizedBox(height: 16),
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
                  PressableButton(
                    onPressed: _googleLoading ? null : _signInWithGoogle,
                    disabled: _googleLoading,
                    color: Colors.white,
                    shadowColor: AppColors.border,
                    child: _googleLoading
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.deep))
                        : const Text(
                            'Lanjutkan dengan Google',
                            style: TextStyle(color: AppColors.deep, fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isLogin ? 'Belum punya akun? ' : 'Sudah punya akun? ',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      GestureDetector(
                        onTap: () => setState(() {
                          _isLogin = !_isLogin;
                          _error = null;
                        }),
                        child: Text(
                          _isLogin ? 'Daftar' : 'Masuk',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
