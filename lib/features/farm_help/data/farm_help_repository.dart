import 'dart:math' as math;
import '../../../core/services/api_client.dart';
import '../domain/farm_opportunity_model.dart';

class FarmHelpRepository {
  final ApiClient _apiClient;

  final List<FarmOpportunity> _localOpportunities = [
    FarmOpportunity(
      id: 'FARM-HELP-101',
      farmerId: 'user-farmer-ramesh',
      farmerName: 'Ramesh Kumar',
      farmerPhone: '+919876543210',
      farmerRating: 4.9,
      farmName: 'Ramesh Organic Tomato & Polyhouse Farm',
      location: 'Geesugonda, Warangal',
      latitude: 17.9810,
      longitude: 79.6190,
      distanceKm: 3.0,
      cropName: 'Organic Tomatoes & Spinach',
      title: 'Hands-On Organic Tomato Harvesting & Staking',
      description:
          'Come learn chemical-free tomato cultivation, drip fertigation, and morning vine harvesting. Beginners welcome!',
      taskCategory: 'Harvesting',
      compensationType: 'Volunteer & Learn',
      compensationLabel: 'Farm Lunch + Fresh Organic Basket + Training',
      dailyWageInr: 0.0,
      spotsTotal: 4,
      spotsFilled: 1,
      schedule: 'Sat–Sun • 6:30 AM – 11:30 AM',
      perks: const ['Home-Cooked Farm Lunch', 'Tools Provided', 'Beginner Friendly'],
      isOrganic: true,
      status: 'open',
      createdAt: DateTime.now().subtract(const Duration(hours: 6)),
    ),
    FarmOpportunity(
      id: 'FARM-HELP-102',
      farmerId: 'farmer-lakshmi',
      farmerName: 'Lakshmi Devi',
      farmerPhone: '+919876511002',
      farmerRating: 5.0,
      farmName: 'Lakshmi Zero-Budget Natural Farm',
      location: 'Subedari Rural Belt, Hanamkonda',
      latitude: 18.0052,
      longitude: 79.5561,
      distanceKm: 5.7,
      cropName: 'Guntur Teja Chilli & Turmeric',
      title: 'Jeevamrutham Composting & Nursery Bed Sowing',
      description:
          'Learn authentic ZBNF natural farming bio-inputs, raised-bed chilli transplanting, and natural pest traps.',
      taskCategory: 'Organic Compost',
      compensationType: 'Daily Wage',
      compensationLabel: '₹600/day + Morning Chai & Meals',
      dailyWageInr: 600.0,
      spotsTotal: 5,
      spotsFilled: 2,
      schedule: 'Mon–Fri • 7:00 AM – 1:00 PM',
      perks: const ['₹600/day Wage', 'Farm Breakfast & Tea', 'Free Mentorship'],
      isOrganic: true,
      status: 'open',
      createdAt: DateTime.now().subtract(const Duration(hours: 12)),
    ),
    FarmOpportunity(
      id: 'FARM-HELP-103',
      farmerId: 'farmer-govind',
      farmerName: 'Govind Rao',
      farmerPhone: '+919876511003',
      farmerRating: 4.8,
      farmName: 'Krishna Valley Paddy & Pulse Cluster',
      location: 'Parkal Road, Warangal District',
      latitude: 18.0950,
      longitude: 79.6850,
      distanceKm: 17.0,
      cropName: 'Sona Masoori Paddy & Green Gram',
      title: 'SRI Method Paddy Transplanting & Bund Care',
      description:
          'Seeking enthusiastic helpers and agri students to assist with System of Rice Intensification spacing and solar irrigation.',
      taskCategory: 'Sowing',
      compensationType: 'Harvest Share',
      compensationLabel: '15% Grain Share + Weekend Stay & Meals',
      dailyWageInr: 450.0,
      spotsTotal: 6,
      spotsFilled: 2,
      schedule: '3–5 Days • Flexible Shift',
      perks: const ['Harvest Share', 'Village Homestay Option', 'Certificate of Seva'],
      isOrganic: true,
      status: 'open',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  final List<FarmHelpRequest> _localRequests = [
    FarmHelpRequest(
      id: 'REQ-1001',
      opportunityId: 'FARM-HELP-101',
      farmName: 'Ramesh Organic Tomato & Polyhouse Farm',
      cropName: 'Organic Tomatoes & Spinach',
      farmerId: 'user-farmer-ramesh',
      farmerName: 'Ramesh Kumar',
      farmerPhone: '+919876543210',
      helperId: 'user-customer-priya',
      helperName: 'Priya Sharma',
      helperPhone: '+919876512345',
      helperLocation: 'Hanamkonda, Warangal',
      helpMode: 'Volunteer & Learn',
      availability: 'This Weekend (Sat–Sun)',
      experienceLevel: 'Beginner (Eager to Learn)',
      message: 'Namaste Ramesh ji! I live nearby and want to learn organic tomato farming and help you.',
      status: HelpRequestStatus.accepted,
      farmerNote: 'Welcome Priya! Come at 6:30 AM Saturday with sun hat and water bottle.',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
  ];

  FarmHelpRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  double _haversineKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.asin(math.min(1.0, math.sqrt(a)));
    return double.parse((r * c).toStringAsFixed(1));
  }

  Future<List<FarmOpportunity>> getNearbyOpportunities({
    double lat = 17.9689,
    double lng = 79.5941,
    double? maxKm,
    String category = 'All',
    String compensationType = 'All',
    String query = '',
  }) async {
    try {
      final params = <String, String>{
        'lat': lat.toString(),
        'lng': lng.toString(),
      };
      if (maxKm != null) params['max_km'] = maxKm.toString();
      if (category.isNotEmpty && category != 'All') params['category'] = category;
      if (compensationType.isNotEmpty && compensationType != 'All') {
        params['compensation_type'] = compensationType;
      }
      if (query.trim().isNotEmpty) params['q'] = query.trim();

      final resp = await _apiClient.get('/api/v1/farm-help/opportunities', queryParameters: params);
      if (resp is List) {
        return resp
            .whereType<Map>()
            .map((m) => FarmOpportunity.fromMap(Map<String, dynamic>.from(m)))
            .toList();
      }
    } catch (_) {}

    final qLower = query.trim().toLowerCase();
    final filtered = _localOpportunities.map((opp) {
      final dist = _haversineKm(lat, lng, opp.latitude, opp.longitude);
      return opp.copyWith(distanceKm: dist);
    }).where((opp) {
      if (maxKm != null && opp.distanceKm > maxKm) return false;
      if (category != 'All' && opp.taskCategory.toLowerCase() != category.toLowerCase()) {
        return false;
      }
      if (compensationType != 'All' &&
          opp.compensationType.toLowerCase() != compensationType.toLowerCase()) {
        return false;
      }
      if (qLower.isNotEmpty) {
        final hay =
            '${opp.farmName} ${opp.farmerName} ${opp.cropName} ${opp.title} ${opp.location} ${opp.description}'
                .toLowerCase();
        if (!hay.contains(qLower)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return filtered;
  }

  Future<FarmOpportunity> createOpportunity({
    required String farmerId,
    required String farmerName,
    required String farmerPhone,
    required String farmName,
    required String location,
    required double latitude,
    required double longitude,
    required String cropName,
    required String title,
    required String description,
    required String taskCategory,
    required String compensationType,
    required String compensationLabel,
    required double dailyWageInr,
    required int spotsTotal,
    required String schedule,
    required List<String> perks,
    required bool isOrganic,
  }) async {
    try {
      final resp = await _apiClient.post(
        '/api/v1/farm-help/opportunities',
        body: {
          'farmer_id': farmerId,
          'farmer_name': farmerName,
          'farmer_phone': farmerPhone,
          'farm_name': farmName,
          'location': location,
          'latitude': latitude,
          'longitude': longitude,
          'crop_name': cropName,
          'title': title,
          'description': description,
          'task_category': taskCategory,
          'compensation_type': compensationType,
          'compensation_label': compensationLabel,
          'daily_wage_inr': dailyWageInr,
          'spots_total': spotsTotal,
          'schedule': schedule,
          'perks': perks,
          'is_organic': isOrganic,
        },
      );
      if (resp is Map<String, dynamic>) {
        final created = FarmOpportunity.fromMap(resp);
        _localOpportunities.insert(0, created);
        return created;
      }
    } catch (_) {}

    final fallback = FarmOpportunity(
      id: 'FARM-HELP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      farmerId: farmerId,
      farmerName: farmerName,
      farmerPhone: farmerPhone,
      farmName: farmName,
      location: location,
      latitude: latitude,
      longitude: longitude,
      distanceKm: 0.5,
      cropName: cropName,
      title: title,
      description: description,
      taskCategory: taskCategory,
      compensationType: compensationType,
      compensationLabel: compensationLabel,
      dailyWageInr: dailyWageInr,
      spotsTotal: spotsTotal,
      spotsFilled: 0,
      schedule: schedule,
      perks: perks,
      isOrganic: isOrganic,
      createdAt: DateTime.now(),
    );
    _localOpportunities.insert(0, fallback);
    return fallback;
  }

  Future<FarmHelpRequest> applyToHelpFarm({
    required String opportunityId,
    required String helperId,
    required String helperName,
    required String helperPhone,
    required String helperLocation,
    required String helpMode,
    required String availability,
    required String experienceLevel,
    required String message,
  }) async {
    try {
      final resp = await _apiClient.post(
        '/api/v1/farm-help/opportunities/$opportunityId/apply',
        body: {
          'helper_id': helperId,
          'helper_name': helperName,
          'helper_phone': helperPhone,
          'helper_location': helperLocation,
          'help_mode': helpMode,
          'availability': availability,
          'experience_level': experienceLevel,
          'message': message,
        },
      );
      if (resp is Map<String, dynamic>) {
        final created = FarmHelpRequest.fromMap(resp);
        _localRequests.insert(0, created);
        return created;
      }
    } catch (e) {
      if (e is ApiException && e.fromServer) rethrow;
    }

    final opp = _localOpportunities.firstWhere(
      (o) => o.id == opportunityId,
      orElse: () => _localOpportunities.first,
    );
    final localReq = FarmHelpRequest(
      id: 'REQ-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      opportunityId: opportunityId,
      farmName: opp.farmName,
      cropName: opp.cropName,
      farmerId: opp.farmerId,
      farmerName: opp.farmerName,
      farmerPhone: opp.farmerPhone,
      helperId: helperId,
      helperName: helperName,
      helperPhone: helperPhone,
      helperLocation: helperLocation,
      helpMode: helpMode,
      availability: availability,
      experienceLevel: experienceLevel,
      message: message,
      status: HelpRequestStatus.pending,
      createdAt: DateTime.now(),
    );
    _localRequests.insert(0, localReq);
    return localReq;
  }

  Future<List<FarmHelpRequest>> getHelpRequests({
    String? farmerId,
    String? helperId,
  }) async {
    try {
      final params = <String, String>{};
      if (farmerId != null && farmerId.isNotEmpty) params['farmer_id'] = farmerId;
      if (helperId != null && helperId.isNotEmpty) params['helper_id'] = helperId;
      final resp = await _apiClient.get('/api/v1/farm-help/requests', queryParameters: params);
      if (resp is List) {
        return resp
            .whereType<Map>()
            .map((m) => FarmHelpRequest.fromMap(Map<String, dynamic>.from(m)))
            .toList();
      }
    } catch (_) {}

    return _localRequests.where((r) {
      if (farmerId != null && farmerId.isNotEmpty && r.farmerId != farmerId) return false;
      if (helperId != null && helperId.isNotEmpty && r.helperId != helperId) return false;
      return true;
    }).toList();
  }

  Future<FarmHelpRequest> updateRequestStatus({
    required String requestId,
    required HelpRequestStatus status,
    String? farmerNote,
  }) async {
    try {
      final resp = await _apiClient.patch(
        '/api/v1/farm-help/requests/$requestId/status',
        body: {
          'status': status.name,
          'farmer_note': ?farmerNote,
        },
      );
      if (resp is Map<String, dynamic>) {
        return FarmHelpRequest.fromMap(resp);
      }
    } catch (_) {}

    final idx = _localRequests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      final updated = _localRequests[idx].copyWith(status: status, farmerNote: farmerNote);
      _localRequests[idx] = updated;
      return updated;
    }
    throw ApiException('Request not found');
  }
}
