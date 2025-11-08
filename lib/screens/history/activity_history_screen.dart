import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/comprehensive_service.dart';
import '../../models/activity.dart';
import '../../theme/color_schemes.dart';

/// 📊 User Activity History Screen
/// 📊 User Activity History Screen
class ActivityHistoryScreen extends StatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Activity History',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: QRideColors.primaryGradient[0],
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Today'),
            Tab(text: 'Week'),
            Tab(text: 'Stats'),
          ],
        ),
      ),
      body: Consumer<ComprehensiveService>(
        builder: (context, comprehensiveService, child) {
          if (!comprehensiveService.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildAllActivitiesTab(comprehensiveService),
              _buildTodayActivitiesTab(comprehensiveService),
              _buildWeekActivitiesTab(comprehensiveService),
              _buildStatsTab(comprehensiveService),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAllActivitiesTab(ComprehensiveService service) {
    final activities = service.getUserActivityHistory();

    if (activities.isEmpty) {
      return _buildEmptyState(
        'No Activities Yet',
        'Your QRide activities will appear here',
        Icons.timeline,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: activities.length,
      itemBuilder: (context, index) {
        return _buildActivityCard(activities[index]);
      },
    );
  }

  Widget _buildTodayActivitiesTab(ComprehensiveService service) {
    final stats = service.getUserActivityStats();
    final todayCount = stats['today_activities'] as int;

    if (todayCount == 0) {
      return _buildEmptyState(
        'No Activities Today',
        'Start using QRide to see your daily activities',
        Icons.today,
      );
    }

    final allActivities = service.getUserActivityHistory();
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);

    final todayActivities = allActivities.where((activity) =>
        activity.timestamp.isAfter(startOfDay)).toList();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: todayActivities.length,
      itemBuilder: (context, index) {
        return _buildActivityCard(todayActivities[index]);
      },
    );
  }

  Widget _buildWeekActivitiesTab(ComprehensiveService service) {
    final stats = service.getUserActivityStats();
    final weekCount = stats['week_activities'] as int;

    if (weekCount == 0) {
      return _buildEmptyState(
        'No Activities This Week',
        'Your weekly QRide activities will appear here',
        Icons.calendar_view_week,
      );
    }

    final allActivities = service.getUserActivityHistory();
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));

    final weekActivities = allActivities.where((activity) =>
        activity.timestamp.isAfter(startOfWeek)).toList();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: weekActivities.length,
      itemBuilder: (context, index) {
        return _buildActivityCard(weekActivities[index]);
      },
    );
  }

  Widget _buildStatsTab(ComprehensiveService service) {
    final stats = service.getUserActivityStats();
    final activityTypes = stats['activity_types'] as Map<String, int>;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Activities',
                  '${stats['total_activities']}',
                  Icons.timeline,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'This Month',
                  '${stats['month_activities']}',
                  Icons.calendar_month,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'This Week',
                  '${stats['week_activities']}',
                  Icons.calendar_view_week,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Today',
                  '${stats['today_activities']}',
                  Icons.today,
                  Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Activity Types
          const Text(
            'Activity Breakdown',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          if (activityTypes.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'No activity data yet',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...activityTypes.entries.map((entry) =>
                _buildActivityTypeCard(entry.key, entry.value),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(Activity activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _getActivityColor(activity.activityType).withOpacity(
                      0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getActivityIcon(activity.activityType),
                  color: _getActivityColor(activity.activityType),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatActivityType(activity.activityType),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      _formatTimestamp(activity.timestamp),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusColor(activity.messageStatus),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  activity.messageStatus.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            activity.generatedMessage,
            style: const TextStyle(fontSize: 14),
          ),
          if (activity.driverInfo != null &&
              activity.driverInfo!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: activity.driverInfo!.entries
                    .map((entry) =>
                    Text(
                      '${_formatKey(entry.key)}: ${entry.value}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                      ),
                    ))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon,
      Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTypeCard(String type, int count) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _getActivityColor(type).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getActivityIcon(type),
              color: _getActivityColor(type),
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              _formatActivityType(type),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getActivityColor(type),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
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
      case 'friend_request_accepted':
        return Colors.green;
      case 'friend_request_received':
        return Colors.purple;
      case 'message_sent':
        return Colors.cyan;
      case 'emergency_contact_added':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(String activityType) {
    switch (activityType) {
      case 'qr_code_scanned':
        return Icons.qr_code_scanner;
      case 'trip_alert_started':
      case 'trip_alert_completed':
        return Icons.notification_important;
      case 'trip_alert_failed':
        return Icons.error;
      case 'friend_request_sent':
      case 'friend_request_received':
      case 'friend_request_accepted':
        return Icons.people;
      case 'message_sent':
        return Icons.message;
      case 'emergency_contact_added':
        return Icons.contact_emergency;
      default:
        return Icons.timeline;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'delivered':
      case 'logged':
        return Colors.green;
      case 'failed':
      case 'error':
        return Colors.red;
      case 'pending':
      case 'initiated':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _formatActivityType(String activityType) {
    return activityType
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  String _formatKey(String key) {
    return key
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }
}