import 'package:get/get.dart';
import 'package:secure_pass/modules/home/controller/home_controller.dart';

import '../controller/vault_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(HomeController());
    Get.put(VaultController());
  }
}