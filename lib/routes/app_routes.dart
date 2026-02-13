import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:secure_pass/modules/create_master_ley/binding/create_master_key_binding.dart';
import 'package:secure_pass/modules/create_master_ley/screen/create_master_key_screen.dart';
import 'package:secure_pass/modules/home/binding/home_binding.dart';
import 'package:secure_pass/modules/home/screen/home_screen.dart';
import 'package:secure_pass/modules/login/binding/login_binding.dart';
import 'package:secure_pass/modules/login/screen/login_screen.dart';
import 'package:secure_pass/modules/splash/binding/splash_binding.dart';
import 'package:secure_pass/modules/splash/screen/splash_screen.dart';


class Routes {
  static final Routes _sharedInstance = Routes._internal();

  factory Routes() {
    return _sharedInstance;
  }

  Routes._internal();

  //Define Routes Below
  String getLoginScreen() => LoginScreen.id;
  String getSplashScreen() => SplashScreen.id;
  String getCreateMasterKeyScreen() => CreateMasterKeyScreen.id;
  String getHomeScreen()=> HomeScreen.id;
  
  List<GetPage> routeMap = [
    GetPage(
      name: SplashScreen.id,
      binding: SplashBinding(),
      page: () => const SplashScreen(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: LoginScreen.id,
      binding: LoginBinding(),
      page: () => const LoginScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: CreateMasterKeyScreen.id,
      binding: CreateMasterKeyBinding(),
      page: () => const CreateMasterKeyScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: HomeScreen.id,
      binding: HomeBinding(),
      page: () => const HomeScreen(),
      transition: Transition.rightToLeft,
    ),
  ];
}
