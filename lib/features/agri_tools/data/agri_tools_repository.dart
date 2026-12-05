import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/api_client.dart';

final agriToolsRepositoryProvider = Provider<AgriToolsRepository>((ref) {
  return AgriToolsRepository(apiClient: ref.watch(apiClientProvider));
});

class AgriToolsRepository {
  final ApiClient _apiClient;

  AgriToolsRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  // ---------------- 1. AgriShield Batch Verification ----------------
  Future<List<Map<String, dynamic>>> getRegisteredBatches() async {
    try {
      final resp = await _apiClient.get('/api/v1/inputs/batches');
      if (resp is List) {
        return resp.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    return [
      {
        'batch_code': 'SEED-BPT-2026A',
        'product_name': 'BPT 5204 Sona Masoori Certified Seed (25 kg)',
        'manufacturer': 'Telangana State Seeds Dev. Corp',
        'input_type': 'Seeds',
        'status': 'GENUINE',
        'expiry_date': '2027-06-30',
        'mrp_inr': 1150.0,
        'verdict_message': 'Verified genuine TSSDC batch. 92% certified germination rate.',
        'reports_count': 0,
      },
      {
        'batch_code': 'COT-BG2-FAKE77',
        'product_name': 'Unlicensed Bollgard-II Cotton Packet',
        'manufacturer': 'Unknown Unverified Packer',
        'input_type': 'Seeds',
        'status': 'BLACKLISTED',
        'expiry_date': '2025-03-01',
        'mrp_inr': 930.0,
        'verdict_message': 'ALERT: Flagged by 14 farmers for failed germination. DO NOT BUY!',
        'reports_count': 14,
      },
    ];
  }

  Future<Map<String, dynamic>> verifyInputBatch(String batchCode) async {
    try {
      final resp = await _apiClient.get(
        '/api/v1/inputs/verify-batch',
        queryParameters: {'batch_code': batchCode.trim()},
      );
      if (resp is Map<String, dynamic>) return resp;
    } catch (_) {}

    final code = batchCode.trim().toUpperCase();
    final batches = await getRegisteredBatches();
    return batches.firstWhere(
      (b) => b['batch_code'].toString().toUpperCase() == code,
      orElse: () => {
        'batch_code': code,
        'product_name': 'Unregistered Batch Code',
        'manufacturer': 'Not Found in Registry',
        'input_type': 'Unknown',
        'status': 'UNKNOWN',
        'expiry_date': 'N/A',
        'mrp_inr': 0.0,
        'verdict_message': 'Batch $code not found. Demand GST bill & sealed hologram before purchase.',
        'reports_count': 0,
      },
    );
  }

  Future<void> reportFakeInput({
    required String batchCode,
    required String productName,
    required String shopName,
    required String district,
    required String issueDescription,
    required String reporterPhone,
  }) async {
    await _apiClient.post(
      '/api/v1/inputs/report-fake',
      body: {
        'batch_code': batchCode,
        'product_name': productName,
        'shop_name': shopName,
        'district': district,
        'issue_description': issueDescription,
        'reporter_phone': reporterPhone,
      },
    );
  }

  // ---------------- 2. Soil Health & NPK Planner ----------------
  Future<Map<String, dynamic>> recommendSoilFertilizers({
    required String farmerId,
    required String cropName,
    required double acreage,
    required double nitrogenKgHa,
    required double phosphorusKgHa,
    required double potassiumKgHa,
    required double ph,
  }) async {
    try {
      final resp = await _apiClient.post(
        '/api/v1/soil/recommend',
        body: {
          'farmer_id': farmerId,
          'crop_name': cropName,
          'acreage': acreage,
          'nitrogen_kg_ha': nitrogenKgHa,
          'phosphorus_kg_ha': phosphorusKgHa,
          'potassium_kg_ha': potassiumKgHa,
          'ph': ph,
        },
      );
      if (resp is Map<String, dynamic>) return resp;
    } catch (_) {}

    final factor = acreage * 0.4047;
    final dap = ((60 - phosphorusKgHa).clamp(0, 200) * factor / 0.46).roundToDouble();
    final urea = ((120 - nitrogenKgHa).clamp(0, 250) * factor / 0.46).roundToDouble();
    final mop = ((60 - potassiumKgHa).clamp(0, 200) * factor / 0.60).roundToDouble();
    final compost = acreage * 500.0;
    return {
      'id': 'SOIL-LOCAL',
      'crop_name': cropName,
      'acreage': acreage,
      'soil_status': 'Calculated Locally',
      'ph_advisory': ph < 6.0 ? 'Acidic soil — apply Agricultural Lime.' : 'Optimal pH range.',
      'urea_kg': urea,
      'dap_kg': dap,
      'mop_kg': mop,
      'organic_compost_kg': compost,
      'estimated_fertilizer_cost_inr': urea * 6 + dap * 27 + mop * 34 + compost * 3,
      'action_steps': [
        'Apply $dap kg DAP + $compost kg Vermicompost as basal dose.',
        'Split $urea kg Urea across vegetative and flowering stages.',
      ],
    };
  }

  // ---------------- 3. Krishi Yantra & Cold Storage ----------------
  Future<List<Map<String, dynamic>>> getYantraListings({
    double lat = 17.9689,
    double lng = 79.5941,
    String category = 'All',
  }) async {
    try {
      final resp = await _apiClient.get(
        '/api/v1/yantra/listings',
        queryParameters: {
          'lat': lat.toString(),
          'lng': lng.toString(),
          if (category != 'All') 'category': category,
        },
      );
      if (resp is List) {
        return resp.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    return [
      {
        'id': 'YNT-101',
        'name': 'Mahindra 575 DI Tractor + Rotavator',
        'category': 'Machinery',
        'owner_name': 'Srinivas Agro Custom Hiring',
        'owner_phone': '+919848055112',
        'location': 'Geesugonda, Warangal',
        'distance_km': 2.9,
        'rate_inr': 750.0,
        'rate_unit': 'hour',
        'capacity_label': '45 HP • Operator & Diesel Included',
        'rating': 4.9,
      },
      {
        'id': 'YNT-103',
        'name': 'Solar-Hybrid Cold Storage Chamber',
        'category': 'Cold Storage',
        'owner_name': 'Warangal FPO Cold Chain',
        'owner_phone': '+919848077334',
        'location': 'Enumamula Market Yard',
        'distance_km': 3.8,
        'rate_inr': 120.0,
        'rate_unit': 'quintal/week',
        'capacity_label': '38 MT Free Capacity • Chilli, Tomato, Turmeric',
        'rating': 4.8,
      },
    ];
  }

  Future<Map<String, dynamic>> bookYantraOrStorage({
    required String listingId,
    required String farmerId,
    required String farmerName,
    required String farmerPhone,
    required String bookingDate,
    required int unitsCount,
    String notes = '',
  }) async {
    final resp = await _apiClient.post(
      '/api/v1/yantra/listings/$listingId/book',
      body: {
        'farmer_id': farmerId,
        'farmer_name': farmerName,
        'farmer_phone': farmerPhone,
        'booking_date': bookingDate,
        'units_count': unitsCount,
        'notes': notes,
      },
    );
    return Map<String, dynamic>.from(resp as Map);
  }

  Future<List<Map<String, dynamic>>> getYantraBookings(String farmerId) async {
    try {
      final resp = await _apiClient.get(
        '/api/v1/yantra/bookings',
        queryParameters: {'farmer_id': farmerId},
      );
      if (resp is List) {
        return resp.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ---------------- 4. Digital Khata Ledger & Govt Schemes ----------------
  Future<Map<String, dynamic>> getKhataLedger(String farmerId) async {
    try {
      final resp = await _apiClient.get(
        '/api/v1/khata/entries',
        queryParameters: {'farmer_id': farmerId},
      );
      if (resp is Map<String, dynamic>) return resp;
    } catch (_) {}
    return {
      'entries': [],
      'total_income_inr': 0.0,
      'total_expense_inr': 0.0,
      'net_profit_inr': 0.0,
    };
  }

  Future<Map<String, dynamic>> addKhataEntry({
    required String farmerId,
    required String cropName,
    required String entryType,
    required String category,
    required String title,
    required double amountInr,
    String notes = '',
  }) async {
    final resp = await _apiClient.post(
      '/api/v1/khata/entries',
      body: {
        'farmer_id': farmerId,
        'crop_name': cropName,
        'entry_type': entryType,
        'category': category,
        'title': title,
        'amount_inr': amountInr,
        'notes': notes,
      },
    );
    return Map<String, dynamic>.from(resp as Map);
  }

  Future<List<Map<String, dynamic>>> getGovtSchemes({double? landAcres}) async {
    try {
      final resp = await _apiClient.get(
        '/api/v1/schemes',
        queryParameters: landAcres != null ? {'land_acres': landAcres.toString()} : null,
      );
      if (resp is List) {
        return resp.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>> trackGovtScheme({
    required String schemeId,
    required String farmerId,
    required String farmerName,
    required double landAcres,
  }) async {
    final resp = await _apiClient.post(
      '/api/v1/schemes/$schemeId/track',
      body: {
        'farmer_id': farmerId,
        'farmer_name': farmerName,
        'land_acres': landAcres,
      },
    );
    return Map<String, dynamic>.from(resp as Map);
  }
}
