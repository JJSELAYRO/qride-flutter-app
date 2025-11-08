import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class User {
  String id;
  String email;
  String? displayName;
  String? phoneNumber;
  String? emergencyContact;
  DateTime createdAt;
  DateTime updatedAt;
  bool isOnboarded;
  String? firebaseUid;

  User({
    required this.id,
    required this.email,
    this.displayName,
    this.phoneNumber,
    this.emergencyContact,
    required this.createdAt,
    required this.updatedAt,
    this.isOnboarded = false,
    this.firebaseUid,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  Map<String, dynamic> toJson() => _$UserToJson(this);

  /// Factory constructor for creating User from Firestore
  factory User.fromFirestore(Map<String, dynamic> data, String documentId) {
    return User(
      id: documentId,
      email: data['email'] ?? '',
      displayName: data['displayName'],
      phoneNumber: data['phoneNumber'],
      emergencyContact: data['emergencyContact'],
      createdAt: DateTime.parse(data['createdAt']),
      updatedAt: DateTime.parse(data['updatedAt']),
      isOnboarded: data['isOnboarded'] ?? false,
      firebaseUid: data['firebaseUid'],
    );
  }

  /// Method for converting User to Firestore format
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'phoneNumber': phoneNumber,
      'emergencyContact': emergencyContact,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isOnboarded': isOnboarded,
      'firebaseUid': firebaseUid,
    };
  }

  User copyWith({
    String? id,
    String? email,
    String? displayName,
    String? phoneNumber,
    String? emergencyContact,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isOnboarded,
    String? firebaseUid,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      firebaseUid: firebaseUid ?? this.firebaseUid,
    );
  }

  @override
  String toString() {
    return 'User(id: $id, email: $email, displayName: $displayName, phoneNumber: $phoneNumber, emergencyContact: $emergencyContact, isOnboarded: $isOnboarded)';
  }
}