import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'message.g.dart';

@HiveType(typeId: 2)
@JsonSerializable()
class Message extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String userId;

  @HiveField(2)
  String rideLogId;

  @HiveField(3)
  String content;

  @HiveField(4)
  String messageType; // 'sms', 'app_chat'

  @HiveField(5)
  String recipient; // phone number or user ID

  @HiveField(6)
  String status; // 'sent', 'failed', 'pending'

  @HiveField(7)
  DateTime createdAt;

  @HiveField(8)
  DateTime updatedAt;

  @HiveField(9)
  bool isSynced;

  @HiveField(10)
  String? errorMessage;

  @HiveField(11)
  String? firebaseId;

  Message({
    required this.id,
    required this.userId,
    required this.rideLogId,
    required this.content,
    required this.messageType,
    required this.recipient,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
    this.errorMessage,
    this.firebaseId,
  });

  factory Message.fromJson(Map<String, dynamic> json) =>
      _$MessageFromJson(json);

  Map<String, dynamic> toJson() => _$MessageToJson(this);

  factory Message.createSafetyMessage({
    required String userId,
    required String rideLogId,
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    required DateTime rideTime,
    required String messageType,
    required String recipient,
    String? passengerName, // Added passenger name parameter
  }) {
    final formattedTime = _formatTime(rideTime);
    final formattedDate = _formatDate(rideTime);

    // Use passenger name or default to "Passenger"
    final passenger = passengerName ?? "Passenger";

    // Updated message format as requested
    final content = 'QRide Alert: $passenger rode with $driverName on $formattedDate $formattedTime. Plate:$plateNumber | Permit:$mtopNumber. Thank you!';

    return Message(
      id: DateTime
          .now()
          .millisecondsSinceEpoch
          .toString(),
      userId: userId,
      rideLogId: rideLogId,
      content: content,
      messageType: messageType,
      recipient: recipient,
      status: 'pending',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  static String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:$minute $period';
  }

  static String _formatDate(DateTime dateTime) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year}';
  }

  Message copyWith({
    String? id,
    String? userId,
    String? rideLogId,
    String? content,
    String? messageType,
    String? recipient,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isSynced,
    String? errorMessage,
    String? firebaseId,
  }) {
    return Message(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      rideLogId: rideLogId ?? this.rideLogId,
      content: content ?? this.content,
      messageType: messageType ?? this.messageType,
      recipient: recipient ?? this.recipient,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
      errorMessage: errorMessage ?? this.errorMessage,
      firebaseId: firebaseId ?? this.firebaseId,
    );
  }

  bool get isSuccessful => status == 'sent';

  bool get isFailed => status == 'failed';

  bool get isPending => status == 'pending';

  @override
  String toString() {
    return 'Message(id: $id, messageType: $messageType, recipient: $recipient, status: $status, createdAt: $createdAt)';
  }
}