import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agri_ai/core/services/api_client.dart';
import 'package:agri_ai/core/services/local_storage_service.dart';
import 'package:agri_ai/features/auth/state/auth_provider.dart';
import 'package:agri_ai/features/farm_help/data/farm_help_repository.dart';
import 'package:agri_ai/features/farm_help/domain/farm_opportunity_model.dart';
import 'package:agri_ai/features/farm_help/presentation/farm_help_hub_screen.dart';
import 'package:agri_ai/features/farm_help/state/farm_help_provider.dart';

void main() {
  late FarmHelpRepository repository;

  setUp(() {
    final offlineClient = ApiClient(
      client: MockClient((_) async => http.Response('Offline', 503)),
    );
    repository = FarmHelpRepository(apiClient: offlineClient);
  });

  test('Nearby farms are sorted by Haversine distance and filterable', () async {
    final allFarms = await repository.getNearbyOpportunities(
      lat: 17.9689,
      lng: 79.5941,
    );
    expect(allFarms.length, greaterThanOrEqualTo(3));
    expect(allFarms.first.distanceKm <= allFarms.last.distanceKm, true);

    final within6Km = await repository.getNearbyOpportunities(
      lat: 17.9689,
      lng: 79.5941,
      maxKm: 6.0,
    );
    expect(within6Km.every((f) => f.distanceKm <= 6.0), true);
  });

  test('Helper sends "I Want to Help" request and farmer accepts it', () async {
    final notifier = FarmHelpNotifier(repository);
    await notifier.refreshAll();

    final req = await notifier.sendHelpRequest(
      opportunityId: 'FARM-HELP-101',
      helperId: 'helper-1',
      helperName: 'Karthik Rao',
      helperPhone: '9876501122',
      helperLocation: 'Warangal',
      helpMode: 'Volunteer & Learn',
      availability: 'This Weekend (Sat–Sun)',
      experienceLevel: 'Beginner (Eager to Learn)',
      message: 'Namaste! I want to do farming and help you.',
    );

    expect(req, isNotNull);
    expect(req!.status, HelpRequestStatus.pending);

    await notifier.respondToRequest(
      requestId: req.id,
      status: HelpRequestStatus.accepted,
      farmerNote: 'Welcome!',
    );

    final updated = notifier.state.requests.firstWhere((r) => r.id == req.id);
    expect(updated.status, HelpRequestStatus.accepted);
    expect(updated.farmerNote, 'Welcome!');
  });

  testWidgets('FarmHelpHubScreen lists nearby farms and opens I Want to Help sheet', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(storage),
          farmHelpRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: FarmHelpHubScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Farm Help & Work Hub'), findsOneWidget);
    expect(find.text('I Want to Help'), findsWidgets);

    final helpBtn = find.text('I Want to Help').first;
    await tester.ensureVisible(helpBtn);
    await tester.pumpAndSettle();
    await tester.tap(helpBtn);
    await tester.pumpAndSettle();

    expect(find.text('Send "I Want to Help" Request'), findsOneWidget);
  });
}
