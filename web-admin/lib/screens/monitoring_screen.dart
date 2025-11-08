import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../widgets/base_layout.dart';

class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _dateFromController = TextEditingController();
  final TextEditingController _dateToController = TextEditingController();

  List<Map<String, dynamic>> _rideHistory = [];
  List<Map<String, dynamic>> _filteredRides = [];
  bool _isLoading = false;
  String _searchQuery = '';
  DateTime? _dateFromFilter;
  DateTime? _dateToFilter;

  @override
  void initState() {
    super.initState();
    _loadRideHistory();
  }

  Future<void> _loadRideHistory() async {
    setState(() {
      _isLoading = true;
    });

    // Cache ScaffoldMessenger before async operations
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      // 🔥 Load from global rideHistory collection with enhanced passenger names
      final querySnapshot = await FirebaseFirestore.instance
          .collection('rideHistory')
          .orderBy('timestamp', descending: true)
          .limit(1000) // Load recent 1000 rides
          .get();

      final rides = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'passengerName': data['passengerName'] ?? 'Unknown Passenger',
          'passengerEmail': data['passengerEmail'] ?? '',
          'driverName': data['driverName'] ?? 'Unknown Driver',
          'plateNumber': data['plateNumber'] ?? 'N/A',
          'permitNumber': data['permitNumber'] ?? 'N/A',
          'rideTime': data['rideTime'] != null
              ? (data['rideTime'] as Timestamp).toDate()
              : DateTime.now(),
          'timestamp': data['timestamp'] != null
              ? (data['timestamp'] as Timestamp).toDate()
              : DateTime.now(),
          'location': data['location'] ?? 'QR Scan Location',
          'status': data['status'] ?? 'active',
          'userId': data['userId'] ?? '',
        };
      }).toList();

      if (mounted) {
        setState(() {
          _rideHistory = rides;
          _filteredRides = rides;
          _isLoading = false;
        });
      }

      debugPrint('✅ Loaded ${rides.length} ride history records');
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      debugPrint('❌ Error loading ride history: $e');
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Error loading ride history: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _filterRides() {
    setState(() {
      _filteredRides = _rideHistory.where((ride) {
        // Search filter (passenger name, driver name, plate number)
        bool matchesSearch = true;
        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.toLowerCase();
          matchesSearch =
              ride['passengerName'].toString().toLowerCase().contains(query) ||
                  ride['driverName'].toString().toLowerCase().contains(query) ||
                  ride['plateNumber'].toString().toLowerCase().contains(
                      query) ||
                  ride['permitNumber'].toString().toLowerCase().contains(query);
        }

        // Date filter
        bool matchesDate = true;
        if (_dateFromFilter != null || _dateToFilter != null) {
          final rideDate = ride['rideTime'] as DateTime;

          if (_dateFromFilter != null) {
            matchesDate = matchesDate && rideDate.isAfter(
                _dateFromFilter!.subtract(const Duration(days: 1)));
          }

          if (_dateToFilter != null) {
            matchesDate = matchesDate &&
                rideDate.isBefore(_dateToFilter!.add(const Duration(days: 1)));
          }
        }

        return matchesSearch && matchesDate;
      }).toList();
    });
  }

  Future<void> _selectDate(TextEditingController controller,
      bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
        if (isFromDate) {
          _dateFromFilter = picked;
        } else {
          _dateToFilter = picked;
        }
      });
      _filterRides();
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _dateFromController.clear();
      _dateToController.clear();
      _searchQuery = '';
      _dateFromFilter = null;
      _dateToFilter = null;
      _filteredRides = _rideHistory;
    });
  }

  void _exportData() {
    // TODO: Implement CSV export functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Export functionality coming soon'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BaseLayout(
      title: 'QRide Monitoring Dashboard',
      body: Column(
        children: [
          // Header Stats
          _buildHeaderStats(),
          const SizedBox(height: 20),

          // Search and Filter Section
          _buildSearchAndFilters(),
          const SizedBox(height: 20),

          // Data Table
          Expanded(
            child: _buildDataTable(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStats() {
    final totalRides = _rideHistory.length;
    final todayRides = _rideHistory.where((ride) {
      final rideDate = ride['rideTime'] as DateTime;
      final today = DateTime.now();
      return rideDate.year == today.year &&
          rideDate.month == today.month &&
          rideDate.day == today.day;
    }).length;

    final uniquePassengers = _rideHistory
        .map((ride) => ride['userId'])
        .toSet()
        .length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Rides',
                totalRides.toString(),
                Icons.directions_car,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Today\'s Rides',
                todayRides.toString(),
                Icons.today,
                Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Active Passengers',
                uniquePassengers.toString(),
                Icons.people,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Filtered Results',
                _filteredRides.length.toString(),
                Icons.filter_list,
                Colors.purple,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon,
      Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Search Bar
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search by passenger name, driver, or plate number...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                      _filterRides();
                    },
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _loadRideHistory,
                  icon: _isLoading
                      ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _exportData,
                  icon: const Icon(Icons.download),
                  label: const Text('Export'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Date Filters
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dateFromController,
                    decoration: const InputDecoration(
                      hintText: 'From Date',
                      prefixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                    readOnly: true,
                    onTap: () => _selectDate(_dateFromController, true),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _dateToController,
                    decoration: const InputDecoration(
                      hintText: 'To Date',
                      prefixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                    readOnly: true,
                    onTap: () => _selectDate(_dateToController, false),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear Filters'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataTable() {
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

    if (_filteredRides.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _rideHistory.isEmpty
                  ? 'No ride history found'
                  : 'No rides match your search criteria',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
            if (_rideHistory.isNotEmpty) ...[
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _clearFilters,
                child: const Text('Clear Filters'),
              ),
            ],
          ],
        ),
      );
    }

    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Passenger Name')),
            DataColumn(label: Text('Driver Name')),
            DataColumn(label: Text('Plate Number')),
            DataColumn(label: Text('Permit Number')),
            DataColumn(label: Text('Ride Time')),
            DataColumn(label: Text('Location')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: _filteredRides.map((ride) {
            return DataRow(
              cells: [
                DataCell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ride['passengerName'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (ride['passengerEmail'].isNotEmpty)
                        Text(
                          ride['passengerEmail'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
                DataCell(Text(ride['driverName'])),
                DataCell(Text(ride['plateNumber'])),
                DataCell(Text(ride['permitNumber'])),
                DataCell(
                  Text(
                    DateFormat('MMM dd, yyyy hh:mm a').format(ride['rideTime']),
                  ),
                ),
                DataCell(Text(ride['location'])),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: ride['status'] == 'active' ? Colors.green : Colors
                          .grey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ride['status'].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => _showRideDetails(ride),
                        tooltip: 'View Details',
                      ),
                      IconButton(
                        icon: const Icon(Icons.message),
                        onPressed: () => _contactPassenger(ride),
                        tooltip: 'Contact Passenger',
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showRideDetails(Map<String, dynamic> ride) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text('Ride Details'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDetailRow('Passenger', ride['passengerName']),
                  _buildDetailRow('Email', ride['passengerEmail']),
                  _buildDetailRow('Driver', ride['driverName']),
                  _buildDetailRow('Plate Number', ride['plateNumber']),
                  _buildDetailRow('Permit Number', ride['permitNumber']),
                  _buildDetailRow('Ride Time',
                      DateFormat('MMMM dd, yyyy hh:mm a').format(
                          ride['rideTime'])),
                  _buildDetailRow('Location', ride['location']),
                  _buildDetailRow('Status', ride['status']),
                  _buildDetailRow('User ID', ride['userId']),
                  _buildDetailRow('Record ID', ride['id']),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value.isEmpty ? 'N/A' : value),
          ),
        ],
      ),
    );
  }

  void _contactPassenger(Map<String, dynamic> ride) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Contact feature for ${ride['passengerName']} coming soon'),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateFromController.dispose();
    _dateToController.dispose();
    super.dispose();
  }
}