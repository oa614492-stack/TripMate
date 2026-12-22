import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/weather_model.dart';
import '../../providers/weather_provider.dart';
import '../../widgets/strings.dart';

class WeatherScreen extends StatefulWidget {
  final String initialCity;
  final double? latitude;
  final double? longitude;

  const WeatherScreen({
    super.key,
    this.initialCity = '',
    this.latitude,
    this.longitude,
  });

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  late final TextEditingController _cityController;
  bool _started = false;
  bool _useCoordinates = false;

  @override
  void initState() {
    super.initState();
    _cityController = TextEditingController(
      text: widget.initialCity.isEmpty
          ? context.read<WeatherProvider>().city
          : widget.initialCity,
    );
    _useCoordinates = widget.latitude != null && widget.longitude != null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final weather = context.read<WeatherProvider>();
      if (_useCoordinates) {
        weather.loadCoordinates(
          city: widget.initialCity,
          latitude: widget.latitude!,
          longitude: widget.longitude!,
        );
      } else if (widget.initialCity.trim().isNotEmpty) {
        weather.load(widget.initialCity);
      }
    });
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final city = _cityController.text.trim();
    if (city.isEmpty) {
      _useCoordinates = false;
      await context.read<WeatherProvider>().load('');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('Enter a city name.'))));
      return;
    }
    _useCoordinates = false;
    FocusScope.of(context).unfocus();
    await context.read<WeatherProvider>().load(city);
  }

  void _retry() {
    if (_useCoordinates) {
      context.read<WeatherProvider>().loadCoordinates(
        city: widget.initialCity,
        latitude: widget.latitude!,
        longitude: widget.longitude!,
      );
    } else {
      _search();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeatherProvider>();
    final weather = provider.weather;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Weather for your trip'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            context.tr('TRAVEL SMARTER'),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.primary,
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('Know before you go.'),
            style: Theme.of(context).textTheme.headlineLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cityController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.location_city),
                    hintText: context.tr('Search a city'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _search,
                icon: const Icon(Icons.search),
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (provider.loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 42),
                    const SizedBox(height: 10),
                    Text(
                      context.tr(provider.error!),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: Text(context.tr('Retry')),
                    ),
                  ],
                ),
              ),
            )
          else if (weather != null) ...[
            _CurrentWeatherCard(weather: weather),
            const SizedBox(height: 18),
            Text(
              context.tr('5-day outlook'),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (weather.forecast.isEmpty)
              Text(context.tr('No weather forecast available.'))
            else
              ...weather.forecast.map((day) => _ForecastTile(day: day)),
            const SizedBox(height: 16),
            Card(
              color: colors.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: colors.onSecondaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('TripMate tip'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: colors.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr(weather.travelTip),
                            style: TextStyle(
                              color: colors.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.tr('Search for a city to see its forecast.'),
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            context.tr('Weather data by Open-Meteo'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _CurrentWeatherCard extends StatelessWidget {
  final WeatherModel weather;
  const _CurrentWeatherCard({required this.weather});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: [colors.primary, colors.primary.withValues(alpha: .72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, color: Colors.white),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  context.tr(weather.city),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                _weatherIcon(weather.weatherCode),
                color: Colors.white,
                size: 66,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${weather.temperature.round()}°',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 54,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    Text(
                      context.tr(weather.condition),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white30, height: 28),
          Row(
            children: [
              _WeatherStat(
                icon: Icons.thermostat,
                label: context.tr('Feels like'),
                value: '${weather.feelsLike.round()}°',
              ),
              _WeatherStat(
                icon: Icons.water_drop_outlined,
                label: context.tr('Humidity'),
                value: '${weather.humidity}%',
              ),
              _WeatherStat(
                icon: Icons.air,
                label: context.tr('Wind'),
                value: '${weather.windSpeed.round()} km/h',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeatherStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _WeatherStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(icon, color: Colors.white70, size: 19),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    ),
  );
}

class _ForecastTile extends StatelessWidget {
  final DailyForecast day;
  const _ForecastTile({required this.day});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(
        _weatherIcon(day.code),
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(context.tr(day.dayName)),
      subtitle: Text(context.tr(weatherDescription(day.code))),
      trailing: Text(
        '${day.max.round()}° / ${day.min.round()}°',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
  );
}

IconData _weatherIcon(int code) {
  if (code == 0) return Icons.wb_sunny_rounded;
  if (code <= 3) return Icons.cloud_queue_rounded;
  if (code <= 48) return Icons.cloud_rounded;
  if (code <= 67 || (code >= 80 && code <= 82)) return Icons.water_drop_rounded;
  if (code >= 95) return Icons.thunderstorm_rounded;
  return Icons.cloud_rounded;
}
