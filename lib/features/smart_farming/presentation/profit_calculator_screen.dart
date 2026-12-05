import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/agri_card.dart';
import '../domain/crop_profit.dart';

class ProfitCalculatorScreen extends StatefulWidget {
  const ProfitCalculatorScreen({super.key});

  @override
  State<ProfitCalculatorScreen> createState() => _ProfitCalculatorScreenState();
}

class _ProfitCalculatorScreenState extends State<ProfitCalculatorScreen> {
  static const _labels = [
    'Seed cost (₹)',
    'Fertilizer and pesticide cost (₹)',
    'Labour cost (₹)',
    'Other costs (₹)',
    'Expected yield (quintals)',
    'Mandi price per quintal (₹)',
  ];

  final _controllers = List.generate(_labels.length, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  double _value(int i) {
    final v = double.tryParse(_controllers[i].text.trim()) ?? 0;
    return v.isFinite && v > 0 ? v : 0;
  }

  @override
  Widget build(BuildContext context) {
    final result = CropProfit.calculate(
      seed: _value(0),
      fertilizer: _value(1),
      labour: _value(2),
      other: _value(3),
      yieldQuintals: _value(4),
      pricePerQuintal: _value(5),
    );
    final breakEven = result.breakEvenPrice;
    final isLoss = result.profit < 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Crop Profit Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var i = 0; i < _labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _controllers[i],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: _labels[i], border: const OutlineInputBorder()),
                onChanged: (_) => setState(() {}),
              ),
            ),
          AgriCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total cost: ₹${result.totalCost.toStringAsFixed(0)}'),
                Text('Expected revenue: ₹${result.revenue.toStringAsFixed(0)}'),
                const SizedBox(height: 8),
                Text(
                  '${isLoss ? "Loss" : "Profit"}: ₹${result.profit.abs().toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isLoss ? AppColors.alertRed : AppColors.primaryGreen,
                  ),
                ),
                if (breakEven != null)
                  Text('Break-even price: ₹${breakEven.toStringAsFixed(0)} per quintal'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
