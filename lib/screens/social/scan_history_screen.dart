import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../api/auth_service.dart';
import '../../api/network_service.dart';
import '../../api/scan_history_service.dart';
import '../../theme/color_schemes.dart';
import '../../models/scan_history.dart';
import '../../utils/size_config.dart';

class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  String _searchQuery = '';
  DateTime? _fromDate;
  DateTime? _toDate;


  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this); // Only 2 tabs now
    _loadScanHistory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadScanHistory() async {
    try {
      // Store context reference before async operations
      final contextRef = context;
      final scanHistoryService = Provider.of<ScanHistoryService>(
          contextRef, listen: false);
      final authService = Provider.of<AuthService>(
          contextRef, listen: false);

      if (authService.currentUser == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
        return;
      }

      // Wait for ScanHistoryService to initialize if it hasn't already
      if (!scanHistoryService.isInitialized) {
        debugPrint(
            'ScanHistoryScreen: Waiting for ScanHistoryService to initialize...');

        // Wait for initialization with timeout
        int attempts = 0;
        const maxAttempts = 50; // 5 seconds timeout
        while (!scanHistoryService.isInitialized && attempts < maxAttempts) {
          await Future.delayed(const Duration(milliseconds: 100));
          attempts++;
        }

        if (!scanHistoryService.isInitialized) {
          debugPrint(
              'ScanHistoryScreen: ScanHistoryService initialization timeout');
          if (scanHistoryService.errorMessage != null) {
            debugPrint(
                'ScanHistoryService Error: ${scanHistoryService.errorMessage}');
          }
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            // Show error message to user
            Future.microtask(() {
              if (mounted) {
                ScaffoldMessenger.of(contextRef).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Failed to load scan history service. Please restart the app.'),
                    backgroundColor: Theme
                        .of(contextRef)
                        .colorScheme
                        .error,
                    action: SnackBarAction(
                      label: 'Retry',
                      onPressed: () {
                        if (mounted) {
                          setState(() => _isLoading = true);
                          _loadScanHistory();
                        }
                      },
                    ),
                  ),
                );
              }
            });
          }
          return;
        }
      }

      // 🔥 NEW: Always refresh from Firebase when screen loads to get latest scans
      try {
        debugPrint(
            '🔄 ScanHistoryScreen: Refreshing scan history from all sources...');
        await scanHistoryService.refreshFromFirestore();
        debugPrint('✅ ScanHistoryScreen: Scan history refreshed successfully');
      } catch (refreshError) {
        debugPrint(
            '⚠️ ScanHistoryScreen: Refresh failed but continuing: $refreshError');
        // Continue anyway - show local data if available
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading scan history: $e');
      if (mounted) {
        final contextRef = context;
        setState(() {
          _isLoading = false;
        });
        // Show error to user
        Future.microtask(() {
          if (mounted) {
            ScaffoldMessenger.of(contextRef).showSnackBar(
              SnackBar(
                content: Text('Error loading scan history: ${e.toString()}'),
                backgroundColor: Theme
                    .of(contextRef)
                    .colorScheme
                    .error,
                action: SnackBarAction(
                  label: 'Retry',
                  onPressed: () {
                    if (mounted) {
                      setState(() => _isLoading = true);
                      _loadScanHistory();
                    }
                  },
                ),
              ),
            );
          }
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    SizeConfig.init(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: Consumer<ScanHistoryService>(
          builder: (context, scanHistoryService, child) {
            return Column(
              children: [
                _buildHeader(context, theme, colorScheme),
                _buildTabBar(theme, colorScheme),
                _buildSearchBar(theme, colorScheme),
                if (_fromDate != null || _toDate != null) _buildDateFilter(
                    theme, colorScheme),
                Expanded(
                  child: _isLoading
                      ? _buildLoadingState(theme)
                      : _buildHistoryContent(theme, colorScheme),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showFilterOptions,
        icon: const Icon(Icons.filter_list_rounded),
        label: const Text('Filter'),
        backgroundColor: QRideColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme,
      ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: QRideColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scan History',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Consumer<ScanHistoryService>(
                  builder: (context, service, child) {
                    final stats = service.getStatistics();
                    return Text(
                      '${stats['totalScans']} total scans • ${stats['successRate']}% success rate',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.9),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Consumer<NetworkService>(
            builder: (context, networkService, child) {
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: networkService.isConnected
                      ? QRideColors.successLight.withOpacity(0.2)
                      : Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: networkService.isConnected
                            ? QRideColors.successLight
                            : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      networkService.isConnected ? 'Online' : 'Offline',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search driver name, plate, permit, or notes...',
          prefixIcon: Icon(Icons.search_rounded, color: colorScheme.primary),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
            onPressed: () {
              _searchController.clear();
              setState(() {
                _searchQuery = '';
              });
            },
            icon: Icon(
                Icons.clear_rounded, color: colorScheme.onSurfaceVariant),
          )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.primary, width: 2),
          ),
          filled: true,
          fillColor: colorScheme.surface,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildLoadingState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(QRideColors.primaryBlue),
          ),
          const SizedBox(height: 16),
          Consumer<ScanHistoryService>(
            builder: (context, scanHistoryService, child) {
              String message = 'Loading scan history...';
              if (!scanHistoryService.isInitialized) {
                message = 'Initializing scan history service...';
              }

              return Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryContent(ThemeData theme, ColorScheme colorScheme) {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildHistoryList(theme, colorScheme, 'all'),
        _buildHistoryList(theme, colorScheme, 'driver_qr'),
      ],
    );
  }

  Widget _buildHistoryList(ThemeData theme, ColorScheme colorScheme,
      String tabFilter) {
    final scanHistoryService = Provider.of<ScanHistoryService>(
        context, listen: false);

    // Determine filter for this tab
    final filter = tabFilter == 'all' ? null : 'driver_qr';

    final filteredHistory = scanHistoryService.getScanHistory(
      scanType: filter,
      favoritesOnly: null,
      // Only driver scans shown
      fromDate: _fromDate,
      toDate: _toDate,
      searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
    );

    if (filteredHistory.isEmpty) {
      return _buildEmptyState(theme, colorScheme, filter ?? 'all');
    }

    return RefreshIndicator(
      onRefresh: _loadScanHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: filteredHistory.length,
        itemBuilder: (context, index) {
          final scanHistory = filteredHistory[index];
          return _buildHistoryCard(scanHistory, theme, colorScheme);
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, ColorScheme colorScheme,
      String filter) {
    IconData icon;
    String title;
    String message;

    if (_searchQuery.isNotEmpty) {
      icon = Icons.history_rounded;
      title = 'No matches found';
      message = 'Try searching with different keywords';
    } else if (filter == 'driver_qr') {
      icon = Icons.local_taxi_rounded;
      title = 'No driver scans yet';
      message = 'Start scanning driver QR codes to build your history';
    } else {
      icon = Icons.history_rounded;
      title = 'No scan history yet';
      message = 'Start scanning QR codes to build your history';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colorScheme.onBackground,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('Start Scanning'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(ScanHistory scanHistory, ThemeData theme,
      ColorScheme colorScheme) {
    final dateFormat = DateFormat('MMM dd, yyyy • HH:mm');
    final formattedDate = dateFormat.format(scanHistory.scanTimestamp);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _showScanDetails(scanHistory),
        onLongPress: () => _showScanOptions(scanHistory),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getScanTypeColor(scanHistory.scanType)
                          .withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getScanTypeIcon(scanHistory.scanType),
                      color: _getScanTypeColor(scanHistory.scanType),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                scanHistory.displayTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              onPressed: () => _toggleFavorite(scanHistory),
                              icon: Icon(
                                scanHistory.isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: scanHistory.isFavorite
                                    ? Colors.red
                                    : colorScheme.onSurfaceVariant,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        if (scanHistory.displaySubtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            scanHistory.displaySubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: scanHistory.isSynced
                          ? QRideColors.successLight.withOpacity(0.2)
                          : colorScheme.errorContainer.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          scanHistory.isSynced
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          size: 12,
                          color: scanHistory.isSynced
                              ? QRideColors.successLight
                              : colorScheme.error,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          scanHistory.isSynced ? 'Synced' : 'Local',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scanHistory.isSynced
                                ? QRideColors.successLight
                                : colorScheme.error,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formattedDate,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  if (scanHistory.notes?.isNotEmpty == true) ...[
                    Icon(
                      Icons.note_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (scanHistory.scanResult == 'failed') ...[
                    Icon(
                      Icons.error_rounded,
                      size: 16,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Failed',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showScanDetails(ScanHistory scanHistory) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          DraggableScrollableSheet(
            initialChildSize: 0.7,
            maxChildSize: 0.9,
            minChildSize: 0.5,
            builder: (context, scrollController) =>
                Container(
                  decoration: BoxDecoration(
                    color: Theme
                        .of(context)
                        .colorScheme
                        .surface,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme
                              .of(context)
                              .colorScheme
                              .onSurfaceVariant
                              .withOpacity(0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: _getScanTypeColor(
                                          scanHistory.scanType).withOpacity(
                                          0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _getScanTypeIcon(scanHistory.scanType),
                                      color: _getScanTypeColor(
                                          scanHistory.scanType),
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment
                                          .start,
                                      children: [
                                        Text(
                                          scanHistory.displayTitle,
                                          style: Theme
                                              .of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (scanHistory.displaySubtitle
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            scanHistory.displaySubtitle,
                                            style: Theme
                                                .of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                              color: Theme
                                                  .of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                      ),
                      const SizedBox(height: 24),
                      _buildDetailSection('Scan Information', [
                        _buildDetailRow('Type',
                            _getScanTypeLabel(scanHistory.scanType)),
                        _buildDetailRow('Time',
                            DateFormat('MMM dd, yyyy at HH:mm:ss').format(
                                scanHistory.scanTimestamp)),
                        _buildDetailRow('Result',
                            scanHistory.scanResult == 'success'
                                ? 'Successful'
                                : 'Failed'),
                        _buildDetailRow('Sync Status', scanHistory.isSynced
                            ? 'Synced to cloud'
                            : 'Stored locally'),
                        _buildDetailRow('Location',
                            scanHistory.locationDescription),
                      ]),
                      if (scanHistory.scanType == 'driver_qr' &&
                          scanHistory.isSuccessfulDriverScan) ...[
                        const SizedBox(height: 24),
                        _buildDetailSection('Driver Information', [
                          _buildDetailRow('Name', scanHistory.driverName),
                          if (scanHistory.plateNumber
                              .isNotEmpty) _buildDetailRow(
                              'Plate Number', scanHistory.plateNumber),
                          if (scanHistory.permitNumber
                              .isNotEmpty) _buildDetailRow(
                              'Permit/MTOP', scanHistory.permitNumber),
                        ]),
                      ],
                      if (scanHistory.scanType == 'friend_qr' &&
                          scanHistory.isSuccessfulFriendScan) ...[
                        const SizedBox(height: 24),
                        _buildDetailSection('Friend Information', [
                          _buildDetailRow('Name', scanHistory.friendName),
                          if (scanHistory.friendEmail
                              .isNotEmpty) _buildDetailRow(
                              'Email', scanHistory.friendEmail),
                        ]),
                      ],
                      if (scanHistory.notes?.isNotEmpty == true) ...[
                        const SizedBox(height: 24),
                        _buildDetailSection('Notes', [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme
                                  .of(context)
                                  .colorScheme
                                  .surfaceVariant
                                  .withOpacity(0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              scanHistory.notes!,
                              style: Theme
                                  .of(context)
                                  .textTheme
                                  .bodyMedium,
                            ),
                          ),
                        ]),
                      ],
                      if (scanHistory.isFailed &&
                          scanHistory.errorMessage?.isNotEmpty == true) ...[
                        const SizedBox(height: 24),
                        _buildDetailSection('Error Details', [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme
                                  .of(context)
                                  .colorScheme
                                  .errorContainer
                                  .withOpacity(0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              scanHistory.errorMessage!,
                              style: Theme
                                  .of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                color: Theme
                                    .of(context)
                                    .colorScheme
                                    .error,
                              ),
                            ),
                          ),
                        ]),
                      ],
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                _showAddNotesDialog(scanHistory);
                              },
                              icon: const Icon(Icons.note_add_rounded),
                              label: Text(scanHistory.notes?.isNotEmpty == true
                                  ? 'Edit Notes'
                                  : 'Add Notes'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                _toggleFavorite(scanHistory);
                              },
                              icon: Icon(scanHistory.isFavorite ? Icons
                                  .favorite_rounded : Icons
                                  .favorite_border_rounded),
                              label: Text(scanHistory.isFavorite
                                  ? 'Remove Favorite'
                                  : 'Add Favorite'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: scanHistory.isFavorite ? Colors
                                    .red : Theme
                                    .of(context)
                                    .colorScheme
                                    .primary,
                                foregroundColor: Colors.white,
                              ),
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
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme
              .of(context)
              .textTheme
              .titleMedium
              ?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme
                .of(context)
                .colorScheme
                .primary,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme
                    .of(context)
                    .colorScheme
                    .onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Theme
                    .of(context)
                    .colorScheme
                    .onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getScanTypeLabel(String scanType) {
    switch (scanType) {
      case 'driver_qr':
        return 'Driver QR Code';
      default:
        return 'Unknown QR Code';
    }
  }

  void _showScanOptions(ScanHistory scanHistory) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          Container(
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme
                  .of(context)
                  .colorScheme
                  .surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme
                        .of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Icon(Icons.info_outline_rounded, color: Theme
                      .of(context)
                      .colorScheme
                      .primary),
                  title: const Text('View Details'),
                  onTap: () {
                    Navigator.pop(context);
                    _showScanDetails(scanHistory);
                  },
                ),
                ListTile(
                  leading: Icon(
                    scanHistory.isFavorite ? Icons.favorite_rounded : Icons
                        .favorite_border_rounded,
                    color: scanHistory.isFavorite ? Colors.red : Theme
                        .of(context)
                        .colorScheme
                        .primary,
                  ),
                  title: Text(scanHistory.isFavorite
                      ? 'Remove from Favorites'
                      : 'Add to Favorites'),
                  onTap: () {
                    Navigator.pop(context);
                    _toggleFavorite(scanHistory);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.note_add_rounded, color: Theme
                      .of(context)
                      .colorScheme
                      .primary),
                  title: Text(scanHistory.notes?.isNotEmpty == true
                      ? 'Edit Notes'
                      : 'Add Notes'),
                  onTap: () {
                    Navigator.pop(context);
                    _showAddNotesDialog(scanHistory);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.delete_rounded, color: Theme
                      .of(context)
                      .colorScheme
                      .error),
                  title: const Text('Delete'),
                  onTap: () {
                    Navigator.pop(context);
                    _showDeleteConfirmation(scanHistory);
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
    );
  }

  void _showAddNotesDialog(ScanHistory scanHistory) {
    final notesController = TextEditingController(
        text: scanHistory.notes ?? '');

    // Use Navigator.of(context, rootNavigator: true) to avoid issues with context
    final parentContext = context;

    showDialog(
      context: parentContext,
      builder: (dialogContext) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.note_add_rounded, color: Theme
                    .of(dialogContext)
                    .colorScheme
                    .primary),
                const SizedBox(width: 12),
                Text(scanHistory.notes?.isNotEmpty == true
                    ? 'Edit Notes'
                    : 'Add Notes'),
              ],
            ),
            content: TextField(
              controller: notesController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Add your notes about this scan...',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext, rootNavigator: true).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final scanHistoryService = Provider.of<ScanHistoryService>(
                      parentContext, listen: false);
                  final result = await scanHistoryService.addNotes(
                      scanHistory.id, notesController.text);

              if (!mounted) return;
              Navigator.of(dialogContext, rootNavigator: true).pop();
              if (mounted) {
                Future.microtask(() {
                  if (mounted) {
                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      SnackBar(
                        content: Text(result.message),
                        backgroundColor: result.success
                            ? Theme
                            .of(parentContext)
                            .colorScheme
                            .primary
                            : Theme
                            .of(parentContext)
                            .colorScheme
                            .error,
                      ),
                    );
                  }
                });
              }
              if (result.success && mounted) {
                setState(() {}); // Refresh the list
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(ScanHistory scanHistory) {
    final parentContext = context;

    showDialog(
      context: parentContext,
      builder: (dialogContext) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.delete_rounded, color: Theme
                    .of(dialogContext)
                    .colorScheme
                    .error),
                const SizedBox(width: 12),
                const Text('Delete Scan'),
              ],
            ),
            content: const Text(
                'Are you sure you want to delete this scan from your history? This action cannot be undone.'
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext, rootNavigator: true).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final scanHistoryService = Provider.of<ScanHistoryService>(
                      parentContext, listen: false);
                  final result = await scanHistoryService.deleteScan(
                      scanHistory.id);

              if (!mounted) return;
              Navigator.of(dialogContext, rootNavigator: true).pop();
              if (mounted) {
                Future.microtask(() {
                  ScaffoldMessenger.of(parentContext).showSnackBar(
                    SnackBar(
                      content: Text(result.message),
                      backgroundColor: result.success
                          ? Theme
                          .of(parentContext)
                          .colorScheme
                          .primary
                          : Theme
                          .of(parentContext)
                          .colorScheme
                          .error,
                    ),
                  );
                });
              }
              if (result.success && mounted) {
                setState(() {}); // Refresh the list
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme
                  .of(dialogContext)
                  .colorScheme
                  .error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _toggleFavorite(ScanHistory scanHistory) async {
    final contextRef = context;
    final scanHistoryService = Provider.of<ScanHistoryService>(
        contextRef, listen: false);
    final result = await scanHistoryService.toggleFavorite(scanHistory.id);

    if (!mounted) return;
    if (mounted) {
      Future.microtask(() {
        if (!mounted) return;
        ScaffoldMessenger.of(contextRef).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.success
                ? Theme
                .of(contextRef)
                .colorScheme
                .primary
                : Theme
                .of(contextRef)
                .colorScheme
                .error,
          ),
        );
      });
    }
    if (result.success && mounted) {
      setState(() {}); // Refresh the list
    }
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          Container(
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme
                  .of(context)
                  .colorScheme
                  .surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme
                        .of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Icon(Icons.date_range_rounded, color: Theme
                      .of(context)
                      .colorScheme
                      .primary),
                  title: const Text('Date Range'),
                  subtitle: Text(_fromDate != null || _toDate != null
                      ? 'Custom range selected'
                      : 'All dates'),
                  onTap: () {
                    Navigator.pop(context);
                    _showDateRangePicker();
                  },
                ),
                ListTile(
                  leading: Icon(Icons.sync_rounded, color: Theme
                      .of(context)
                      .colorScheme
                      .primary),
                  title: const Text('Refresh from Cloud'),
                  subtitle: const Text('Sync latest data'),
                  onTap: () {
                    Navigator.pop(context);
                    _refreshFromCloud();
                  },
                ),
                Consumer<ScanHistoryService>(
                  builder: (context, service, child) {
                    final stats = service.getStatistics();
                    return ListTile(
                      leading: Icon(Icons.analytics_rounded, color: Theme
                          .of(context)
                          .colorScheme
                          .primary),
                      title: const Text('Statistics'),
                      subtitle: Text(
                          '${stats['totalScans']} scans • ${stats['successRate']}% success'),
                      onTap: () {
                        Navigator.pop(context);
                        _showStatistics();
                      },
                    );
                  },
                ),
                // 🔥 NEW: Add option to clear scan history for debugging
                const Divider(),
                ListTile(
                  leading: Icon(Icons.clear_all_rounded, color: Theme
                      .of(context)
                      .colorScheme
                      .error),
                  title: const Text('Clear All Scan History'),
                  subtitle: const Text('Remove all scans (cannot be undone)'),
                  onTap: () {
                    Navigator.pop(context);
                    _showClearHistoryConfirmation();
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
    );
  }

  /// 🔥 NEW: Show confirmation dialog for clearing scan history
  void _showClearHistoryConfirmation() {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.warning_rounded, color: Theme
                    .of(context)
                    .colorScheme
                    .error),
                const SizedBox(width: 12),
                const Text('Clear All Scan History'),
              ],
            ),
            content: const Text(
              'This will permanently delete ALL your scan history data from both local storage and cloud. '
                  'This action cannot be undone.\n\n'
                  'This is useful if you\'re seeing scan history that doesn\'t belong to you.\n\n'
                  'Are you sure you want to continue?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await _clearAllScanHistory();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme
                      .of(context)
                      .colorScheme
                      .error,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Clear All'),
              ),
            ],
          ),
    );
  }

  /// 🔥 NEW: Clear all scan history
  Future<void> _clearAllScanHistory() async {
    final scanHistoryService = Provider.of<ScanHistoryService>(
        context, listen: false);

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            content: Row(
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                      QRideColors.primaryBlue),
                ),
                const SizedBox(width: 20),
                const Expanded(
                  child: Text('Clearing scan history...'),
                ),
              ],
            ),
          ),
    );

    try {
      final result = await scanHistoryService.clearAllScanHistory();

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // Show result
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success
              ? Theme
              .of(context)
              .colorScheme
              .primary
              : Theme
              .of(context)
              .colorScheme
              .error,
          duration: const Duration(seconds: 3),
        ),
      );

      if (result.success && mounted) {
        setState(() {}); // Refresh the UI
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error clearing scan history: $e'),
          backgroundColor: Theme
              .of(context)
              .colorScheme
              .error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showDateRangePicker() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _fromDate != null && _toDate != null
          ? DateTimeRange(start: _fromDate!, end: _toDate!)
          : null,
    );

    if (picked != null) {
      setState(() {
        _fromDate = picked.start;
        _toDate = picked.end;
      });
    }
  }

  void _refreshFromCloud() async {
    final scanHistoryService = Provider.of<ScanHistoryService>(
        context, listen: false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Refreshing scan history from cloud...'),
        duration: Duration(seconds: 2),
      ),
    );

    await scanHistoryService.refreshFromFirestore();
    if (mounted) {
      setState(() {}); // Refresh the UI
    }
  }

  void _showStatistics() {
    final scanHistoryService = Provider.of<ScanHistoryService>(
        context, listen: false);
    final stats = scanHistoryService.getStatistics();

    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.analytics_rounded, color: Theme
                    .of(context)
                    .colorScheme
                    .primary),
                const SizedBox(width: 12),
                const Text('Scan Statistics'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildStatRow('Total Scans', '${stats['totalScans']}'),
                  _buildStatRow('Driver Scans', '${stats['driverScans']}'),
                  _buildStatRow('Friend Scans', '${stats['friendScans']}'),
                  _buildStatRow(
                      'Successful Scans', '${stats['successfulScans']}'),
                  _buildStatRow('Failed Scans', '${stats['failedScans']}'),
                  _buildStatRow('Favorite Scans', '${stats['favoriteScans']}'),
                  _buildStatRow(
                      'Recent Scans (30 days)', '${stats['recentScans']}'),
                  const Divider(),
                  _buildStatRow('Success Rate', '${stats['successRate']}%'),
                  _buildStatRow('Sync Rate', '${stats['syncRate']}%'),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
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
          Text(
            label,
            style: TextStyle(
              color: Theme
                  .of(context)
                  .colorScheme
                  .onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme
                  .of(context)
                  .colorScheme
                  .primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (index) {
          setState(() {});
        },
        indicator: BoxDecoration(
          color: colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500, fontSize: 12),
        tabs: [
          Tab(child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.all_inclusive_rounded, size: 16),
              const SizedBox(width: 4),
              const Text('All'),
            ],
          )),
          Tab(child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_taxi_rounded, size: 16),
              const SizedBox(width: 4),
              const Text('Drivers'),
            ],
          )),
        ],
      ),
    );
  }

  Widget _buildDateFilter(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.date_range_rounded, color: colorScheme.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'From: ${_fromDate != null ? DateFormat('MMM dd, yyyy').format(
                  _fromDate!) : 'Any'} • '
                  'To: ${_toDate != null ? DateFormat('MMM dd, yyyy').format(
                  _toDate!) : 'Any'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _fromDate = null;
                _toDate = null;
              });
            },
            icon: Icon(
                Icons.clear_rounded, color: colorScheme.primary, size: 20),
          ),
        ],
      ),
    );
  }

  Color _getScanTypeColor(String scanType) {
    switch (scanType) {
      case 'driver_qr':
        return QRideColors.primaryBlue;
      case 'friend_qr':
        return QRideColors.successGreen;
      default:
        return QRideColors.warningOrange;
    }
  }

  IconData _getScanTypeIcon(String scanType) {
    switch (scanType) {
      case 'driver_qr':
        return Icons.local_taxi_rounded;
      case 'friend_qr':
        return Icons.people_rounded;
      default:
        return Icons.qr_code_rounded;
    }
  }
}