import 'package:json_annotation/json_annotation.dart';
import 'dart:convert';

part 'ride_log.g.dart';

@JsonSerializable()
class RideLog {
  String id;
  String userId;
  String driverName;
  String plateNumber;
  String mtopNumber;
  DateTime rideStartTime;
  DateTime? rideEndTime;
  DateTime createdAt;
  DateTime updatedAt;
  bool isSynced;
  bool messageSent;
  String? messageStatus;
  String? qrCodeData;
  String? firebaseId;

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

  /// Factory constructor for creating RideLog from Firestore
  factory RideLog.fromFirestore(Map<String, dynamic> data, String documentId) {
    return RideLog(
      id: documentId,
      userId: data['userId'] ?? '',
      driverName: data['driverName'] ?? '',
      plateNumber: data['plateNumber'] ?? '',
      mtopNumber: data['mtopNumber'] ?? '',
      rideStartTime: DateTime.parse(data['rideStartTime']),
      rideEndTime: data['rideEndTime'] != null ? DateTime.parse(
          data['rideEndTime']) : null,
      createdAt: DateTime.parse(data['createdAt']),
      updatedAt: DateTime.parse(data['updatedAt']),
      isSynced: data['isSynced'] ?? false,
      messageSent: data['messageSent'] ?? false,
      messageStatus: data['messageStatus'],
      qrCodeData: data['qrCodeData'],
      firebaseId: documentId,
    );
  }

  /// Method for converting RideLog to Firestore format
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'driverName': driverName,
      'plateNumber': plateNumber,
      'mtopNumber': mtopNumber,
      'rideStartTime': rideStartTime.toIso8601String(),
      'rideEndTime': rideEndTime?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isSynced': isSynced,
      'messageSent': messageSent,
      'messageStatus': messageStatus,
      'qrCodeData': qrCodeData,
    };
  }

  factory RideLog.fromQRData({
    required String userId,
    required String qrData,
    required DateTime scanTime,
  }) {
    String driverName = 'Unknown Driver';
    String plateNumber = 'Unknown Plate';
    String mtopNumber = 'Unknown Permit';

    try {
      final data = jsonDecode(qrData);
      if (data is Map<String, dynamic> && data.containsKey('driver')) {
        final driver = data['driver'] as Map<String, dynamic>;
        driverName = driver['name'] ?? 'Unknown Driver';
        plateNumber = driver['plate'] ?? 'Unknown Plate';
        mtopNumber = driver['permit'] ?? 'Unknown Permit';
      }
    } catch (e) {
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
    }

    return RideLog(
      id: DateTime
          .now()
          .millisecondsSinceEpoch
          .toString(),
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