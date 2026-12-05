import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agri_ai/core/services/api_client.dart';
import 'package:agri_ai/core/services/local_storage_service.dart';
import 'package:agri_ai/features/agri_tools/data/agri_tools_repository.dart';
import 'package:agri_ai/features/agri_tools/presentation/agri_shield_screen.dart';
import 'package:agri_ai/features/agri_tools/presentation/khata_and_schemes_screen.dart';
import 'package:agri_ai/features/agri_tools/presentation/soil_npk_screen.dart';
import 'package:agri_ai/features/agri_tools/presentation/yantra_rental_screen.dart';
import 'package:agri_ai/features/auth/state/auth_provider.dart';

void main() {
  late AgriToolsRepository mockRepo;
  late LocalStorageService localStorage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    localStorage = LocalStorageService(prefs);

    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/api/v1/inputs/batches')) {
        return http.Response(
          jsonEncode([
            {
              'batch_code': 'SEED-BPT-2026A',
              'product_name': 'BPT 5204 Certified Seed',
              'manufacturer': 'TSSDC',
              'input_type': 'Seeds',
              'status': 'GENUINE',
              'expiry_date': '2027-06-30',
              'mrp_inr': 1150.0,
              'verdict_message': 'Verified genuine seed batch.',
              'reports_count': 0,
            }
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.endsWith('/api/v1/inputs/verify-batch')) {
        final code = request.url.queryParameters['batch_code'] ?? '';
        return http.Response(
          jsonEncode({
            'batch_code': code,
            'product_name': code.contains('FAKE') ? 'Fake Cotton' : 'BPT 5204 Seed',
            'manufacturer': 'TSSDC',
            'input_type': 'Seeds',
            'status': code.contains('FAKE') ? 'BLACKLISTED' : 'GENUINE',
            'expiry_date': '2027-06-30',
            'mrp_inr': 1150.0,
            'verdict_message': code.contains('FAKE') ? 'Counterfeit batch!' : 'Genuine batch!',
            'reports_count': code.contains('FAKE') ? 14 : 0,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.endsWith('/api/v1/soil/recommend')) {
        return http.Response(
          jsonEncode({
            'id': 'SOIL-1',
            'crop_name': 'Tomato',
            'acreage': 2.0,
            'soil_status': 'Low Nitrogen',
            'ph_advisory': 'Optimal pH',
            'urea_kg': 45.0,
            'dap_kg': 30.0,
            'mop_kg': 20.0,
            'organic_compost_kg': 1000.0,
            'estimated_fertilizer_cost_inr': 4500.0,
            'action_steps': ['Apply basal DAP + Vermicompost.'],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.endsWith('/api/v1/yantra/listings')) {
        return http.Response(
          jsonEncode([
            {
              'id': 'YNT-101',
              'name': 'Mahindra 575 DI Tractor',
              'category': 'Machinery',
              'owner_name': 'Srinivas Agro',
              'owner_phone': '+919848055112',
              'location': 'Geesugonda',
              'distance_km': 2.5,
              'rate_inr': 750.0,
              'rate_unit': 'hour',
              'capacity_label': '45 HP',
            }
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.endsWith('/api/v1/yantra/bookings')) {
        return http.Response(jsonEncode([]), 200, headers: {'content-type': 'application/json'});
      }
      if (path.endsWith('/api/v1/khata/entries')) {
        return http.Response(
          jsonEncode({
            'entries': [
              {
                'id': 'KHT-1',
                'crop_name': 'Tomato',
                'entry_type': 'income',
                'category': 'Sales',
                'title': 'Market Sale',
                'amount_inr': 12000.0,
              }
            ],
            'total_income_inr': 12000.0,
            'total_expense_inr': 3000.0,
            'net_profit_inr': 9000.0,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.endsWith('/api/v1/schemes')) {
        return http.Response(
          jsonEncode([
            {
              'id': 'SCH-PMFBY',
              'name': 'PMFBY Crop Insurance',
              'benefit': 'Yield cover',
              'category': 'Crop Insurance',
              'deadline': '31 July',
              'documents': ['Aadhaar', 'Land Record'],
              'tracked_status': null,
            }
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(jsonEncode({}), 200, headers: {'content-type': 'application/json'});
    });

    mockRepo = AgriToolsRepository(apiClient: ApiClient(client: mockHttp));
  });

  testWidgets('AgriShieldScreen verifies genuine & counterfeit batches', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(localStorage),
          agriToolsRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(home: AgriShieldScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Test Counterfeit Alert'));
    await tester.pumpAndSettle();
    expect(find.text('BLACKLISTED'), findsOneWidget);
  });

  testWidgets('SoilNpkScreen computes balanced NPK & organic compost plan', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(localStorage),
          agriToolsRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(home: SoilNpkScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Compute Balanced NPK & Organic Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Soil Status: Low Nitrogen'), findsOneWidget);
    expect(find.text('1000.0 kg'), findsOneWidget);
  });

  testWidgets('YantraRentalScreen & KhataAndSchemesScreen render backend data cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(localStorage),
          agriToolsRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(home: YantraRentalScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mahindra 575 DI Tractor'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(localStorage),
          agriToolsRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(home: KhataAndSchemesScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('₹9000.0'), findsOneWidget);
    await tester.tap(find.text('Govt Schemes & PMFBY'));
    await tester.pumpAndSettle();
    expect(find.text('PMFBY Crop Insurance'), findsOneWidget);
  });
}
