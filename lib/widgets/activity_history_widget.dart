import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/comprehensive_service.dart';
import '../models/activity.dart';

/// 🔥 Activity History Widget - Shows user's activity history
/// 📊 Activity History Widget - Shows user's recent activities
class ActivityHistoryWidget extends StatefulWidget {
  const ActivityHistoryWidget({super.key});

  @override
  State<ActivityHistoryWidget> createState() => _ActivityHistoryWidgetState();
}

class _ActivityHistoryWidgetState extends State<ActivityHistoryWidget> {
  @override
  Widget build(BuildContext context) {
    return Consumer<ComprehensiveService>(
      builder: (context, comprehensiveService, child) {
        final activities = comprehensiveService.getUserActivityHistory(
          limit: 10,
        );

        final stats = comprehensiveService.getUserActivityStats();

        return Card(
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Icon(Icons.history, color: Colors.blue, size: 24),
                    const SizedBox(width: 12),
                    const Text(
                      'Activity History',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${stats['total_activities']} total',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Activity Stats
                Row(
                  children: [
                    Expanded(
                      child: _buildStatChip(
                        'Today',
                        stats['today_activities'].toString(),
                        Colors.green,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatChip(
                        'This Week',
                        stats['week_activities'].toString(),
                        Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatChip(
                        'This Month',
                        stats['month_activities'].toString(),
                        Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Activity List
                if (activities.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Icon(Icons.history, size: 48, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No activities yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Start using QRide to see your activity history',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activities.length,
                    separatorBuilder: (context, index) =>
                    const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return _buildActivityItem(activities[index]);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Activity activity) {
    final icon = _getActivityIcon(activity.activityType);
    final color = _getActivityColor(activity.activityType);
    final timeAgo = _getTimeAgo(activity.timestamp);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.2),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        activity.generatedMessage,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            _formatActivityType(activity.activityType),
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            timeAgo,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
      trailing: _buildStatusChip(activity.messageStatus),
    );
  }

  Widget _buildStatusChip(String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  IconData _getActivityIcon(String activityType) {
    switch (activityType) {
      case 'qr_code_scanned':
        return Icons.qr_code_scanner;
      case 'trip_alert_started':
      case 'trip_alert_completed':
      case 'trip_alert_failed':
        return Icons.notification_important;
      case 'friend_request_sent':
      case 'friend_request_received':
      case 'friend_request_accepted':
        return Icons.person_add;
      case 'message_sent':
        return Icons.chat;
      case 'emergency_contact_added':
        return Icons.contact_emergency;
      case 'profile_created':
        return Icons.person;
      default:
        return Icons.circle;
    }
  }

  Color _getActivityColor(String activityType) {
    switch (activityType) {
      case 'qr_code_scanned':
        return Colors.blue;
      case 'trip_alert_started':
      case 'trip_alert_completed':
        return Colors.orange;
      case 'trip_alert_failed':
        return Colors.red;
      case 'friend_request_sent':
      case 'friend_request_received':
      case 'friend_request_accepted':
        return Colors.purple;
      case 'message_sent':
        return Colors.green;
      case 'emergency_contact_added':
        return Colors.red;
      case 'profile_created':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'delivered':
      case 'logged':
        return Colors.green;
      case 'pending':
      case 'initiated':
        return Colors.orange;
      case 'failed':
      case 'error':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatActivityType(String activityType) {
    switch (activityType) {
      case 'qr_code_scanned':
        return 'QR Code Scan';
      case 'trip_alert_started':
        return 'Trip Alert Started';
      case 'trip_alert_completed':
        return 'Trip Alert Completed';
      case 'trip_alert_failed':
        return 'Trip Alert Failed';
      case 'friend_request_sent':
        return 'Friend Request Sent';
      case 'friend_request_received':
        return 'Friend Request Received';
      case 'friend_request_accepted':
        return 'Friend Request Accepted';
      case 'message_sent':
        return 'Message Sent';
      case 'emergency_contact_added':
        return 'Emergency Contact Added';
      case 'profile_created':
        return 'Profile Created';
      default:
        return activityType.replaceAll('_', ' ').toUpperCase();
    }
  }

  String _getTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}