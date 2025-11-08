import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/comprehensive_service.dart';
import '../../models/activity.dart';
import '../../theme/color_schemes.dart';

/// 📊 User Activity History Screen
class UserActivityHistoryScreen extends StatefulWidget {
  const UserActivityHistoryScreen({super.key});

  @override
  State<UserActivityHistoryScreen> createState() =>
      _UserActivityHistoryScreenState();
}

class _UserActivityHistoryScreenState extends State<UserActivityHistoryScreen> {
  String _selectedFilter = 'all';
  final TextEditingController _searchController = TextEditingController();
  List<Activity> _filteredActivities = [];

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadActivities() {
    final comprehensiveService = Provider.of<ComprehensiveService>(
      context,
      listen: false,
    );

    setState(() {
      if (_selectedFilter == 'all') {
        _filteredActivities = comprehensiveService.getUserActivityHistory();
      } else {
        _filteredActivities =
            comprehensiveService.getActivityHistoryByType(_selectedFilter);
      }
    });
  }

  void _filterActivities(String query) {
    final comprehensiveService = Provider.of<ComprehensiveService>(
      context,
      listen: false,
    );

    List<Activity> activities;
    if (_selectedFilter == 'all') {
      activities = comprehensiveService.getUserActivityHistory();
    } else {
      activities =
          comprehensiveService.getActivityHistoryByType(_selectedFilter);
    }

    setState(() {
      if (query.isEmpty) {
        _filteredActivities = activities;
      } else {
        _filteredActivities = activities
            .where((activity) =>
        activity.generatedMessage.toLowerCase().contains(query.toLowerCase()) ||
            activity.activityType.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: QRideColors.primaryGradient[0],
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Activity History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _showStats,
            icon: const Icon(Icons.analytics_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search activities...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                  onChanged: _filterActivities,
                ),
                const SizedBox(height: 16),

                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('all', 'All Activities', Icons.list),
                      _buildFilterChip(
                          'qr_code_scanned', 'QR Scans', Icons.qr_code_scanner),
                      _buildFilterChip('trip_alert_started', 'Trip Alerts',
                          Icons.notification_important),
                      _buildFilterChip('friend_request_sent', 'Friend Requests',
                          Icons.person_add),
                      _buildFilterChip(
                          'message_sent', 'Messages', Icons.message),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Activities List
          Expanded(
            child: _filteredActivities.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredActivities.length,
              itemBuilder: (context, index) {
                return _buildActivityCard(_filteredActivities[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label, IconData icon) {
    final isSelected = _selectedFilter == value;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16,
                color: isSelected ? Colors.white : Colors.grey[600]),
            const SizedBox(width: 4),
            Text(label),
          ],
        ),
        backgroundColor: Colors.grey[200],
        selectedColor: QRideColors.primaryGradient[0],
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.grey[700],
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
          _loadActivities();
        },
      ),
    );
  }

  Widget _buildActivityCard(Activity activity) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon and type
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getActivityColor(activity.activityType).withOpacity(
                        0.2),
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
                        _getActivityTitle(activity.activityType),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        DateFormat('MMM d, y \'at\' h:mm a').format(
                            activity.timestamp),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(activity.messageStatus),
              ],
            ),
            const SizedBox(height: 12),

            // Activity Message
            Text(
              activity.generatedMessage,
              style: const TextStyle(fontSize: 14),
            ),

            // Driver Info (if available)
            if (activity.driverInfo != null &&
                activity.driverInfo!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Details:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...activity.driverInfo!.entries
                        .where((entry) =>
                    entry.value != null && entry.value
                        .toString()
                        .isNotEmpty)
                        .map((entry) =>
                        Text(
                          '${_formatFieldName(entry.key)}: ${entry.value}',
                          style: const TextStyle(fontSize: 12),
                        )),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'completed':
      case 'delivered':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'failed':
      case 'error':
        color = Colors.red;
        icon = Icons.error;
        break;
      case 'pending':
      case 'initiated':
        color = Colors.orange;
        icon = Icons.schedule;
        break;
      default:
        color = Colors.grey;
        icon = Icons.info;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            _selectedFilter == 'all'
                ? 'No activities yet'
                : 'No ${_getActivityTitle(_selectedFilter)
                .toLowerCase()} found',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedFilter == 'all'
                ? 'Start using QRide to see your activity history'
                : 'Try a different filter or search term',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  void _showStats() {
    final comprehensiveService = Provider.of<ComprehensiveService>(
      context,
      listen: false,
    );

    final stats = comprehensiveService.getUserActivityStats();

    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.analytics, color: Colors.blue),
                SizedBox(width: 8),
                Text('Activity Statistics'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatRow(
                    'Total Activities', '${stats['total_activities']}'),
                _buildStatRow('Today', '${stats['today_activities']}'),
                _buildStatRow('This Week', '${stats['week_activities']}'),
                _buildStatRow('This Month', '${stats['month_activities']}'),
                if (stats['last_activity'] != null) ...[
                  const Divider(),
                  const Text(
                    'Last Activity:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    DateFormat('MMM d, y \'at\' h:mm a').format(
                      DateTime.parse(stats['last_activity']),
                    ),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _getActivityTitle(String activityType) {
    switch (activityType) {
      case 'qr_code_scanned':
        return 'QR Code Scan';
      case 'trip_alert_started':
      case 'trip_alert_completed':
      case 'trip_alert_failed':
        return 'Trip Alert';
      case 'friend_request_sent':
      case 'friend_request_received':
      case 'friend_request_accepted':
        return 'Friend Request';
      case 'message_sent':
        return 'Message Sent';
      case 'emergency_contact_added':
        return 'Emergency Contact';
      default:
        return activityType.replaceAll('_', ' ').toUpperCase();
    }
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
        return Icons.message;
      case 'emergency_contact_added':
        return Icons.contact_emergency;
      default:
        return Icons.history;
    }
  }

  Color _getActivityColor(String activityType) {
    switch (activityType) {
      case 'qr_code_scanned':
        return Colors.purple;
      case 'trip_alert_started':
      case 'trip_alert_completed':
        return Colors.orange;
      case 'trip_alert_failed':
        return Colors.red;
      case 'friend_request_sent':
      case 'friend_request_received':
      case 'friend_request_accepted':
        return Colors.blue;
      case 'message_sent':
        return Colors.green;
      case 'emergency_contact_added':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatFieldName(String fieldName) {
    return fieldName
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) =>
    word.isNotEmpty
        ? '${word[0].toUpperCase()}${word.substring(1)}'
        : word)
        .join(' ');
  }
}