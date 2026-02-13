import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:secure_pass/core/security/crypto_service.dart';
import 'package:secure_pass/routes/app_routes.dart';
import 'package:secure_pass/widgets/ios_style_dialog.dart';

import '../../../data/services/storage_service.dart';

class CreateMasterKeyController extends GetxController {
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final CryptoService _cryptoService = CryptoService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storageService = Get.find<StorageService>();

  var isLoading = false.obs;

  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Future<void> logout() async {
    try {
      // 1. Sign out from Firebase
      await _auth.signOut();

      // 2. Sign out from Google & Disconnect
      // 'disconnect()' ensures the user is asked which account to use next time
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.disconnect();
      } else {
        await _googleSignIn.signOut();
      }

      // 3. Navigate back to Login (Clear stack)
      Get.offAllNamed(Routes().getLoginScreen());

    } catch (e) {
      AppDialog.show(title: "Error", message: "Logout failed: $e");
    }
  }

  Future<void> createMasterKey() async {
    final password = passwordController.text;

    if (password.length < 8) {
      AppDialog.show(title: "Error", message: "Password must be at least 8 characters");
      return;
    }

    if (password != confirmPasswordController.text) {
      AppDialog.show(title: "Error", message: "Passwords do not match");
      return;
    }

    try {
      isLoading.value = true;
      final user = _auth.currentUser;
      if (user == null) return;

      final saltBytes = await _cryptoService.generateSalt();
      final saltBase64 = base64Encode(saltBytes); // Encode once

      final secretKey = await _cryptoService.deriveKey(password, saltBytes);
      final verifierEncrypted = await _cryptoService.encryptData("VERIFIED", secretKey);

      // 1. Update Firestore (Cloud)
      await _firestore.collection('users').doc(user.uid).update({
        'salt': saltBase64,
        'verifier': verifierEncrypted,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2. Update Local Secure Storage (Offline Cache) [NEW STEP]
      await _storageService.writeSecure('salt', saltBase64);
      await _storageService.writeSecure('verifier', verifierEncrypted);

      AppDialog.show(
        title: "Success",
        message: "Master Key Created & Saved Locally!",
        onPressed: () => Get.offAllNamed(Routes().getHomeScreen()),
      );

    } catch (e) {
      AppDialog.show(title: "Error", message: "Failed to create key: $e");
    } finally {
      isLoading.value = false;
    }
  }
}