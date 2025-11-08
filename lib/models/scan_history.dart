import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'scan_history.g.dart';

@HiveType(typeId: 21)
@JsonSerializable()
class ScanHistory extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String userId;

  @HiveField(2)
  String scanType; // 'driver_qr', 'friend_qr', 'unknown'

  @HiveField(3)
  String qrData;

  @HiveField(4)
  Map<String, dynamic> scannedInfo;

  @HiveField(5)
  DateTime scanTimestamp;

  @HiveField(6)
  Map<String, dynamic>? location;

  @HiveField(7)
  bool isSynced;

  @HiveField(8)
  String? firebaseId;

  @HiveField(9)
  DateTime createdAt;

  @HiveField(10)
  DateTime updatedAt;

  @HiveField(11)
  String? notes;

  @HiveField(12)
  bool isFavorite;

  @HiveField(13)
  String scanResult; // 'success', 'failed', 'invalid'

  @HiveField(14)
  String? errorMessage;

  @HiveField(15)
  String? activityId; // For tracking scans from activities collection

  @HiveField(16)
  String? rideHistoryId; // For tracking scans from rideHistory collection

  ScanHistory({
    required this.id,
    required this.userId,
    required this.scanType,
    required this.qrData,
    required this.scannedInfo,
    required this.scanTimestamp,
    this.location,
    this.isSynced = false,
    this.firebaseId,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
    this.isFavorite = false,
    this.scanResult = 'success',
    this.errorMessage,
    this.activityId,
    this.rideHistoryId,
  });

  /// Factory constructor for creating from JSON
  factory ScanHistory.fromJson(Map<String, dynamic> json) =>
      _$ScanHistoryFromJson(json);

  /// Convert to JSON
  Map<String, dynamic> toJson() => _$ScanHistoryToJson(this);

  /// Factory constructor for creating ScanHistory from Map
  factory ScanHistory.fromMap(Map<String, dynamic> map) {
    return ScanHistory(
      id:
          map['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      userId: map['userId']?.toString() ?? '',
      scanType: map['scanType']?.toString() ?? 'unknown',
      qrData: map['qrData']?.toString() ?? '',
      scannedInfo: map['scannedInfo'] is Map
          ? Map<String, dynamic>.from(map['scannedInfo'])
          : <String, dynamic>{},
      scanTimestamp: map['scanTimestamp'] is DateTime
          ? map['scanTimestamp']
          : (map['scanTimestamp'] is String
                ? DateTime.tryParse(map['scanTimestamp']) ?? DateTime.now()
                : DateTime.now()),
      location: map['location'] is Map
          ? Map<String, dynamic>.from(map['location'])
          : null,
      isSynced: map['isSynced'] == true,
      firebaseId: map['firebaseId']?.toString(),
      activityId: map['activityId']?.toString(),
      rideHistoryId: map['rideHistoryId']?.toString(),
      createdAt: map['createdAt'] is DateTime
          ? map['createdAt']
          : (map['createdAt'] is String
                ? DateTime.tryParse(map['createdAt']) ?? DateTime.now()
                : DateTime.now()),
      updatedAt: map['updatedAt'] is DateTime
          ? map['updatedAt']
          : (map['updatedAt'] is String
                ? DateTime.tryParse(map['updatedAt']) ?? DateTime.now()
                : DateTime.now()),
      notes: map['notes']?.toString(),
      isFavorite: map['isFavorite'] == true,
      scanResult: map['scanResult']?.toString() ?? 'success',
      errorMessage: map['errorMessage']?.toString(),
    );
  }

  /// Create a new scan history entry
  factory ScanHistory.create({
    required String userId,
    required String scanType,
    required String qrData,
    required Map<String, dynamic> scannedInfo,
    DateTime? scanTimestamp,
    Map<String, dynamic>? location,
    String? notes,
    String scanResult = 'success',
    String? errorMessage,
  }) {
    final now = DateTime.now();
    final timestamp = scanTimestamp ?? now;

    return ScanHistory(
      id: '${scanType}_${timestamp.millisecondsSinceEpoch}',
      userId: userId,
      scanType: scanType,
      qrData: qrData,
      scannedInfo: scannedInfo,
      scanTimestamp: timestamp,
      location: location,
      createdAt: now,
      updatedAt: now,
      notes: notes,
      scanResult: scanResult,
      errorMessage: errorMessage,
    );
  }

  /// Create from driver QR scan
  factory ScanHistory.fromDriverScan({
    required String userId,
    required String qrData,
    required Map<String, dynamic> driverInfo,
    DateTime? scanTimestamp,
    Map<String, dynamic>? location,
    String? notes,
  }) {
    return ScanHistory.create(
      userId: userId,
      scanType: 'driver_qr',
      qrData: qrData,
      scannedInfo: driverInfo,
      scanTimestamp: scanTimestamp,
      location: location,
      notes: notes,
    );
  }

  /// Create from friend QR scan
  factory ScanHistory.fromFriendScan({
    required String userId,
    required String qrData,
    required Map<String, dynamic> friendInfo,
    DateTime? scanTimestamp,
    Map<String, dynamic>? location,
    String? notes,
  }) {
    return ScanHistory.create(
      userId: userId,
      scanType: 'friend_qr',
      qrData: qrData,
      scannedInfo: friendInfo,
      scanTimestamp: scanTimestamp,
      location: location,
      notes: notes,
    );
  }

  /// Create from failed scan
  factory ScanHistory.fromFailedScan({
    required String userId,
    required String qrData,
    required String errorMessage,
    DateTime? scanTimestamp,
    Map<String, dynamic>? location,
  }) {
    return ScanHistory.create(
      userId: userId,
      scanType: 'unknown',
      qrData: qrData,
      scannedInfo: {'error': errorMessage},
      scanTimestamp: scanTimestamp,
      location: location,
      scanResult: 'failed',
      errorMessage: errorMessage,
    );
  }

  /// Get driver name from scanned info
  String get driverName {
    if (scanType == 'driver_qr') {
      return scannedInfo['name'] ??
          scannedInfo['fullName'] ??
          scannedInfo['driver_name'] ??
          'Unknown Driver';
    }
    return '';
  }

  /// Get plate number from scanned info
  String get plateNumber {
    if (scanType == 'driver_qr') {
      return scannedInfo['plate'] ??
          scannedInfo['plateNumber'] ??
          scannedInfo['plate_number'] ?? '';
    }
    return '';
  }

  /// Get permit/MTOP number from scanned info
  String get permitNumber {
    if (scanType == 'driver_qr') {
      return scannedInfo['permit'] ??
          scannedInfo['mtopNumber'] ??
          scannedInfo['mtop_number'] ??
          scannedInfo['permitNumber'] ?? '';
    }
    return '';
  }

  /// Get friend name from scanned info
  String get friendName {
    if (scanType == 'friend_qr') {
      return scannedInfo['name'] ??
          scannedInfo['displayName'] ??
          scannedInfo['friend_name'] ??
          'Unknown Friend';
    }
    return '';
  }

  /// Get friend email from scanned info
  String get friendEmail {
    if (scanType == 'friend_qr') {
      return scannedInfo['email'] ?? '';
    }
    return '';
  }

  /// Get display title for the scan
  String get displayTitle {
    switch (scanType) {
      case 'driver_qr':
        return driverName.isNotEmpty ? driverName : 'Driver QR Scan';
      case 'friend_qr':
        return friendName.isNotEmpty ? friendName : 'Friend QR Scan';
      default:
        return 'QR Code Scan';
    }
  }

  /// Get display subtitle for the scan
  String get displaySubtitle {
    switch (scanType) {
      case 'driver_qr':
        final parts = <String>[];
        if (plateNumber.isNotEmpty) parts.add('Plate: $plateNumber');
        if (permitNumber.isNotEmpty) parts.add('Permit: $permitNumber');
        return parts.join(' • ');
      case 'friend_qr':
        return friendEmail.isNotEmpty ? friendEmail : 'Friend profile';
      default:
        return scanResult == 'failed' ? 'Scan failed' : 'Unknown QR code';
    }
  }

  /// Get location description
  String get locationDescription {
    if (location == null) return 'Unknown location';
    return location!['description'] ??
        location!['name'] ??
        'QR Scan Location';
  }

  /// Check if this is a successful driver scan
  bool get isSuccessfulDriverScan {
    return scanType == 'driver_qr' && scanResult == 'success';
  }

  /// Check if this is a successful friend scan
  bool get isSuccessfulFriendScan {
    return scanType == 'friend_qr' && scanResult == 'success';
  }

  /// Check if scan failed
  bool get isFailed {
    return scanResult == 'failed';
  }

  /// Mark as favorite
  ScanHistory markAsFavorite() {
    return copyWith(isFavorite: true, updatedAt: DateTime.now());
  }

  /// Remove from favorites
  ScanHistory removeFromFavorites() {
    return copyWith(isFavorite: false, updatedAt: DateTime.now());
  }

  /// Add notes
  ScanHistory addNotes(String notes) {
    return copyWith(notes: notes, updatedAt: DateTime.now());
  }

  /// Mark as synced
  ScanHistory markAsSynced({String? firebaseId}) {
    return copyWith(
      isSynced: true,
      firebaseId: firebaseId ?? this.firebaseId,
      updatedAt: DateTime.now(),
    );
  }

  /// Create a copy with updated fields
  ScanHistory copyWith({
    String? id,
    String? userId,
    String? scanType,
    String? qrData,
    Map<String, dynamic>? scannedInfo,
    DateTime? scanTimestamp,
    Map<String, dynamic>? location,
    bool? isSynced,
    String? firebaseId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? notes,
    bool? isFavorite,
    String? scanResult,
    String? errorMessage,
    String? activityId,
    String? rideHistoryId,
  }) {
    return ScanHistory(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      scanType: scanType ?? this.scanType,
      qrData: qrData ?? this.qrData,
      scannedInfo: scannedInfo ?? this.scannedInfo,
      scanTimestamp: scanTimestamp ?? this.scanTimestamp,
      location: location ?? this.location,
      isSynced: isSynced ?? this.isSynced,
      firebaseId: firebaseId ?? this.firebaseId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
      scanResult: scanResult ?? this.scanResult,
      errorMessage: errorMessage ?? this.errorMessage,
      activityId: activityId ?? this.activityId,
      rideHistoryId: rideHistoryId ?? this.rideHistoryId,
    );
  }

  @override
  String toString() {
    return 'ScanHistory(id: $id, scanType: $scanType, displayTitle: $displayTitle, scanTimestamp: $scanTimestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScanHistory && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}