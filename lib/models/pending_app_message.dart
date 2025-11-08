import 'package:hive/hive.dart';

part 'pending_app_message.g.dart';

@HiveType(typeId: 12) // Changed from 11 to 12 to avoid conflict
class PendingAppMessage extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String recipientId;

  @HiveField(2)
  final String message;

  @HiveField(3)
  final Map<String, dynamic> rideData;

  @HiveField(4)
  final DateTime timestamp;

  @HiveField(5)
  final String messageType;

  @HiveField(6)
  final int attempts;

  @HiveField(7)
  final String status;

  PendingAppMessage({
    required this.id,
    required this.recipientId,
    required this.message,
    required this.rideData,
    required this.timestamp,
    required this.messageType,
    required this.attempts,
    required this.status,
  });

  PendingAppMessage copyWith({
    String? id,
    String? recipientId,
    String? message,
    Map<String, dynamic>? rideData,
    DateTime? timestamp,
    String? messageType,
    int? attempts,
    String? status,
  }) {
    return PendingAppMessage(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      message: message ?? this.message,
      rideData: rideData ?? this.rideData,
      timestamp: timestamp ?? this.timestamp,
      messageType: messageType ?? this.messageType,
      attempts: attempts ?? this.attempts,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() =>
      {
        'id': id,
        'recipientId': recipientId,
        'message': message,
        'rideData': rideData,
        'timestamp': timestamp.toIso8601String(),
        'messageType': messageType,
        'attempts': attempts,
        'status': status,
      };
}