import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../api/sync_service.dart';
import '../../api/message_service.dart';
import '../../models/ride_log.dart';
import '../../models/message.dart';
import '../../models/friend_request.dart';
import '../../api/social_service.dart';
import '../../theme/color_schemes.dart';
import '../../widgets/common/ride_card.dart';
import '../../widgets/common/filter_chip_selector.dart';

class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen> {
  String _selectedFilter = 'all';
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Modern Header
            _buildModernHeader(theme, colorScheme),

            // Filter chips
            _buildFilterChips(theme, colorScheme),

            // Friend Requests Section
            _buildFriendRequestsSection(theme, colorScheme),

            // Ride list
            Expanded(
              child: _buildRideList(theme, colorScheme),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds modern header matching other screens
  Widget _buildModernHeader(ThemeData theme, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        children: [
          // Back Button with modern styling
          Container(
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.primaryContainer.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: colorScheme.onPrimaryContainer,
                size: 20,
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Title with gradient text
          Expanded(
            child: ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(bounds),
              child: Text(
                'Ride History',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ),
          ),

          // Sync Button
          Container(
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.primaryContainer.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: IconButton(
              onPressed: () => _handleSync(context),
              icon: Icon(
                Icons.sync_rounded,
                color: colorScheme.onPrimaryContainer,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: FilterChipSelector(
        selectedFilter: _selectedFilter,
        onFilterChanged: (filter) {
          setState(() {
            _selectedFilter = filter;
          });
        },
        filters: const [
          FilterOption('all', 'All Rides', Icons.directions_car_rounded),
          FilterOption('recent', 'Recent', Icons.access_time_rounded),
          FilterOption('synced', 'Synced', Icons.cloud_done_rounded),
          FilterOption('unsynced', 'Unsynced', Icons.cloud_off_rounded),
        ],
      ),
    );
  }

  /// Builds friend requests section
  Widget _buildFriendRequestsSection(ThemeData theme, ColorScheme colorScheme) {
    return Consumer<SocialService>(
      builder: (context, socialService, child) {
        final pendingRequests = socialService.getPendingRequests();

        if (pendingRequests.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                QRideColors.primaryGradient[0].withOpacity(0.1),
                QRideColors.primaryGradient[1].withOpacity(0.1),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: QRideColors.primaryGradient[0].withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: QRideColors.primaryGradient[0].withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_add_rounded,
                      color: QRideColors.primaryGradient[0],
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Friend Requests',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onBackground,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: QRideColors.primaryGradient[0],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${pendingRequests.length}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Friend requests list
              ...pendingRequests.take(3).map((request) =>
                  _buildFriendRequestItem(
                    theme, colorScheme, request, socialService,
                  )),

              if (pendingRequests.length > 3) ...[
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () =>
                        _showAllFriendRequests(
                            context, pendingRequests, theme, colorScheme),
                    child: Text(
                      'View ${pendingRequests.length - 3} more requests',
                      style: TextStyle(
                        color: QRideColors.primaryGradient[0],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Builds individual friend request item
  Widget _buildFriendRequestItem(ThemeData theme,
      ColorScheme colorScheme,
      FriendRequest request,
      SocialService socialService,) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                request.senderName.isNotEmpty
                    ? request.senderName[0].toUpperCase()
                    : '?',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // User info - Use Expanded with overflow handling
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  request.senderName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                const SizedBox(height: 2),
                Text(
                  request.senderEmail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  'Sent ${_formatRequestTime(request.createdAt)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Action buttons - Compact design
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Accept button
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: QRideColors.successLight.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: IconButton(
                  onPressed: () => _acceptFriendRequest(request, socialService),
                  icon: Icon(
                    Icons.check_rounded,
                    color: QRideColors.successLight,
                    size: 16,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ),

              const SizedBox(width: 6),

              // Reject button
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: colorScheme.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: IconButton(
                  onPressed: () =>
                      _declineFriendRequest(request, socialService),
                  icon: Icon(
                    Icons.close_rounded,
                    color: colorScheme.error,
                    size: 16,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Formats the request time for display
  String _formatRequestTime(DateTime createdAt) {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'just now';
    }
  }

  /// Shows all friend requests in a modal
  void _showAllFriendRequests(BuildContext context,
      List<FriendRequest> requests,
      ThemeData theme,
      ColorScheme colorScheme,) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) =>
          Container(
            height: MediaQuery
                .of(context)
                .size
                .height * 0.7,
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 30,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: Column(
              children: [
                // Drag handle
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Header
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: QRideColors.primaryGradient[0].withOpacity(
                              0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.person_add_rounded,
                          color: QRideColors.primaryGradient[0],
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Friend Requests',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Requests list
                Expanded(
                  child: Consumer<SocialService>(
                    builder: (context, socialService, child) {
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        itemCount: requests.length,
                        itemBuilder: (context, index) {
                          final request = requests[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildFriendRequestItem(
                                theme, colorScheme, request, socialService),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
    );
  }

  /// Accepts a friend request
  void _acceptFriendRequest(FriendRequest request,
      SocialService socialService) async {
    try {
      await socialService.acceptFriendRequest(request.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Friend request from ${request.senderName} accepted!'),
            backgroundColor: QRideColors.successLight,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to accept friend request: $e'),
            backgroundColor: Theme
                .of(context)
                .colorScheme
                .error,
          ),
        );
      }
    }
  }

  /// Declines a friend request
  void _declineFriendRequest(FriendRequest request,
      SocialService socialService) async {
    try {
      await socialService.declineFriendRequest(request.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Friend request from ${request.senderName} declined'),
            backgroundColor: Theme
                .of(context)
                .colorScheme
                .onSurfaceVariant,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to decline friend request: $e'),
            backgroundColor: Theme
                .of(context)
                .colorScheme
                .error,
          ),
        );
      }
    }
  }


  Widget _buildRideList(ThemeData theme, ColorScheme colorScheme) {
    return ValueListenableBuilder<Box<RideLog>>(
      valueListenable: Hive.box<RideLog>('rides').listenable(),
      builder: (context, box, _) {
        final allRides = box.values.toList();
        final filteredRides = _filterRides(allRides);

        if (filteredRides.isEmpty) {
          return _buildEmptyState(theme, colorScheme);
        }

        // Sort rides by date (newest first)
        filteredRides.sort((a, b) => b.rideStartTime.compareTo(a.rideStartTime));

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(20),
          itemCount: filteredRides.length,
          itemBuilder: (context, index) {
            final ride = filteredRides[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              child: _buildRideCard(ride, theme, colorScheme),
            );
          },
        );
      },
    );
  }

  List<RideLog> _filterRides(List<RideLog> rides) {
    switch (_selectedFilter) {
      case 'recent':
        final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));
        return rides.where((ride) => ride.rideStartTime.isAfter(oneWeekAgo)).toList();
      case 'synced':
        return rides.where((ride) => ride.isSynced).toList();
      case 'unsynced':
        return rides.where((ride) => !ride.isSynced).toList();
      default:
        return rides;
    }
  }

  Widget _buildEmptyState(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                _getEmptyStateIcon(),
                size: 48,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              _getEmptyStateTitle(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              _getEmptyStateMessage(),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (_selectedFilter == 'all')
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: QRideColors.primaryGradient,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: QRideColors.primaryGradient[0].withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Scan QR Code',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getEmptyStateIcon() {
    switch (_selectedFilter) {
      case 'recent':
        return Icons.history_toggle_off_rounded;
      case 'synced':
        return Icons.cloud_off_rounded;
      case 'unsynced':
        return Icons.cloud_done_rounded;
      default:
        return Icons.directions_car_rounded;
    }
  }

  String _getEmptyStateTitle() {
    switch (_selectedFilter) {
      case 'recent':
        return 'No Recent Rides';
      case 'synced':
        return 'No Synced Rides';
      case 'unsynced':
        return 'All Rides Synced';
      default:
        return 'No Rides Yet';
    }
  }

  String _getEmptyStateMessage() {
    switch (_selectedFilter) {
      case 'recent':
        return 'You haven\'t taken any rides in the past week. Your recent rides will appear here.';
      case 'synced':
        return 'No rides have been synced to the cloud yet. Sync your rides to backup your history.';
      case 'unsynced':
        return 'All your rides have been successfully synced to the cloud. Great job!';
      default:
        return 'Start scanning QR codes to log your rides and build your safety history.';
    }
  }

  Widget _buildRideCard(RideLog ride, ThemeData theme, ColorScheme colorScheme) {
    return Consumer<MessageService>(
      builder: (context, messageService, child) {
        final messages = messageService.getMessagesForRide(ride.id);

        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: RideCard(
            ride: ride,
            messages: messages,
            onTap: () => _showRideDetails(ride, messages, theme, colorScheme),
            onRetry: ride.isSynced ? null : () => _retrySync(ride),
          ),
        );
      },
    );
  }

  void _showRideDetails(RideLog ride, List<Message> messages, ThemeData theme, ColorScheme colorScheme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _buildRideDetailsSheet(ride, messages, theme, colorScheme),
    );
  }

  Widget _buildRideDetailsSheet(RideLog ride, List<Message> messages, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 30,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.directions_car_rounded,
                    color: colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Ride Details',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ride Information Section
                    _buildDetailSection(
                      theme: theme,
                      colorScheme: colorScheme,
                      icon: Icons.info_rounded,
                      title: 'Ride Information',
                      children: [
                        _buildDetailRow(theme, colorScheme, 'Driver', ride.driverName),
                        _buildDetailRow(theme, colorScheme, 'Plate Number', ride.plateNumber),
                        _buildDetailRow(theme, colorScheme, 'MTOP Number', ride.mtopNumber),
                        _buildDetailRow(theme, colorScheme, 'Date & Time',
                            DateFormat('MMM dd, yyyy • hh:mm a').format(ride.rideStartTime)),
                        if (ride.rideEndTime != null)
                          _buildDetailRow(theme, colorScheme, 'End Time',
                              DateFormat('hh:mm a').format(ride.rideEndTime!)),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Status Information Section
                    _buildDetailSection(
                      theme: theme,
                      colorScheme: colorScheme,
                      icon: Icons.schedule,
                      title: 'Status',
                      children: [
                        _buildStatusRow(theme, colorScheme, 'Message Sent', ride.messageSent, ride.messageStatus),
                        _buildStatusRow(theme, colorScheme, 'Cloud Sync', ride.isSynced, ride.isSynced ? 'synced' : 'pending'),
                      ],
                    ),

                    if (messages.isNotEmpty) ...[
                      const SizedBox(height: 24),

                      // Messages Section
                      _buildDetailSection(
                        theme: theme,
                        colorScheme: colorScheme,
                        icon: Icons.message_rounded,
                        title: 'Safety Messages',
                        children: messages.map((message) =>
                            _buildMessageCard(theme, colorScheme, message)).toList(),
                      ),
                    ],

                    if (ride.qrCodeData != null) ...[
                      const SizedBox(height: 24),

                      // QR Data Section
                      _buildDetailSection(
                        theme: theme,
                        colorScheme: colorScheme,
                        icon: Icons.qr_code_rounded,
                        title: 'QR Code Data',
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceVariant.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: SelectableText(
                              ride.qrCodeData!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 16,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(ThemeData theme, ColorScheme colorScheme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(ThemeData theme, ColorScheme colorScheme, String label, bool isPositive, String? status) {
    final Color color = isPositive ? QRideColors.successLight : QRideColors.warningLight;
    final IconData icon = isPositive ? Icons.check_circle_rounded : Icons.error_outline_rounded;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: color.withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: 6),
                Text(
                  status ?? (isPositive ? 'Success' : 'Pending'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard(ThemeData theme, ColorScheme colorScheme, Message message) {
    final statusConfig = _getMessageStatusConfig(message.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  message.messageType == 'sms' ? Icons.sms_rounded : Icons.chat_rounded,
                  size: 14,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                message.messageType.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusConfig.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      statusConfig.icon,
                      size: 12,
                      color: statusConfig.color,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      message.status.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusConfig.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'To: ${message.recipient}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('MMM dd, yyyy • hh:mm a').format(message.createdAt),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  MessageStatusConfig _getMessageStatusConfig(String status) {
    switch (status) {
      case 'sent':
        return MessageStatusConfig(
          color: QRideColors.successLight,
          icon: Icons.check_rounded,
        );
      case 'failed':
        return MessageStatusConfig(
          color: QRideColors.statusFailed,
          icon: Icons.error_rounded,
        );
      case 'pending':
      default:
        return MessageStatusConfig(
          color: QRideColors.statusPending,
          icon: Icons.schedule_rounded,
        );
    }
  }

  Future<void> _handleSync(BuildContext context) async {
    final syncService = Provider.of<SyncService>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final colorScheme = Theme
        .of(context)
        .colorScheme;

    final result = await syncService.syncAll();

    if (mounted) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success
              ? QRideColors.successLight
              : colorScheme.error,
        ),
      );
    }
  }

  Future<void> _retrySync(RideLog ride) async {
    final syncService = Provider.of<SyncService>(context, listen: false);

    final result = await syncService.syncRide(ride);

    if (mounted) {
      final scaffoldMessenger = ScaffoldMessenger.of(context);
      final colorScheme = Theme
          .of(context)
          .colorScheme;

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success
              ? QRideColors.successLight
              : colorScheme.error,
        ),
      );
    }
  }
}

class MessageStatusConfig {
  final Color color;
  final IconData icon;

  MessageStatusConfig({required this.color, required this.icon});
}