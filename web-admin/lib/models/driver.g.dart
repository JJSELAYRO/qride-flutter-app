// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Driver _$DriverFromJson(Map<String, dynamic> json) => Driver(
  id: json['id'] as String,
  fullName: json['fullName'] as String,
  plateNumber: json['plateNumber'] as String,
  businessPermitNumber: json['businessPermitNumber'] as String,
  dateRegistered: DateTime.parse(json['dateRegistered'] as String),
  qrCodeData: json['qrCodeData'] as String,
  lastUpdated: json['lastUpdated'] == null
      ? null
      : DateTime.parse(json['lastUpdated'] as String),
  isActive: json['isActive'] as bool? ?? true,
);

Map<String, dynamic> _$DriverToJson(Driver instance) => <String, dynamic>{
  'id': instance.id,
  'fullName': instance.fullName,
  'plateNumber': instance.plateNumber,
  'businessPermitNumber': instance.businessPermitNumber,
  'dateRegistered': instance.dateRegistered.toIso8601String(),
  'qrCodeData': instance.qrCodeData,
  'lastUpdated': instance.lastUpdated?.toIso8601String(),
  'isActive': instance.isActive,
};
