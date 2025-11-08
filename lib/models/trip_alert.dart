/// Trip alert method (user choice)
enum TripAlertMethod { appToApp, manualSms }

/// Trip Alert Recommendation result
class TripAlertRecommendation {
  final TripAlertMethod recommendedMethod;
  final String reason;
  final String confidence; // High/Medium/Low
  final bool alternativeAvailable;
  final Map<String, dynamic> coverageDetails;

  TripAlertRecommendation({
    required this.recommendedMethod,
    required this.reason,
    required this.confidence,
    required this.alternativeAvailable,
    required this.coverageDetails,
  });
}

/// Smart alert option model for trip alert logic
class SmartAlertOptions {
  final bool isOnline;
  final bool canUseSocial;
  final bool canUseSMS;
  final int friendsCount;
  final int emergencyContactsCount;
  final TripAlertMethod recommendedMethod;

  SmartAlertOptions({
    required this.isOnline,
    required this.canUseSocial,
    required this.canUseSMS,
    required this.friendsCount,
    required this.emergencyContactsCount,
    required this.recommendedMethod,
  });

  @override
  String toString() {
    return 'SmartAlertOptions(online: $isOnline, canUseSocial: $canUseSocial, canUseSMS: $canUseSMS, friends: $friendsCount, emergency: $emergencyContactsCount, recommended: $recommendedMethod)';
  }
}