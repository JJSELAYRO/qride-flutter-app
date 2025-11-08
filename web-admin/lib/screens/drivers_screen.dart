import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:universal_html/html.dart' as html;
import 'dart:convert';
import '../widgets/sidebar_navigation.dart';
import '../services/driver_service.dart';
import '../models/driver.dart';

class DriversScreen extends StatefulWidget {
  const DriversScreen({super.key});

  @override
  State<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends State<DriversScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _filterStatus = 'all'; // all, active, inactive

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
                _buildAppBar(context),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 24),
                        _buildFiltersAndSearch(context),
                        const SizedBox(height: 24),
                        Expanded(
                          child: _buildDriversTable(context),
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
              'Drivers Management',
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
                      'Sync: ${driverService.isOnline ? 'Online' : 'Offline'}',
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
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return FadeInDown(
      duration: const Duration(milliseconds: 600),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Driver Registry',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                Consumer<DriverService>(
                  builder: (context, driverService, child) {
                    return Text(
                      '${driverService.totalDrivers} drivers • ${driverService
                          .activeDrivers} active',
                      style: const TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 16,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => _showAddDriverDialog(context),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Add Driver'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersAndSearch(BuildContext context) {
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Search field
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: const InputDecoration(
                    hintText: 'Search drivers by name, plate, or permit...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Status filter
              DropdownButton<String>(
                value: _filterStatus,
                onChanged: (value) {
                  setState(() {
                    _filterStatus = value ?? 'all';
                  });
                },
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Status')),
                  DropdownMenuItem(value: 'active', child: Text('Active Only')),
                  DropdownMenuItem(
                      value: 'inactive', child: Text('Inactive Only')),
                ],
              ),
              const SizedBox(width: 16),
              // Export button
              OutlinedButton.icon(
                onPressed: () => _exportDrivers(context),
                icon: const Icon(Icons.download),
                label: const Text('Export'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDriversTable(BuildContext context) {
    return FadeInUp(
      duration: const Duration(milliseconds: 800),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Consumer<DriverService>(
            builder: (context, driverService, child) {
              if (driverService.isLoading) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (driverService.errorMessage != null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Colors.red.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error: ${driverService.errorMessage}',
                        style: TextStyle(
                          color: Colors.red.shade600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          // Try to reinitialize the service
                          Provider.of<DriverService>(context, listen: false);
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              // Filter drivers based on search and status
              final rawDrivers = driverService.drivers;
              List<Driver> filteredDrivers = _getFilteredDrivers(
                  rawDrivers.map((data) =>
                      Driver.fromFirestore(data, data['id'])).toList());

              if (filteredDrivers.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.drive_eta,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isNotEmpty || _filterStatus != 'all'
                            ? 'No drivers match your search criteria'
                            : 'No drivers registered yet',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _searchQuery.isNotEmpty || _filterStatus != 'all'
                            ? 'Try adjusting your search or filters'
                            : 'Add your first driver to get started',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 14,
                        ),
                      ),
                      if (_searchQuery.isEmpty && _filterStatus == 'all') ...[
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => _showAddDriverDialog(context),
                          child: const Text('Add First Driver'),
                        ),
                      ],
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Driver Name')),
                    DataColumn(label: Text('Plate Number')),
                    DataColumn(label: Text('Business Permit')),
                    DataColumn(label: Text('Date Registered')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filteredDrivers
                      .map((driver) => _buildDriverRow(driver))
                      .toList(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Driver> _getFilteredDrivers(List<Driver> drivers) {
    List<Driver> filtered = drivers;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((driver) {
        return driver.fullName.toLowerCase().contains(
            _searchQuery.toLowerCase()) ||
            driver.plateNumber.toLowerCase().contains(
                _searchQuery.toLowerCase()) ||
            driver.businessPermitNumber.toLowerCase().contains(
                _searchQuery.toLowerCase());
      }).toList();
    }

    // Apply status filter
    if (_filterStatus != 'all') {
      bool activeFilter = _filterStatus == 'active';
      filtered =
          filtered.where((driver) => driver.isActive == activeFilter).toList();
    }

    return filtered;
  }

  DataRow _buildDriverRow(Driver driver) {
    return DataRow(
      cells: [
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                driver.fullName,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF111827),
                ),
              ),
              Text(
                'ID: ${driver.id.substring(0, 8)}...',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            driver.plateNumber,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Color(0xFF111827),
            ),
          ),
        ),
        DataCell(Text(driver.businessPermitNumber)),
        DataCell(
          Text(DateFormat('MMM dd, yyyy').format(driver.dateRegistered)),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: driver.isActive
                  ? const Color(0xFF10B981).withOpacity(0.1)
                  : const Color(0xFFEF4444).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              driver.isActive ? 'Active' : 'Inactive',
              style: TextStyle(
                color: driver.isActive
                    ? const Color(0xFF10B981)
                    : const Color(0xFFEF4444),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showDriverDetails(context, driver),
                icon: const Icon(Icons.visibility, size: 18),
                tooltip: 'View Details',
              ),
              IconButton(
                onPressed: () => _showEditDriverDialog(context, driver),
                icon: const Icon(Icons.edit, size: 18),
                tooltip: 'Edit Driver',
              ),
              IconButton(
                onPressed: () => _showQRCode(context, driver),
                icon: const Icon(Icons.qr_code, size: 18),
                tooltip: 'View QR Code',
              ),
              IconButton(
                onPressed: () => _confirmDeleteDriver(context, driver),
                icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                tooltip: 'Delete Driver',
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddDriverDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddDriverDialog(),
    );
  }

  void _showEditDriverDialog(BuildContext context, Driver driver) {
    showDialog(
      context: context,
      builder: (context) => EditDriverDialog(driver: driver),
    );
  }

  void _showDriverDetails(BuildContext context, Driver driver) {
    showDialog(
      context: context,
      builder: (context) => DriverDetailsDialog(driver: driver),
    );
  }

  void _showQRCode(BuildContext context, Driver driver) {
    showDialog(
      context: context,
      builder: (context) => QRCodeDialog(driver: driver),
    );
  }

  void _confirmDeleteDriver(BuildContext context, Driver driver) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text('Delete Driver'),
            content: Text('Are you sure you want to delete ${driver
                .fullName}?\n\nThis action cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final scaffoldMessenger = ScaffoldMessenger.of(context);

                  navigator.pop();
                  final success = await Provider.of<DriverService>(
                      context, listen: false)
                      .deleteDriver(driver.id);

                  if (success && mounted) {
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text('${driver.fullName} has been deleted'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                ),
                child: const Text(
                    'Delete', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
    );
  }

  void _exportDrivers(BuildContext context) async {
    try {
      final driverService = Provider.of<DriverService>(context, listen: false);
      final rawDrivers = driverService.drivers;
      final filteredDrivers = _getFilteredDrivers(
          rawDrivers
              .map((data) => Driver.fromFirestore(data, data['id']))
              .toList());

      if (filteredDrivers.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No drivers to export'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Create CSV content
      List<List<String>> csvData = [
        // Header row
        [
          'Driver Name',
          'Plate Number',
          'Business Permit',
          'Date Registered',
          'Status',
          'Driver ID'
        ],
      ];

      // Add driver data
      for (final driver in filteredDrivers) {
        csvData.add([
          driver.fullName,
          driver.plateNumber,
          driver.businessPermitNumber,
          DateFormat('yyyy-MM-dd HH:mm:ss').format(driver.dateRegistered),
          driver.isActive ? 'Active' : 'Inactive',
          driver.id,
        ]);
      }

      // Convert to CSV string
      String csvContent = csvData.map((row) =>
          row.map((field) => '"$field"').join(',')
      ).join('\n');

      // Create download
      final bytes = utf8.encode(csvContent);
      final blob = html.Blob([bytes], 'text/csv');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final fileName = 'QRide_Drivers_Export_${DateFormat('yyyy-MM-dd_HH-mm')
          .format(DateTime.now())}.csv';

      // Trigger download
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', fileName);
      anchor.click();

      html.Url.revokeObjectUrl(url);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exported ${filteredDrivers.length} drivers to CSV'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// Add Driver Dialog
class AddDriverDialog extends StatefulWidget {
  const AddDriverDialog({super.key});

  @override
  State<AddDriverDialog> createState() => _AddDriverDialogState();
}

class _AddDriverDialogState extends State<AddDriverDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _plateController = TextEditingController();
  final _permitController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _plateController.dispose();
    _permitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Driver'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                hintText: 'Enter driver\'s full name',
              ),
              validator: (value) {
                if (value == null || value
                    .trim()
                    .isEmpty) {
                  return 'Please enter the driver\'s name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _plateController,
              decoration: const InputDecoration(
                labelText: 'Plate Number',
                hintText: 'e.g., ABC-123',
              ),
              validator: (value) {
                if (value == null || value
                    .trim()
                    .isEmpty) {
                  return 'Please enter the plate number';
                }
                if (value
                    .trim()
                    .length < 3) {
                  return 'Plate number must be at least 3 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _permitController,
              decoration: const InputDecoration(
                labelText: 'Business Permit Number',
                hintText: 'Enter permit number',
              ),
              validator: (value) {
                if (value == null || value
                    .trim()
                    .isEmpty) {
                  return 'Please enter the business permit number';
                }
                if (value
                    .trim()
                    .length < 5) {
                  return 'Permit number must be at least 5 characters';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        Consumer<DriverService>(
          builder: (context, driverService, child) {
            return ElevatedButton(
              onPressed: driverService.isLoading ? null : _handleSubmit,
              child: driverService.isLoading
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text('Add Driver'),
            );
          },
        ),
      ],
    );
  }

  void _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      final driverData = {
        'fullName': _nameController.text.trim(),
        'plateNumber': _plateController.text.trim().toUpperCase(),
        'businessPermitNumber': _permitController.text.trim(),
        'dateRegistered': DateTime.now().toIso8601String(),
        'isActive': true,
        'qrCodeData': '',
        'lastUpdated': DateTime.now().toIso8601String(),
      };

      final success = await Provider.of<DriverService>(context, listen: false)
          .addDriver(driverData);

      if (success && mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Driver added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }
}

// Edit Driver Dialog
class EditDriverDialog extends StatefulWidget {
  final Driver driver;

  const EditDriverDialog({super.key, required this.driver});

  @override
  State<EditDriverDialog> createState() => _EditDriverDialogState();
}

class _EditDriverDialogState extends State<EditDriverDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _plateController;
  late final TextEditingController _permitController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.driver.fullName);
    _plateController = TextEditingController(text: widget.driver.plateNumber);
    _permitController =
        TextEditingController(text: widget.driver.businessPermitNumber);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _plateController.dispose();
    _permitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Driver'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
              ),
              validator: (value) {
                if (value == null || value
                    .trim()
                    .isEmpty) {
                  return 'Please enter the driver\'s name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _plateController,
              decoration: const InputDecoration(
                labelText: 'Plate Number',
              ),
              validator: (value) {
                if (value == null || value
                    .trim()
                    .isEmpty) {
                  return 'Please enter the plate number';
                }
                if (value
                    .trim()
                    .length < 3) {
                  return 'Plate number must be at least 3 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _permitController,
              decoration: const InputDecoration(
                labelText: 'Business Permit Number',
              ),
              validator: (value) {
                if (value == null || value
                    .trim()
                    .isEmpty) {
                  return 'Please enter the business permit number';
                }
                if (value
                    .trim()
                    .length < 5) {
                  return 'Permit number must be at least 5 characters';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        Consumer<DriverService>(
          builder: (context, driverService, child) {
            return ElevatedButton(
              onPressed: driverService.isLoading ? null : _handleSubmit,
              child: driverService.isLoading
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text('Update Driver'),
            );
          },
        ),
      ],
    );
  }

  void _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      final updatedDriver = widget.driver.copyWith(
        fullName: _nameController.text,
        plateNumber: _plateController.text,
        businessPermitNumber: _permitController.text,
      );

      final success = await Provider.of<DriverService>(context, listen: false)
          .updateDriver(updatedDriver);

      if (success && mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Driver updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }
}

// Driver Details Dialog
class DriverDetailsDialog extends StatelessWidget {
  final Driver driver;

  const DriverDetailsDialog({super.key, required this.driver});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(driver.fullName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailRow('Driver ID:', driver.id),
          _buildDetailRow('Plate Number:', driver.plateNumber),
          _buildDetailRow('Business Permit:', driver.businessPermitNumber),
          _buildDetailRow('Date Registered:',
              DateFormat('MMM dd, yyyy - HH:mm').format(driver.dateRegistered)),
          _buildDetailRow('Last Updated:',
              driver.lastUpdated != null ? DateFormat('MMM dd, yyyy - HH:mm')
                  .format(driver.lastUpdated!) : 'Never'),
          _buildDetailRow('Status:', driver.isActive ? 'Active' : 'Inactive'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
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
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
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
}

// QR Code Dialog
class QRCodeDialog extends StatefulWidget {
  final Driver driver;

  const QRCodeDialog({super.key, required this.driver});

  @override
  State<QRCodeDialog> createState() => _QRCodeDialogState();
}

class _QRCodeDialogState extends State<QRCodeDialog> {
  final GlobalKey _qrKey = GlobalKey();
  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('QR Code - ${widget.driver.fullName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            key: _qrKey,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  QrImageView(
                    data: widget.driver.qrCodeData,
                    version: QrVersions.auto,
                    size: 200.0,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.driver.fullName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    'Plate: ${widget.driver.plateNumber}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    'Permit: ${widget.driver.businessPermitNumber}',
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        ElevatedButton(
          onPressed: _isDownloading ? null : _downloadQRCode,
          child: _isDownloading
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Download'),
        ),
      ],
    );
  }

  Future<void> _downloadQRCode() async {
    setState(() {
      _isDownloading = true;
    });

    try {
      // Capture the QR code as an image
      final RenderRepaintBoundary boundary =
      _qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
          format: ui.ImageByteFormat.png);

      if (byteData != null) {
        final Uint8List pngBytes = byteData.buffer.asUint8List();

        // Create download link
        final blob = html.Blob([pngBytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        final fileName = 'QRCode_${widget.driver.plateNumber}_${widget.driver
            .fullName.replaceAll(' ', '_')}.png';

        // Trigger download
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName);
        anchor.click();

        html.Url.revokeObjectUrl(url);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('QR Code downloaded successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download QR Code: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }
}