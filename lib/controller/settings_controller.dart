import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum TempUnit { celsius, fahrenheit }
enum TimeFormat { h12, h24 }

class SettingsController extends GetxController {
  final Rx<TempUnit> tempUnit = TempUnit.celsius.obs;
  final Rx<TimeFormat> timeFormat = TimeFormat.h12.obs;
  final Rx<ThemeMode> themeMode = ThemeMode.dark.obs;

  // Display-only name for the selected location (city, etc.).
  final RxString locationLabel = ''.obs;

  void toggleTempUnit(bool useF) {
    tempUnit.value = useF ? TempUnit.fahrenheit : TempUnit.celsius;
  }

  void toggleTimeFormat(bool use24h) {
    timeFormat.value = use24h ? TimeFormat.h24 : TimeFormat.h12;
  }

  void toggleTheme(bool lightMode) {
    themeMode.value = lightMode ? ThemeMode.light : ThemeMode.dark;
  }
}

