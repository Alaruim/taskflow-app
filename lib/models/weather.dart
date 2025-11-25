// models/weather.dart
class Weather {
  final double temperature;
  final String description;

  Weather({
    required this.temperature,
    required this.description,
  });

  // Для отладки
  @override
  String toString() {
    return 'Weather{temperature: $temperature, description: $description}';
  }
}