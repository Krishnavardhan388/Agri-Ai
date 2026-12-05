class CropProfit {
  final double totalCost;
  final double revenue;
  final double yieldQuintals;

  const CropProfit({required this.totalCost, required this.revenue, required this.yieldQuintals});

  factory CropProfit.calculate({
    required double seed,
    required double fertilizer,
    required double labour,
    required double other,
    required double yieldQuintals,
    required double pricePerQuintal,
  }) {
    return CropProfit(
      totalCost: seed + fertilizer + labour + other,
      revenue: yieldQuintals * pricePerQuintal,
      yieldQuintals: yieldQuintals,
    );
  }

  double get profit => revenue - totalCost;

  /// Lowest price per quintal that covers costs, or null without a yield.
  double? get breakEvenPrice => yieldQuintals > 0 ? totalCost / yieldQuintals : null;
}
