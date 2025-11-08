// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RideLog _$RideLogFromJson(Map<String, dynamic> json) => RideLog(
  id: json['id'] as String,
  userId: json['userId'] as String,
  driverName: json['driverName'] as String,
  plateNumber: json['plateNumber'] as String,
  mtopNumber: json['mtopNumber'] as String,
  rideStartTime: DateTime.parse(json['rideStartTime'] as String),
  rideEndTime: json['rideEndTime'] == null
      ? null
      : DateTime.parse(json['rideEndTime'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  isSynced: json['isSynced'] as bool? ?? false,
  messageSent: json['messageSent'] as bool? ?? false,
  messageStatus: json['messageStatus'] as String?,
  qrCodeData: json['qrCodeData'] as String?,
  firebaseId: json['firebaseId'] as String?,
);

Map<String, dynamic> _$RideLogToJson(RideLog instance) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'driverName': instance.driverName,
  'plateNumber': instance.plateNumber,
  'mtopNumber': instance.mtopNumber,
  'rideStartTime': instance.rideStartTime.toIso8601String(),
  'rideEndTime': instance.rideEndTime?.toIso8601String(),
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'isSynced': instance.isSynced,
  'messageSent': instance.messageSent,
  'messageStatus': instance.messageStatus,
  'qrCodeData': instance.qrCodeData,
  'firebaseId': instance.firebaseId,
};
