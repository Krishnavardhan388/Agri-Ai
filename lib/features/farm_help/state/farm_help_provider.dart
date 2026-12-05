import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/core_providers.dart';
import '../../smart_farming/state/smart_farming_provider.dart';
import '../data/farm_help_repository.dart';
import '../domain/farm_opportunity_model.dart';

final farmHelpRepositoryProvider = Provider<FarmHelpRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return FarmHelpRepository(apiClient: apiClient);
});

class FarmHelpState {
  final List<FarmOpportunity> opportunities;
  final List<FarmHelpRequest> requests;
  final bool isLoading;
  final bool isSubmitting;
  final String selectedCategory;
  final String selectedCompensation;
  final double? maxRadiusKm;
  final String searchQuery;
  final String? errorMessage;

  const FarmHelpState({
    this.opportunities = const [],
    this.requests = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.selectedCategory = 'All',
    this.selectedCompensation = 'All',
    this.maxRadiusKm,
    this.searchQuery = '',
    this.errorMessage,
  });

  FarmHelpState copyWith({
    List<FarmOpportunity>? opportunities,
    List<FarmHelpRequest>? requests,
    bool? isLoading,
    bool? isSubmitting,
    String? selectedCategory,
    String? selectedCompensation,
    double? maxRadiusKm,
    bool clearMaxRadius = false,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FarmHelpState(
      opportunities: opportunities ?? this.opportunities,
      requests: requests ?? this.requests,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedCompensation: selectedCompensation ?? this.selectedCompensation,
      maxRadiusKm: clearMaxRadius ? null : (maxRadiusKm ?? this.maxRadiusKm),
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class FarmHelpNotifier extends StateNotifier<FarmHelpState> {
  final FarmHelpRepository _repository;
  final double userLat;
  final double userLng;

  FarmHelpNotifier(
    this._repository, {
    this.userLat = 17.9689,
    this.userLng = 79.5941,
  }) : super(const FarmHelpState(isLoading: true)) {
    refreshAll();
  }

  Future<void> refreshAll() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final oppsFuture = _repository.getNearbyOpportunities(
        lat: userLat,
        lng: userLng,
        maxKm: state.maxRadiusKm,
        category: state.selectedCategory,
        compensationType: state.selectedCompensation,
        query: state.searchQuery,
      );
      final reqsFuture = _repository.getHelpRequests();
      final results = await Future.wait([oppsFuture, reqsFuture]);
      if (!mounted) return;
      state = state.copyWith(
        opportunities: results[0] as List<FarmOpportunity>,
        requests: results[1] as List<FarmHelpRequest>,
        isLoading: false,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> setFilters({
    String? category,
    String? compensationType,
    double? maxRadiusKm,
    bool clearRadius = false,
    String? searchQuery,
  }) async {
    state = state.copyWith(
      selectedCategory: category ?? state.selectedCategory,
      selectedCompensation: compensationType ?? state.selectedCompensation,
      maxRadiusKm: maxRadiusKm,
      clearMaxRadius: clearRadius,
      searchQuery: searchQuery ?? state.searchQuery,
    );
    await refreshAll();
  }

  Future<FarmHelpRequest?> sendHelpRequest({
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
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final created = await _repository.applyToHelpFarm(
        opportunityId: opportunityId,
        helperId: helperId,
        helperName: helperName,
        helperPhone: helperPhone,
        helperLocation: helperLocation,
        helpMode: helpMode,
        availability: availability,
        experienceLevel: experienceLevel,
        message: message,
      );
      if (!mounted) return created;
      state = state.copyWith(
        isSubmitting: false,
        requests: [created, ...state.requests],
      );
      return created;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<bool> postOpportunity({
    required String farmerId,
    required String farmerName,
    required String farmerPhone,
    required String farmName,
    required String location,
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
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.createOpportunity(
        farmerId: farmerId,
        farmerName: farmerName,
        farmerPhone: farmerPhone,
        farmName: farmName,
        location: location,
        latitude: userLat,
        longitude: userLng,
        cropName: cropName,
        title: title,
        description: description,
        taskCategory: taskCategory,
        compensationType: compensationType,
        compensationLabel: compensationLabel,
        dailyWageInr: dailyWageInr,
        spotsTotal: spotsTotal,
        schedule: schedule,
        perks: perks,
        isOrganic: isOrganic,
      );
      await refreshAll();
      if (mounted) state = state.copyWith(isSubmitting: false);
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      }
      return false;
    }
  }

  Future<void> respondToRequest({
    required String requestId,
    required HelpRequestStatus status,
    String? farmerNote,
  }) async {
    await _repository.updateRequestStatus(
      requestId: requestId,
      status: status,
      farmerNote: farmerNote,
    );
    await refreshAll();
  }
}

final farmHelpProvider = StateNotifierProvider<FarmHelpNotifier, FarmHelpState>((ref) {
  final repo = ref.watch(farmHelpRepositoryProvider);
  final location = ref.watch(smartFarmingProvider).location;
  return FarmHelpNotifier(
    repo,
    userLat: location.latitude,
    userLng: location.longitude,
  );
});
