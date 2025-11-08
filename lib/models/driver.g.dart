// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DriverAdapter extends TypeAdapter<Driver> {
  @override
  final int typeId = 8;

  @override
  Driver read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Driver(
      id: fields[0] as String,
      fullName: fields[1] as String,
      plateNumber: fields[2] as String,
      businessPermitNumber: fields[3] as String,
      dateRegistered: fields[4] as DateTime,
      qrCodeData: fields[5] as String,
      lastUpdated: fields[6] as DateTime?,
      isActive: fields[7] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, Driver obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.fullName)
      ..writeByte(2)
      ..write(obj.plateNumber)
      ..writeByte(3)
      ..write(obj.businessPermitNumber)
      ..writeByte(4)
      ..write(obj.dateRegistered)
      ..writeByte(5)
      ..write(obj.qrCodeData)
      ..writeByte(6)
      ..write(obj.lastUpdated)
      ..writeByte(7)
      ..write(obj.isActive);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DriverAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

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
