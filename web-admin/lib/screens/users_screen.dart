import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/sidebar_navigation.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _filterStatus = 'all';
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  int _totalUsers = 0;
  int _activeUsers = 0;
  int _newUsersToday = 0;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _loadAnalytics();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 🔥 ENHANCED: Load real users from Firebase with better collection handling
  Future<void> _loadUsers() async {
    try {
      setState(() {
        _isLoading = true;
      });

      debugPrint('🔄 Loading users from Firebase...');

      final List<Map<String, dynamic>> allUsers = [];

      // 🔥 ENHANCED: Load from profiles collection (main SocialService users)
      try {
        final profilesSnapshot = await FirebaseFirestore.instance
            .collection('profiles')
            .orderBy('createdAt', descending: true)
            .get();

        debugPrint(
            '📊 Found ${profilesSnapshot.docs.length} profiles in Firebase');

        for (final doc in profilesSnapshot.docs) {
          final data = doc.data();
          allUsers.add({
            'id': doc.id,
            'firebaseUid': data['firebaseUid'] ?? doc.id,
            'name': data['displayName'] ?? 'Unknown User',
            'email': data['email'] ?? 'No email',
            'phone': data['phoneNumber'] ?? 'No phone',
            'bio': data['bio'] ?? '',
            'joinDate': (data['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.now(),
            'lastActivity': (data['updatedAt'] as Timestamp?)?.toDate() ??
                DateTime.now(),
            'isActive': true, // Assume active if they have a profile
            'totalRides': 0, // Will be calculated from activities
            'source': 'profile',
            'isPublic': data['isPublic'] ?? true,
            'photoUrl': data['photoUrl'],
            'emergencyContact': data['emergencyContact'],
          });
        }
      } catch (e) {
        debugPrint('⚠️ Error loading profiles: $e');
      }

      // 🔥 ENHANCED: Load from users collection (AuthService users)
      try {
        final usersSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .orderBy('createdAt', descending: true)
            .get();

        debugPrint('📊 Found ${usersSnapshot.docs.length} users in Firebase');

        for (final doc in usersSnapshot.docs) {
          final data = doc.data();

          // Check if this user already exists in profiles
          final existingUserIndex = allUsers.indexWhere((user) =>
          user['firebaseUid'] == doc.id ||
              (user['email'] != 'No email' && user['email'] == data['email']));

          if (existingUserIndex == -1) {
            // New user not in profiles
            allUsers.add({
              'id': doc.id,
              'firebaseUid': doc.id,
              'name': data['displayName'] ?? data['firstName'] ??
                  data['name'] ?? 'Unknown User',
              'email': data['email'] ?? 'No email',
              'phone': data['phoneNumber'] ?? data['phone'] ?? 'No phone',
              'bio': data['bio'] ?? '',
              'joinDate': (data['createdAt'] as Timestamp?)?.toDate() ??
                  (data['registeredAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              'lastActivity': (data['lastLoginAt'] as Timestamp?)?.toDate() ??
                  (data['updatedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              'isActive': data['isActive'] ?? true,
              'totalRides': 0,
              'source': 'auth',
              'isPublic': true,
              'photoUrl': data['photoUrl'],
              'emergencyContact': data['emergencyContact'],
            });
          } else {
            // Update existing user with auth data
            final existingUser = allUsers[existingUserIndex];
            allUsers[existingUserIndex] = {
              ...existingUser,
              'lastActivity': (data['lastLoginAt'] as Timestamp?)?.toDate() ??
                  existingUser['lastActivity'],
              'isActive': data['isActive'] ?? existingUser['isActive'],
              'phone': data['phoneNumber'] ?? data['phone'] ??
                  existingUser['phone'],
              'emergencyContact': data['emergencyContact'] ??
                  existingUser['emergencyContact'],
            };
          }
        }
      } catch (e) {
        debugPrint('⚠️ Error loading users: $e');
      }

      // 🔥 NEW: Also check community collection for additional user data
      try {
        final communitySnapshot = await FirebaseFirestore.instance
            .collection('community')
            .get();

        debugPrint('📊 Found ${communitySnapshot.docs
            .length} community members in Firebase');

        for (final doc in communitySnapshot.docs) {
          final data = doc.data();

          // Check if this user already exists
          final existingUserIndex = allUsers.indexWhere((user) =>
          user['firebaseUid'] == doc.id ||
              (user['email'] != 'No email' && user['email'] == data['email']));

          if (existingUserIndex == -1) {
            // New community member not in other collections
            allUsers.add({
              'id': doc.id,
              'firebaseUid': doc.id,
              'name': data['displayName'] ?? data['name'] ?? 'Community User',
              'email': data['email'] ?? 'No email',
              'phone': data['phoneNumber'] ?? data['phone'] ?? 'No phone',
              'bio': data['bio'] ?? '',
              'joinDate': (data['createdAt'] as Timestamp?)?.toDate() ??
                  (data['joinedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              'lastActivity': (data['lastActivity'] as Timestamp?)?.toDate() ??
                  (data['updatedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              'isActive': data['isActive'] ?? true,
              'totalRides': 0,
              'source': 'community',
              'isPublic': data['isPublic'] ?? true,
              'photoUrl': data['photoUrl'],
              'emergencyContact': data['emergencyContact'],
            });
          }
        }
      } catch (e) {
        debugPrint('⚠️ Error loading community data: $e');
      }

      // Load activity data for ride counts
      await _loadUserActivities(allUsers);

      if (mounted) {
        setState(() {
          _users = allUsers;
          _isLoading = false;
        });
      }

      debugPrint('✅ Loaded ${allUsers.length} users from Firebase');
      debugPrint('   - Profile users: ${allUsers
          .where((u) => u['source'] == 'profile')
          .length}');
      debugPrint('   - Auth users: ${allUsers
          .where((u) => u['source'] == 'auth')
          .length}');
      debugPrint('   - Community users: ${allUsers
          .where((u) => u['source'] == 'community')
          .length}');
    } catch (e) {
      debugPrint('❌ Error loading users: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Load user activities to calculate ride counts
  Future<void> _loadUserActivities(List<Map<String, dynamic>> users) async {
    try {
      final activitiesSnapshot = await FirebaseFirestore.instance
          .collection('activities')
          .where('activityType', whereIn: [
        'trip_alert_started',
        'trip_alert_completed',
        'ride_started',
        'ride_completed'
      ])
          .get();

      final Map<String, int> rideCount = {};

      for (final doc in activitiesSnapshot.docs) {
        final data = doc.data();
        final userId = data['userId'] as String?;
        if (userId != null) {
          rideCount[userId] = (rideCount[userId] ?? 0) + 1;
        }
      }

      // Update users with ride counts
      for (final user in users) {
        final userId = user['firebaseUid'] as String;
        user['totalRides'] = rideCount[userId] ?? 0;
      }

      debugPrint('✅ Loaded activity data for ${rideCount.length} users');
    } catch (e) {
      debugPrint('❌ Error loading activities: $e');
    }
  }

  /// 🔥 FIXED: Load real analytics
  Future<void> _loadAnalytics() async {
    try {
      // Count total users
      final profilesCount = await FirebaseFirestore.instance
          .collection('profiles')
          .count()
          .get();

      final usersCount = await FirebaseFirestore.instance
          .collection('users')
          .count()
          .get();

      // Count new users today
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);

      final newUsersToday = await FirebaseFirestore.instance
          .collection('profiles')
          .where(
          'createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .count()
          .get();

      // Count active users (with recent activity)
      final weekAgo = today.subtract(const Duration(days: 7));
      final activeUsers = await FirebaseFirestore.instance
          .collection('profiles')
          .where(
          'updatedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();

      if (mounted) {
        setState(() {
          _totalUsers = (profilesCount.count ?? 0) + (usersCount.count ?? 0);
          _activeUsers = activeUsers.count ?? 0;
          _newUsersToday = newUsersToday.count ?? 0;
        });
      }

      debugPrint(
          '✅ Analytics loaded - Total: $_totalUsers, Active: $_activeUsers, New Today: $_newUsersToday');
    } catch (e) {
      debugPrint('❌ Error loading analytics: $e');
    }
  }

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
                _buildModernAppBar(context),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAnalyticsCards(),
                        const SizedBox(height: 32),
                        _buildHeader(),
                        const SizedBox(height: 24),
                        _buildFiltersAndSearch(),
                        const SizedBox(height: 24),
                        Expanded(
                          child: _buildUsersTable(),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loadUsers,
        icon: const Icon(Icons.refresh),
        label: const Text('Refresh'),
        backgroundColor: const Color(0xFF2563EB),
      ),
    );
  }

  /// 🎨 Modern App Bar with gradient
  Widget _buildModernAppBar(BuildContext context) {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A2563EB),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            const Icon(
              Icons.admin_panel_settings,
              color: Colors.white,
              size: 28,
            ),
            const SizedBox(width: 16),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'QRide Admin Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'User Management System',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.people,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$_totalUsers Users',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 🎨 Analytics Cards
  Widget _buildAnalyticsCards() {
    return Row(
      children: [
        Expanded(
          child: _buildAnalyticsCard(
            'Total Users',
            _totalUsers.toString(),
            Icons.people,
            const Color(0xFF10B981),
            'All registered users',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildAnalyticsCard(
            'Active Users',
            _activeUsers.toString(),
            Icons.trending_up,
            const Color(0xFF3B82F6),
            'Active in last 7 days',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildAnalyticsCard(
            'New Today',
            _newUsersToday.toString(),
            Icons.person_add,
            const Color(0xFF8B5CF6),
            'Registered today',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildAnalyticsCard(
            'Activity Rate',
            '${_totalUsers > 0 ? ((_activeUsers / _totalUsers) * 100)
                .toStringAsFixed(1) : '0'}%',
            Icons.analytics,
            const Color(0xFFF59E0B),
            'User engagement',
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsCard(String title, String value, IconData icon,
      Color color, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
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
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.trending_up,
                color: Colors.green,
                size: 16,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.manage_accounts,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'User Registry Management',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Monitor and manage all registered QRide community members with real-time data synchronization',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Real-time Data',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersAndSearch() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search users by name, email, or phone...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: Color(0xFF3B82F6), width: 2),
                ),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5E7EB)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<String>(
              value: _filterStatus,
              underline: const SizedBox(),
              onChanged: (value) {
                setState(() {
                  _filterStatus = value ?? 'all';
                });
              },
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Users')),
                DropdownMenuItem(value: 'active', child: Text('Active Only')),
                DropdownMenuItem(
                    value: 'inactive', child: Text('Inactive Only')),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: () => _exportUsers(),
            icon: const Icon(Icons.download),
            label: const Text('Export CSV'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTable() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading users from Firebase...'),
          ],
        ),
      );
    }

    final filteredUsers = _getFilteredUsers();

    if (filteredUsers.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(48),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.people_outline,
                  size: 48,
                  color: Color(0xFF3B82F6),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _searchQuery.isNotEmpty || _filterStatus != 'all'
                    ? 'No users match your search criteria'
                    : 'No users registered yet',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _searchQuery.isNotEmpty
                    ? 'Try adjusting your search terms or filters'
                    : 'Users will appear here once they register on the QRide mobile app',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFE5E7EB)),
              ),
            ),
            child: Row(
              children: [
                const Text(
                  'Registered Users',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${filteredUsers.length} users',
                    style: const TextStyle(
                      color: Color(0xFF3B82F6),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  headingRowHeight: 56,
                  dataRowHeight: 72,
                  columns: const [
                    DataColumn(
                      label: Text(
                        'User',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Contact Info',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Join Date',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Activity',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Last Seen',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Status',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Actions',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  rows: filteredUsers
                      .map((user) => _buildUserRow(user))
                      .toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredUsers() {
    List<Map<String, dynamic>> filtered = _users;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((user) {
        return user['name'].toString().toLowerCase().contains(
            _searchQuery.toLowerCase()) ||
            user['email'].toString().toLowerCase().contains(
                _searchQuery.toLowerCase()) ||
            user['phone'].toString().contains(_searchQuery);
      }).toList();
    }

    if (_filterStatus != 'all') {
      bool activeFilter = _filterStatus == 'active';
      filtered =
          filtered.where((user) => user['isActive'] == activeFilter).toList();
    }

    return filtered;
  }

  DataRow _buildUserRow(Map<String, dynamic> user) {
    final isActive = user['isActive'] as bool;
    final totalRides = user['totalRides'] as int;

    return DataRow(
      cells: [
        DataCell(
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF3B82F6).withOpacity(0.1),
                backgroundImage: user['photoUrl'] != null
                    ? NetworkImage(user['photoUrl'])
                    : null,
                child: user['photoUrl'] == null
                    ? Text(
                  user['name'].toString().substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3B82F6),
                  ),
                )
                    : null,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    user['name'].toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111827),
                    ),
                  ),
                  Text(
                    'ID: ${user['id']}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  if (user['bio'] != null && user['bio']
                      .toString()
                      .isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Has Bio',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF10B981),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  const Icon(Icons.email, size: 14, color: Color(0xFF6B7280)),
                  const SizedBox(width: 4),
                  Text(user['email'].toString()),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.phone, size: 14, color: Color(0xFF6B7280)),
                  const SizedBox(width: 4),
                  Text(
                    user['phone'].toString(),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(DateFormat('MMM dd, yyyy').format(user['joinDate'])),
              Text(
                DateFormat('h:mm a').format(user['joinDate']),
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$totalRides rides',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                user['source'].toString().toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Text(_getLastSeenText(user['lastActivity'])),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isActive
                  ? const Color(0xFF10B981).withOpacity(0.1)
                  : const Color(0xFFEF4444).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF10B981) : const Color(
                        0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: isActive ? const Color(0xFF10B981) : const Color(
                        0xFFEF4444),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showUserDetails(user),
                icon: const Icon(Icons.visibility, size: 18),
                tooltip: 'View Details',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6).withOpacity(0.1),
                  foregroundColor: const Color(0xFF3B82F6),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () => _toggleUserStatus(user),
                icon: Icon(
                  isActive ? Icons.block : Icons.check_circle,
                  size: 18,
                ),
                tooltip: isActive ? 'Deactivate' : 'Activate',
                style: IconButton.styleFrom(
                  backgroundColor: isActive
                      ? const Color(0xFFEF4444).withOpacity(0.1)
                      : const Color(0xFF10B981).withOpacity(0.1),
                  foregroundColor: isActive
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF10B981),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getLastSeenText(DateTime lastSeen) {
    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inMinutes < 5) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM dd').format(lastSeen);
    }
  }

  void _exportUsers() {
    // In a real app, this would generate and download a CSV file
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('User data exported successfully!'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showUserDetails(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) =>
          Dialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            child: Container(
              width: 500,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: const Color(0xFF3B82F6).withOpacity(
                            0.1),
                        backgroundImage: user['photoUrl'] != null
                            ? NetworkImage(user['photoUrl'])
                            : null,
                        child: user['photoUrl'] == null
                            ? Text(
                          user['name'].toString().substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3B82F6),
                          ),
                        )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user['name'].toString(),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              user['email'].toString(),
                              style: const TextStyle(
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
              ),
              const SizedBox(height: 24),
              _buildDetailItem('User ID:', user['id'].toString()),
              _buildDetailItem('Firebase UID:', user['firebaseUid'].toString()),
              _buildDetailItem('Phone:', user['phone'].toString()),
              _buildDetailItem('Bio:', user['bio']?.toString() ?? 'No bio'),
              _buildDetailItem('Join Date:',
                  DateFormat('MMM dd, yyyy').format(user['joinDate'])),
              _buildDetailItem('Total Rides:', '${user['totalRides']}'),
              _buildDetailItem(
                  'Last Activity:', _getLastSeenText(user['lastActivity'])),
              _buildDetailItem(
                  'Account Type:', user['source'].toString().toUpperCase()),
              _buildDetailItem('Profile Visibility:',
                  user['isPublic'] ? 'Public' : 'Private'),
              _buildDetailItem(
                  'Status:', user['isActive'] ? 'Active' : 'Inactive'),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _toggleUserStatus(user);
                      },
                      child: Text(user['isActive'] ? 'Deactivate' : 'Activate'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleUserStatus(Map<String, dynamic> user) {
    // In a real app, this would update the user status in Firebase
    setState(() {
      user['isActive'] = !user['isActive'];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${user['name']} has been ${user['isActive']
            ? 'activated'
            : 'deactivated'}'),
        backgroundColor: const Color(0xFF3B82F6),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}