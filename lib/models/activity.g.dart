// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ActivityAdapter extends TypeAdapter<Activity> {
  @override
  final int typeId = 11;

  @override
  Activity read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Activity(
      id: fields[0] as String,
      userId: fields[1] as String,
      userName: fields[2] as String,
      phoneNumber: fields[3] as String?,
      activityType: fields[4] as String,
      driverInfo: (fields[5] as Map?)?.cast<String, dynamic>(),
      generatedMessage: fields[6] as String,
      location: (fields[7] as Map?)?.cast<String, dynamic>(),
      timestamp: fields[8] as DateTime,
      messageStatus: fields[9] as String,
      emergencyContacts: (fields[10] as List).cast<String>(),
      incidentType: fields[11] as String?,
      synced: fields[12] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, Activity obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.userName)
      ..writeByte(3)
      ..write(obj.phoneNumber)
      ..writeByte(4)
      ..write(obj.activityType)
      ..writeByte(5)
      ..write(obj.driverInfo)
      ..writeByte(6)
      ..write(obj.generatedMessage)
      ..writeByte(7)
      ..write(obj.location)
      ..writeByte(8)
      ..write(obj.timestamp)
      ..writeByte(9)
      ..write(obj.messageStatus)
      ..writeByte(10)
      ..write(obj.emergencyContacts)
      ..writeByte(11)
      ..write(obj.incidentType)
      ..writeByte(12)
      ..write(obj.synced);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActivityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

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
