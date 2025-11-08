// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'friend_request.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FriendRequestAdapter extends TypeAdapter<FriendRequest> {
  @override
  final int typeId = 4;

  @override
  FriendRequest read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FriendRequest(
      id: fields[0] as String,
      senderUid: fields[1] as String,
      senderName: fields[2] as String,
      senderEmail: fields[3] as String,
      senderPhotoUrl: fields[4] as String?,
      receiverUid: fields[5] as String,
      receiverName: fields[6] as String,
      receiverEmail: fields[7] as String,
      receiverPhotoUrl: fields[8] as String?,
      status: fields[9] as FriendRequestStatus,
      createdAt: fields[10] as DateTime,
      updatedAt: fields[11] as DateTime,
      message: fields[12] as String?,
      isSynced: fields[13] as bool,
      firebaseId: fields[14] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, FriendRequest obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.senderUid)
      ..writeByte(2)
      ..write(obj.senderName)
      ..writeByte(3)
      ..write(obj.senderEmail)
      ..writeByte(4)
      ..write(obj.senderPhotoUrl)
      ..writeByte(5)
      ..write(obj.receiverUid)
      ..writeByte(6)
      ..write(obj.receiverName)
      ..writeByte(7)
      ..write(obj.receiverEmail)
      ..writeByte(8)
      ..write(obj.receiverPhotoUrl)
      ..writeByte(9)
      ..write(obj.status)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.updatedAt)
      ..writeByte(12)
      ..write(obj.message)
      ..writeByte(13)
      ..write(obj.isSynced)
      ..writeByte(14)
      ..write(obj.firebaseId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FriendRequestAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class FriendRequestStatusAdapter extends TypeAdapter<FriendRequestStatus> {
  @override
  final int typeId = 5;

  @override
  FriendRequestStatus read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return FriendRequestStatus.pending;
      case 1:
        return FriendRequestStatus.accepted;
      case 2:
        return FriendRequestStatus.declined;
      case 3:
        return FriendRequestStatus.blocked;
      default:
        return FriendRequestStatus.pending;
    }
  }

  @override
  void write(BinaryWriter writer, FriendRequestStatus obj) {
    switch (obj) {
      case FriendRequestStatus.pending:
        writer.writeByte(0);
        break;
      case FriendRequestStatus.accepted:
        writer.writeByte(1);
        break;
      case FriendRequestStatus.declined:
        writer.writeByte(2);
        break;
      case FriendRequestStatus.blocked:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FriendRequestStatusAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FriendRequest _$FriendRequestFromJson(Map<String, dynamic> json) =>
    FriendRequest(
      id: json['id'] as String,
      senderUid: json['senderUid'] as String,
      senderName: json['senderName'] as String,
      senderEmail: json['senderEmail'] as String,
      senderPhotoUrl: json['senderPhotoUrl'] as String?,
      receiverUid: json['receiverUid'] as String,
      receiverName: json['receiverName'] as String,
      receiverEmail: json['receiverEmail'] as String,
      receiverPhotoUrl: json['receiverPhotoUrl'] as String?,
      status: $enumDecode(_$FriendRequestStatusEnumMap, json['status']),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      message: json['message'] as String?,
      isSynced: json['isSynced'] as bool? ?? false,
      firebaseId: json['firebaseId'] as String?,
    );

Map<String, dynamic> _$FriendRequestToJson(FriendRequest instance) =>
    <String, dynamic>{
      'id': instance.id,
      'senderUid': instance.senderUid,
      'senderName': instance.senderName,
      'senderEmail': instance.senderEmail,
      'senderPhotoUrl': instance.senderPhotoUrl,
      'receiverUid': instance.receiverUid,
      'receiverName': instance.receiverName,
      'receiverEmail': instance.receiverEmail,
      'receiverPhotoUrl': instance.receiverPhotoUrl,
      'status': _$FriendRequestStatusEnumMap[instance.status]!,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'message': instance.message,
      'isSynced': instance.isSynced,
      'firebaseId': instance.firebaseId,
    };

const _$FriendRequestStatusEnumMap = {
  FriendRequestStatus.pending: 'pending',
  FriendRequestStatus.accepted: 'accepted',
  FriendRequestStatus.declined: 'declined',
  FriendRequestStatus.blocked: 'blocked',
};
