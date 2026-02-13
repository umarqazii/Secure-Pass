import 'package:get/get.dart';
import 'package:secure_pass/modules/login/controller/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    // Inject the controller directly
    Get.put<LoginController>(LoginController());
  }
}