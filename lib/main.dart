import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'services/otp_auth_service.dart';
import 'screens/home_screen.dart';
import 'screens/otp_verification_screen.dart';
import 'screens/phone_input_screen.dart';
import 'screens/profile_setup_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const YaadeinApp());
}

class YaadeinApp extends StatelessWidget {
  const YaadeinApp({super.key, this.authService});

  final OtpAuthService? authService;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(authService: authService),
      child: MaterialApp(
        title: 'Yaadein',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF4F46E5), // Indigo primary
            brightness: Brightness.light,
          ),
          fontFamily: 'Roboto',
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6366F1),
            brightness: Brightness.dark,
          ),
          fontFamily: 'Roboto',
        ),
        themeMode: ThemeMode.system,
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        switch (authProvider.status) {
          case AuthStatus.authenticated:
          case AuthStatus.editingProfile:
          case AuthStatus.updatingProfile:
            return const HomeScreen();
          case AuthStatus.loadingProfile:
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          case AuthStatus.profileRequired:
          case AuthStatus.savingProfile:
            return const ProfileSetupScreen();
          case AuthStatus.profileLoadFailed:
            return const ProfileLoadErrorScreen();
          case AuthStatus.otpSent:
          case AuthStatus.resendingOtp:
          case AuthStatus.verifyingOtp:
            return const OtpVerificationScreen();
          case AuthStatus.unauthenticated:
          case AuthStatus.sendingOtp:
            return const PhoneInputScreen();
        }
      },
    );
  }
}
