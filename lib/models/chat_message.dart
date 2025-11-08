import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'chat_message.g.dart';

@HiveType(typeId: 16)
@JsonSerializable()
class ChatMessage extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String senderId;

  @HiveField(2)
  final String receiverId;

  @HiveField(3)
  final String text;

  @HiveField(4)
  final ChatMessageType type;

  @HiveField(5)
  final DateTime timestamp;

  @HiveField(6)
  final bool isRead;

  @HiveField(7)
  bool isSynced;

  @HiveField(8)
  final String? firebaseId;

  @HiveField(9)
  final String? mediaUrl; // For future file/image support

  @HiveField(10)
  final Map<String, dynamic>? metadata; // Extra data

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.text,
    this.type = ChatMessageType.text,
    required this.timestamp,
    this.isRead = false,
    this.isSynced = false,
    this.firebaseId,
    this.mediaUrl,
    this.metadata,
  });

  /// Create a new chat message
  factory ChatMessage.create({
    required String senderId,
    required String receiverId,
    required String text,
    ChatMessageType type = ChatMessageType.text,
    String? mediaUrl,
    Map<String, dynamic>? metadata,
  }) {
    final now = DateTime.now();
    return ChatMessage(
      id: 'msg_${senderId}_${now.millisecondsSinceEpoch}',
      senderId: senderId,
      receiverId: receiverId,
      text: text,
      type: type,
      timestamp: now,
      isRead: false,
      isSynced: false,
      mediaUrl: mediaUrl,
      metadata: metadata,
    );
  }

  /// Mark message as read
  ChatMessage markAsRead() {
    return copyWith(isRead: true, isSynced: false);
  }

  /// Get chat room ID for two users (consistent ordering)
  static String getChatRoomId(String userId1, String userId2) {
    final users = [userId1, userId2]..sort();
    return 'chat_${users[0]}_${users[1]}';
  }

  /// Check if current user is sender
  bool isSentByUser(String currentUserId) => senderId == currentUserId;

  /// Get formatted time
  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  /// Create copy with updated fields
  ChatMessage copyWith({
    String? id,
    String? senderId,
    String? receiverId,
    String? text,
    ChatMessageType? type,
    DateTime? timestamp,
    bool? isRead,
    bool? isSynced,
    String? firebaseId,
    String? mediaUrl,
    Map<String, dynamic>? metadata,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      text: text ?? this.text,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      isSynced: isSynced ?? this.isSynced,
      firebaseId: firebaseId ?? this.firebaseId,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Convert to JSON for Firestore
  Map<String, dynamic> toJson() => _$ChatMessageToJson(this);

  /// Create from JSON
  factory ChatMessage.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageFromJson(json);

  @override
  String toString() {
    return 'ChatMessage(from: $senderId, to: $receiverId, text: ${text.length > 20 ? '${text.substring(0, 20)}...' : text})';
  }
}

@HiveType(typeId: 17)
enum ChatMessageType {
  @HiveField(0)
  text,
  @HiveField(1)
  image,
  @HiveField(2)
  file,
  @HiveField(3)
  system, // System messages like "User joined"
  @HiveField(4)
  emergency, // Emergency messages
}