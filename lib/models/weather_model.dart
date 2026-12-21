class WeatherModel {
  final String city;
  final double latitude, longitude, temperature, feelsLike, windSpeed;
  final int humidity, weatherCode;
  final List<DailyForecast> forecast;
  const WeatherModel({required this.city, required this.latitude, required this.longitude,
    required this.temperature, required this.feelsLike, required this.humidity,
    required this.windSpeed, required this.weatherCode, required this.forecast});

  factory WeatherModel.fromJson({required String city, required double latitude,
    required double longitude, required Map<String, dynamic> current,
    required Map<String, dynamic> daily}) {
    final dates = (daily['time'] as List? ?? []).cast<String>();
    final max = (daily['temperature_2m_max'] as List? ?? []).cast<num>();
    final min = (daily['temperature_2m_min'] as List? ?? []).cast<num>();
    final codes = (daily['weather_code'] as List? ?? []).cast<num>();
    final days = <DailyForecast>[];
    for (var i = 0; i < dates.length && i < max.length && i < min.length; i++) {
      days.add(DailyForecast(date: DateTime.parse(dates[i]), max: max[i].toDouble(),
        min: min[i].toDouble(), code: i < codes.length ? codes[i].toInt() : 0));
    }
    return WeatherModel(city: city, latitude: latitude, longitude: longitude,
      temperature: (current['temperature_2m'] as num).toDouble(),
      feelsLike: (current['apparent_temperature'] as num?)?.toDouble() ?? 0,
      humidity: (current['relative_humidity_2m'] as num?)?.toInt() ?? 0,
      windSpeed: (current['wind_speed_10m'] as num?)?.toDouble() ?? 0,
      weatherCode: (current['weather_code'] as num?)?.toInt() ?? 0, forecast: days);
  }
  String get condition => weatherDescription(weatherCode);
  String get travelTip {
    if (weatherCode >= 51 && weatherCode <= 82) return 'A light rain jacket will make your outdoor plans easier.';
    if (weatherCode >= 95) return 'Check local conditions before outdoor activities.';
    if (temperature >= 32) return 'Plan outdoor activities early and keep water with you.';
    if (temperature <= 10) return 'Pack a warm layer for your day out.';
    return 'Great conditions to explore. Keep your camera ready!';
  }
}
class DailyForecast {
  final DateTime date;
  final double max, min;
  final int code;
  const DailyForecast({required this.date, required this.max, required this.min, required this.code});
  String get dayName => const ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][date.weekday - 1];
}
String weatherDescription(int code) {
  if (code == 0) return 'Clear sky';
  if (code <= 3) return 'Partly cloudy';
  if (code <= 48) return 'Foggy';
  if (code <= 57) return 'Drizzle';
  if (code <= 67) return 'Rain';
  if (code <= 77) return 'Snow';
  if (code <= 82) return 'Rain showers';
  if (code <= 86) return 'Snow showers';
  if (code >= 95) return 'Thunderstorm';
  return 'Cloudy';
}
