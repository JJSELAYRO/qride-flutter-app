// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_log.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RideLogAdapter extends TypeAdapter<RideLog> {
  @override
  final int typeId = 1;

  @override
  RideLog read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RideLog(
      id: fields[0] as String,
      userId: fields[1] as String,
      driverName: fields[2] as String,
      plateNumber: fields[3] as String,
      mtopNumber: fields[4] as String,
      rideStartTime: fields[5] as DateTime,
      rideEndTime: fields[6] as DateTime?,
      createdAt: fields[7] as DateTime,
      updatedAt: fields[8] as DateTime,
      isSynced: fields[9] as bool,
      messageSent: fields[10] as bool,
      messageStatus: fields[11] as String?,
      qrCodeData: fields[12] as String?,
      firebaseId: fields[13] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, RideLog obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.driverName)
      ..writeByte(3)
      ..write(obj.plateNumber)
      ..writeByte(4)
      ..write(obj.mtopNumber)
      ..writeByte(5)
      ..write(obj.rideStartTime)
      ..writeByte(6)
      ..write(obj.rideEndTime)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.updatedAt)
      ..writeByte(9)
      ..write(obj.isSynced)
      ..writeByte(10)
      ..write(obj.messageSent)
      ..writeByte(11)
      ..write(obj.messageStatus)
      ..writeByte(12)
      ..write(obj.qrCodeData)
      ..writeByte(13)
      ..write(obj.firebaseId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RideLogAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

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
