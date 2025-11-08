import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/ride_log.dart';
import '../../models/message.dart';
import '../../theme/color_schemes.dart';

class RideCard extends StatelessWidget {
  final RideLog ride;
  final List<Message> messages;
  final VoidCallback? onTap;
  final VoidCallback? onRetry;

  const RideCard({
    super.key,
    required this.ride,
    required this.messages,
    this.onTap,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row with driver name and time
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ride.driverName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('MMM dd, yyyy • hh:mm a').format(
                              ride.rideStartTime),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildSyncStatusChip(theme),
                ],
              ),

              const SizedBox(height: 12),

              // Vehicle details
              Row(
                children: [
                  _buildInfoChip(
                    theme,
                    Icons.directions_car,
                    'Plate: ${ride.plateNumber}',
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    theme,
                    Icons.badge,
                    'MTOP: ${ride.mtopNumber}',
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Status row
              Row(
                children: [
                  // Message status
                  _buildStatusIndicator(
                    theme,
                    _getMessageStatus(),
                    _getMessageStatusColor(),
                    _getMessageStatusIcon(),
                  ),

                  const Spacer(),

                  // Actions
                  if (onRetry != null && !ride.isSynced) ...[
                    IconButton(
                      onPressed: onRetry,
                      icon: Icon(
                        Icons.sync,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      tooltip: 'Retry sync',
                    ),
                  ],

                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSyncStatusChip(ThemeData theme) {
    final issynced = ride.isSynced;
    final color = issynced ? QRideColors.successLight : QRideColors
        .warningLight;
    final icon = issynced ? Icons.cloud_done : Icons.cloud_off;
    final text = issynced ? 'Synced' : 'Local';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(ThemeData theme, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(ThemeData theme,
      String text,
      Color color,
      IconData icon,) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _getMessageStatus() {
    if (ride.messageSent) {
      return 'Message sent';
    } else if (messages.any((m) => m.isPending)) {
      return 'Message pending';
    } else if (messages.any((m) => m.isFailed)) {
      return 'Message failed';
    } else {
      return 'No message';
    }
  }

  Color _getMessageStatusColor() {
    if (ride.messageSent) {
      return QRideColors.successLight;
    } else if (messages.any((m) => m.isPending)) {
      return QRideColors.statusPending;
    } else if (messages.any((m) => m.isFailed)) {
      return QRideColors.statusFailed;
    } else {
      return QRideColors.warningLight;
    }
  }

  IconData _getMessageStatusIcon() {
    if (ride.messageSent) {
      return Icons.check_circle;
    } else if (messages.any((m) => m.isPending)) {
      return Icons.schedule;
    } else if (messages.any((m) => m.isFailed)) {
      return Icons.error;
    } else {
      return Icons.info;
    }
  }
}