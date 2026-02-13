import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:secure_pass/core/constants/app_colors.dart';
import 'package:secure_pass/widgets/ios_style_dialog.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cryptography/cryptography.dart'; // Import this for SecretKey type
import 'package:secure_pass/core/security/crypto_service.dart';
import 'package:secure_pass/data/models/user_model.dart';
import 'package:secure_pass/data/models/vault_entry_model.dart';
import 'package:secure_pass/routes/app_routes.dart';
import '../../../data/services/storage_service.dart';

class HomeController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final CryptoService _cryptoService = CryptoService();
  final StorageService _storageService = Get.find<StorageService>();

  // --- STATE ---
  var isVaultLocked = true.obs;
  var isVerifying = false.obs;
  var showSuccessBanner = false.obs;
  var searchQuery = ''.obs;

  /// Run after next successful unlock (e.g. delete entry when vault was locked).
  void Function()? pendingAction;

  // --- CRITICAL SESSION DATA ---
  // This holds the actual encryption key in RAM.
  // It is null when locked, and populated when unlocked.
  SecretKey? _sessionKey;

  // Getter to safely access the key from other parts of the app
  SecretKey get sessionKey {
    if (_sessionKey == null) {
      throw Exception("Attempted to access data while vault is locked.");
    }
    return _sessionKey!;
  }

  final masterPasswordController = TextEditingController();
  final searchController = TextEditingController();

  Future<void> verifyMasterKey() async {
    final password = masterPasswordController.text;
    if (password.isEmpty) return;

    try {
      isVerifying.value = true;

      // 1. Get Salt/Verifier (Local -> Cloud)
      String? saltBase64 = await _storageService.readSecure('salt');
      String? verifierBase64 = await _storageService.readSecure('verifier');

      if (saltBase64 == null || verifierBase64 == null) {
        // Fallback to cloud... (same logic as before)
        final user = _auth.currentUser;
        if (user != null) {
          final doc = await _firestore.collection('users').doc(user.uid).get();
          final data = doc.data();
          if (data != null) {
            saltBase64 = data['salt'];
            verifierBase64 = data['verifier'];
            if(saltBase64 != null) await _storageService.writeSecure('salt', saltBase64);
            if(verifierBase64 != null) await _storageService.writeSecure('verifier', verifierBase64);
          }
        }
      }

      if (saltBase64 == null || verifierBase64 == null) {
        throw "Security data missing.";
      }

      // 2. Derive Key
      final salt = base64Decode(saltBase64);
      final derivedKey = await _cryptoService.deriveKey(password, salt);

      // 3. Verify
      final decryptedString = await _cryptoService.decryptData(verifierBase64, derivedKey);

      if (decryptedString == "VERIFIED") {
        // --- SUCCESS ---
        _sessionKey = derivedKey;
        final action = pendingAction;
        pendingAction = null;

        Get.back();
        masterPasswordController.clear();
        isVaultLocked.value = false;
        showSuccessBanner.value = true;
        Future.delayed(const Duration(seconds: 2), () => showSuccessBanner.value = false);

        if (action != null) action();
      }

    } catch (e) {
      AppDialog.show(title: "Access Denied", message: "Incorrect Master Password");
      _sessionKey = null; // Ensure null on failure
    } finally {
      isVerifying.value = false;
    }
  }

  /// Filters entries by [query] and groups by category. When vault is locked,
  /// only category and title are searchable; when unlocked, field labels/values too.
  static Map<String, List<VaultEntryModel>> filterAndGroupByCategory({
    required List<VaultEntryModel> entries,
    required String query,
    required bool isLocked,
  }) {
    final q = query.trim().toLowerCase();
    List<VaultEntryModel> filtered = entries;

    if (q.isNotEmpty) {
      filtered = entries.where((e) {
        if (e.category.toLowerCase().contains(q)) return true;
        if (e.title.toLowerCase().contains(q)) return true;
        if (!isLocked) {
          for (var f in e.fields) {
            if (f.label.toLowerCase().contains(q) || f.value.toLowerCase().contains(q)) return true;
          }
        }
        return false;
      }).toList();
    }

    final Map<String, List<VaultEntryModel>> grouped = {};
    for (var e in filtered) {
      final cat = e.category.trim().isEmpty ? 'Uncategorized' : e.category.trim();
      grouped.putIfAbsent(cat, () => []).add(e);
    }
    // Sort categories alphabetically (case-insensitive)
    final sortedEntries = Map.fromEntries(
      grouped.entries.toList()..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase())),
    );
    return sortedEntries;
  }

  void clearSearch() {
    searchQuery.value = '';
    searchController.clear();
  }

  @override
  void onClose() {
    searchController.dispose();
    masterPasswordController.dispose();
    super.onClose();
  }

  void logout() async {
    // 1. WIPE THE KEY FROM RAM IMMEDIATELY
    _sessionKey = null;
    isVaultLocked.value = true;

    await _auth.signOut();
    if (await _googleSignIn.isSignedIn()) {
      await _googleSignIn.disconnect();
    } else {
      await _googleSignIn.signOut();
    }
    await _storageService.clearAll();
    Get.offAllNamed(Routes().getLoginScreen());
  }
}