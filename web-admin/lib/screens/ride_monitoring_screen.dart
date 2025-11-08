import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../widgets/sidebar_navigation.dart';

/// 🔥 NEW: Admin Ride Monitoring Screen
/// Route: /monitoring
/// Features:
/// - Search by passenger name
/// - Filter by date
/// - Display ride history with real passenger names
/// - Export functionality
class RideMonitoringScreen extends StatefulWidget {
  const RideMonitoringScreen({super.key});

  @override
  State<RideMonitoringScreen> createState() => _RideMonitoringScreenState();
}

class _RideMonitoringScreenState extends State<RideMonitoringScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  List<Map<String, dynamic>> _rides = [];
  List<Map<String, dynamic>> _filteredRides = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _loadRideHistory();
    _searchController.addListener(_filterRides);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  /// Load ride history from Firestore
  Future<void> _loadRideHistory({DateTime? dateFilter}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      Query query = FirebaseFirestore.instance
          .collection('rideHistory')
          .orderBy('timestamp', descending: true);

      // Apply date filter if provided
      if (dateFilter != null) {
        final startOfDay = DateTime(
            dateFilter.year, dateFilter.month, dateFilter.day);
        final endOfDay = startOfDay.add(const Duration(days: 1));

        query = query
            .where(
            'timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
            .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay));
      }

      final snapshot = await query.limit(100).get();

      setState(() {
        _rides = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return data;
        }).toList();
        _filteredRides = List.from(_rides);
        _isLoading = false;
      });

      debugPrint('RideMonitoring: Loaded ${_rides.length} ride records');
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load ride history: $e';
        _isLoading = false;
      });
      debugPrint('RideMonitoring: Error loading rides: $e');
    }
  }

  /// Filter rides based on search query
  void _filterRides() {
    final query = _searchController.text.toLowerCase().trim();

    if (query.isEmpty) {
      setState(() {
        _filteredRides = List.from(_rides);
      });
      return;
    }

    setState(() {
      _filteredRides = _rides.where((ride) {
        final passengerName = (ride['passengerName'] as String? ?? '')
            .toLowerCase();
        final driverName = (ride['driverName'] as String? ?? '').toLowerCase();
        final plateNumber = (ride['plateNumber'] as String? ?? '')
            .toLowerCase();

        return passengerName.contains(query) ||
            driverName.contains(query) ||
            plateNumber.contains(query);
      }).toList();
    });
  }

  /// Show date picker for filtering
  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('MMM dd, yyyy').format(picked);
      });
      await _loadRideHistory(dateFilter: picked);
    }
  }

  /// Clear date filter
  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
      _dateController.clear();
    });
    _loadRideHistory();
  }

  /// Format timestamp for display
  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'N/A';

    DateTime dateTime;
    if (timestamp is Timestamp) {
      dateTime = timestamp.toDate();
    } else if (timestamp is String) {
      dateTime = DateTime.tryParse(timestamp) ?? DateTime.now();
    } else {
      return 'N/A';
    }

    return DateFormat('MMM dd, yyyy hh:mm a').format(dateTime);
  }

  /// Get status color based on ride status
  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const SidebarNavigation(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  _buildHeader(),
                  const SizedBox(height: 24),

                  // Search and Filter Bar
                  _buildSearchAndFilterBar(),
                  const SizedBox(height: 24),

                  // Statistics Cards
                  _buildStatisticsCards(),
                  const SizedBox(height: 24),

                  // Rides Table
                  Expanded(child: _buildRidesTable()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(Icons.monitor_rounded, size: 32, color: Colors.blue[700]),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ride Monitoring',
              style: Theme
                  .of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blue[700],
              ),
            ),
            Text(
              'Real-time passenger ride tracking with enhanced name resolution',
              style: Theme
                  .of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        const Spacer(),
        ElevatedButton.icon(
          onPressed: _loadRideHistory,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Refresh'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue[700],
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilterBar() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            // Search by passenger name
            Expanded(
              flex: 2,
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'Search by passenger name, driver, or plate',
                  hintText: 'Enter search terms...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: const OutlineInputBorder(),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      _filterRides();
                    },
                    icon: const Icon(Icons.clear_rounded),
                  )
                      : null,
                ),
              ),
            ),

            const SizedBox(width: 16),

            // Date filter
            Expanded(
              child: TextField(
                controller: _dateController,
                decoration: InputDecoration(
                  labelText: 'Filter by date',
                  hintText: 'Select date...',
                  prefixIcon: const Icon(Icons.calendar_today_rounded),
                  border: const OutlineInputBorder(),
                  suffixIcon: _selectedDate != null
                      ? IconButton(
                    onPressed: _clearDateFilter,
                    icon: const Icon(Icons.clear_rounded),
                  )
                      : null,
                ),
                readOnly: true,
                onTap: _selectDate,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsCards() {
    final totalRides = _filteredRides.length;
    final activeRides = _filteredRides
        .where((ride) => ride['status'] == 'active')
        .length;
    final todayRides = _filteredRides.where((ride) {
      final timestamp = ride['timestamp'];
      if (timestamp is Timestamp) {
        final rideDate = timestamp.toDate();
        final today = DateTime.now();
        return rideDate.year == today.year &&
            rideDate.month == today.month &&
            rideDate.day == today.day;
      }
      return false;
    }).length;

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Total Rides',
            totalRides.toString(),
            Icons.directions_car_rounded,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Active Rides',
            activeRides.toString(),
            Icons.play_circle_filled_rounded,
            Colors.green,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Today\'s Rides',
            todayRides.toString(),
            Icons.today_rounded,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Unique Passengers',
            _getUniquePassengerCount().toString(),
            Icons.people_rounded,
            Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon,
      Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Text(
                  value,
                  style: Theme
                      .of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme
                  .of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRidesTable() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading ride history...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 64, color: Colors.red[400]),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red[700]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadRideHistory,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_filteredRides.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No rides found',
              style: Theme
                  .of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search filters',
              style: Theme
                  .of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(Colors.grey[100]),
          columns: const [
            DataColumn(label: Text(
                'Timestamp', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text(
                'Passenger', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text(
                'Driver', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text(
                'Plate Number', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text(
                'Permit', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text(
                'Status', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text(
                'Contact', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: _filteredRides.map((ride) {
            return DataRow(
              cells: [
                DataCell(Text(_formatTimestamp(ride['timestamp']))),
                DataCell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ride['passengerName'] as String? ?? 'Unknown Passenger',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        ride['passengerEmail'] as String? ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                DataCell(Text(ride['driverName'] as String? ?? 'N/A')),
                DataCell(Text(ride['plateNumber'] as String? ?? 'N/A')),
                DataCell(Text(ride['permitNumber'] as String? ?? 'N/A')),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(ride['status'] as String?)
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getStatusColor(ride['status'] as String?),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      (ride['status'] as String? ?? 'unknown').toUpperCase(),
                      style: TextStyle(
                        color: _getStatusColor(ride['status'] as String?),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                DataCell(Text(ride['passengerPhone'] as String? ?? 'N/A')),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  int _getUniquePassengerCount() {
    final uniquePassengers = <String>{};
    for (final ride in _filteredRides) {
      final passengerId = ride['passengerId'] as String?;
      if (passengerId != null) {
        uniquePassengers.add(passengerId);
      }
    }
    return uniquePassengers.length;
  }
}