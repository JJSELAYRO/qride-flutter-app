import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';
import 'dart:convert';

part 'driver.g.dart';

@HiveType(typeId: 8) // Changed from 10 to 8 to avoid conflict
@JsonSerializable()
class Driver extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String fullName;

  @HiveField(2)
  String plateNumber; // e.g., ABC-123

  @HiveField(3)
  String businessPermitNumber;

  @HiveField(4)
  DateTime dateRegistered;

  @HiveField(5)
  String qrCodeData;

  @HiveField(6)
  DateTime? lastUpdated;

  @HiveField(7)
  bool isActive;

  Driver({
    required this.id,
    required this.fullName,
    required this.plateNumber,
    required this.businessPermitNumber,
    required this.dateRegistered,
    required this.qrCodeData,
    this.lastUpdated,
    this.isActive = true,
  });

  /// Factory constructor for creating a Driver from JSON
  factory Driver.fromJson(Map<String, dynamic> json) => _$DriverFromJson(json);

  /// Method for converting Driver to JSON
  Map<String, dynamic> toJson() => _$DriverToJson(this);

  /// Factory constructor for creating a Driver from Firestore
  factory Driver.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Driver(
      id: documentId,
      fullName: data['fullName'] ?? '',
      plateNumber: data['plateNumber'] ?? '',
      businessPermitNumber: data['businessPermitNumber'] ?? '',
      dateRegistered: DateTime.parse(data['dateRegistered']),
      qrCodeData: data['qrCodeData'] ?? '',
      lastUpdated: data['lastUpdated'] != null
          ? DateTime.parse(data['lastUpdated'])
          : null,
      isActive: data['isActive'] ?? true,
    );
  }

  /// Method for converting Driver to Firestore format
  Map<String, dynamic> toFirestore() {
    return {
      'fullName': fullName,
      'plateNumber': plateNumber,
      'businessPermitNumber': businessPermitNumber,
      'dateRegistered': dateRegistered.toIso8601String(),
      'qrCodeData': qrCodeData,
      'lastUpdated': (lastUpdated ?? DateTime.now()).toIso8601String(),
      'isActive': isActive,
    };
  }

  /// Generate QR code content for this driver in enhanced JSON format
  String generateQRCodeData() {
    // Enhanced JSON format compatible with google-services.json structure
    final qrData = {
      'driver': {
        'name': fullName,
        'plate': plateNumber,
        'permit': businessPermitNumber,
        'phone': '',
        // Add phone field for future use
        'emergency': '',
        // Add emergency contact field
        'expires': DateTime.now().add(Duration(days: 365)).toIso8601String(),
        // 1 year validity
      },
      'meta': {
        'id': 'driver_$id',
        'generated': DateTime.now().toIso8601String(),
        'version': '2.0',
        'type': 'qride_driver',
      },
      'security': {
        'hash': _generateSecurityHash(),
        'signature': 'QRIDE_ADMIN_${DateTime.now().year}',
      },
    };

    return jsonEncode(qrData);
  }

  /// Generate security hash for QR code verification
  String _generateSecurityHash() {
    final data =
        '$fullName$plateNumber$businessPermitNumber${dateRegistered.toIso8601String()}';
    // Simple hash - in production, use crypto package for SHA256
    int hash = 0;
    for (int i = 0; i < data.length; i++) {
      hash = ((hash << 5) - hash + data.codeUnitAt(i)) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).toUpperCase();
  }

  /// Create a copy of this driver with updated fields
  Driver copyWith({
    String? id,
    String? fullName,
    String? plateNumber,
    String? businessPermitNumber,
    DateTime? dateRegistered,
    String? qrCodeData,
    DateTime? lastUpdated,
    bool? isActive,
  }) {
    return Driver(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      plateNumber: plateNumber ?? this.plateNumber,
      businessPermitNumber: businessPermitNumber ?? this.businessPermitNumber,
      dateRegistered: dateRegistered ?? this.dateRegistered,
      qrCodeData: qrCodeData ?? this.qrCodeData,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() {
    return 'Driver(id: $id, fullName: $fullName, plateNumber: $plateNumber, '
        'businessPermitNumber: $businessPermitNumber, dateRegistered: $dateRegistered, '
        'isActive: $isActive)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Driver &&
        other.id == id &&
        other.fullName == fullName &&
        other.plateNumber == plateNumber &&
        other.businessPermitNumber == businessPermitNumber &&
        other.dateRegistered == dateRegistered &&
        other.qrCodeData == qrCodeData &&
        other.isActive == isActive;
  }

  @override
  int get hashCode {
    return id.hashCode ^
    fullName.hashCode ^
    plateNumber.hashCode ^
    businessPermitNumber.hashCode ^
    dateRegistered.hashCode ^
    qrCodeData.hashCode ^
    isActive.hashCode;
  }
}