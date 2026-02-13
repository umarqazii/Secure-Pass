import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class CryptoService {
  // We use Argon2id for key derivation (State-of-the-art, memory-hard)
  final _argon2 = Argon2id(
    parallelism: 1,
    memory: 65536, // 64 MB of RAM required (tunable)
    iterations: 2,
    hashLength: 32, // We need a 256-bit key (32 bytes)
  );

  // We use AES-GCM for encryption (Standard, authenticated encryption)
  final _algorithm = AesGcm.with256bits();

  /// Generates a random 16-byte salt
  Future<List<int>> generateSalt() async {
    final secretKey = SecretKey(List<int>.filled(16, 0)); // Placeholder
    // In reality, we just need random bytes.
    // A simple way with this package is using a specific random generator or Dart's math.
    // However, the 'cryptography' package doesn't expose a simple random byte generator directly
    // in the high-level API, so we can use Dart's SecureRandom if available,
    // or use a dummy Nonce generation to get random bytes.
    final nonce = _algorithm.newNonce(); // Generates 12 random bytes usually
    // Let's use a cleaner approach for 16 bytes:
    // We can just use the OS random source via a helper or standard library.
    // For simplicity in this example, we'll use a specific package feature or standard Dart.
    // actually, let's strictly use the recommended way:
    return (await SecretKeyData.random(length: 16)).bytes;
  }

  /// Derives a 32-byte AES Key from the Master Password + Salt
  Future<SecretKey> deriveKey(String password, List<int> salt) async {
    final secretKey = await _argon2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return secretKey;
  }

  /// Encrypts a string using the provided SecretKey
  /// Returns: Base64 encoded string containing "Nonce + Ciphertext + Mac"
  Future<String> encryptData(String plaintext, SecretKey key) async {
    final box = await _algorithm.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
    );

    // Combine Nonce + Ciphertext + MAC into a single list
    // Standard format: [Nonce (12 bytes)] [Ciphertext (Variable)] [Mac (16 bytes)]
    final combined = [...box.nonce, ...box.cipherText, ...box.mac.bytes];

    return base64Encode(combined);
  }

  /// Decrypts the Base64 string. Throws exception if MAC is invalid (wrong key).
  Future<String> decryptData(String encryptedBase64, SecretKey key) async {
    final data = base64Decode(encryptedBase64);

    // Extract parts
    final nonce = data.sublist(0, 12);
    final macBytes = data.sublist(data.length - 16);
    final ciphertext = data.sublist(12, data.length - 16);

    final box = SecretBox(
      ciphertext,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    final decryptedBytes = await _algorithm.decrypt(
      box,
      secretKey: key,
    );

    return utf8.decode(decryptedBytes);
  }
}