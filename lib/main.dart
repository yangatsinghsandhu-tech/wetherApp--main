import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:weatherapp_starter_project/controller/settings_controller.dart';
import 'package:weatherapp_starter_project/screens/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final settings = Get.put(SettingsController(), permanent: true);

    final darkBase = ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.dark().copyWith(
        surface: Colors.transparent,
      ),
    );
    final lightBase = ThemeData.light(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.light().copyWith(
        surface: Colors.transparent,
      ),
    );

    return Obx(() {
      return GetMaterialApp(
        home: const HomeScreen(),
        title: "Weather",
        debugShowCheckedModeBanner: false,
        theme: lightBase,
        darkTheme: darkBase,
        themeMode: settings.themeMode.value,
      );
    });
  }
}
