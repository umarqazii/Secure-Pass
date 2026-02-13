import 'package:get/get.dart';
import '../controller/create_master_key_controller.dart';

class CreateMasterKeyBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(CreateMasterKeyController());
  }
}