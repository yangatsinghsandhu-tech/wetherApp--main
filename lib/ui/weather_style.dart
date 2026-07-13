import 'package:flutter/material.dart';

enum WeatherMood { sunny, rainy, cloudy, stormy, snowy, unknown }

class WeatherStyle {
  static const Color bgTop = Color(0xFF0A0E27);
  static const Color bgBottom = Color(0xFF1A1F4B);

  static WeatherMood moodFromCondition(String? condition) {
    final c = (condition ?? '').toLowerCase();
    if (c.contains('thunder') || c.contains('storm')) return WeatherMood.stormy;
    if (c.contains('snow')) return WeatherMood.snowy;
    if (c.contains('rain') || c.contains('drizzle')) return WeatherMood.rainy;
    if (c.contains('cloud') || c.contains('mist') || c.contains('haze')) {
      return WeatherMood.cloudy;
    }
    if (c.contains('clear') || c.contains('sun')) return WeatherMood.sunny;
    return WeatherMood.unknown;
  }

  static WeatherAccent accentForMood(WeatherMood mood) {
    switch (mood) {
      case WeatherMood.sunny:
        return const WeatherAccent(
          primary: Color(0xFFFFC44D),
          secondary: Color(0xFFFF7A18),
          glow: Color(0x66FFC44D),
        );
      case WeatherMood.rainy:
        return const WeatherAccent(
          primary: Color(0xFF23D5E3),
          secondary: Color(0xFF2D7FF9),
          glow: Color(0x6623D5E3),
        );
      case WeatherMood.cloudy:
        return const WeatherAccent(
          primary: Color(0xFFA6B1FF),
          secondary: Color(0xFF8A93C2),
          glow: Color(0x66A6B1FF),
        );
      case WeatherMood.stormy:
        return const WeatherAccent(
          primary: Color(0xFFB26BFF),
          secondary: Color(0xFFFF3D71),
          glow: Color(0x66B26BFF),
        );
      case WeatherMood.snowy:
        return const WeatherAccent(
          primary: Color(0xFFB7F0FF),
          secondary: Color(0xFF6ED6FF),
          glow: Color(0x66B7F0FF),
        );
      case WeatherMood.unknown:
        return const WeatherAccent(
          primary: Color(0xFF7CD6FF),
          secondary: Color(0xFF8A93C2),
          glow: Color(0x667CD6FF),
        );
    }
  }

  /// Placeholder GLBs (replace with your orb .glb URLs/assets later).
  static String glbForMood(WeatherMood mood) {
    switch (mood) {
      case WeatherMood.sunny:
        return 'https://modelviewer.dev/shared-assets/models/RobotExpressive.glb';
      case WeatherMood.rainy:
        return 'https://modelviewer.dev/shared-assets/models/Astronaut.glb';
      case WeatherMood.cloudy:
        return 'https://modelviewer.dev/shared-assets/models/NeilArmstrong.glb';
      case WeatherMood.stormy:
        return 'https://modelviewer.dev/shared-assets/models/Car.glb';
      case WeatherMood.snowy:
        return 'https://modelviewer.dev/shared-assets/models/ShopifyModels/Chair.glb';
      case WeatherMood.unknown:
        return 'https://modelviewer.dev/shared-assets/models/Astronaut.glb';
    }
  }
}

class WeatherAccent {
  final Color primary;
  final Color secondary;
  final Color glow;
  const WeatherAccent({
    required this.primary,
    required this.secondary,
    required this.glow,
  });

  LinearGradient gradient({Alignment begin = Alignment.topLeft}) => LinearGradient(
        begin: begin,
        end: Alignment.bottomRight,
        colors: [primary, secondary],
      );
}

