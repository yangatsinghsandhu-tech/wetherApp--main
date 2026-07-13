import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:weatherapp_starter_project/api/location_search.dart';
import 'package:weatherapp_starter_project/controller/global_controller.dart';
import 'package:weatherapp_starter_project/controller/settings_controller.dart';
import 'package:weatherapp_starter_project/model/weather_data_hourly.dart';
import 'package:weatherapp_starter_project/ui/weather_style.dart';
import 'package:weatherapp_starter_project/ui/widgets/cracked_glass.dart';
import 'package:weatherapp_starter_project/ui/widgets/glass_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalController globalController =
      Get.put(GlobalController(), permanent: true);
  final SettingsController settings = Get.find<SettingsController>();

  int _selectedHourIndex = 0;
  int _heroNonce = 0;

  void _bumpHero() => setState(() => _heroNonce++);

  Future<void> _openCitySearch(BuildContext context) async {
    final selected = await showModalBottomSheet<LocationResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CitySearchSheet(globalController: globalController),
    );
    if (selected == null) return;
    await globalController.setManualLocation(
      lat: selected.lat,
      lon: selected.lon,
      label: selected.label,
    );
    settings.locationLabel.value = selected.label;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [WeatherStyle.bgTop, WeatherStyle.bgBottom]
                : const [Color(0xFFF5F7FF), Color(0xFFE9EEFF)],
          ),
        ),
        child: SafeArea(
          child: Obx(() {
            final isLoading = globalController.checkLoading().isTrue;
            final error = globalController.getError().value;

            if (isLoading) {
              return _LoadingView(spinKey: ValueKey(_heroNonce));
            }

            if (error != null && error.trim().isNotEmpty) {
              return _ErrorView(
                message: error,
                onRetry: () async {
                  _bumpHero();
                  await globalController.refreshWeather();
                },
              );
            }

            final current = globalController.getData().getCurrentWeather().current;
            final hourly = globalController.getData().getHourlyWeather().hourly;

            final conditionMain =
                (current.weather?.isNotEmpty == true ? current.weather!.first.main : null);
            final conditionDesc = (current.weather?.isNotEmpty == true
                ? (current.weather!.first.description ?? '')
                : '');
            final mood = WeatherStyle.moodFromCondition(conditionMain);
            final accent = WeatherStyle.accentForMood(mood);

            final selected = (_selectedHourIndex >= 0 && _selectedHourIndex < hourly.length)
                ? hourly[_selectedHourIndex]
                : null;
            final heroTempC = selected?.temp ?? current.temp ?? 0;
            final heroIcon = selected?.weather?.isNotEmpty == true
                ? (selected!.weather!.first.icon ?? '01d')
                : (current.weather?.isNotEmpty == true
                    ? (current.weather!.first.icon ?? '01d')
                    : '01d');

            final unit = settings.tempUnit.value;
            final is24 = settings.timeFormat.value == TimeFormat.h24;
            final tempSuffix = unit == TempUnit.fahrenheit ? '°F' : '°C';
            final heroTemp = unit == TempUnit.fahrenheit ? _cToF(heroTempC) : heroTempC;
            final aqi = globalController.getAqi().value;
            final alert = globalController.getWeatherAlert().value;

            return RefreshIndicator(
              onRefresh: () async {
                _bumpHero();
                await globalController.refreshWeather();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                children: [
                  _HeaderRow(
                    locationLabel: globalController.getLocationName().value,
                    accent: accent,
                    isDark: isDark,
                    onOpenSettings: () => _openSettings(context),
                    onOpenSearch: () => _openCitySearch(context),
                  )
                      .animate()
                      .fadeIn(duration: 350.ms)
                      .moveY(begin: -10, end: 0, duration: 350.ms),
                  const SizedBox(height: 16),
                  _MainWeatherCard(
                    accent: accent,
                    isDark: isDark,
                    iconCode: heroIcon,
                    mood: mood,
                    conditionLabel:
                        conditionDesc.isNotEmpty ? conditionDesc : (conditionMain ?? ''),
                    tempValue: heroTemp,
                    tempSuffix: tempSuffix,
                    windSpeed: current.windSpeed ?? 0,
                    humidity: current.humidity ?? 0,
                    aqi: aqi,
                    heroKey: ValueKey(_heroNonce),
                  )
                      .animate()
                      .fadeIn(duration: 450.ms, delay: 80.ms)
                      .scale(begin: const Offset(0.98, 0.98), end: const Offset(1, 1)),
                  if (alert.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      opacity: isDark ? 0.10 : 0.65,
                      borderColor:
                          (isDark ? Colors.white : const Color(0xFF0A0E27))
                              .withValues(alpha: 0.1),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: accent.primary, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              alert,
                              style: TextStyle(
                                color: (isDark ? Colors.white : const Color(0xFF0A0E27))
                                    .withValues(alpha: 0.92),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 350.ms)
                        .moveY(begin: 8, end: 0),
                  ],
                  const SizedBox(height: 18),
                  _HourlyForecastList(
                    accent: accent,
                    hourly: hourly,
                    selectedIndex: _selectedHourIndex,
                    is24Hour: is24,
                    unit: unit,
                    isDark: isDark,
                    onSelect: (i) {
                      setState(() => _selectedHourIndex = i);
                      _bumpHero();
                    },
                  ).animate().fadeIn(duration: 400.ms, delay: 120.ms),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  int _cToF(int c) => ((c * 9) / 5 + 32).round();

  void _openSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SettingsSheet(
        globalController: globalController,
        settings: settings,
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  final String locationLabel;
  final WeatherAccent accent;
  final bool isDark;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenSearch;

  const _HeaderRow({
    required this.locationLabel,
    required this.accent,
    required this.isDark,
    required this.onOpenSettings,
    required this.onOpenSearch,
  });

  @override
  Widget build(BuildContext context) {
    final date = MaterialLocalizations.of(context).formatFullDate(DateTime.now());
    final fg = isDark ? Colors.white : const Color(0xFF0A0E27);

    return Column(
      children: [
        Row(
          children: [
            Icon(Icons.location_on, color: fg.withValues(alpha: 0.9)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    locationLabel.isNotEmpty ? locationLabel : "Current location",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    date,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: fg.withValues(alpha: 0.65),
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: fg.withValues(alpha: 0.14)),
                color: (isDark ? Colors.white : fg).withValues(alpha: 0.06),
              ),
              child: IconButton(
                onPressed: onOpenSettings,
                icon: Icon(Icons.settings, color: accent.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onOpenSearch,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: fg.withValues(alpha: 0.12)),
              color: (isDark ? Colors.white : fg).withValues(alpha: 0.06),
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: fg.withValues(alpha: 0.75), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Search city...",
                    style: TextStyle(
                      color: fg.withValues(alpha: 0.70),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: fg.withValues(alpha: 0.55)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MainWeatherCard extends StatelessWidget {
  final WeatherAccent accent;
  final bool isDark;
  final String conditionLabel;
  final String iconCode;
  final WeatherMood mood;
  final int tempValue;
  final String tempSuffix;
  final double windSpeed;
  final int humidity;
  final int aqi;
  final Key heroKey;

  const _MainWeatherCard({
    required this.accent,
    required this.isDark,
    required this.conditionLabel,
    required this.iconCode,
    required this.mood,
    required this.tempValue,
    required this.tempSuffix,
    required this.windSpeed,
    required this.humidity,
    required this.aqi,
    required this.heroKey,
  });

  IconData _iconForMood(WeatherMood mood) {
    switch (mood) {
      case WeatherMood.sunny:
        return Icons.wb_sunny_rounded;
      case WeatherMood.rainy:
        return Icons.grain_rounded;
      case WeatherMood.cloudy:
        return Icons.cloud_rounded;
      case WeatherMood.stormy:
        return Icons.thunderstorm_rounded;
      case WeatherMood.snowy:
        return Icons.ac_unit_rounded;
      case WeatherMood.unknown:
        return Icons.air_rounded;
    }
  }

  _MoodMetric _primaryMetricForMood() {
    switch (mood) {
      case WeatherMood.sunny:
        return const _MoodMetric(Icons.wb_sunny_rounded, "Sunny");
      case WeatherMood.rainy:
        return const _MoodMetric(Icons.umbrella_rounded, "Rain");
      case WeatherMood.cloudy:
        return const _MoodMetric(Icons.cloud_rounded, "Cloudy");
      case WeatherMood.stormy:
        return const _MoodMetric(Icons.flash_on_rounded, "Storm");
      case WeatherMood.snowy:
        return const _MoodMetric(Icons.ac_unit_rounded, "Snow");
      case WeatherMood.unknown:
        return const _MoodMetric(Icons.masks_outlined, "Air");
    }
  }

  String _aqiLabel(int aqi) {
    switch (aqi) {
      case 1:
        return "AQI Good";
      case 2:
        return "AQI Fair";
      case 3:
        return "AQI Moderate";
      case 4:
        return "AQI Poor";
      case 5:
        return "AQI Very Poor";
      default:
        return "AQI --";
    }
  }

  Widget _weatherVisual(Color fg) {
    final isNight = iconCode.endsWith('n');
    final sunMoon = Icon(
      isNight ? Icons.nightlight_round : Icons.wb_sunny_rounded,
      size: 110,
      color: isNight ? const Color(0xFFFFE08A) : const Color(0xFFFFB35C),
    );

    switch (mood) {
      case WeatherMood.sunny:
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFBE66).withValues(alpha: 0.25),
              ),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 0.92, end: 1.08, duration: 1800.ms)
                .fade(begin: 0.3, end: 0.75, duration: 1800.ms),
            sunMoon,
          ],
        );
      case WeatherMood.cloudy:
        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned(top: 28, child: sunMoon),
            const Icon(Icons.cloud_rounded, size: 130, color: Color(0xFFE9EEF7))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveX(begin: -8, end: 8, duration: 2200.ms),
          ],
        );
      case WeatherMood.rainy:
        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned(top: 20, child: sunMoon),
            const Icon(Icons.cloud_rounded, size: 130, color: Color(0xFFE9EEF7)),
            const Positioned.fill(
              child: Align(
                alignment: Alignment.center,
                child: _RainParticles(),
              ),
            ),
          ],
        );
      case WeatherMood.stormy:
        return Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.cloud_rounded, size: 130, color: Color(0xFFDCE2EF)),
            Positioned(
              bottom: 18,
              child: Icon(Icons.flash_on_rounded,
                  size: 62, color: Colors.amber.withValues(alpha: 0.95)),
            )
                .animate(onPlay: (c) => c.repeat())
                .fade(begin: 0.2, end: 1, duration: 350.ms)
                .then(delay: 900.ms),
          ],
        );
      case WeatherMood.snowy:
        return Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.cloud_rounded, size: 130, color: Color(0xFFE9EEF7)),
            Positioned(
              bottom: 22,
              child: Icon(Icons.ac_unit_rounded,
                  size: 38, color: fg.withValues(alpha: 0.9)),
            )
                .animate(onPlay: (c) => c.repeat())
                .rotate(duration: 1800.ms)
                .moveY(begin: -4, end: 4, duration: 1800.ms),
          ],
        );
      case WeatherMood.unknown:
        return Icon(_iconForMood(mood), size: 95, color: fg.withValues(alpha: 0.9))
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scaleXY(begin: 0.94, end: 1.06, duration: 1500.ms);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? Colors.white : const Color(0xFF0A0E27);
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      opacity: isDark ? 0.10 : 0.65,
      borderColor: (isDark ? Colors.white : const Color(0xFF0A0E27))
          .withValues(alpha: 0.10),
      child: Column(
        children: [
          // Large blank container that dynamically displays a weather icon/image.
          Container(
            height: 250,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.glow.withValues(alpha: 0.28),
                  (isDark ? Colors.white : const Color(0xFF0A0E27))
                      .withValues(alpha: 0.04),
                ],
              ),
              border: Border.all(
                color: (isDark ? Colors.white : const Color(0xFF0A0E27))
                    .withValues(alpha: 0.10),
              ),
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: 320.ms,
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: Stack(
                key: ValueKey("${mood.name}-$iconCode-$heroKey"),
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: accent.gradient(begin: Alignment.topCenter),
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 34,
                          spreadRadius: 5,
                          color: accent.glow.withValues(alpha: 0.35),
                        )
                      ],
                    ),
                  ),
                  _weatherVisual(fg),
                ],
              ).animate(key: heroKey).scale(
                    duration: 450.ms,
                    curve: Curves.easeOutBack,
                    begin: const Offset(0.92, 0.92),
                    end: const Offset(1, 1),
                  ),
            ),
          ),
          const SizedBox(height: 14),
          // Requirement: temperature prominently centered.
          Text(
            "$tempValue$tempSuffix",
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            conditionLabel,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: accent.primary.withValues(alpha: isDark ? 0.95 : 0.85),
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Builder(builder: (_) {
            final primary = _primaryMetricForMood();
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _MetricMini(
                  icon: primary.icon,
                  label: primary.label,
                  isDark: isDark,
                ),
                _MetricMini(
                  icon: Icons.air_rounded,
                  label: "${windSpeed.toStringAsFixed(0)} km/h",
                  isDark: isDark,
                ),
                _MetricMini(
                  icon: Icons.water_drop_outlined,
                  label: "$humidity%",
                  isDark: isDark,
                ),
                _MetricMini(
                  icon: Icons.masks_outlined,
                  label: _aqiLabel(aqi),
                  isDark: isDark,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _MoodMetric {
  final IconData icon;
  final String label;
  const _MoodMetric(this.icon, this.label);
}

class _MetricMini extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;
  const _MetricMini({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? Colors.white : const Color(0xFF0A0E27);
    return Row(
      children: [
        Icon(icon, size: 16, color: fg.withValues(alpha: 0.85)),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: fg.withValues(alpha: 0.88),
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _HourlyForecastList extends StatelessWidget {
  final WeatherAccent accent;
  final List<Hourly> hourly;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool is24Hour;
  final TempUnit unit;
  final bool isDark;

  const _HourlyForecastList({
    required this.accent,
    required this.hourly,
    required this.selectedIndex,
    required this.onSelect,
    required this.is24Hour,
    required this.unit,
    required this.isDark,
  });

  int _cToF(int c) => ((c * 9) / 5 + 32).round();

  String _formatTime(int unixSeconds) {
    final dt = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000);
    final f = is24Hour ? DateFormat('HH:mm') : DateFormat('h:mm a');
    return f.format(dt);
  }

  @override
  Widget build(BuildContext context) {
    // Requirement: adjust by time format and keep it mobile-clean.
    final maxItems = is24Hour ? 24 : 12;
    final count = hourly.length < maxItems ? hourly.length : maxItems;
    final fg = isDark ? Colors.white : const Color(0xFF0A0E27);
    final int safeSelected =
        count == 0 ? 0 : selectedIndex.clamp(0, count - 1).toInt();

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      opacity: isDark ? 0.10 : 0.65,
      borderColor: fg.withValues(alpha: 0.10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Hourly forecast",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          if (count > 1) ...[
            Row(
              children: [
                Text(
                  _formatTime(hourly[safeSelected].dt ?? 0),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: fg.withValues(alpha: 0.82),
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                Text(
                  "Drag timeline",
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: fg.withValues(alpha: 0.60),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: accent.primary,
                inactiveTrackColor: fg.withValues(alpha: 0.20),
                thumbColor: accent.secondary,
                overlayColor: accent.glow.withValues(alpha: 0.25),
              ),
              child: Slider(
                value: safeSelected.toDouble(),
                min: 0,
                max: (count - 1).toDouble(),
                divisions: count - 1,
                onChanged: (value) => onSelect(value.round()),
              ),
            ),
            const SizedBox(height: 6),
          ],
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: count,
              itemBuilder: (context, index) {
                final item = hourly[index];
                final isSelected = index == safeSelected;
                final dt = item.dt ?? 0;
                final tempC = item.temp ?? 0;
                final temp = unit == TempUnit.fahrenheit ? _cToF(tempC) : tempC;
                final icon = item.weather?.isNotEmpty == true
                    ? (item.weather!.first.icon ?? '01d')
                    : '01d';

                return GestureDetector(
                  onTap: () => onSelect(index),
                  child: AnimatedContainer(
                    duration: 220.ms,
                    curve: Curves.easeOut,
                    width: 100,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? accent.primary.withValues(alpha: 0.70)
                            : fg.withValues(alpha: 0.10),
                      ),
                      color: (isDark ? Colors.white : fg)
                          .withValues(alpha: isSelected ? 0.10 : 0.06),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatTime(dt),
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: fg.withValues(alpha: 0.88),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Image.network(
                          "https://openweathermap.org/img/wn/$icon@2x.png",
                          width: 34,
                          height: 34,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.cloud,
                            color: fg.withValues(alpha: 0.65),
                            size: 22,
                          ),
                        ),
                        Text(
                          "$temp°",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(width: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSheet extends StatefulWidget {
  final GlobalController globalController;
  final SettingsController settings;
  const _SettingsSheet({
    required this.globalController,
    required this.settings,
  });

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 14,
      ),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    "Settings",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Obx(() {
                final isF = widget.settings.tempUnit.value == TempUnit.fahrenheit;
                return SwitchListTile.adaptive(
                  value: isF,
                  onChanged: widget.settings.toggleTempUnit,
                  title: const Text("Temperature unit",
                      style: TextStyle(color: Colors.white)),
                  subtitle: Text(isF ? "Fahrenheit (°F)" : "Celsius (°C)",
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7))),
                );
              }),
              Obx(() {
                final light = widget.settings.themeMode.value == ThemeMode.light;
                return SwitchListTile.adaptive(
                  value: light,
                  onChanged: widget.settings.toggleTheme,
                  title: const Text("Theme mode",
                      style: TextStyle(color: Colors.white)),
                  subtitle: Text(light ? "Light mode" : "Dark mode",
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7))),
                );
              }),
              Obx(() {
                final is24 = widget.settings.timeFormat.value == TimeFormat.h24;
                return SwitchListTile.adaptive(
                  value: is24,
                  onChanged: widget.settings.toggleTimeFormat,
                  title: const Text("Time format",
                      style: TextStyle(color: Colors.white)),
                  subtitle: Text(is24 ? "24-hour" : "12-hour (AM/PM)",
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7))),
                );
              }),
              const SizedBox(height: 10),
              Text(
                "Location",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () async {
                  final nav = Navigator.of(context);
                  await widget.globalController.getLocation();
                  if (!mounted) return;
                  nav.pop();
                },
                icon: const Icon(Icons.my_location),
                label: const Text("Use current device location"),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ).animate().moveY(begin: 18, end: 0, duration: 260.ms).fadeIn(duration: 260.ms),
    );
  }
}

class _CitySearchSheet extends StatefulWidget {
  final GlobalController globalController;
  const _CitySearchSheet({required this.globalController});

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<LocationResult> _results = const [];
  bool _searching = false;
  String? _searchError;

  Future<void> _runSearch(String q) async {
    final query = q.trim();
    if (query.isEmpty) {
      setState(() {
        _results = const [];
        _searchError = null;
      });
      return;
    }
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final res = await widget.globalController.searchCities(query);
      setState(() => _results = res);
    } catch (e) {
      setState(() => _searchError = e.toString());
    } finally {
      setState(() => _searching = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 14,
      ),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text("Search City",
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20)),
                const Spacer(),
                IconButton(
                  onPressed: () => nav.pop(),
                  icon: const Icon(Icons.close, color: Colors.white70),
                ),
              ],
            ),
            TextField(
              controller: _searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Enter city name",
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                suffixIcon: IconButton(
                  onPressed: () => _runSearch(_searchController.text),
                  icon: const Icon(Icons.arrow_forward, color: Colors.white),
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                ),
              ),
              onSubmitted: _runSearch,
            ),
            const SizedBox(height: 10),
            if (_searching)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            if (_searchError != null)
              Text(_searchError!,
                  style: const TextStyle(color: Color(0xFFFF5C7A))),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _results.length,
                itemBuilder: (context, i) {
                  final r = _results[i];
                  return ListTile(
                    title: Text(r.label, style: const TextStyle(color: Colors.white)),
                    subtitle: Text(
                      "${r.lat.toStringAsFixed(3)}, ${r.lon.toStringAsFixed(3)}",
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                    ),
                    onTap: () => nav.pop(r),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RainParticles extends StatefulWidget {
  const _RainParticles();

  @override
  State<_RainParticles> createState() => _RainParticlesState();
}

class _RainParticlesState extends State<_RainParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
          ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return CustomPaint(
          size: const Size(120, 70),
          painter: _RainPainter(_controller.value),
        );
      },
    );
  }
}

class _RainPainter extends CustomPainter {
  final double progress;
  _RainPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blueAccent.withValues(alpha: 0.8)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const dropsX = [18.0, 42.0, 68.0, 92.0];
    for (int i = 0; i < dropsX.length; i++) {
      final phase = (progress + i * 0.17) % 1.0;
      final y = 10 + phase * 44;
      canvas.drawLine(Offset(dropsX[i], y), Offset(dropsX[i] - 5, y + 12), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RainPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _LoadingView extends StatelessWidget {
  final Key spinKey;
  const _LoadingView({required this.spinKey});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.blur_circular,
                    color: Colors.white.withValues(alpha: 0.9), size: 42)
                .animate(key: spinKey)
                .rotate(duration: 900.ms, curve: Curves.easeInOut),
            const SizedBox(height: 14),
            Text(
              "Loading weather…",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Center(
        child: CrackedGlassOverlay(
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    size: 52, color: Color(0xFFFF5C7A)),
                const SizedBox(height: 10),
                Text(
                  "Couldn't load weather",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text("Retry"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

