import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:weatherapp_starter_project/api/fetch_weather.dart';
import 'package:weatherapp_starter_project/api/location_search.dart';
import 'package:weatherapp_starter_project/model/weather_data.dart';
import 'package:weatherapp_starter_project/utils/api_url.dart';

class GlobalController extends GetxController {
  // create various variables
  final RxBool _isLoading = true.obs;
  final RxnString _error = RxnString();
  final RxString _locationName = ''.obs;
  final RxInt _aqi = 0.obs;
  final RxString _weatherAlert = ''.obs;
  final RxDouble _lattitude = 0.0.obs;
  final RxDouble _longitude = 0.0.obs;
  final RxInt _currentIndex = 0.obs;

  // instance for them to be called
  RxBool checkLoading() => _isLoading;
  RxnString getError() => _error;
  RxString getLocationName() => _locationName;
  RxInt getAqi() => _aqi;
  RxString getWeatherAlert() => _weatherAlert;
  RxDouble getLattitude() => _lattitude;
  RxDouble getLongitude() => _longitude;

  final weatherData = WeatherData().obs;

  WeatherData getData() {
    return weatherData.value;
  }

  @override
  void onInit() {
    getLocation();
    super.onInit();
  }

  Future<void> _fetchAndSetWeather(double lat, double lon) async {
    final data =
        await FetchWeatherAPI().processData(lat, lon).timeout(const Duration(seconds: 12));
    weatherData.value = data;
    await _fetchAndSetAqi(lat, lon);
    _weatherAlert.value = _buildWeatherAlert();
  }

  Future<void> _fetchAndSetAqi(double lat, double lon) async {
    try {
      final response = await http
          .get(Uri.parse(airPollutionUrl(lat, lon)))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _aqi.value = 0;
        return;
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final list = json['list'] as List<dynamic>?;
      if (list == null || list.isEmpty) {
        _aqi.value = 0;
        return;
      }
      final main = list.first['main'] as Map<String, dynamic>?;
      _aqi.value = (main?['aqi'] as int?) ?? 0;
    } catch (_) {
      _aqi.value = 0;
    }
  }

  String _buildWeatherAlert() {
    final current = weatherData.value.current?.current;
    if (current == null) return "";
    final main = current.weather?.isNotEmpty == true
        ? (current.weather!.first.main ?? "")
        : "";
    final desc = current.weather?.isNotEmpty == true
        ? (current.weather!.first.description ?? "")
        : "";
    final temp = current.temp ?? 0;
    final wind = current.windSpeed ?? 0;

    final m = main.toLowerCase();
    if (m.contains('thunder') || m.contains('storm')) {
      return "Storm risk: avoid outdoor activities unless necessary.";
    }
    if (m.contains('rain') || m.contains('drizzle')) {
      return "Carry an umbrella. Wet conditions expected.";
    }
    if (m.contains('smoke') || m.contains('haze') || _aqi.value >= 4) {
      return "Poor air quality. Consider wearing a mask outside.";
    }
    if (temp >= 38) {
      return "High heat advisory: stay hydrated and avoid direct sun.";
    }
    if (wind >= 13) {
      return "Wind advisory: strong gusts expected.";
    }
    if (desc.isNotEmpty) {
      return "Conditions: $desc";
    }
    return "Weather looks stable for now.";
  }

  Future<void> getLocation() async {
    _isLoading.value = true;
    _error.value = null;

    try {
      final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        throw Exception("Location services are disabled.");
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception("Location permission denied.");
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception("Location permission denied forever. Enable it in settings.");
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 12));

      _lattitude.value = position.latitude;
      _longitude.value = position.longitude;

      // Set a user-friendly location label
      try {
        final placemarks =
            await placemarkFromCoordinates(position.latitude, position.longitude);
        final place = placemarks.isNotEmpty ? placemarks.first : null;
        final label = (place?.locality?.trim().isNotEmpty ?? false)
            ? place!.locality!.trim()
            : '';
        if (label.isNotEmpty) _locationName.value = label;
      } catch (_) {
        // ignore reverse geocode failures
      }

      await _fetchAndSetWeather(position.latitude, position.longitude);
    } catch (e) {
      _error.value = e.toString();
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> setManualLocation({
    required double lat,
    required double lon,
    required String label,
  }) async {
    _isLoading.value = true;
    _error.value = null;
    try {
      _lattitude.value = lat;
      _longitude.value = lon;
      _locationName.value = label;
      await _fetchAndSetWeather(lat, lon);
    } catch (e) {
      _error.value = e.toString();
    } finally {
      _isLoading.value = false;
    }
  }

  Future<List<LocationResult>> searchCities(String query) async {
    return await LocationSearchApi().searchCity(query);
  }

  RxInt getIndex() {
    return _currentIndex;
  }

  Future<void> refreshWeather() => getLocation();
}
