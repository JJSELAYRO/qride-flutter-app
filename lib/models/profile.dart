import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

part 'profile.g.dart';

@HiveType(typeId: 3)
@JsonSerializable()
class Profile extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String userId;

  @HiveField(2)
  final String firebaseUid;

  @HiveField(3)
  final String displayName;

  @HiveField(4)
  final String email;

  @HiveField(5)
  final String? photoUrl;

  @HiveField(6)
  final String? bio;

  @HiveField(7)
  final String? phoneNumber;

  @HiveField(8)
  final String? emergencyContact;

  @HiveField(9)
  final String qrCodeData;

  @HiveField(10)
  final DateTime createdAt;

  @HiveField(11)
  final DateTime updatedAt;

  @HiveField(12)
  final bool isPublic;

  @HiveField(13)
  bool isSynced;

  @HiveField(14)
  final Map<String, dynamic>? socialLinks;

  @HiveField(15)
  final String? username;

  @HiveField(16)
  final List<String> friends;

  Profile({
    required this.id,
    required this.userId,
    required this.firebaseUid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.bio,
    this.phoneNumber,
    this.emergencyContact,
    required this.qrCodeData,
    required this.createdAt,
    required this.updatedAt,
    this.isPublic = true,
    this.isSynced = false,
    this.socialLinks,
    this.username,
    this.friends = const [],
  });

  /// Create a new profile with enhanced QR code containing unique ID
  factory Profile.create({
    required String userId,
    required String firebaseUid,
    required String displayName,
    required String email,
    String? photoUrl,
    String? bio,
    String? phoneNumber,
    String? emergencyContact,
    bool isPublic = true,
    Map<String, dynamic>? socialLinks,
    String? username,
    List<String> friends = const [],
  }) {
    final now = DateTime.now();
    final id = _generateId(firebaseUid);
    final qrCodeData = _generateQRCodeData(
      uid: firebaseUid,
      name: displayName,
      email: email,
      username: username,
      phoneNumber: phoneNumber,
    );

    return Profile(
      id: id,
      userId: userId,
      firebaseUid: firebaseUid,
      displayName: displayName,
      email: email,
      photoUrl: photoUrl,
      bio: bio,
      phoneNumber: phoneNumber,
      emergencyContact: emergencyContact,
      qrCodeData: qrCodeData,
      createdAt: now,
      updatedAt: now,
      isPublic: isPublic,
      isSynced: false,
      socialLinks: socialLinks,
      username: username,
      friends: friends,
    );
  }

  /// Generate unique ID for profile
  static String _generateId(String firebaseUid) {
    return 'profile_${firebaseUid}_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Generate enhanced QR code data with unique ID for friend adding
  static String _generateQRCodeData({
    required String uid,
    required String name,
    required String email,
    String? username,
    String? phoneNumber,
  }) {
    final data = {
      'type': 'qride_profile',
      'version': '2.0',
      'uid': uid, // 🔥 UNIQUE FIREBASE UID - Main identifier
      'name': name,
      'email': email,
      'username': username,
      'phone': phoneNumber,
      'app': 'QRide',
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'expires': DateTime.now()
          .add(const Duration(days: 365))
          .millisecondsSinceEpoch,
      'qr_id':
          'qr_${uid}_${DateTime.now().millisecondsSinceEpoch}', // Unique QR ID
    };
    return base64Encode(utf8.encode(jsonEncode(data)));
  }

  /// Parse QR code data and extract unique ID - FIXED VERSION WITH STRICT VALIDATION
  static Map<String, dynamic>? parseQRData(String qrData) {
    try {
      assert(() {
        debugPrint(
            ' Profile.parseQRData: Attempting to parse QR: ${qrData.substring(
            0, qrData.length > 100 ? 100 : qrData.length)}...');
        return true;
      }());

      //  CRITICAL FIX: Only accept properly formatted QRide profile QR codes

      // Method 1: Standard QRide base64 + JSON format (primary method)
      try {
        final decoded = utf8.decode(base64Decode(qrData));
        final data = jsonDecode(decoded) as Map<String, dynamic>;

        assert(() {
          debugPrint(
              '✅ Profile.parseQRData: Successfully parsed base64 + JSON format');
          return true;
        }());

        //  STRICT VALIDATION: Must be a QRide profile QR code
        if (data['type'] == 'qride_profile' && data['uid'] != null &&
            data['name'] != null) {
          // Check if QR code is not expired
          final expires = data['expires'] as int?;
          if (expires != null && expires < DateTime
              .now()
              .millisecondsSinceEpoch) {
            assert(() {
              debugPrint('❌ Profile.parseQRData: QR code is expired');
              return true;
            }());
            return null; // Expired QR code
          }

          assert(() {
            debugPrint(
                '✅ Profile.parseQRData: Valid QRide profile QR detected');
            debugPrint('   - UID: ${data['uid']}');
            debugPrint('   - Name: ${data['name']}');
            debugPrint('   - Email: ${data['email']}');
            return true;
          }());

          return data;
        }
      } catch (e) {
        assert(() {
          debugPrint(
              '⚠️ Profile.parseQRData: Base64 + JSON parsing failed: $e');
          return true;
        }());
      }

      // Method 2: Direct JSON parse for unencoded QRide profile data
      try {
        final data = jsonDecode(qrData) as Map<String, dynamic>;
        assert(() {
          debugPrint('✅ Profile.parseQRData: Direct JSON parsing successful');
          return true;
        }());

        //  STRICT VALIDATION: Must have required QRide profile fields
        if ((data['type'] == 'qride_profile' || data['app'] == 'QRide') &&
            data.containsKey('uid') &&
            data.containsKey('name') &&
            data['uid'] != null &&
            data['name'] != null &&
            data['uid']
                .toString()
                .isNotEmpty &&
            data['name']
                .toString()
                .isNotEmpty) {
          assert(() {
            debugPrint(
                '✅ Profile.parseQRData: Valid QRide profile data detected in direct JSON');
            debugPrint('   - UID: ${data['uid']}');
            debugPrint('   - Name: ${data['name']}');
            debugPrint('   - Email: ${data['email']}');
            return true;
          }());

          return {
            'type': 'qride_profile',
            'uid': data['uid'].toString(),
            'name': data['name'].toString(),
            'email': data['email']?.toString() ?? '',
            'username': data['username']?.toString(),
            'phone': data['phone']?.toString() ??
                data['phoneNumber']?.toString(),
            'app': 'QRide',
            'timestamp': DateTime
                .now()
                .millisecondsSinceEpoch,
          };
        }
      } catch (e) {
        assert(() {
          debugPrint('⚠️ Profile.parseQRData: Direct JSON parsing failed: $e');
          return true;
        }());
      }

      //  STRICT APPROACH: No more fallback methods that create invalid data
      // If we reach here, the QR code is not a valid QRide profile QR

      assert(() {
        debugPrint(
            '❌ Profile.parseQRData: QR code is not a valid QRide profile QR code');
        debugPrint(
            '   Expected: Base64-encoded JSON with type="qride_profile" and valid uid/name');
        debugPrint('   Received: ${qrData.substring(
            0, qrData.length > 200 ? 200 : qrData.length)}');
        return true;
      }());

      return null;
    } catch (e) {
      assert(() {
        debugPrint('❌ Profile.parseQRData: Critical parsing error: $e');
        return true;
      }());
      return null;
    }
  }

  /// Get user initials for avatar
  String get initials {
    // 🔥 ENHANCED: Handle email addresses as display names for better initials
    if (displayName.contains('@')) {
      // If displayName is an email, use the part before @ for initials
      final emailUsername = displayName.split('@')[0];
      final cleanUsername = emailUsername
          .replaceAll(RegExp(r'[0-9._]'), ' ')
          .trim();

      if (cleanUsername.isNotEmpty && cleanUsername.contains(' ')) {
        final parts = cleanUsername.split(' ');
        if (parts.length >= 2) {
          return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
        }
      }

      // Fallback: use first two characters of username
      if (emailUsername.length >= 2) {
        return emailUsername.substring(0, 2).toUpperCase();
      } else if (emailUsername.isNotEmpty) {
        return emailUsername[0].toUpperCase();
      }
    } else {
      // Original logic for regular names
      final parts = displayName.split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
        return parts[0][0].toUpperCase();
      }
    }

    // Final fallback
    return 'U';
  }

  // --- safetyScore calculation removed ---

  /// Get user's unique ID for sharing (shortened version for UI)
  String get shortUniqueId {
    if (firebaseUid.length > 12) {
      return '${firebaseUid.substring(0, 8)}...${firebaseUid.substring(firebaseUid.length - 4)}';
    }
    return firebaseUid;
  }

  /// Get full unique ID
  String get fullUniqueId => firebaseUid;

  /// Generate shareable unique ID text
  String get shareableUniqueId {
    return 'My QRide Unique ID: $firebaseUid\n\nAdd me as a friend by searching this ID in the QRide app!';
  }

  /// Create a copy with updated fields
  Profile copyWith({
    String? id,
    String? userId,
    String? firebaseUid,
    String? displayName,
    String? email,
    String? photoUrl,
    String? bio,
    String? phoneNumber,
    String? emergencyContact,
    String? qrCodeData,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPublic,
    bool? isSynced,
    Map<String, dynamic>? socialLinks,
    String? username,
    List<String>? friends,
  }) {
    return Profile(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      qrCodeData: qrCodeData ?? this.qrCodeData,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPublic: isPublic ?? this.isPublic,
      isSynced: isSynced ?? this.isSynced,
      socialLinks: socialLinks ?? this.socialLinks,
      username: username ?? this.username,
      friends: friends ?? this.friends,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() => _$ProfileToJson(this);

  /// Create from JSON
  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);

  @override
  String toString() {
    return 'Profile(id: $id, displayName: $displayName, email: $email, uid: $firebaseUid)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Profile && other.firebaseUid == firebaseUid;
  }

  @override
  int get hashCode => firebaseUid.hashCode;
}