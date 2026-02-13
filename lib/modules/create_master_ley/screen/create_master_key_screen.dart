import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:secure_pass/core/constants/app_colors.dart';
import 'package:secure_pass/widgets/ios_style_dialog.dart';
import '../controller/create_master_key_controller.dart';

class CreateMasterKeyScreen extends GetView<CreateMasterKeyController> {
  static const String id = '/create-master-key';
  const CreateMasterKeyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Create Master Key"),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Logout",
            onPressed: () {
              AppDialog.showWithActions(
                title: "Logout",
                message: "Are you sure you want to logout?",
                actions: [
                  AppDialogAction(label: "Cancel"),
                  AppDialogAction(
                    label: "Yes",
                    isDefault: true,
                    onPressed: () => controller.logout(),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
            const Text(
              "This password is the only way to access your data. If you lose it, your data is lost forever.",
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller.passwordController,
              obscureText: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: "Master Password",
                labelStyle: const TextStyle(color: AppColors.textSecondary),
                border: OutlineInputBorder(
                  borderSide: const BorderSide(color: AppColors.outline),
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: AppColors.surface,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller.confirmPasswordController,
              obscureText: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: "Confirm Password",
                labelStyle: const TextStyle(color: AppColors.textSecondary),
                border: OutlineInputBorder(
                  borderSide: const BorderSide(color: AppColors.outline),
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: AppColors.surface,
              ),
            ),
            const SizedBox(height: 40),
            Obx(() => controller.isLoading.value
                ? const CircularProgressIndicator(color: AppColors.primary)
                : ElevatedButton(
                    onPressed: controller.createMasterKey,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.background,
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                    ),
                    child: const Text("Set Master Key"),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}