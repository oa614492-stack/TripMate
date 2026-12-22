import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/weather_model.dart';
import '../../providers/weather_provider.dart';

class WeatherScreen extends StatefulWidget {
  final String initialCity;
  final double? latitude;
  final double? longitude;
  const WeatherScreen({super.key, this.initialCity = 'Alexandria', this.latitude, this.longitude});
  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}
class _WeatherScreenState extends State<WeatherScreen> {
  late final TextEditingController _cityController;
  bool _started = false;
  @override
  void initState() { super.initState(); _cityController = TextEditingController(text: widget.initialCity); }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final weather = context.read<WeatherProvider>();
          if (widget.latitude != null && widget.longitude != null) {
            weather.loadCoordinates(city: widget.initialCity, latitude: widget.latitude!, longitude: widget.longitude!);
          } else {
            weather.load(widget.initialCity);
          }
        }
      });
    }
  }
  @override
  void dispose() { _cityController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeatherProvider>();
    final weather = provider.weather;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Weather for your trip')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text('TRAVEL SMARTER', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: colors.primary, letterSpacing: 2, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('Know before\nyou go.', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: TextField(controller: _cityController, textInputAction: TextInputAction.search,
            onSubmitted: (value) => provider.load(value),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.location_city), hintText: 'Search a city'))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: () => provider.load(_cityController.text),
            icon: const Icon(Icons.search), style: IconButton.styleFrom(minimumSize: const Size(52, 52))),
        ]),
        const SizedBox(height: 20),
        if (provider.loading) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (provider.error != null) Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          const Icon(Icons.cloud_off_outlined, size: 42),
          const SizedBox(height: 10), Text(provider.error!, textAlign: TextAlign.center),
          const SizedBox(height: 12), FilledButton.icon(onPressed: () => provider.load(_cityController.text),
            icon: const Icon(Icons.refresh), label: const Text('Retry')),
        ])))
        else if (weather != null) ...[
          _CurrentWeatherCard(weather: weather),
          const SizedBox(height: 18),
          Text('5-day outlook', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...weather.forecast.map((day) => _ForecastTile(day: day)),
          const SizedBox(height: 16),
          Card(color: colors.secondaryContainer, child: Padding(padding: const EdgeInsets.all(18), child: Row(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.lightbulb_outline, color: colors.onSecondaryContainer),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('TripMate tip', style: TextStyle(fontWeight: FontWeight.bold, color: colors.onSecondaryContainer)),
                const SizedBox(height: 4),
                Text(weather.travelTip, style: TextStyle(color: colors.onSecondaryContainer)),
              ])),
            ],
          ))),
        ] else const Text('Search for a city to see its forecast.'),
        const SizedBox(height: 12),
        Text('Weather data by Open-Meteo', textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
      ]),
    );
  }
}
class _CurrentWeatherCard extends StatelessWidget {
  final WeatherModel weather;
  const _CurrentWeatherCard({required this.weather});
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: LinearGradient(colors: [colors.primary, colors.primary.withValues(alpha: .72)],
        begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.location_on_outlined, color: Colors.white),
          const SizedBox(width: 5), Text(weather.city, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600))]),
        const SizedBox(height: 16),
        Row(children: [
          Icon(_weatherIcon(weather.weatherCode), color: Colors.white, size: 66),
          const SizedBox(width: 16),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${weather.temperature.round()}°', style: const TextStyle(color: Colors.white, fontSize: 54, fontWeight: FontWeight.w300)),
            Text(weather.condition, style: const TextStyle(color: Colors.white70, fontSize: 16)),
          ]),
        ]),
        const Divider(color: Colors.white30, height: 28),
        Row(children: [
          _WeatherStat(icon: Icons.thermostat, label: 'Feels like', value: '${weather.feelsLike.round()}°'),
          _WeatherStat(icon: Icons.water_drop_outlined, label: 'Humidity', value: '${weather.humidity}%'),
          _WeatherStat(icon: Icons.air, label: 'Wind', value: '${weather.windSpeed.round()} km/h'),
        ]),
      ]),
    );
  }
}
class _WeatherStat extends StatelessWidget {
  final IconData icon; final String label, value;
  const _WeatherStat({required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    Icon(icon, color: Colors.white70, size: 19), const SizedBox(height: 5),
    Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
  ]));
}
class _ForecastTile extends StatelessWidget {
  final DailyForecast day;
  const _ForecastTile({required this.day});
  @override
  Widget build(BuildContext context) => Card(margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(leading: Icon(_weatherIcon(day.code), color: Theme.of(context).colorScheme.primary),
      title: Text(day.dayName), subtitle: Text(weatherDescription(day.code)),
      trailing: Text('${day.max.round()}° / ${day.min.round()}°',
        style: const TextStyle(fontWeight: FontWeight.bold))));
}
IconData _weatherIcon(int code) {
  if (code == 0) return Icons.wb_sunny_rounded;
  if (code <= 3) return Icons.cloud_queue_rounded;
  if (code <= 48) return Icons.cloud_rounded;
  if (code <= 67 || (code >= 80 && code <= 82)) return Icons.water_drop_rounded;
  if (code >= 95) return Icons.thunderstorm_rounded;
  return Icons.cloud_rounded;
}
