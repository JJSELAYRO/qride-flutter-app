import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:intl/intl.dart';
import '../widgets/sidebar_navigation.dart';
import '../services/driver_service.dart';
import '../services/analytics_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Row(
        children: [
          const SidebarNavigation(),
          Expanded(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeSection(context),
                        const SizedBox(height: 24),
                        _buildStatsCards(context),
                        const SizedBox(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                children: [
                                  _buildRecentActivity(context),
                                  const SizedBox(height: 24),
                                  _buildQuickActions(context),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: Column(
                                children: [
                                  _buildSystemStatus(context),
                                  const SizedBox(height: 24),
                                  _buildTopDrivers(context),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      height: 70,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            Text(
              'Dashboard',
              style: Theme
                  .of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF111827),
              ),
            ),
            const Spacer(),
            Consumer<DriverService>(
              builder: (context, driverService, child) {
                return Row(
                  children: [
                    Icon(
                      driverService.isOnline
                          ? Icons.cloud_done
                          : Icons.cloud_off,
                      color: driverService.isOnline
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      driverService.isOnline ? 'Online' : 'Offline',
                      style: TextStyle(
                        color: driverService.isOnline
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(width: 16),
            Text(
              DateFormat('MMM dd, yyyy • HH:mm').format(DateTime.now()),
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection(BuildContext context) {
    return FadeInDown(
      duration: const Duration(milliseconds: 600),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Welcome to QRide Admin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Monitor and manage your QRide safety system in real-time',
                    style: TextStyle(
                      color: Color(0xFFBFDBFE),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Consumer<DriverService>(
                    builder: (context, driverService, child) {
                      return Text(
                        'Last synced: ${driverService.lastSyncTime != null
                            ? DateFormat('HH:mm:ss').format(driverService
                            .lastSyncTime!)
                            : 'Never'}',
                        style: const TextStyle(
                          color: Color(0xFFBFDBFE),
                          fontSize: 14,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.dashboard,
              color: Colors.white,
              size: 48,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCards(BuildContext context) {
    return Consumer2<DriverService, AnalyticsService>(
      builder: (context, driverService, analyticsService, child) {
        final driverStats = analyticsService.driverStats;
        final userStats = analyticsService.userStats;
        final rideStats = analyticsService.rideStats;
        final activityStats = analyticsService.activityStats;

        final stats = [
          StatCard(
            title: 'Total Drivers',
            value: driverStats['total']?.toString() ?? '0',
            change: '+${driverStats['today'] ?? 0} today',
            icon: Icons.drive_eta,
            color: const Color(0xFF2563EB),
            isPositive: true,
          ),
          StatCard(
            title: 'Active Users',
            value: userStats['total']?.toString() ?? '0',
            change: '+${userStats['today'] ?? 0} today',
            icon: Icons.people,
            color: const Color(0xFF10B981),
            isPositive: true,
          ),
          StatCard(
            title: 'Total Rides',
            value: rideStats['total']?.toString() ?? '0',
            change: '+${rideStats['today'] ?? 0} today',
            icon: Icons.local_taxi,
            color: const Color(0xFFF59E0B),
            isPositive: true,
          ),
          StatCard(
            title: 'Safety Alerts',
            value: activityStats['emergencyAlerts']?.toString() ?? '0',
            change: '${activityStats['today'] ?? 0} today',
            icon: Icons.warning,
            color: const Color(0xFFEF4444),
            isPositive: false,
          ),
        ];

        return Row(
          children: stats
              .asMap()
              .entries
              .map((entry) {
            final index = entry.key;
            final stat = entry.value;
            return Expanded(
              child: FadeInUp(
                duration: const Duration(milliseconds: 600),
                delay: Duration(milliseconds: 200 * index),
                child: Container(
                  margin: EdgeInsets.only(
                    right: index < stats.length - 1 ? 16 : 0,
                  ),
                  child: _buildStatCard(stat),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildStatCard(StatCard stat) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: stat.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    stat.icon,
                    color: stat.color,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Icon(
                  stat.isPositive ? Icons.trending_up : Icons.trending_flat,
                  color: stat.isPositive
                      ? const Color(0xFF10B981)
                      : const Color(0xFF6B7280),
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              stat.value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              stat.title,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              stat.change,
              style: TextStyle(
                fontSize: 12,
                color: stat.isPositive ? const Color(0xFF10B981) : const Color(
                    0xFF6B7280),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivity(BuildContext context) {
    return FadeInLeft(
      duration: const Duration(milliseconds: 800),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Recent Activity',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {},
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Consumer<AnalyticsService>(
                builder: (context, analyticsService, child) {
                  final activities = analyticsService.getRecentActivities(
                      limit: 5);

                  if (activities.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Text('No recent activities'),
                      ),
                    );
                  }

                  return Column(
                    children: activities.map((activity) =>
                        _buildActivityItem(activity)).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityItem(dynamic activity) {
    IconData icon;
    Color color;

    switch (activity.activityType) {
      case 'qr_scan':
        icon = Icons.qr_code;
        color = const Color(0xFF2563EB);
        break;
      case 'emergency_alert':
        icon = Icons.warning;
        color = const Color(0xFFEF4444);
        break;
      default:
        icon = Icons.info;
        color = const Color(0xFF6B7280);
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFF3F4F6), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.userName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF111827),
                  ),
                ),
                Text(
                  activity.activityType == 'qr_scan'
                      ? 'Scanned QR code'
                      : 'Emergency alert',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Text(
            DateFormat('HH:mm').format(activity.timestamp),
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return FadeInLeft(
      duration: const Duration(milliseconds: 800),
      delay: const Duration(milliseconds: 200),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _buildQuickActionButton(
                    'Add Driver',
                    Icons.add,
                    const Color(0xFF2563EB),
                        () {},
                  ),
                  _buildQuickActionButton(
                    'View Reports',
                    Icons.analytics,
                    const Color(0xFF10B981),
                        () {},
                  ),
                  _buildQuickActionButton(
                    'System Settings',
                    Icons.settings,
                    const Color(0xFF6B7280),
                        () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(String label, IconData icon, Color color,
      VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _buildSystemStatus(BuildContext context) {
    return FadeInRight(
      duration: const Duration(milliseconds: 800),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'System Status',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 16),
              Consumer<DriverService>(
                builder: (context, driverService, child) {
                  return Column(
                    children: [
                      _buildStatusItem(
                        'Firebase Connection',
                        driverService.isOnline,
                        'Connected to qride-new-2025',
                      ),
                      _buildStatusItem(
                        'Real-time Sync',
                        driverService.isOnline,
                        'All data synchronized',
                      ),
                      _buildStatusItem(
                        'Mobile App Sync',
                        driverService.isOnline,
                        'Connected with mobile app',
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusItem(String title, bool isOnline, String description) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isOnline ? const Color(0xFF10B981) : const Color(
                  0xFFEF4444),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF111827),
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopDrivers(BuildContext context) {
    return FadeInRight(
      duration: const Duration(milliseconds: 800),
      delay: const Duration(milliseconds: 200),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Top Drivers',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 16),
              Consumer<AnalyticsService>(
                builder: (context, analyticsService, child) {
                  final topDrivers = analyticsService.getTopDrivers(limit: 5);

                  if (topDrivers.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('No driver data available'),
                      ),
                    );
                  }

                  return Column(
                    children: topDrivers
                        .asMap()
                        .entries
                        .map((entry) {
                      final index = entry.key;
                      final driver = entry.value;
                      return _buildTopDriverItem(index + 1, driver);
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopDriverItem(int rank, Map<String, dynamic> driver) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFF3F4F6), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: rank <= 3 ? const Color(0xFFF59E0B) : const Color(
                  0xFF6B7280),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                rank.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driver['driverName'] ?? 'Unknown',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF111827),
                  ),
                ),
                Text(
                  driver['plateNumber'] ?? 'Unknown',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${driver['rideCount']} rides',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }
}

class StatCard {
  final String title;
  final String value;
  final String change;
  final IconData icon;
  final Color color;
  final bool isPositive;

  StatCard({
    required this.title,
    required this.value,
    required this.change,
    required this.icon,
    required this.color,
    required this.isPositive,
  });
}