import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

class StorageService extends GetxService {
  // Create storage instance
  final _secureStorage = const FlutterSecureStorage();

  Future<StorageService> init() async {
    return this;
  }

  // --- Secure Methods ---

  Future<void> writeSecure(String key, String value) async {
    await _secureStorage.write(key: key, value: value);
  }

  Future<String?> readSecure(String key) async {
    return await _secureStorage.read(key: key);
  }

  Future<void> clearAll() async {
    await _secureStorage.deleteAll();
  }
}