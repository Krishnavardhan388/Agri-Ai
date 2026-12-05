import '../../../core/services/api_client.dart';
import '../domain/mandi_crop_model.dart';

class MandiService {
  final ApiClient _apiClient;

  MandiService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final List<MandiCropItem> _allMandiCrops = [
    MandiCropItem(
      id: 'mandi-cotton',
      cropName: 'Cotton (Kapas)',
      variety: 'Medium Staple (Kapas)',
      category: 'Cash Crops',
      marketName: 'Warangal APMC Mandi',
      distanceKm: 3.8,
      minPrice: 6850,
      maxPrice: 7420,
      modalPrice: 7250,
      priceChange: 150,
      isPriceUp: true,
      lastUpdated: DateTime.now(),
    ),
    MandiCropItem(
      id: 'mandi-paddy',
      cropName: 'Paddy / Rice (Dhan)',
      variety: 'BPT 5204 (Sona Masoori)',
      category: 'Cereals',
      marketName: 'Warangal APMC Mandi',
      distanceKm: 3.8,
      minPrice: 2240,
      maxPrice: 2420,
      modalPrice: 2380,
      priceChange: 40,
      isPriceUp: true,
      lastUpdated: DateTime.now(),
    ),
    MandiCropItem(
      id: 'mandi-chilli',
      cropName: 'Red Chilli (Mirchi)',
      variety: 'Teja Superior',
      category: 'Spices',
      marketName: 'Enumamula Grain Market',
      distanceKm: 5.2,
      minPrice: 17200,
      maxPrice: 19800,
      modalPrice: 18500,
      priceChange: 200,
      isPriceUp: false,
      lastUpdated: DateTime.now(),
    ),
    MandiCropItem(
      id: 'mandi-maize',
      cropName: 'Maize (Makka)',
      variety: 'Yellow Hybrid',
      category: 'Cereals',
      marketName: 'Warangal APMC Mandi',
      distanceKm: 3.8,
      minPrice: 1950,
      maxPrice: 2180,
      modalPrice: 2120,
      priceChange: 35,
      isPriceUp: true,
      lastUpdated: DateTime.now(),
    ),
    MandiCropItem(
      id: 'mandi-turmeric',
      cropName: 'Turmeric (Haldi)',
      variety: 'Selam / Finger',
      category: 'Spices',
      marketName: 'Kesamudram Mandi',
      distanceKm: 18.4,
      minPrice: 12500,
      maxPrice: 14200,
      modalPrice: 13600,
      priceChange: 350,
      isPriceUp: true,
      lastUpdated: DateTime.now(),
    ),
    MandiCropItem(
      id: 'mandi-tomato',
      cropName: 'Fresh Tomato',
      variety: 'Desi Hybrid',
      category: 'Vegetables',
      marketName: 'Subedari Rythu Bazar',
      distanceKm: 2.1,
      minPrice: 2800,
      maxPrice: 3800,
      modalPrice: 3500,
      priceChange: 250,
      isPriceUp: true,
      lastUpdated: DateTime.now(),
    ),
    MandiCropItem(
      id: 'mandi-onion',
      cropName: 'Red Onion (Pyaz)',
      variety: 'Medium Garwa',
      category: 'Vegetables',
      marketName: 'Warangal APMC Mandi',
      distanceKm: 3.8,
      minPrice: 2200,
      maxPrice: 3000,
      modalPrice: 2800,
      priceChange: 100,
      isPriceUp: false,
      lastUpdated: DateTime.now(),
    ),
  ];

  Future<List<MandiCropItem>> getMandiRates({
    String query = '',
    String category = 'All',
  }) async {
    List<MandiCropItem> sourceList = _allMandiCrops;
    try {
      final resp = await _apiClient.get('/api/v1/mandi/rates');
      if (resp is List && resp.isNotEmpty) {
        sourceList = resp.whereType<Map>().map((m) {
          final trend = m['trend']?.toString() ?? 'up';
          return MandiCropItem(
            id: m['id']?.toString() ?? '',
            cropName: m['crop_name']?.toString() ?? '',
            variety: m['variety']?.toString() ?? 'Standard Grade',
            category: m['category']?.toString() ?? 'Vegetables',
            marketName: m['market_yard']?.toString() ?? 'APMC Yard',
            distanceKm: (m['distance_km'] as num?)?.toDouble() ?? 4.5,
            minPrice: (m['min_price'] as num?)?.toDouble() ?? 0.0,
            maxPrice: (m['max_price'] as num?)?.toDouble() ?? 0.0,
            modalPrice: (m['modal_price'] as num?)?.toDouble() ?? 0.0,
            priceChange: (m['price_change'] as num?)?.toDouble() ?? 0.0,
            isPriceUp: trend.toLowerCase() != 'down',
            lastUpdated: DateTime.tryParse(m['last_updated']?.toString() ?? '') ?? DateTime.now(),
          );
        }).toList();
      }
    } catch (_) {}

    return sourceList.where((item) {
      final matchesQuery = query.isEmpty ||
          item.cropName.toLowerCase().contains(query.toLowerCase()) ||
          item.variety.toLowerCase().contains(query.toLowerCase());

      final matchesCategory = category == 'All' || item.category == category;

      return matchesQuery && matchesCategory;
    }).toList();
  }

  Future<List<MandiComparisonItem>> compareCropAcrossMandis(String cropName) async {
    try {
      final resp = await _apiClient.get(
        '/api/v1/mandi/compare',
        queryParameters: {'crop': cropName},
      );
      if (resp is List && resp.isNotEmpty) {
        return resp.whereType<Map>().map((m) {
          return MandiComparisonItem(
            mandiName: m['mandi_name']?.toString() ?? 'APMC Yard',
            district: m['district']?.toString() ?? 'Regional',
            distanceKm: (m['distance_km'] as num?)?.toDouble() ?? 5.0,
            modalPricePerQuintal: (m['modal_price_per_quintal'] as num?)?.toDouble() ?? 3500.0,
            isHighestPrice: m['is_highest_price'] == true,
          );
        }).toList();
      }
    } catch (_) {}

    if (cropName.contains('Cotton')) {
      return const [
        MandiComparisonItem(
          mandiName: 'Warangal APMC Mandi',
          district: 'Warangal (3.8 km)',
          distanceKm: 3.8,
          modalPricePerQuintal: 7250,
          isHighestPrice: false,
        ),
        MandiComparisonItem(
          mandiName: 'Enumamula Cotton Market',
          district: 'Warangal Rural (7.1 km)',
          distanceKm: 7.1,
          modalPricePerQuintal: 7420,
          isHighestPrice: true,
        ),
        MandiComparisonItem(
          mandiName: 'Jangaon APMC Yard',
          district: 'Jangaon (42 km)',
          distanceKm: 42.0,
          modalPricePerQuintal: 7180,
          isHighestPrice: false,
        ),
      ];
    }

    if (cropName.contains('Chilli')) {
      return const [
        MandiComparisonItem(
          mandiName: 'Enumamula Red Chilli Yard',
          district: 'Warangal (5.2 km)',
          distanceKm: 5.2,
          modalPricePerQuintal: 18500,
          isHighestPrice: false,
        ),
        MandiComparisonItem(
          mandiName: 'Khammam APMC Chilli Market',
          district: 'Khammam (85 km)',
          distanceKm: 85.0,
          modalPricePerQuintal: 19200,
          isHighestPrice: true,
        ),
        MandiComparisonItem(
          mandiName: 'Guntur Mirchi Yard',
          district: 'Guntur (190 km)',
          distanceKm: 190.0,
          modalPricePerQuintal: 19600,
          isHighestPrice: false,
        ),
      ];
    }

    // Default comparison for Paddy & others
    return const [
      MandiComparisonItem(
        mandiName: 'Warangal APMC Mandi',
        district: 'Warangal (3.8 km)',
        distanceKm: 3.8,
        modalPricePerQuintal: 2380,
        isHighestPrice: false,
      ),
      MandiComparisonItem(
        mandiName: 'Karimnagar Grain Mandi',
        district: 'Karimnagar (68 km)',
        distanceKm: 68.0,
        modalPricePerQuintal: 2450,
        isHighestPrice: true,
      ),
      MandiComparisonItem(
        mandiName: 'Nalgonda APMC Market',
        district: 'Nalgonda (110 km)',
        distanceKm: 110.0,
        modalPricePerQuintal: 2350,
        isHighestPrice: false,
      ),
    ];
  }
}

