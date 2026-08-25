import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'data/auth_repository.dart';
import 'data/profile_repository.dart';
import 'features/onboarding/splash_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/onboarding/login_screen.dart';
import 'features/onboarding/onboarding_data.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';

class SpeakUpApp extends StatelessWidget {
  const SpeakUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpeakUp',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => SplashScreen(onDone: () => _resolveInitialRoute(context)),
      ),
    );
  }

  /// Session-aware: user yang sudah login & sudah onboarding langsung ke
  /// AppShell (skip Welcome/Login/Onboarding); yang sudah login tapi belum
  /// selesai onboarding lanjut dari Tahap 1; yang belum login lewat alur normal.
  Future<void> _resolveInitialRoute(BuildContext context) async {
    final auth = AuthRepository();
    if (!auth.isSignedIn) {
      if (context.mounted) Navigator.of(context).pushReplacement(_welcomeRoute());
      return;
    }
    await _routeAfterSignIn(context);
  }
}

/// Dipakai di DUA tempat: startup (_resolveInitialRoute) DAN tepat setelah
/// login berhasil di LoginScreen (email/password maupun Google OAuth).
/// Sebelumnya LoginScreen.onDone SELALU ke onboarding tanpa cek — bug nyata:
/// user yang keluar dari Pengaturan lalu login lagi (sudah pernah onboarding)
/// akan disuruh onboarding ulang dari nol.
Future<void> _routeAfterSignIn(BuildContext context) async {
  Map<String, dynamic>? profile;
  try {
    profile = await ProfileRepository().getProfile();
  } catch (_) {
    profile = null;
  }
  if (!context.mounted) return;
  final onboardingDone = profile?['onboarding_completed_at'] != null;
  if (onboardingDone) {
    final isMinor = profile?['is_minor'] == true;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => AppShell(isMinor: isMinor)));
  } else {
    Navigator.of(context).pushReplacement(_onboardingStage1Route());
  }
}

Route _welcomeRoute() => MaterialPageRoute(
      builder: (context) => WelcomeScreen(
        onDone: () => Navigator.of(context).pushReplacement(_loginRoute()),
      ),
    );

Route _loginRoute() => MaterialPageRoute(
      builder: (context) => LoginScreen(
        onDone: () => _routeAfterSignIn(context),
      ),
    );

Route _onboardingStage1Route() => MaterialPageRoute(
      builder: (context) => OnboardingScreen(
        questions: stage1Questions,
        stageLabel: 'Tahap 1 dari 2',
        skippable: false,
        onDone: (answers) => Navigator.of(context).push(_onboardingStage2Route(answers)),
      ),
    );

Route _onboardingStage2Route(Map<String, dynamic> stage1Answers) => MaterialPageRoute(
      builder: (context) => OnboardingScreen(
        questions: stage2Questions,
        stageLabel: 'Tahap 2 dari 2',
        skippable: true,
        initialAnswers: stage1Answers,
        onDone: (allAnswers) async {
          final result = OnboardingResult(allAnswers);
          try {
            await ProfileRepository().saveOnboarding(allAnswers);
          } catch (_) {
            // Retry sekali (mis. glitch jaringan sesaat) — kalau simpan
            // gagal total, `onboarding_completed_at` tidak akan pernah
            // ter-set, dan _routeAfterSignIn akan mengira user ini belum
            // onboarding di setiap login berikutnya (loop onboarding).
            try {
              await ProfileRepository().saveOnboarding(allAnswers);
            } catch (_) {
              // Masih gagal — tetap lanjutkan ke app, bukan memblokir user;
              // data onboarding sudah ada di memori sesi ini untuk sesi ini.
            }
          }
          if (!context.mounted) return;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => AppShell(isMinor: result.isMinor)),
            (route) => false,
          );
        },
      ),
    );
