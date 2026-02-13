import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:secure_pass/core/constants/app_colors.dart';
import 'package:secure_pass/modules/home/controller/home_controller.dart';
import 'package:secure_pass/widgets/ios_style_dialog.dart';

import '../../../data/models/vault_entry_model.dart';
import '../controller/vault_controller.dart';

class HomeScreen extends GetView<HomeController> {
  static const String id = '/home';
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vaultController = Get.find<VaultController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text("Home Screen"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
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
        child: Column(
          children: [
            // --- SECURITY BANNER (Same as before) ---
          Obx(() {
            if (controller.isVaultLocked.value) {
              return InkWell(
                onTap: () => _showUnlockBottomSheet(),
                child: Container(
                  width: double.infinity,
                  color: AppColors.surface,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock, color: AppColors.textPrimary, size: 18),
                      SizedBox(width: 8),
                      Text("VAULT LOCKED - Tap to Unlock",
                          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, letterSpacing: 1.1)
                      ),
                    ],
                  ),
                ),
              );
            } else if (controller.showSuccessBanner.value) {
              return Container(
                width: double.infinity,
                color: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                alignment: Alignment.center,
                child: const Text("Vault Unlocked", style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
              );
            }
            return const SizedBox.shrink();
          }),

          // --- SEARCH BAR ---
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: controller.searchController,
              onChanged: (value) => controller.searchQuery.value = value,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: "Search by category, title...",
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
                suffixIcon: Obx(() => controller.searchQuery.value.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                  icon: const Icon(Icons.clear_rounded, color: AppColors.textSecondary, size: 20),
                  onPressed: controller.clearSearch,
                )),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),

          // --- VAULT LIST (grouped by category) ---
          Expanded(
            child: Obx(() {
              if (vaultController.isLoading.value) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }

              final grouped = HomeController.filterAndGroupByCategory(
                entries: vaultController.entries,
                query: controller.searchQuery.value,
                isLocked: controller.isVaultLocked.value,
              );

              if (grouped.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        vaultController.entries.isEmpty ? Icons.security_rounded : Icons.search_off_rounded,
                        size: 56,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        vaultController.entries.isEmpty
                            ? "No credentials yet"
                            : "No results for \"${controller.searchQuery.value}\"",
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: _groupedListLength(grouped),
                itemBuilder: (context, index) {
                  return _buildGroupedListItem(index, grouped, controller);
                },
              );
            }),
          ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (controller.isVaultLocked.value) {
            controller.pendingAction = () => _showAddEntrySheet(context);
            _showUnlockBottomSheet();
            return;
          }
          _showAddEntrySheet(context);
        },
        child: const Icon(Icons.add, color: Colors.black,),
      ),
    );
  }

  static int _groupedListLength(Map<String, List<VaultEntryModel>> grouped) {
    int count = 0;
    for (var entries in grouped.values) {
      count += 1 + entries.length; // 1 header + cards
    }
    return count;
  }

  Widget _buildGroupedListItem(
      int index,
      Map<String, List<VaultEntryModel>> grouped,
      HomeController homeController,
      ) {
    int current = 0;
    for (var entry in grouped.entries) {
      final category = entry.key;
      final items = entry.value;
      if (index == current) {
        return _buildCategoryHeader(category, items.length);
      }
      current += 1;
      for (var i = 0; i < items.length; i++) {
        if (index == current) return _buildVaultCard(items[i]);
        current += 1;
      }
    }
    return const SizedBox.shrink();
  }

  Widget _buildCategoryHeader(String category, int count) {
    final displayName = category.isEmpty ? 'Uncategorized' : category;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primary.withOpacity(0.4)),
            ),
            child: Text(
              displayName,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            "$count ${count == 1 ? 'item' : 'items'}",
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVaultCard(VaultEntryModel entry) {
    final vaultController = Get.find<VaultController>();
    return GestureDetector(
      onLongPress: () => _showDeleteConfirmation(entry, vaultController),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        elevation: 4,
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.outline),
        ),
        child: Theme(
          data: ThemeData.dark().copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primary.withOpacity(0.2),
              child: Text(
                entry.category[0].toUpperCase(),
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              entry.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
            ),
            subtitle: Text(
              entry.category,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            children: entry.fields.map((field) => _buildFieldRow(field)).toList(),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(VaultEntryModel entry, VaultController vaultController) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text("Delete entry?", style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          "Are you sure you want to delete \"${entry.title}\"? This cannot be undone.",
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text("Cancel", style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              if (entry.id == null) return;
              Get.back(); // close dialog
              if (controller.isVaultLocked.value) {
                final id = entry.id!;
                controller.pendingAction = () => vaultController.deleteEntry(id);
                _showUnlockBottomSheet();
              } else {
                vaultController.deleteEntry(entry.id!);
              }
            },
            child: const Text("Yes, delete", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  Widget _buildFieldRow(VaultField field) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              field.label,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          Expanded(
            child: Obx(() {
              final isLocked = controller.isVaultLocked.value;

              if (field.isEncrypted && isLocked) {
                return Text(
                  field.value.substring(0, field.value.length > 20 ? 20 : field.value.length) + "...",
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                );
              }

              return Text(
                field.value,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              );
            }),
          ),
          Obx(() => !controller.isVaultLocked.value
              ? InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: field.value));
              AppDialog.show(title: "Copied", message: "${field.label} copied to clipboard");
            },
            child: const Icon(Icons.copy, size: 16, color: AppColors.textSecondary),
          )
              : const Icon(Icons.lock, size: 14, color: AppColors.secondary)
          ),
        ],
      ),
    );
  }

  void _showUnlockBottomSheet() {
    Get.bottomSheet(
      GestureDetector(
        onTap: () => FocusScope.of(Get.context!).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Enter Master Password",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller.masterPasswordController,
              obscureText: true,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: "Password",
                hintStyle: TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: AppColors.outline),
                ),
                prefixIcon: Icon(Icons.vpn_key, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 20),
            Obx(() => ElevatedButton(
              onPressed: controller.isVerifying.value
                  ? null
                  : controller.verifyMasterKey,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: controller.isVerifying.value
                  ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.background,
                  ),
                ),
              )
                  : const Text(
                "Unlock Vault",
                style: TextStyle(fontSize: 16),
              ),
            )),

            const SizedBox(height: 20),
          ],
        ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}

void _showAddEntrySheet(BuildContext context) {
  final vaultController = Get.find<VaultController>();
  vaultController.resetForm();

  Get.bottomSheet(
    GestureDetector(
      onTap: () {
        FocusScopeNode currentFocus = FocusScope.of(context);
        if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.secondary,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const Text(
                "New Secure Entry",
                style: TextStyle(fontSize: 20, color: AppColors.textPrimary, fontWeight: FontWeight.bold)
            ),
            const SizedBox(height: 20),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    TextField(
                      controller: vaultController.categoryController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: "Category (e.g. Socials)",
                        labelStyle: TextStyle(color: AppColors.textSecondary),
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(borderSide: BorderSide(color: AppColors.outline)),
                      ),
                    ),
                    const SizedBox(height: 10),

                    TextField(
                      controller: vaultController.titleController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: "Title (e.g. Facebook)",
                        labelStyle: TextStyle(color: AppColors.textSecondary),
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(borderSide: BorderSide(color: AppColors.outline)),
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Divider(color: AppColors.outline),
                    const Text("Fields", style: TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 10),

                    Obx(() => ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: vaultController.formFields.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        var field = vaultController.formFields[index];
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: field.isEncrypted ? AppColors.primary.withOpacity(0.5) : Colors.transparent,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: TextFormField(
                                      initialValue: field.label,
                                      onChanged: (val) => field.label = val,
                                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                                      decoration: const InputDecoration(
                                        hintText: "Label",
                                        hintStyle: TextStyle(color: AppColors.textSecondary),
                                        isDense: true,
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    field.isEncrypted ? "Encrypted" : "Public",
                                    style: TextStyle(
                                      color: field.isEncrypted ? AppColors.primary : AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Switch(
                                    value: field.isEncrypted,
                                    activeColor: AppColors.primary,
                                    onChanged: (val) {
                                      field.isEncrypted = val;
                                      vaultController.formFields.refresh();
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 16),
                                    onPressed: () => vaultController.removeField(index),
                                  )
                                ],
                              ),
                              const Divider(height: 1, color: AppColors.outline),
                              TextFormField(
                                initialValue: field.value,
                                onChanged: (val) => field.value = val,
                                style: const TextStyle(color: AppColors.textPrimary),
                                decoration: const InputDecoration(
                                  hintText: "Value",
                                  hintStyle: TextStyle(color: AppColors.textSecondary),
                                  border: InputBorder.none,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    )),

                    TextButton.icon(
                      onPressed: vaultController.addField,
                      icon: const Icon(Icons.add, color: AppColors.primary),
                      label: const Text("Add Field", style: TextStyle(color: AppColors.primary)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: vaultController.saveEntry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.background,
                ),
                child: const Text("Encrypt & Save"),
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}