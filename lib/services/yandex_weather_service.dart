import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather.dart';

class YandexWeatherService {
  static const String apiKey = 'b24ecd1b-a1fa-49b3-8487-044277670b2c';
  static const String baseUrl = 'https://api.weather.yandex.ru/v2';

  static Future<Weather> getWeather(double lat, double lon) async {
    print('Запрос к Яндекс.Погода: $lat, $lon');
    
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/forecast?lat=$lat&lon=$lon&lang=ru_RU'),
        headers: {
          'X-Yandex-API-Key': apiKey,
        },
      );

      print('Статус ответа: ${response.statusCode}');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        return _parseYandexResponse(jsonData);
      } else {
        throw Exception('Яндекс API ошибка: ${response.statusCode}');
      }
    } catch (e) {
      print('Ошибка: $e');
      throw Exception('Ошибка сети: $e');
    }
  }

  static Weather _parseYandexResponse(Map<String, dynamic> json) {
    final fact = json['fact'];
    
    final temperature = fact['temp'].toDouble();
    final description = fact['condition'];
    
    print('Погода: $temperature°C, $description');
    
    return Weather(
      temperature: temperature,
      description: _translateCondition(description),
    );
  }

  static String _translateCondition(String condition) {
    final conditionMap = {
      'clear': 'Ясно',
      'partly-cloudy': 'Малооблачно',
      'cloudy': 'Облачно',
      'overcast': 'Пасмурно',
      'light-rain': 'Небольшой дождь',
      'rain': 'Дождь',
      'heavy-rain': 'Сильный дождь',
      'showers': 'Ливень',
      'wet-snow': 'Мокрый снег',
      'light-snow': 'Небольшой снег',
      'snow': 'Снег',
      'snow-showers': 'Снегопад',
      'hail': 'Град',
      'thunderstorm': 'Гроза',
      'thunderstorm-with-rain': 'Гроза с дождем',
      'thunderstorm-with-hail': 'Гроза с градом',
    };
    return conditionMap[condition] ?? condition;
  }
}