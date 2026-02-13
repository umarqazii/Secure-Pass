import 'dart:async'; // Required for TimeoutException
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:secure_pass/core/constants/app_colors.dart';
import 'package:secure_pass/core/security/crypto_service.dart';
import 'package:secure_pass/widgets/ios_style_dialog.dart'; // Assuming this is your dialog widget
import 'package:secure_pass/data/models/vault_entry_model.dart';
import 'package:secure_pass/modules/home/controller/home_controller.dart';

class VaultController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CryptoService _cryptoService = CryptoService();

  final HomeController _homeController = Get.find<HomeController>();

  var entries = <VaultEntryModel>[].obs;
  var isLoading = false.obs;

  List<VaultEntryModel> _rawEncryptedCache = [];

  // --- ADD ENTRY FORM STATE ---
  final categoryController = TextEditingController();
  final titleController = TextEditingController();
  var formFields = <VaultField>[].obs;

  @override
  void onInit() {
    super.onInit();
    resetForm();
    fetchEntries();

    ever(_homeController.isVaultLocked, (isLocked) {
      if (isLocked) {
        entries.assignAll(_rawEncryptedCache.map((e) =>
            VaultEntryModel.fromMap(e.toMap(), e.id!)).toList()
        );
      } else {
        _decryptAllEntries();
      }
    });
  }

  void resetForm() {
    categoryController.clear();
    titleController.clear();
    formFields.value = [
      VaultField(label: "Username", value: "", isEncrypted: false, isHidden: false),
      VaultField(label: "Password", value: "", isEncrypted: true, isHidden: true),
    ];
  }

  void addField() {
    formFields.add(VaultField(label: "", value: "", isEncrypted: true, isHidden: false));
  }

  void removeField(int index) {
    formFields.removeAt(index);
  }

  // --- CORE: ENCRYPT & SAVE (FIXED) ---
  Future<void> saveEntry() async {
    if (_homeController.isVaultLocked.value) {
      AppDialog.show(message: "Vault must be unlocked to save data", title: "Error");
      return;
    }

    if (titleController.text.isEmpty || categoryController.text.isEmpty) {
      AppDialog.show(message: "Title and Category are required", title: "Error");
      return;
    }

    try {
      isLoading.value = true;
      Get.back(); // Close BottomSheet

      final uid = _auth.currentUser!.uid;
      final sessionKey = _homeController.sessionKey;

      // 1. Encrypt
      List<VaultField> processedFields = [];
      for (var field in formFields) {
        String finalValue = field.value;
        if (field.isEncrypted) {
          finalValue = await _cryptoService.encryptData(field.value, sessionKey);
        }
        processedFields.add(VaultField(
          label: field.label,
          value: finalValue,
          isEncrypted: field.isEncrypted,
          isHidden: field.isHidden,
        ));
      }

      final newEntry = VaultEntryModel(
        category: categoryController.text,
        title: titleController.text,
        fields: processedFields,
        createdAt: DateTime.now(),
      );

      // 2. Upload with Timeout (The Fix)
      // We wait max 2 seconds for server ack. If offline, it times out but data
      // is already in local cache (thanks to Firestore SDK).
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('vault')
          .add(newEntry.toMap())
          .timeout(const Duration(seconds: 2), onTimeout: () {
        // This is NOT an error. It just means we are offline.
        // We return a dummy value to break the 'await' loop.
        return _firestore.collection('dummy').doc();
      });

      AppDialog.show(message: "Entry Saved", title: "Success");

      // 3. Refresh List
      await fetchEntries();

    } catch (e) {
      AppDialog.show(message: "Save failed: $e",title: "Error");
    } finally {
      isLoading.value = false;
    }
  }

  // --- DELETE ENTRY (FIXED) ---
  Future<void> deleteEntry(String entryId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    // 1. OPTIMISTIC UPDATE: Remove from UI immediately
    // We remove it from both the displayed list and the internal cache instantly.
    // This makes the app feel responsive even if offline.
    entries.removeWhere((e) => e.id == entryId);
    _rawEncryptedCache.removeWhere((e) => e.id == entryId);

    // Provide instant feedback
    Get.back(); // Close any confirmation dialogs if open
    AppDialog.show(message: "Entry Removed", title: "Deleted");

    try {
      // 2. Perform Background Delete
      // We use a timeout so the code doesn't hang indefinitely if the network is flaky.
      // Even if it times out, the Firestore SDK has already queued the delete locally.
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('vault')
          .doc(entryId)
          .delete()
          .timeout(const Duration(seconds: 2), onTimeout: () {
        // If offline, we just exit the await.
        // The SDK will sync the delete when internet returns.
        return;
      });

    } catch (e) {
      // 3. Optional Rollback
      // In a strict environment, if the delete fails (e.g. permission error),
      // you might want to fetchEntries() again to restore the item.
      // But for offline syncing, this is usually unnecessary.
      print("Delete background error (likely offline): $e");
    }
  }

  // --- CORE: FETCH & DECRYPT (FIXED) ---
  Future<void> fetchEntries() async {
    try {
      // Don't show full screen loader on silent refresh, only on initial/manual
      if(entries.isEmpty) isLoading.value = true;

      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      QuerySnapshot snapshot;

      try {
        // STRATEGY: Try fetching from SERVER for 2 seconds.
        // If it hangs, immediately fallback to CACHE.
        snapshot = await _firestore
            .collection('users')
            .doc(uid)
            .collection('vault')
            .orderBy('createdAt', descending: true)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 2));
      } catch (e) {
        // If server fetch fails or times out, force read from CACHE
        print("Network slow or offline, fetching from cache...");
        snapshot = await _firestore
            .collection('users')
            .doc(uid)
            .collection('vault')
            .orderBy('createdAt', descending: true)
            .get(const GetOptions(source: Source.cache));
      }

      final List<VaultEntryModel> loaded = [];
      for (var doc in snapshot.docs) {
        // Safely map data
        final data = doc.data() as Map<String, dynamic>?;
        if(data != null) {
          loaded.add(VaultEntryModel.fromMap(data, doc.id));
        }
      }

      _rawEncryptedCache = loaded;

      if (!_homeController.isVaultLocked.value) {
        entries.assignAll(loaded);
        await _decryptAllEntries();
      } else {
        entries.assignAll(loaded);
      }

    } catch (e) {
      print("Fetch error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _decryptAllEntries() async {
    try {
      // If we don't have the key, stop
      if(_homeController.isVaultLocked.value) return;

      final sessionKey = _homeController.sessionKey;

      List<VaultEntryModel> decryptedList = [];

      for (var entry in _rawEncryptedCache) {
        var newEntry = VaultEntryModel.fromMap(entry.toMap(), entry.id!);
        List<VaultField> newFields = [];

        for (var field in newEntry.fields) {
          String displayValue = field.value;
          if (field.isEncrypted) {
            try {
              displayValue = await _cryptoService.decryptData(field.value, sessionKey);
            } catch (e) {
              displayValue = "⚠️ Error";
            }
          }
          newFields.add(VaultField(
            label: field.label,
            value: displayValue,
            isEncrypted: field.isEncrypted,
            isHidden: field.isHidden,
          ));
        }
        newEntry.fields = newFields;
        decryptedList.add(newEntry);
      }
      entries.assignAll(decryptedList);
    } catch (e) {
      print("Decryption loop error: $e");
    }
  }
}