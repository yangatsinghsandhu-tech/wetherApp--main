import 'dart:convert';

import 'package:weatherapp_starter_project/model/weather_data.dart';
import 'package:http/http.dart' as http;
import 'package:weatherapp_starter_project/model/weather_data_current.dart';
import 'package:weatherapp_starter_project/model/weather_data_daily.dart';
import 'package:weatherapp_starter_project/model/weather_data_hourly.dart';
import 'package:weatherapp_starter_project/utils/api_url.dart';

class FetchWeatherAPI {
  WeatherData? weatherData;

  // procecssing the data from response -> to json
  Future<WeatherData> processData(double lat, double lon) async {
    final currentRes = await http
        .get(Uri.parse(currentWeatherUrl(lat, lon)))
        .timeout(const Duration(seconds: 12));
    if (currentRes.statusCode < 200 || currentRes.statusCode >= 300) {
      throw Exception(
          "Current weather API failed (${currentRes.statusCode}): ${currentRes.body}");
    }

    final forecastRes = await http
        .get(Uri.parse(forecastUrl(lat, lon)))
        .timeout(const Duration(seconds: 12));
    if (forecastRes.statusCode < 200 || forecastRes.statusCode >= 300) {
      throw Exception(
          "Forecast API failed (${forecastRes.statusCode}): ${forecastRes.body}");
    }

    final currentJson = jsonDecode(currentRes.body) as Map<String, dynamic>;
    final forecastJson = jsonDecode(forecastRes.body) as Map<String, dynamic>;

    // Adapt OpenWeather 2.5 responses into the OneCall-like structure
    // expected by the existing model/UI (`current`, `hourly`, `daily`).
    final adapted = _adaptToOneCallShape(
      currentJson: currentJson,
      forecastJson: forecastJson,
    );

    weatherData = WeatherData(
      WeatherDataCurrent.fromJson(adapted),
      WeatherDataHourly.fromJson(adapted),
      WeatherDataDaily.fromJson(adapted),
    );

    return weatherData!;
  }

  Map<String, dynamic> _adaptToOneCallShape({
    required Map<String, dynamic> currentJson,
    required Map<String, dynamic> forecastJson,
  }) {
    final currentMain = (currentJson['main'] as Map<String, dynamic>?) ?? {};
    final currentWind = (currentJson['wind'] as Map<String, dynamic>?) ?? {};
    final currentClouds = (currentJson['clouds'] as Map<String, dynamic>?) ?? {};
    final currentWeather =
        (currentJson['weather'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ??
            const <Map<String, dynamic>>[];

    final current = <String, dynamic>{
      'temp': (currentMain['temp'] as num?)?.toDouble(),
      'feels_like': (currentMain['feels_like'] as num?)?.toDouble(),
      'humidity': currentMain['humidity'],
      'clouds': currentClouds['all'],
      'wind_speed': (currentWind['speed'] as num?)?.toDouble(),
      // Not available on free endpoints; keep null.
      'uvi': null,
      'weather': currentWeather,
    };

    final list = (forecastJson['list'] as List<dynamic>?) ?? const [];

    // Hourly: take the next 24 forecast entries (3-hourly from /forecast).
    // This supports both a 12-item and 24-item UI depending on time format.
    final hourly = list.take(24).map((item) {
      final m = item as Map<String, dynamic>;
      final main = (m['main'] as Map<String, dynamic>?) ?? {};
      final weather =
          (m['weather'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ??
              const <Map<String, dynamic>>[];
      return <String, dynamic>{
        'dt': m['dt'],
        'temp': (main['temp'] as num?)?.toDouble(),
        'weather': weather,
      };
    }).toList();

    // Daily: group forecast entries by date and compute min/max + choose an icon.
    final Map<String, List<Map<String, dynamic>>> byDate = {};
    for (final item in list) {
      final m = item as Map<String, dynamic>;
      final dt = (m['dt'] as int?) ?? 0;
      final dayKey =
          DateTime.fromMillisecondsSinceEpoch(dt * 1000).toIso8601String().split('T')[0];
      (byDate[dayKey] ??= []).add(m);
    }

    final daily = <Map<String, dynamic>>[];
    final sortedKeys = byDate.keys.toList()..sort();
    for (final key in sortedKeys.take(7)) {
      final items = byDate[key]!;
      int? minT;
      int? maxT;
      int? dt;
      String? icon;

      for (final m in items) {
        final main = (m['main'] as Map<String, dynamic>?) ?? {};
        final temp = (main['temp'] as num?)?.round();
        if (temp != null) {
          minT = (minT == null) ? temp : (temp < minT ? temp : minT);
          maxT = (maxT == null) ? temp : (temp > maxT ? temp : maxT);
        }
        dt ??= (m['dt'] as int?);
      }

      // Pick the icon from the middle entry if available (more representative).
      final mid = items[items.length ~/ 2];
      final weathers =
          (mid['weather'] as List<dynamic>?)?.cast<Map<String, dynamic>>();
      icon = (weathers != null && weathers.isNotEmpty) ? weathers[0]['icon'] as String? : null;

      daily.add({
        'dt': dt,
        'temp': {
          'min': minT,
          'max': maxT,
          'day': null,
          'night': null,
          'eve': null,
          'morn': null,
        },
        'weather': [
          {
            'icon': icon,
            'description': (weathers != null && weathers.isNotEmpty)
                ? weathers[0]['description']
                : null,
            'main': (weathers != null && weathers.isNotEmpty)
                ? weathers[0]['main']
                : null,
            'id': (weathers != null && weathers.isNotEmpty) ? weathers[0]['id'] : null,
          }
        ],
      });
    }

    return <String, dynamic>{
      'current': current,
      'hourly': hourly,
      'daily': daily,
    };
  }
}
