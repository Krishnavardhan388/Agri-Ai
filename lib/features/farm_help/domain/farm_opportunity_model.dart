enum HelpRequestStatus {
  pending,
  accepted,
  declined,
  completed;

  String get label {
    switch (this) {
      case HelpRequestStatus.pending:
        return 'Pending Farmer Review';
      case HelpRequestStatus.accepted:
        return 'Accepted by Farmer';
      case HelpRequestStatus.declined:
        return 'Declined';
      case HelpRequestStatus.completed:
        return 'Completed';
    }
  }
}

class FarmOpportunity {
  final String id;
  final String farmerId;
  final String farmerName;
  final String farmerPhone;
  final double farmerRating;
  final String farmName;
  final String location;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final String cropName;
  final String title;
  final String description;
  final String taskCategory;
  final String compensationType;
  final String compensationLabel;
  final double dailyWageInr;
  final int spotsTotal;
  final int spotsFilled;
  final String schedule;
  final List<String> perks;
  final bool isOrganic;
  final String status;
  final DateTime createdAt;

  const FarmOpportunity({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.farmerPhone,
    this.farmerRating = 4.9,
    required this.farmName,
    required this.location,
    required this.latitude,
    required this.longitude,
    this.distanceKm = 0.0,
    required this.cropName,
    required this.title,
    required this.description,
    required this.taskCategory,
    required this.compensationType,
    required this.compensationLabel,
    this.dailyWageInr = 0.0,
    this.spotsTotal = 3,
    this.spotsFilled = 0,
    required this.schedule,
    this.perks = const [],
    this.isOrganic = true,
    this.status = 'open',
    required this.createdAt,
  });

  int get spotsRemaining => (spotsTotal - spotsFilled).clamp(0, spotsTotal);
  bool get isOpen => status.toLowerCase() != 'closed' && spotsRemaining > 0;

  factory FarmOpportunity.fromMap(Map<String, dynamic> map) {
    return FarmOpportunity(
      id: map['id']?.toString() ?? '',
      farmerId: map['farmer_id']?.toString() ?? '',
      farmerName: map['farmer_name']?.toString() ?? 'Partner Farmer',
      farmerPhone: map['farmer_phone']?.toString() ?? '',
      farmerRating: (map['farmer_rating'] as num?)?.toDouble() ?? 4.9,
      farmName: map['farm_name']?.toString() ?? 'Partner Farm',
      location: map['location']?.toString() ?? 'Regional Farm',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 17.9689,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 79.5941,
      distanceKm: (map['distance_km'] as num?)?.toDouble() ?? 0.0,
      cropName: map['crop_name']?.toString() ?? 'Mixed Crops',
      title: map['title']?.toString() ?? 'Farm Help Needed',
      description: map['description']?.toString() ?? '',
      taskCategory: map['task_category']?.toString() ?? 'Harvesting',
      compensationType: map['compensation_type']?.toString() ?? 'Volunteer & Learn',
      compensationLabel: map['compensation_label']?.toString() ?? 'Meals & Training',
      dailyWageInr: (map['daily_wage_inr'] as num?)?.toDouble() ?? 0.0,
      spotsTotal: (map['spots_total'] as num?)?.toInt() ?? 3,
      spotsFilled: (map['spots_filled'] as num?)?.toInt() ?? 0,
      schedule: map['schedule']?.toString() ?? 'Morning Shift',
      perks: (map['perks'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      isOrganic: map['is_organic'] == true,
      status: map['status']?.toString() ?? 'open',
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  FarmOpportunity copyWith({
    double? distanceKm,
    int? spotsFilled,
    String? status,
  }) {
    return FarmOpportunity(
      id: id,
      farmerId: farmerId,
      farmerName: farmerName,
      farmerPhone: farmerPhone,
      farmerRating: farmerRating,
      farmName: farmName,
      location: location,
      latitude: latitude,
      longitude: longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      cropName: cropName,
      title: title,
      description: description,
      taskCategory: taskCategory,
      compensationType: compensationType,
      compensationLabel: compensationLabel,
      dailyWageInr: dailyWageInr,
      spotsTotal: spotsTotal,
      spotsFilled: spotsFilled ?? this.spotsFilled,
      schedule: schedule,
      perks: perks,
      isOrganic: isOrganic,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

class FarmHelpRequest {
  final String id;
  final String opportunityId;
  final String farmName;
  final String cropName;
  final String farmerId;
  final String farmerName;
  final String farmerPhone;
  final String helperId;
  final String helperName;
  final String helperPhone;
  final String helperLocation;
  final String helpMode;
  final String availability;
  final String experienceLevel;
  final String message;
  final HelpRequestStatus status;
  final String? farmerNote;
  final DateTime createdAt;

  const FarmHelpRequest({
    required this.id,
    required this.opportunityId,
    required this.farmName,
    required this.cropName,
    required this.farmerId,
    required this.farmerName,
    required this.farmerPhone,
    required this.helperId,
    required this.helperName,
    required this.helperPhone,
    required this.helperLocation,
    required this.helpMode,
    required this.availability,
    required this.experienceLevel,
    required this.message,
    required this.status,
    this.farmerNote,
    required this.createdAt,
  });

  factory FarmHelpRequest.fromMap(Map<String, dynamic> map) {
    HelpRequestStatus parsed = HelpRequestStatus.pending;
    final rawStatus = map['status']?.toString().toLowerCase() ?? 'pending';
    try {
      parsed = HelpRequestStatus.values.byName(rawStatus);
    } catch (_) {}

    return FarmHelpRequest(
      id: map['id']?.toString() ?? '',
      opportunityId: map['opportunity_id']?.toString() ?? '',
      farmName: map['farm_name']?.toString() ?? 'Partner Farm',
      cropName: map['crop_name']?.toString() ?? '',
      farmerId: map['farmer_id']?.toString() ?? '',
      farmerName: map['farmer_name']?.toString() ?? 'Partner Farmer',
      farmerPhone: map['farmer_phone']?.toString() ?? '',
      helperId: map['helper_id']?.toString() ?? '',
      helperName: map['helper_name']?.toString() ?? 'Farm Helper',
      helperPhone: map['helper_phone']?.toString() ?? '',
      helperLocation: map['helper_location']?.toString() ?? '',
      helpMode: map['help_mode']?.toString() ?? 'Volunteer & Learn',
      availability: map['availability']?.toString() ?? 'Flexible',
      experienceLevel: map['experience_level']?.toString() ?? 'Beginner',
      message: map['message']?.toString() ?? '',
      status: parsed,
      farmerNote: map['farmer_note']?.toString(),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  FarmHelpRequest copyWith({
    HelpRequestStatus? status,
    String? farmerNote,
  }) {
    return FarmHelpRequest(
      id: id,
      opportunityId: opportunityId,
      farmName: farmName,
      cropName: cropName,
      farmerId: farmerId,
      farmerName: farmerName,
      farmerPhone: farmerPhone,
      helperId: helperId,
      helperName: helperName,
      helperPhone: helperPhone,
      helperLocation: helperLocation,
      helpMode: helpMode,
      availability: availability,
      experienceLevel: experienceLevel,
      message: message,
      status: status ?? this.status,
      farmerNote: farmerNote ?? this.farmerNote,
      createdAt: createdAt,
    );
  }
}
