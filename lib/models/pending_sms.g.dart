// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_sms.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PendingSMSAdapter extends TypeAdapter<PendingSMS> {
  @override
  final int typeId = 10;

  @override
  PendingSMS read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PendingSMS(
      id: fields[0] as String,
      contacts: (fields[1] as List).cast<String>(),
      message: fields[2] as String,
      rideData: (fields[3] as Map).cast<String, dynamic>(),
      timestamp: fields[4] as DateTime,
      attempts: fields[5] as int,
      status: fields[6] as String,
    );
  }

  @override
  void write(BinaryWriter writer, PendingSMS obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.contacts)
      ..writeByte(2)
      ..write(obj.message)
      ..writeByte(3)
      ..write(obj.rideData)
      ..writeByte(4)
      ..write(obj.timestamp)
      ..writeByte(5)
      ..write(obj.attempts)
      ..writeByte(6)
      ..write(obj.status);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PendingSMSAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
