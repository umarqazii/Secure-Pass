import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:secure_pass/core/constants/app_colors.dart';

/// iOS-style alert dialog: title, message, and one or more action buttons.
/// Use [AppDialog.show] to display from anywhere (e.g. controllers).
class AppDialog extends StatelessWidget {
  final String? title;
  final String message;
  final List<AppDialogAction> actions;

  const AppDialog({
    super.key,
    this.title,
    required this.message,
    required this.actions,
  });

  /// Shows an iOS-style dialog with a single "OK" button.
  static void show({
    String? title,
    required String message,
    String buttonText = 'OK',
    VoidCallback? onPressed,
  }) {
    Get.dialog(
      AppDialog(
        title: title,
        message: message,
        actions: [
          AppDialogAction(
            label: buttonText,
            onPressed: () {
              Get.back();
              onPressed?.call();
            },
          ),
        ],
      ),
      barrierDismissible: false,
      barrierColor: Colors.black54,
    );
  }

  /// Shows an iOS-style dialog with custom actions (e.g. Cancel + OK).
  static void showWithActions({
    String? title,
    required String message,
    required List<AppDialogAction> actions,
  }) {
    Get.dialog(
      AppDialog(title: title, message: message, actions: actions),
      barrierDismissible: false,
      barrierColor: Colors.black54,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.outline),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    children: [
                      if (title != null && title!.isNotEmpty) ...[
                        Text(
                          title!,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        message,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.3,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.outline),
                ...actions.asMap().entries.map((entry) {
                  final index = entry.key;
                  final action = entry.value;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (index > 0) const Divider(height: 1, color: AppColors.outline),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () {
                            Get.back();
                            action.onPressed?.call();
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            foregroundColor: action.isDestructive ? Colors.red : AppColors.primary,
                            textStyle: TextStyle(
                              fontSize: 17,
                              fontWeight: action.isDefault ?? false ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          child: Text(action.label),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppDialogAction {
  final String label;
  final VoidCallback? onPressed;
  final bool? isDefault;
  final bool isDestructive;

  const AppDialogAction({
    required this.label,
    this.onPressed,
    this.isDefault,
    this.isDestructive = false,
  });
}
