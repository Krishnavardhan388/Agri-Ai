import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/agri_card.dart';
import '../domain/disease_risk.dart';

class DiseaseRiskCard extends StatelessWidget {
  final DiseaseRisk risk;

  const DiseaseRiskCard({super.key, required this.risk});

  @override
  Widget build(BuildContext context) {
    final color = switch (risk.level) {
      RiskLevel.high => AppColors.alertRed,
      RiskLevel.moderate => AppColors.earthAmber,
      RiskLevel.low => AppColors.primaryGreen,
      RiskLevel.unknown => AppColors.textSecondary,
    };
    return AgriCard(
      border: Border.all(color: color),
      child: Row(
        children: [
          Icon(Icons.coronavirus_outlined, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(risk.title, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 4),
                Text(risk.advice, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
