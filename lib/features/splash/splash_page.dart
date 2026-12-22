import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../app_shell.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const AppShell()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.brandDeep, AppColors.darkBg],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 124,
                height: 124,
                errorBuilder: (_, __, ___) => const Icon(Icons.trending_up,
                    size: 80, color: AppColors.brandLight),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'روژینو',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'بازار زنده، تصمیم هوشمند',
              style: TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 34),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.brandLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
