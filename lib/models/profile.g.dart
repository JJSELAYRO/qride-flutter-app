// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ProfileAdapter extends TypeAdapter<Profile> {
  @override
  final int typeId = 3;

  @override
  Profile read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Profile(
      id: fields[0] as String,
      userId: fields[1] as String,
      firebaseUid: fields[2] as String,
      displayName: fields[3] as String,
      email: fields[4] as String,
      photoUrl: fields[5] as String?,
      bio: fields[6] as String?,
      phoneNumber: fields[7] as String?,
      emergencyContact: fields[8] as String?,
      qrCodeData: fields[9] as String,
      createdAt: fields[10] as DateTime,
      updatedAt: fields[11] as DateTime,
      isPublic: fields[12] as bool,
      isSynced: fields[13] as bool,
      socialLinks: (fields[14] as Map?)?.cast<String, dynamic>(),
      username: fields[15] as String?,
      friends: (fields[16] as List).cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, Profile obj) {
    writer
      ..writeByte(17)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.firebaseUid)
      ..writeByte(3)
      ..write(obj.displayName)
      ..writeByte(4)
      ..write(obj.email)
      ..writeByte(5)
      ..write(obj.photoUrl)
      ..writeByte(6)
      ..write(obj.bio)
      ..writeByte(7)
      ..write(obj.phoneNumber)
      ..writeByte(8)
      ..write(obj.emergencyContact)
      ..writeByte(9)
      ..write(obj.qrCodeData)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.updatedAt)
      ..writeByte(12)
      ..write(obj.isPublic)
      ..writeByte(13)
      ..write(obj.isSynced)
      ..writeByte(14)
      ..write(obj.socialLinks)
      ..writeByte(15)
      ..write(obj.username)
      ..writeByte(16)
      ..write(obj.friends);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Profile _$ProfileFromJson(Map<String, dynamic> json) => Profile(
      id: json['id'] as String,
      userId: json['userId'] as String,
      firebaseUid: json['firebaseUid'] as String,
      displayName: json['displayName'] as String,
      email: json['email'] as String,
      photoUrl: json['photoUrl'] as String?,
      bio: json['bio'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      emergencyContact: json['emergencyContact'] as String?,
      qrCodeData: json['qrCodeData'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isPublic: json['isPublic'] as bool? ?? true,
      isSynced: json['isSynced'] as bool? ?? false,
      socialLinks: json['socialLinks'] as Map<String, dynamic>?,
      username: json['username'] as String?,
      friends: (json['friends'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );

Map<String, dynamic> _$ProfileToJson(Profile instance) => <String, dynamic>{
      'id': instance.id,
      'userId': instance.userId,
      'firebaseUid': instance.firebaseUid,
      'displayName': instance.displayName,
      'email': instance.email,
      'photoUrl': instance.photoUrl,
      'bio': instance.bio,
      'phoneNumber': instance.phoneNumber,
      'emergencyContact': instance.emergencyContact,
      'qrCodeData': instance.qrCodeData,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'isPublic': instance.isPublic,
      'isSynced': instance.isSynced,
      'socialLinks': instance.socialLinks,
      'username': instance.username,
      'friends': instance.friends,
    };
