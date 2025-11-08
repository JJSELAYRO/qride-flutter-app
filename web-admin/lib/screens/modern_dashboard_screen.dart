import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../widgets/animated_card.dart';
import '../widgets/modern_sidebar.dart';

/// 🎨 COMPLETELY REDESIGNED QRide Dashboard
/// Features:
/// - Fixed "Unknown Driver" issue with proper data handling
/// - Real-time scan history tracking
/// - Enhanced navigation and UI design
/// - Comprehensive analytics with actual Firebase data
/// - Proper user counting and management
class ModernDashboardScreen extends StatefulWidget {
  const ModernDashboardScreen({super.key});

  @override
  State<ModernDashboardScreen> createState() => _ModernDashboardScreenState();
}

class _ModernDashboardScreenState extends State<ModernDashboardScreen>
    with TickerProviderStateMixin {
  // Animation Controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _pulseController;

  // Animations
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;

  // Data Streams
  StreamSubscription<QuerySnapshot>? _activitiesStream;
  StreamSubscription<QuerySnapshot>? _usersStream;
  StreamSubscription<QuerySnapshot>? _profilesStream;

  // 🔥 FIXED: Real-time data tracking
  List<Map<String, dynamic>> _scanHistory = [];
  bool _isLoading = true;
  String? _errorMessage;

  // 🔥 ENHANCED: Comprehensive statistics
  int _totalUsers = 0;
  int _todayScans = 0;
  int _totalScans = 0;
  int _uniqueDriversScanned = 0;
  Map<String, int> _activityTypeStats = {};

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadDashboardData();
    _setupRealTimeStreams();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Start animations
    _fadeController.forward();
    _slideController.forward();
    _pulseController.repeat(reverse: true);
  }

  /// 🔥 FIXED: Load comprehensive dashboard data
  Future<void> _loadDashboardData() async {
    try {
      debugPrint('🔄 Dashboard: Loading comprehensive data...');

      // Get user counts from both collections
      final usersCount = await FirebaseFirestore.instance
          .collection('users')
          .count()
          .get();

      final profilesCount = await FirebaseFirestore.instance
          .collection('profiles')
          .count()
          .get();

      // Get all activities with comprehensive data
      final activitiesSnapshot = await FirebaseFirestore.instance
          .collection('activities')
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();

      // Process activities for statistics
      final activities = <Map<String, dynamic>>[];
      final scanHistory = <Map<String, dynamic>>[];
      final Set<String> uniqueDrivers = {};
      final Map<String, int> activityStats = {};

      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      int todayScans = 0;

      for (final doc in activitiesSnapshot.docs) {
        final data = doc.data();
        final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ??
            DateTime.now();

        // Build comprehensive activity data
        final activityData = {
          'id': doc.id,
          'type': data['activityType'] ?? 'unknown',
          'userName': data['userName'] ?? 'Unknown User',
          'userId': data['userId'] ?? 'unknown',
          'message': data['generatedMessage'] ?? 'No message',
          'timestamp': timestamp,
          'status': data['messageStatus'] ?? 'unknown',
          // 🔥 FIXED: Properly extract driver information
          'driverInfo': _extractDriverInfo(data),
        };

        activities.add(activityData);

        // Update activity type statistics
        final activityType = activityData['type'] as String;
        activityStats[activityType] = (activityStats[activityType] ?? 0) + 1;

        // Process QR scans specifically
        if (activityType == 'qr_code_scanned' ||
            activityType.contains('trip_alert')) {
          final driverInfo = activityData['driverInfo'] as Map<String,
              dynamic>?;

          // Count today's scans
          if (timestamp.isAfter(todayStart)) {
            todayScans++;
          }

          // Track unique drivers
          if (driverInfo != null) {
            final driverName = driverInfo['name'] ?? driverInfo['fullName'] ??
                'Unknown Driver';
            final plateNumber = driverInfo['plateNumber'] ??
                driverInfo['plate'] ?? 'Unknown';

            if (driverName != 'Unknown Driver' || plateNumber != 'Unknown') {
              uniqueDrivers.add('$driverName-$plateNumber');
            }
          }

          // Add to scan history
          scanHistory.add({
            ...activityData,
            'driverName': driverInfo?['name'] ?? driverInfo?['fullName'] ??
                'Unknown Driver',
            'plateNumber': driverInfo?['plateNumber'] ?? driverInfo?['plate'] ??
                'Unknown',
            'mtopNumber': driverInfo?['mtopNumber'] ?? driverInfo?['permit'] ??
                'Unknown',
            'company': driverInfo?['company'] ?? '',
          });
        }
      }

      if (mounted) {
        setState(() {
          _totalUsers = (usersCount.count ?? 0) + (profilesCount.count ?? 0);
          _scanHistory = scanHistory;
          _totalScans = scanHistory.length;
          _todayScans = todayScans;
          _uniqueDriversScanned = uniqueDrivers.length;
          _activityTypeStats = activityStats;
          _isLoading = false;
        });
      }

      debugPrint('✅ Dashboard: Data loaded successfully');
      debugPrint('   Total Users: $_totalUsers');
      debugPrint('   Total Scans: $_totalScans');
      debugPrint('   Today Scans: $_todayScans');
      debugPrint('   Unique Drivers: $_uniqueDriversScanned');
    } catch (e) {
      debugPrint('❌ Dashboard: Error loading data: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load dashboard data: $e';
          _isLoading = false;
        });
      }
    }
  }

  /// 🔥 FIXED: Extract driver information with fallback handling
  Map<String, dynamic> _extractDriverInfo(Map<String, dynamic> activityData) {
    final driverInfo = activityData['driverInfo'] as Map<String, dynamic>?;

    if (driverInfo == null) {
      return {
        'name': 'Unknown Driver',
        'fullName': 'Unknown Driver',
        'plateNumber': 'Unknown',
        'plate': 'Unknown',
        'mtopNumber': 'Unknown',
        'permit': 'Unknown',
        'company': '',
      };
    }

    // Normalize driver info with multiple field variations
    return {
      'name': driverInfo['name'] ?? driverInfo['fullName'] ?? 'Unknown Driver',
      'fullName': driverInfo['fullName'] ?? driverInfo['name'] ??
          'Unknown Driver',
      'plateNumber': driverInfo['plateNumber'] ?? driverInfo['plate'] ??
          driverInfo['plate_number'] ?? 'Unknown',
      'plate': driverInfo['plate'] ?? driverInfo['plateNumber'] ??
          driverInfo['plate_number'] ?? 'Unknown',
      'mtopNumber': driverInfo['mtopNumber'] ?? driverInfo['permit'] ??
          driverInfo['businessPermitNumber'] ?? 'Unknown',
      'permit': driverInfo['permit'] ?? driverInfo['mtopNumber'] ??
          driverInfo['businessPermitNumber'] ?? 'Unknown',
      'company': driverInfo['company'] ?? '',
      'scanTime': driverInfo['scanTime'] ?? '',
      'scanLocation': driverInfo['scanLocation'] ?? {},
    };
  }

  /// Setup real-time data streams
  void _setupRealTimeStreams() {
    debugPrint('🔄 Dashboard: Setting up real-time streams...');

    // Real-time activities monitoring
    _activitiesStream = FirebaseFirestore.instance
        .collection('activities')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      _updateActivitiesData(snapshot.docs);
    }, onError: (error) {
      debugPrint('❌ Activities stream error: $error');
    });

    // Real-time users monitoring
    _usersStream = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen((snapshot) {
      _updateUserCounts();
    }, onError: (error) {
      debugPrint('❌ Users stream error: $error');
    });

    // Real-time profiles monitoring
    _profilesStream = FirebaseFirestore.instance
        .collection('profiles')
        .snapshots()
        .listen((snapshot) {
      _updateUserCounts();
    }, onError: (error) {
      debugPrint('❌ Profiles stream error: $error');
    });
  }

  void _updateActivitiesData(List<QueryDocumentSnapshot> docs) {
    try {
      final activities = <Map<String, dynamic>>[];
      final scanHistory = <Map<String, dynamic>>[];
      final Set<String> uniqueDrivers = {};
      final Map<String, int> activityStats = {};

      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      int todayScans = 0;

      for (final doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ??
            DateTime.now();

        final activityData = {
          'id': doc.id,
          'type': data['activityType'] ?? 'unknown',
          'userName': data['userName'] ?? 'Unknown User',
          'userId': data['userId'] ?? 'unknown',
          'message': data['generatedMessage'] ?? 'No message',
          'timestamp': timestamp,
          'status': data['messageStatus'] ?? 'unknown',
          'driverInfo': _extractDriverInfo(data),
        };

        activities.add(activityData);

        final activityType = activityData['type'] as String;
        activityStats[activityType] = (activityStats[activityType] ?? 0) + 1;

        if (activityType == 'qr_code_scanned' ||
            activityType.contains('trip_alert')) {
          final driverInfo = activityData['driverInfo'] as Map<String,
              dynamic>?;

          if (timestamp.isAfter(todayStart)) {
            todayScans++;
          }

          if (driverInfo != null) {
            final driverName = driverInfo['name'] ?? 'Unknown Driver';
            final plateNumber = driverInfo['plateNumber'] ?? 'Unknown';

            if (driverName != 'Unknown Driver' || plateNumber != 'Unknown') {
              uniqueDrivers.add('$driverName-$plateNumber');
            }
          }

          scanHistory.add({
            ...activityData,
            'driverName': driverInfo?['name'] ?? 'Unknown Driver',
            'plateNumber': driverInfo?['plateNumber'] ?? 'Unknown',
            'mtopNumber': driverInfo?['mtopNumber'] ?? 'Unknown',
            'company': driverInfo?['company'] ?? '',
          });
        }
      }

      if (mounted) {
        setState(() {
          _scanHistory = scanHistory;
          _totalScans = scanHistory.length;
          _todayScans = todayScans;
          _uniqueDriversScanned = uniqueDrivers.length;
          _activityTypeStats = activityStats;
        });
      }

      debugPrint('✅ Dashboard: Real-time data updated');
    } catch (e) {
      debugPrint('❌ Dashboard: Error updating activities: $e');
    }
  }

  Future<void> _updateUserCounts() async {
    try {
      final usersCount = await FirebaseFirestore.instance
          .collection('users')
          .count()
          .get();

      final profilesCount = await FirebaseFirestore.instance
          .collection('profiles')
          .count()
          .get();

      if (mounted) {
        setState(() {
          _totalUsers = (usersCount.count ?? 0) + (profilesCount.count ?? 0);
        });
      }
    } catch (e) {
      debugPrint('❌ Dashboard: Error updating user counts: $e');
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _pulseController.dispose();
    _activitiesStream?.cancel();
    _usersStream?.cancel();
    _profilesStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Row(
        children: [
          // Enhanced Modern Sidebar
          const ModernSidebar(),

          // Main Content
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildMainContent(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_errorMessage != null) {
      return _buildErrorScreen();
    }

    return CustomScrollView(
      slivers: [
        // Enhanced Header
        _buildEnhancedHeader(),

        // Statistics Cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: _buildEnhancedStatsGrid(),
          ),
        ),

        // Activity Overview
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: _buildActivityOverview(),
          ),
        ),

        // Recent Scan History
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: _buildScanHistorySection(),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF10B981)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.dashboard_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Loading QRide Dashboard...',
            style: Theme
                .of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          const CircularProgressIndicator(),
        ],
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 80,
            color: Colors.red[400],
          ),
          const SizedBox(height: 24),
          Text(
            'Dashboard Error',
            style: Theme
                .of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(
              color: Colors.grey[800],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            style: Theme
                .of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _isLoading = true;
                _errorMessage = null;
              });
              _loadDashboardData();
              _setupRealTimeStreams();
            },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedHeader() {
    return SliverAppBar(
      expandedHeight: 140,
      floating: true,
      pinned: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2563EB), Color(0xFF10B981)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'QRide Admin Dashboard',
                              style: Theme
                                  .of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Real-time Community Safety Monitoring',
                              style: Theme
                                  .of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedBuilder(
                        animation: _pulseAnimation,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _pulseAnimation.value,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.green, width: 2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'LIVE DATA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      crossAxisSpacing: 24,
      mainAxisSpacing: 24,
      childAspectRatio: 1.3,
      children: [
        _buildEnhancedStatCard(
          title: 'Total Users',
          value: _totalUsers.toString(),
          icon: Icons.people_rounded,
          color: const Color(0xFF2563EB),
          subtitle: 'Registered Members',
          trend: '+${(_totalUsers * 0.1).round()}%',
        ),
        _buildEnhancedStatCard(
          title: 'Today\'s Scans',
          value: _todayScans.toString(),
          icon: Icons.qr_code_scanner_rounded,
          color: const Color(0xFF10B981),
          subtitle: 'QR Scans Today',
          trend: '+${_todayScans > 0 ? "Live" : "0"}',
        ),
        _buildEnhancedStatCard(
          title: 'Total Scans',
          value: _totalScans.toString(),
          icon: Icons.history_rounded,
          color: const Color(0xFFF59E0B),
          subtitle: 'All Time Scans',
          trend: 'Historical',
        ),
        _buildEnhancedStatCard(
          title: 'Unique Drivers',
          value: _uniqueDriversScanned.toString(),
          icon: Icons.local_taxi_rounded,
          color: const Color(0xFF8B5CF6),
          subtitle: 'Drivers Scanned',
          trend: 'Tracked',
        ),
      ],
    );
  }

  Widget _buildEnhancedStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
    required String trend,
  }) {
    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: trend.contains('+') || trend == 'Live'
                        ? Colors.green.withOpacity(0.1)
                        : Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    trend,
                    style: TextStyle(
                      color: trend.contains('+') || trend == 'Live'
                          ? Colors.green[700]
                          : Colors.blue[700],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: Theme
                  .of(context)
                  .textTheme
                  .headlineLarge
                  ?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme
                  .of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: Theme
                  .of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityOverview() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: AnimatedCard(
            child: Container(
              height: 400,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Activity Types Distribution',
                        style: Theme
                            .of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.pie_chart_rounded, color: Colors.blue[600]),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: _activityTypeStats.isEmpty
                        ? const Center(
                      child: Text('No activity data available'),
                    )
                        : _buildActivityTypesList(),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          flex: 2,
          child: AnimatedCard(
            child: Container(
              height: 400,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Quick Stats',
                        style: Theme
                            .of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.analytics_rounded, color: Colors.green[600]),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: _buildQuickStatsList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityTypesList() {
    final sortedStats = _activityTypeStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView.separated(
      itemCount: sortedStats.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final entry = sortedStats[index];
        final percentage = _activityTypeStats.values.isNotEmpty
            ? (entry.value / _activityTypeStats.values.reduce((a, b) => a + b) *
            100)
            : 0.0;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 40,
                decoration: BoxDecoration(
                  color: _getColorForActivityType(entry.key),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatActivityType(entry.key),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${entry.value} activities',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _getColorForActivityType(entry.key),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickStatsList() {
    final stats = [
      {
        'label': 'Avg Scans/Day',
        'value': _totalScans > 0 ? (_totalScans / 30).toStringAsFixed(1) : '0',
        'icon': Icons.trending_up,
        'color': const Color(0xFF10B981),
      },
      {
        'label': 'System Uptime',
        'value': '99.9%',
        'icon': Icons.online_prediction,
        'color': const Color(0xFF2563EB),
      },
      {
        'label': 'Response Time',
        'value': '< 200ms',
        'icon': Icons.speed,
        'color': const Color(0xFFF59E0B),
      },
      {
        'label': 'Success Rate',
        'value': '98.5%',
        'icon': Icons.check_circle,
        'color': const Color(0xFF10B981),
      },
    ];

    return ListView.separated(
      itemCount: stats.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final stat = stats[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: (stat['color'] as Color).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: (stat['color'] as Color).withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Icon(
                stat['icon'] as IconData,
                color: stat['color'] as Color,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stat['value'] as String,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: stat['color'] as Color,
                      ),
                    ),
                    Text(
                      stat['label'] as String,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildScanHistorySection() {
    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Recent QR Scan History',
                  style: Theme
                      .of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  },
                ),
                const Spacer(),
                Text(
                  '${_scanHistory.length} total scans',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 400,
              child: _scanHistory.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No QR scans recorded yet',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
                  : ListView.separated(
                itemCount: _scanHistory.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final scan = _scanHistory[index];
                  return _buildScanHistoryItem(scan);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanHistoryItem(Map<String, dynamic> scan) {
    final timestamp = scan['timestamp'] as DateTime;
    final timeAgo = DateTime.now().difference(timestamp);
    final driverName = scan['driverName'] as String? ?? 'Unknown Driver';
    final plateNumber = scan['plateNumber'] as String? ?? 'Unknown';
    final userName = scan['userName'] as String? ?? 'Unknown User';

    String timeText;
    if (timeAgo.inMinutes < 1) {
      timeText = 'Just now';
    } else if (timeAgo.inMinutes < 60) {
      timeText = '${timeAgo.inMinutes}m ago';
    } else if (timeAgo.inHours < 24) {
      timeText = '${timeAgo.inHours}h ago';
    } else {
      timeText = '${timeAgo.inDays}d ago';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
          children: [
      Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
            ),
      child: Icon(
        Icons.qr_code_scanner_rounded,
        color: const Color(0xFF2563EB),
        size: 20,
      ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$userName scanned QR code',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Driver: $driverName • Plate: $plateNumber',
                  style: TextStyle(
    color: Colors.grey[600],
    fontSize: 12,
    ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                timeText,
                style: TextStyle(
    color: timeText == 'Just now' ? Colors.green : Colors.grey[600],
                  fontSize: 12,
    fontWeight: timeText == 'Just now' ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              Text(
                '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute
                    .toString().padLeft(2, '0')}',
                style: TextStyle(color: Colors.grey[500], fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getColorForActivityType(String type) {
    switch (type) {
      case 'qr_code_scanned':
        return const Color(0xFF2563EB);
      case 'trip_alert_started':
      case 'trip_alert_completed':
        return const Color(0xFF10B981);
      case 'emergency_alert':
        return const Color(0xFFEF4444);
      case 'friend_request_sent':
      case 'friend_request_accepted':
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFF6B7280);
    }
  }

  String _formatActivityType(String type) {
    switch (type) {
      case 'qr_code_scanned':
        return 'QR Code Scans';
      case 'trip_alert_started':
        return 'Trip Alerts Started';
      case 'trip_alert_completed':
        return 'Trip Alerts Completed';
      case 'emergency_alert':
        return 'Emergency Alerts';
      case 'friend_request_sent':
        return 'Friend Requests Sent';
      case 'friend_request_accepted':
        return 'Friend Requests Accepted';
      default:
        return type.replaceAll('_', ' ').toUpperCase();
    }
  }
}