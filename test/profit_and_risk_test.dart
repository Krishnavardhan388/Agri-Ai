import 'package:flutter_test/flutter_test.dart';
import 'package:agri_ai/features/smart_farming/domain/crop_profit.dart';
import 'package:agri_ai/features/smart_farming/domain/disease_risk.dart';
import 'package:agri_ai/features/smart_farming/domain/weather_model.dart';

void main() {
  test('CropProfit computes profit and break-even price', () {
    final r = CropProfit.calculate(
        seed: 1000, fertilizer: 2000, labour: 3000, other: 0, yieldQuintals: 10, pricePerQuintal: 900);
    expect(r.totalCost, 6000);
    expect(r.profit, 3000);
    expect(r.breakEvenPrice, 600);
  });

  test('DiseaseRisk is unknown for placeholder weather', () {
    expect(DiseaseRisk.fromWeather(WeatherForecast.initial()).level, RiskLevel.unknown);
  });
}
