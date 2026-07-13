import 'package:weatherapp_starter_project/api/api_key.dart';

String currentWeatherUrl(double lat, double lon) =>
    "https://api.openweathermap.org/data/2.5/weather?lat=$lat&lon=$lon&appid=$apiKey&units=metric";

String forecastUrl(double lat, double lon) =>
    "https://api.openweathermap.org/data/2.5/forecast?lat=$lat&lon=$lon&appid=$apiKey&units=metric";

String geocodeDirectUrl(String query) =>
    "https://api.openweathermap.org/geo/1.0/direct?q=$query&limit=5&appid=$apiKey";

String geocodeReverseUrl(double lat, double lon) =>
    "https://api.openweathermap.org/geo/1.0/reverse?lat=$lat&lon=$lon&limit=1&appid=$apiKey";

String airPollutionUrl(double lat, double lon) =>
    "https://api.openweathermap.org/data/2.5/air_pollution?lat=$lat&lon=$lon&appid=$apiKey";
