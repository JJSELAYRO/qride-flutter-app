// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_app_message.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PendingAppMessageAdapter extends TypeAdapter<PendingAppMessage> {
  @override
  final int typeId = 12;

  @override
  PendingAppMessage read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PendingAppMessage(
      id: fields[0] as String,
      recipientId: fields[1] as String,
      message: fields[2] as String,
      rideData: (fields[3] as Map).cast<String, dynamic>(),
      timestamp: fields[4] as DateTime,
      messageType: fields[5] as String,
      attempts: fields[6] as int,
      status: fields[7] as String,
    );
  }

  @override
  void write(BinaryWriter writer, PendingAppMessage obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.recipientId)
      ..writeByte(2)
      ..write(obj.message)
      ..writeByte(3)
      ..write(obj.rideData)
      ..writeByte(4)
      ..write(obj.timestamp)
      ..writeByte(5)
      ..write(obj.messageType)
      ..writeByte(6)
      ..write(obj.attempts)
      ..writeByte(7)
      ..write(obj.status);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PendingAppMessageAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
