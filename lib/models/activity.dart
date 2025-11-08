import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

part 'activity.g.dart';

@HiveType(typeId: 11)
@JsonSerializable()
class Activity extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String userId;

  @HiveField(2)
  String userName;

  @HiveField(3)
  String? phoneNumber;

  @HiveField(4)
  String activityType; // 'qr_scan', 'emergency_alert', 'message_sent'

  @HiveField(5)
  Map<String, dynamic>? driverInfo;

  @HiveField(6)
  String generatedMessage;

  @HiveField(7)
  Map<String, dynamic>? location;

  @HiveField(8)
  DateTime timestamp;

  @HiveField(9)
  String messageStatus; // 'sent', 'failed', 'pending'

  @HiveField(10)
  List<String> emergencyContacts;

  @HiveField(11)
  String? incidentType;

  @HiveField(12)
  bool synced;

  Activity({
    required this.id,
    required this.userId,
    required this.userName,
    this.phoneNumber,
    required this.activityType,
    this.driverInfo,
    required this.generatedMessage,
    this.location,
    required this.timestamp,
    this.messageStatus = 'pending',
    required this.emergencyContacts,
    this.incidentType,
    this.synced = false,
  });

  /// Factory constructor for creating Activity from JSON
  factory Activity.fromJson(Map<String, dynamic> json) =>
      _$ActivityFromJson(json);

  /// Factory constructor for creating Activity from Map (for Hive box conversion)
  factory Activity.fromMap(Map<String, dynamic> map) {
    return Activity(
      id:
          map['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      userId: map['userId']?.toString() ?? '',
      userName: map['userName']?.toString() ?? '',
      phoneNumber: map['phoneNumber']?.toString(),
      activityType: map['activityType']?.toString() ?? '',
      driverInfo: map['driverInfo'] is Map
          ? Map<String, dynamic>.from(map['driverInfo'])
          : null,
      generatedMessage: map['generatedMessage']?.toString() ?? '',
      location: map['location'] is Map
          ? Map<String, dynamic>.from(map['location'])
          : null,
      timestamp: map['timestamp'] is DateTime
          ? map['timestamp']
          : (map['timestamp'] is String
                ? DateTime.tryParse(map['timestamp']) ?? DateTime.now()
                : DateTime.now()),
      messageStatus: map['messageStatus']?.toString() ?? 'pending',
      emergencyContacts: map['emergencyContacts'] is List
          ? List<String>.from(map['emergencyContacts'])
          : [],
      incidentType: map['incidentType']?.toString(),
      synced: map['synced'] == true,
    );
  }

  /// Method for converting Activity to JSON
  Map<String, dynamic> toJson() => _$ActivityToJson(this);

  /// Factory constructor for creating Activity from Firestore
  factory Activity.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Activity(
      id: documentId,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      phoneNumber: data['phoneNumber'],
      activityType: data['activityType'] ?? '',
      driverInfo: data['driverInfo'] != null ? Map<String, dynamic>.from(
          data['driverInfo']) : null,
      generatedMessage: data['generatedMessage'] ?? '',
      location: data['location'] != null ? Map<String, dynamic>.from(
          data['location']) : null,
      timestamp: data['timestamp'] is Timestamp
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.parse(data['timestamp']),
      messageStatus: data['messageStatus'] ?? 'pending',
      emergencyContacts: List<String>.from(data['emergencyContacts'] ?? []),
      incidentType: data['incidentType'],
      synced: data['synced'] ?? false,
    );
  }

  /// Method for converting Activity to Firestore format
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'phoneNumber': phoneNumber,
      'activityType': activityType,
      'driverInfo': driverInfo,
      'generatedMessage': generatedMessage,
      'location': location,
      'timestamp': Timestamp.fromDate(timestamp),
      'messageStatus': messageStatus,
      'emergencyContacts': emergencyContacts,
      'incidentType': incidentType,
      'synced': synced,
    };
  }

  /// Create activity from QR scan
  factory Activity.fromQRScan({
    required String userId,
    required String userName,
    String? phoneNumber,
    required Map<String, dynamic> driverInfo,
    required String message,
    required Map<String, dynamic> location,
    required List<String> emergencyContacts,
  }) {
    return Activity(
      id: DateTime
          .now()
          .millisecondsSinceEpoch
          .toString(),
      userId: userId,
      userName: userName,
      phoneNumber: phoneNumber,
      activityType: 'qr_scan',
      driverInfo: driverInfo,
      generatedMessage: message,
      location: location,
      timestamp: DateTime.now(),
      messageStatus: 'pending',
      emergencyContacts: emergencyContacts,
    );
  }

  /// Create emergency alert activity
  factory Activity.fromEmergencyAlert({
    required String userId,
    required String userName,
    String? phoneNumber,
    required String alertType,
    required String message,
    required Map<String, dynamic> location,
    required List<String> emergencyContacts,
  }) {
    return Activity(
      id: DateTime
          .now()
          .millisecondsSinceEpoch
          .toString(),
      userId: userId,
      userName: userName,
      phoneNumber: phoneNumber,
      activityType: 'emergency_alert',
      generatedMessage: message,
      location: location,
      timestamp: DateTime.now(),
      messageStatus: 'pending',
      emergencyContacts: emergencyContacts,
      incidentType: alertType,
    );
  }

  /// Create a copy with updated fields
  Activity copyWith({
    String? id,
    String? userId,
    String? userName,
    String? phoneNumber,
    String? activityType,
    Map<String, dynamic>? driverInfo,
    String? generatedMessage,
    Map<String, dynamic>? location,
    DateTime? timestamp,
    String? messageStatus,
    List<String>? emergencyContacts,
    String? incidentType,
    bool? synced,
  }) {
    return Activity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      activityType: activityType ?? this.activityType,
      driverInfo: driverInfo ?? this.driverInfo,
      generatedMessage: generatedMessage ?? this.generatedMessage,
      location: location ?? this.location,
      timestamp: timestamp ?? this.timestamp,
      messageStatus: messageStatus ?? this.messageStatus,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
      incidentType: incidentType ?? this.incidentType,
      synced: synced ?? this.synced,
    );
  }

  @override
  String toString() {
    return 'Activity(id: $id, userId: $userId, activityType: $activityType, '
        'timestamp: $timestamp, messageStatus: $messageStatus)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Activity &&
        other.id == id &&
        other.userId == userId &&
        other.activityType == activityType &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode {
    return id.hashCode ^
    userId.hashCode ^
    activityType.hashCode ^
    timestamp.hashCode;
  }
}