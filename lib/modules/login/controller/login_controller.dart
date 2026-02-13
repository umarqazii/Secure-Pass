import 'package:cloud_firestore/cloud_firestore.dart'; // Add this
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:get/get.dart';
import 'package:secure_pass/data/models/user_model.dart';
import 'package:secure_pass/routes/app_routes.dart';
import 'package:secure_pass/widgets/ios_style_dialog.dart';

class LoginController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // Firestore instance
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  var isLoading = false.obs;

  Future<void> signInWithGoogle() async {
    try {
      isLoading.value = true;

      // 1. Google Auth Flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        isLoading.value = false;
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 2. Firebase Sign In
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        // 3. Check Firestore for User Document
        await _handleUserDocument(user);
      }

    } on FirebaseAuthException catch (e) {
      AppDialog.show(title: "Login Failed", message: e.message ?? "Error during sign in.");
    } catch (e) {
      AppDialog.show(title: "Error", message: e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _handleUserDocument(User user) async {
    final userDocRef = _firestore.collection('users').doc(user.uid);
    final docSnapshot = await userDocRef.get();

    if (!docSnapshot.exists) {
      // CASE 1: New User -> Create Document (Empty Salt)
      final newUser = UserModel(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName,
        photoUrl: user.photoURL,
        salt: null,     // Not generated yet
        verifier: null, // Not generated yet
      );

      await userDocRef.set(newUser.toMap());

      // Navigate to Create Master Key
      print("New User Created. Go to Master Key Setup.");
      Get.offAllNamed(Routes().getCreateMasterKeyScreen());
    } else {
      // CASE 2: Existing User -> Check status
      final userData = UserModel.fromMap(docSnapshot.data()!);

      if (userData.salt == null || userData.verifier == null) {
        // Incomplete Setup -> Resume Setup
        print("Incomplete Setup. Go to Master Key Setup.");
        Get.offAllNamed(Routes().getCreateMasterKeyScreen());
      } else {
        // Setup Complete -> Go Home
        print("Setup Complete. Go to Home.");
        Get.offAllNamed(Routes().getHomeScreen());
      }
    }
  }

  void signOut() async {
    await _auth.signOut();
    await _googleSignIn.signOut();
  }
}