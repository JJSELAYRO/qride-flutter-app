import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'friend_request.g.dart';

@HiveType(typeId: 4)
@JsonSerializable()
class FriendRequest extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String senderUid;

  @HiveField(2)
  String senderName;

  @HiveField(3)
  String senderEmail;

  @HiveField(4)
  String? senderPhotoUrl;

  @HiveField(5)
  String receiverUid;

  @HiveField(6)
  String receiverName;

  @HiveField(7)
  String receiverEmail;

  @HiveField(8)
  String? receiverPhotoUrl;

  @HiveField(9)
  FriendRequestStatus status;

  @HiveField(10)
  DateTime createdAt;

  @HiveField(11)
  DateTime updatedAt;

  @HiveField(12)
  String? message;

  @HiveField(13)
  bool isSynced;

  @HiveField(14)
  String? firebaseId;

  FriendRequest({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.senderEmail,
    this.senderPhotoUrl,
    required this.receiverUid,
    required this.receiverName,
    required this.receiverEmail,
    this.receiverPhotoUrl,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.message,
    this.isSynced = false,
    this.firebaseId,
  });

  factory FriendRequest.fromJson(Map<String, dynamic> json) =>
      _$FriendRequestFromJson(json);

  Map<String, dynamic> toJson() => _$FriendRequestToJson(this);

  /// Create a new friend request
  factory FriendRequest.create({
    required String senderUid,
    required String senderName,
    required String senderEmail,
    String? senderPhotoUrl,
    required String receiverUid,
    required String receiverName,
    required String receiverEmail,
    String? receiverPhotoUrl,
    String? message,
  }) {
    final now = DateTime.now();

    return FriendRequest(
      id: DateTime
          .now()
          .millisecondsSinceEpoch
          .toString(),
      senderUid: senderUid,
      senderName: senderName,
      senderEmail: senderEmail,
      senderPhotoUrl: senderPhotoUrl,
      receiverUid: receiverUid,
      receiverName: receiverName,
      receiverEmail: receiverEmail,
      receiverPhotoUrl: receiverPhotoUrl,
      status: FriendRequestStatus.pending,
      createdAt: now,
      updatedAt: now,
      message: message,
    );
  }

  /// Accept the friend request
  FriendRequest accept() {
    return copyWith(
      status: FriendRequestStatus.accepted,
      updatedAt: DateTime.now(),
      isSynced: false,
    );
  }

  /// Decline the friend request
  FriendRequest decline() {
    return copyWith(
      status: FriendRequestStatus.declined,
      updatedAt: DateTime.now(),
      isSynced: false,
    );
  }

  /// Get the other user's information relative to current user
  Map<String, dynamic> getOtherUser(String currentUserUid) {
    if (currentUserUid == senderUid) {
      return {
        'uid': receiverUid,
        'name': receiverName,
        'email': receiverEmail,
        'photoUrl': receiverPhotoUrl,
      };
    } else {
      return {
        'uid': senderUid,
        'name': senderName,
        'email': senderEmail,
        'photoUrl': senderPhotoUrl,
      };
    }
  }

  /// Check if current user is the sender
  bool isSender(String currentUserUid) => currentUserUid == senderUid;

  /// Check if current user is the receiver
  bool isReceiver(String currentUserUid) => currentUserUid == receiverUid;

  /// Get status text for UI display
  String get statusText {
    switch (status) {
      case FriendRequestStatus.pending:
        return 'Pending';
      case FriendRequestStatus.accepted:
        return 'Friends';
      case FriendRequestStatus.declined:
        return 'Declined';
      case FriendRequestStatus.blocked:
        return 'Blocked';
    }
  }

  /// Get status color for UI display
  String get statusColor {
    switch (status) {
      case FriendRequestStatus.pending:
        return '#FF9800'; // Orange
      case FriendRequestStatus.accepted:
        return '#4CAF50'; // Green
      case FriendRequestStatus.declined:
        return '#F44336'; // Red
      case FriendRequestStatus.blocked:
        return '#9E9E9E'; // Grey
    }
  }

  /// Get formatted time since request
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1
          ? 's'
          : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1
          ? 's'
          : ''} ago';
    } else {
      return 'Just now';
    }
  }

  FriendRequest copyWith({
    String? id,
    String? senderUid,
    String? senderName,
    String? senderEmail,
    String? senderPhotoUrl,
    String? receiverUid,
    String? receiverName,
    String? receiverEmail,
    String? receiverPhotoUrl,
    FriendRequestStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? message,
    bool? isSynced,
    String? firebaseId,
  }) {
    return FriendRequest(
      id: id ?? this.id,
      senderUid: senderUid ?? this.senderUid,
      senderName: senderName ?? this.senderName,
      senderEmail: senderEmail ?? this.senderEmail,
      senderPhotoUrl: senderPhotoUrl ?? this.senderPhotoUrl,
      receiverUid: receiverUid ?? this.receiverUid,
      receiverName: receiverName ?? this.receiverName,
      receiverEmail: receiverEmail ?? this.receiverEmail,
      receiverPhotoUrl: receiverPhotoUrl ?? this.receiverPhotoUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      message: message ?? this.message,
      isSynced: isSynced ?? this.isSynced,
      firebaseId: firebaseId ?? this.firebaseId,
    );
  }

  @override
  String toString() {
    return 'FriendRequest(id: $id, sender: $senderName, receiver: $receiverName, status: $status)';
  }
}

@HiveType(typeId: 5)
enum FriendRequestStatus {
  @HiveField(0)
  pending,
  @HiveField(1)
  accepted,
  @HiveField(2)
  declined,
  @HiveField(3)
  blocked,
}