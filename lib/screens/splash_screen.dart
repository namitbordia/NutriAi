import 'package:flutter/material.dart';

import '../constants.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

/// First screen: decides where the user should go.
///   not logged in        -> Login
///   logged in, no profile -> Onboarding
///   logged in + profile   -> Home
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    final userId = await AuthService.currentUserId();

    Widget next;
    if (userId == null) {
      next = const LoginScreen();
    } else {
      final profile = await DbService.instance.getProfile(userId);
      next = profile == null
          ? OnboardingScreen(userId: userId)
          : HomeScreen(userId: userId);
    }

    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.green,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant_menu, size: 80, color: Colors.white),
            SizedBox(height: 16),
            Text('NutriAI',
                style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            SizedBox(height: 6),
            Text('Eat smart. Your diet, your goals.',
                style: TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
