import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';
import 'dart:convert';

part 'ride_log.g.dart';

@HiveType(typeId: 1)
@JsonSerializable()
class RideLog extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String userId;

  @HiveField(2)
  String driverName;

  @HiveField(3)
  String plateNumber;

  @HiveField(4)
  String mtopNumber;

  @HiveField(5)
  DateTime rideStartTime;

  @HiveField(6)
  DateTime? rideEndTime;

  @HiveField(7)
  DateTime createdAt;

  @HiveField(8)
  DateTime updatedAt;

  @HiveField(9)
  bool isSynced;

  @HiveField(10)
  bool messageSent;

  @HiveField(11)
  String? messageStatus; // 'sent', 'failed', 'pending'

  @HiveField(12)
  String? qrCodeData; // Original QR code data

  @HiveField(13)
  String? firebaseId; // Firestore document ID

  RideLog({
    required this.id,
    required this.userId,
    required this.driverName,
    required this.plateNumber,
    required this.mtopNumber,
    required this.rideStartTime,
    this.rideEndTime,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
    this.messageSent = false,
    this.messageStatus,
    this.qrCodeData,
    this.firebaseId,
  });

  factory RideLog.fromJson(Map<String, dynamic> json) =>
      _$RideLogFromJson(json);

  Map<String, dynamic> toJson() => _$RideLogToJson(this);

  factory RideLog.fromQRData({
    required String userId,
    required String qrData,
    required DateTime scanTime,
  }) {
    // Enhanced parsing for JSON QR format
    // Map<String, dynamic> driverData = {}; // Uncomment and use for future enhancements
    String driverName = 'Unknown Driver';
    String plateNumber = 'Unknown Plate';
    String mtopNumber = 'Unknown Permit';

    try {
      // Try to parse as JSON first (new format)
      final data = jsonDecode(qrData);
      if (data is Map<String, dynamic> && data.containsKey('driver')) {
        final driver = data['driver'] as Map<String, dynamic>;
        driverName = driver['name'] ?? 'Unknown Driver';
        plateNumber = driver['plate'] ?? 'Unknown Plate';
        mtopNumber = driver['permit'] ?? 'Unknown Permit';

        // Note: Full driver data available in qrData for future enhancements
        // Contains: phone, emergency, expires, meta, security, etc.
      }
    } catch (e) {
      // Fallback to old text format parsing
      final lines = qrData.split('\n');
      for (String line in lines) {
        if (line.contains('Driver:')) {
          driverName = line.split('Driver:')[1].trim();
        } else if (line.contains('Plate Number:')) {
          plateNumber = line.split('Plate Number:')[1].trim();
        } else if (line.contains('Business Permit:')) {
          mtopNumber = line.split('Business Permit:')[1].trim();
        }
      }
      // Note: Basic driver data could be made available for legacy format in future
    }

    return RideLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      driverName: driverName,
      plateNumber: plateNumber,
      mtopNumber: mtopNumber,
      rideStartTime: scanTime,
      createdAt: scanTime,
      updatedAt: scanTime,
      qrCodeData: qrData,
    );
  }

  RideLog copyWith({
    String? id,
    String? userId,
    String? driverName,
    String? plateNumber,
    String? mtopNumber,
    DateTime? rideStartTime,
    DateTime? rideEndTime,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isSynced,
    bool? messageSent,
    String? messageStatus,
    String? qrCodeData,
    String? firebaseId,
  }) {
    return RideLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      driverName: driverName ?? this.driverName,
      plateNumber: plateNumber ?? this.plateNumber,
      mtopNumber: mtopNumber ?? this.mtopNumber,
      rideStartTime: rideStartTime ?? this.rideStartTime,
      rideEndTime: rideEndTime ?? this.rideEndTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
      messageSent: messageSent ?? this.messageSent,
      messageStatus: messageStatus ?? this.messageStatus,
      qrCodeData: qrCodeData ?? this.qrCodeData,
      firebaseId: firebaseId ?? this.firebaseId,
    );
  }

  String get formattedRideTime {
    final now = DateTime.now();
    final difference = now.difference(rideStartTime);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1
          ? 's'
          : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1
          ? 's'
          : ''} ago';
    } else {
      return 'Just now';
    }
  }

  @override
  String toString() {
    return 'RideLog(id: $id, driverName: $driverName, plateNumber: $plateNumber, mtopNumber: $mtopNumber, rideStartTime: $rideStartTime, messageSent: $messageSent, isSynced: $isSynced)';
  }
}