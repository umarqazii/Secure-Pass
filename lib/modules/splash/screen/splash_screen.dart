import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:secure_pass/core/constants/app_colors.dart';
import 'package:secure_pass/modules/splash/controller/splash_controller.dart';

class SplashScreen extends GetView<SplashController> {
  static const String id = '/splash';

  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure the controller is initialized if not handled by binding yet
    // (Though GetPage binding usually handles this)
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_person_rounded,
              size: 100,
              color: AppColors.primary,
            ),
            const SizedBox(height: 20),
            const Text(
              "Secure Pass",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}