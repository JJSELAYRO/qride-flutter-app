import 'package:hive/hive.dart';

part 'pending_sms.g.dart';

@HiveType(typeId: 10)
class PendingSMS extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final List<String> contacts;

  @HiveField(2)
  final String message;

  @HiveField(3)
  final Map<String, dynamic> rideData;

  @HiveField(4)
  final DateTime timestamp;

  @HiveField(5)
  final int attempts;

  @HiveField(6)
  final String status; // 'pending', 'sent', 'failed'

  PendingSMS({
    required this.id,
    required this.contacts,
    required this.message,
    required this.rideData,
    required this.timestamp,
    required this.attempts,
    required this.status,
  });

  PendingSMS copyWith({
    String? id,
    List<String>? contacts,
    String? message,
    Map<String, dynamic>? rideData,
    DateTime? timestamp,
    int? attempts,
    String? status,
  }) {
    return PendingSMS(
      id: id ?? this.id,
      contacts: contacts ?? this.contacts,
      message: message ?? this.message,
      rideData: rideData ?? this.rideData,
      timestamp: timestamp ?? this.timestamp,
      attempts: attempts ?? this.attempts,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() =>
      {
        'id': id,
        'contacts': contacts,
        'message': message,
        'rideData': rideData,
        'timestamp': timestamp.toIso8601String(),
        'attempts': attempts,
        'status': status,
      };
}