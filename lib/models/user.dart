import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

part 'user.g.dart';

@HiveType(typeId: 0)
@JsonSerializable()
class User extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String email;

  @HiveField(2)
  String password;

  @HiveField(3)
  String? displayName;

  @HiveField(4)
  String? phoneNumber;

  @HiveField(5)
  String? emergencyContact;

  @HiveField(6)
  DateTime createdAt;

  @HiveField(7)
  DateTime updatedAt;

  @HiveField(8)
  bool isOnboarded;

  @HiveField(9)
  bool isLoggedIn;

  @HiveField(10)
  String? firebaseUid;

  User({
    required this.id,
    required this.email,
    required this.password,
    this.displayName,
    this.phoneNumber,
    this.emergencyContact,
    required this.createdAt,
    required this.updatedAt,
    this.isOnboarded = false,
    this.isLoggedIn = false,
    this.firebaseUid,
  });

  /// Create a new user with generated ID
  factory User.createNew({
    required String firebaseUid,
    required String email,
    required String displayName,
    required String phoneNumber,
    required String emergencyContact,
    String password = '',
  }) {
    final now = DateTime.now();
    return User(
      id: firebaseUid,
      email: email,
      password: password,
      displayName: displayName,
      phoneNumber: phoneNumber,
      emergencyContact: emergencyContact,
      createdAt: now,
      updatedAt: now,
      isOnboarded: true,
      isLoggedIn: true,
      firebaseUid: firebaseUid,
    );
  }

  /// Create user from Firebase user
  factory User.fromFirebaseUser(firebase_auth.User firebaseUser) {
    final now = DateTime.now();
    return User(
      id: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      password: '',
      // Don't store password from Firebase
      displayName: firebaseUser.displayName,
      phoneNumber: firebaseUser.phoneNumber,
      emergencyContact: null,
      createdAt: now,
      updatedAt: now,
      isOnboarded: false,
      isLoggedIn: true,
      firebaseUid: firebaseUser.uid,
    );
  }

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  Map<String, dynamic> toJson() => _$UserToJson(this);

  User copyWith({
    String? id,
    String? email,
    String? password,
    String? displayName,
    String? phoneNumber,
    String? emergencyContact,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isOnboarded,
    bool? isLoggedIn,
    String? firebaseUid,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      password: password ?? this.password,
      displayName: displayName ?? this.displayName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      firebaseUid: firebaseUid ?? this.firebaseUid,
    );
  }

  @override
  String toString() {
    return 'User(id: $id, email: $email, displayName: $displayName, phoneNumber: $phoneNumber, emergencyContact: $emergencyContact, isOnboarded: $isOnboarded, isLoggedIn: $isLoggedIn)';
  }
}