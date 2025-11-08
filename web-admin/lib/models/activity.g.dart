// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Activity _$ActivityFromJson(Map<String, dynamic> json) => Activity(
  id: json['id'] as String,
  userId: json['userId'] as String,
  userName: json['userName'] as String,
  phoneNumber: json['phoneNumber'] as String?,
  activityType: json['activityType'] as String,
  driverInfo: json['driverInfo'] as Map<String, dynamic>?,
  generatedMessage: json['generatedMessage'] as String,
  location: json['location'] as Map<String, dynamic>?,
  timestamp: DateTime.parse(json['timestamp'] as String),
  messageStatus: json['messageStatus'] as String? ?? 'pending',
  emergencyContacts: (json['emergencyContacts'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  incidentType: json['incidentType'] as String?,
  synced: json['synced'] as bool? ?? false,
);

Map<String, dynamic> _$ActivityToJson(Activity instance) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'userName': instance.userName,
  'phoneNumber': instance.phoneNumber,
  'activityType': instance.activityType,
  'driverInfo': instance.driverInfo,
  'generatedMessage': instance.generatedMessage,
  'location': instance.location,
  'timestamp': instance.timestamp.toIso8601String(),
  'messageStatus': instance.messageStatus,
  'emergencyContacts': instance.emergencyContacts,
  'incidentType': instance.incidentType,
  'synced': instance.synced,
};
