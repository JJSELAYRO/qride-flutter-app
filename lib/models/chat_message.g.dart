// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_message.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ChatMessageAdapter extends TypeAdapter<ChatMessage> {
  @override
  final int typeId = 16;

  @override
  ChatMessage read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ChatMessage(
      id: fields[0] as String,
      senderId: fields[1] as String,
      receiverId: fields[2] as String,
      text: fields[3] as String,
      type: fields[4] as ChatMessageType,
      timestamp: fields[5] as DateTime,
      isRead: fields[6] as bool,
      isSynced: fields[7] as bool,
      firebaseId: fields[8] as String?,
      mediaUrl: fields[9] as String?,
      metadata: (fields[10] as Map?)?.cast<String, dynamic>(),
    );
  }

  @override
  void write(BinaryWriter writer, ChatMessage obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.senderId)
      ..writeByte(2)
      ..write(obj.receiverId)
      ..writeByte(3)
      ..write(obj.text)
      ..writeByte(4)
      ..write(obj.type)
      ..writeByte(5)
      ..write(obj.timestamp)
      ..writeByte(6)
      ..write(obj.isRead)
      ..writeByte(7)
      ..write(obj.isSynced)
      ..writeByte(8)
      ..write(obj.firebaseId)
      ..writeByte(9)
      ..write(obj.mediaUrl)
      ..writeByte(10)
      ..write(obj.metadata);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessageAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ChatMessageTypeAdapter extends TypeAdapter<ChatMessageType> {
  @override
  final int typeId = 17;

  @override
  ChatMessageType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ChatMessageType.text;
      case 1:
        return ChatMessageType.image;
      case 2:
        return ChatMessageType.file;
      case 3:
        return ChatMessageType.system;
      case 4:
        return ChatMessageType.emergency;
      default:
        return ChatMessageType.text;
    }
  }

  @override
  void write(BinaryWriter writer, ChatMessageType obj) {
    switch (obj) {
      case ChatMessageType.text:
        writer.writeByte(0);
        break;
      case ChatMessageType.image:
        writer.writeByte(1);
        break;
      case ChatMessageType.file:
        writer.writeByte(2);
        break;
      case ChatMessageType.system:
        writer.writeByte(3);
        break;
      case ChatMessageType.emergency:
        writer.writeByte(4);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessageTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatMessage _$ChatMessageFromJson(Map<String, dynamic> json) => ChatMessage(
      id: json['id'] as String,
      senderId: json['senderId'] as String,
      receiverId: json['receiverId'] as String,
      text: json['text'] as String,
      type: $enumDecodeNullable(_$ChatMessageTypeEnumMap, json['type']) ??
          ChatMessageType.text,
      timestamp: DateTime.parse(json['timestamp'] as String),
      isRead: json['isRead'] as bool? ?? false,
      isSynced: json['isSynced'] as bool? ?? false,
      firebaseId: json['firebaseId'] as String?,
      mediaUrl: json['mediaUrl'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$ChatMessageToJson(ChatMessage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'senderId': instance.senderId,
      'receiverId': instance.receiverId,
      'text': instance.text,
      'type': _$ChatMessageTypeEnumMap[instance.type]!,
      'timestamp': instance.timestamp.toIso8601String(),
      'isRead': instance.isRead,
      'isSynced': instance.isSynced,
      'firebaseId': instance.firebaseId,
      'mediaUrl': instance.mediaUrl,
      'metadata': instance.metadata,
    };

const _$ChatMessageTypeEnumMap = {
  ChatMessageType.text: 'text',
  ChatMessageType.image: 'image',
  ChatMessageType.file: 'file',
  ChatMessageType.system: 'system',
  ChatMessageType.emergency: 'emergency',
};
