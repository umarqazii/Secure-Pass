import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:secure_pass/data/models/user_model.dart';
import 'package:secure_pass/data/services/storage_service.dart';
import 'package:secure_pass/routes/app_routes.dart';
import 'package:secure_pass/widgets/ios_style_dialog.dart';

class SplashController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storageService = Get.find<StorageService>(); // Get Service

  @override
  void onReady() {
    super.onReady();
    _handleInitialNavigation();
  }

  Future<void> _handleInitialNavigation() async {
    await Future.delayed(const Duration(seconds: 2));

    final User? user = _auth.currentUser;

    if (user == null) {
      Get.offAllNamed(Routes().getLoginScreen());
    } else {
      await _checkUserSetupStatus(user.uid);
    }
  }

  Future<void> _checkUserSetupStatus(String uid) async {
    // STRATEGY:
    // 1. Check Local Storage (Fastest & Offline friendly)
    // 2. If missing locally, Check Firestore (Sync)

    final localSalt = await _storageService.readSecure('salt');
    final localVerifier = await _storageService.readSecure('verifier');

    if (localSalt != null && localVerifier != null) {
      // --- CASE A: Found Locally (Offline Ready) ---
      print("User found in local storage. Navigate to Home.");
      Get.offAllNamed(Routes().getHomeScreen());

      // Optional: Background Sync (Update local if cloud changed)
      _syncWithCloud(uid);
      return;
    }

    // --- CASE B: Not found locally (First login on new device) ---
    try {
      final docSnapshot = await _firestore.collection('users').doc(uid).get();

      if (!docSnapshot.exists) {
        Get.offAllNamed(Routes().getLoginScreen());
        return;
      }

      final userModel = UserModel.fromMap(docSnapshot.data()!);

      if (userModel.salt != null && userModel.verifier != null) {
        // Found in Cloud -> Save to Local -> Go Home
        await _storageService.writeSecure('salt', userModel.salt!);
        await _storageService.writeSecure('verifier', userModel.verifier!);

        Get.offAllNamed(Routes().getHomeScreen());
      } else {
        // Incomplete Setup
        Get.offAllNamed(Routes().getCreateMasterKeyScreen());
      }
    } catch (e) {
      // Offline and no local data?
      AppDialog.show(
        title: "Connection Error",
        message: "Please connect to internet for first setup.",
        onPressed: () => Get.offAllNamed(Routes().getLoginScreen()),
      );
    }
  }

  Future<void> _syncWithCloud(String uid) async {
    // Silent background sync code can go here
  }
}