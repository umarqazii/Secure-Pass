class UserModel {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final String? salt; // Base64 encoded salt
  final String? verifier; // Base64 encoded encrypted string to verify Master Key

  UserModel({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.salt,
    this.verifier,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'salt': salt,
      'verifier': verifier,
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  // Create from Firestore Document
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'],
      photoUrl: map['photoUrl'],
      salt: map['salt'],
      verifier: map['verifier'],
    );
  }
}