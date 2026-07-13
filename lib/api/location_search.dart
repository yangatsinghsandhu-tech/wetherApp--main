import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:weatherapp_starter_project/utils/api_url.dart';

class LocationResult {
  final String name;
  final String? state;
  final String? country;
  final double lat;
  final double lon;

  const LocationResult({
    required this.name,
    required this.lat,
    required this.lon,
    this.state,
    this.country,
  });

  String get label {
    final parts = <String>[name];
    if (state != null && state!.trim().isNotEmpty) parts.add(state!.trim());
    if (country != null && country!.trim().isNotEmpty) parts.add(country!.trim());
    return parts.join(', ');
  }

  factory LocationResult.fromJson(Map<String, dynamic> json) => LocationResult(
        name: (json['name'] as String?) ?? '',
        state: json['state'] as String?,
        country: json['country'] as String?,
        lat: (json['lat'] as num).toDouble(),
        lon: (json['lon'] as num).toDouble(),
      );
}

class LocationSearchApi {
  Future<List<LocationResult>> searchCity(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final res = await http
        .get(Uri.parse(geocodeDirectUrl(Uri.encodeComponent(q))))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception("Geocoding failed (${res.statusCode}): ${res.body}");
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .cast<Map<String, dynamic>>()
        .map(LocationResult.fromJson)
        .where((e) => e.name.trim().isNotEmpty)
        .toList();
  }

  Future<String?> reverseCity(double lat, double lon) async {
    final res = await http
        .get(Uri.parse(geocodeReverseUrl(lat, lon)))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return null;
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    if (list.isEmpty) return null;
    final json = list.first as Map<String, dynamic>;
    final name = (json['name'] as String?)?.trim();
    return (name == null || name.isEmpty) ? null : name;
  }
}

