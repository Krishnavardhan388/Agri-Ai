import 'weather_model.dart';

enum RiskLevel { unknown, low, moderate, high }

/// Simple rule-of-thumb fungal disease risk from current weather.
class DiseaseRisk {
  final RiskLevel level;
  final String title;
  final String advice;

  const DiseaseRisk(this.level, this.title, this.advice);

  factory DiseaseRisk.fromWeather(WeatherForecast w) {
    if (w.isEstimated) {
      return const DiseaseRisk(RiskLevel.unknown, 'Disease risk unavailable',
          'Live weather could not be loaded. Check your connection and refresh.');
    }
    final warm = w.temperature >= 18 && w.temperature <= 32;
    if (warm && (w.humidity >= 85 || (w.humidity >= 75 && w.rainProbability >= 50))) {
      return const DiseaseRisk(RiskLevel.high, 'High fungal disease risk',
          'Warm and wet conditions. Inspect leaves today, improve drainage and avoid overhead watering.');
    }
    if (w.humidity >= 70 || w.rainProbability >= 50) {
      return const DiseaseRisk(RiskLevel.moderate, 'Moderate disease risk',
          'Check lower leaves for spots over the next few days.');
    }
    return const DiseaseRisk(RiskLevel.low, 'Low disease risk',
        'Current weather is less favourable for fungal disease. Continue weekly checks.');
  }
}
