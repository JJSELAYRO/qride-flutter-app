import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'emergency_contact.g.dart';

@HiveType(typeId: 15)
@JsonSerializable()
class EmergencyContact extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String userId; // Owner of this emergency contact

  @HiveField(2)
  final String name;

  @HiveField(3)
  final String phone;

  @HiveField(4)
  final String relationship; // Friend, Family, etc.

  @HiveField(5)
  final String? email;

  @HiveField(6)
  final bool isPrimary; // Primary emergency contact

  @HiveField(7)
  final DateTime createdAt;

  @HiveField(8)
  final DateTime updatedAt;

  @HiveField(9)
  bool isSynced;

  @HiveField(10)
  final String? firebaseId;

  EmergencyContact({
    required this.id,
    required this.userId,
    required this.name,
    required this.phone,
    required this.relationship,
    this.email,
    this.isPrimary = false,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
    this.firebaseId,
  });

  /// Create a new emergency contact
  factory EmergencyContact.create({
    required String userId,
    required String name,
    required String phone,
    required String relationship,
    String? email,
    bool isPrimary = false,
  }) {
    final now = DateTime.now();
    return EmergencyContact(
      id: 'emergency_${userId}_${now.millisecondsSinceEpoch}',
      userId: userId,
      name: name,
      phone: phone,
      relationship: relationship,
      email: email,
      isPrimary: isPrimary,
      createdAt: now,
      updatedAt: now,
      isSynced: false,
    );
  }

  /// Create copy with updated fields
  EmergencyContact copyWith({
    String? id,
    String? userId,
    String? name,
    String? phone,
    String? relationship,
    String? email,
    bool? isPrimary,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isSynced,
    String? firebaseId,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relationship: relationship ?? this.relationship,
      email: email ?? this.email,
      isPrimary: isPrimary ?? this.isPrimary,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
      firebaseId: firebaseId ?? this.firebaseId,
    );
  }

  /// Convert to JSON for Firestore
  Map<String, dynamic> toJson() => _$EmergencyContactToJson(this);

  /// Create from JSON
  factory EmergencyContact.fromJson(Map<String, dynamic> json) =>
      _$EmergencyContactFromJson(json);

  @override
  String toString() {
    return 'EmergencyContact(name: $name, phone: $phone, relationship: $relationship)';
  }
}