import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/profile.dart';
import '../theme/color_schemes.dart';

class UniqueIdDisplayWidget extends StatelessWidget {
  final Profile profile;
  final bool showFullId;

  const UniqueIdDisplayWidget({
    super.key,
    required this.profile,
    this.showFullId = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery
        .of(context)
        .size;
    final isSmallScreen = screenSize.width < 380;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.tag,
                  color: QRideColors.primaryBlue,
                  size: isSmallScreen ? 18 : 20,
                ),
                SizedBox(width: isSmallScreen ? 6 : 8),
                Text(
                  'Your Unique ID',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: QRideColors.primaryBlue,
                    fontSize: isSmallScreen ? 14 : 16,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: isSmallScreen ? 16 : 18,
                ),
              ],
            ),

            SizedBox(height: isSmallScreen ? 8 : 12),

            // Unique ID Display
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(isSmallScreen ? 10 : 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  // ID Text
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          showFullId ? profile.fullUniqueId : profile
                              .shortUniqueId,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                            fontSize: isSmallScreen ? 13 : 15,
                          ),
                        ),
                        if (!showFullId) ...[
                          SizedBox(height: 2),
                          Text(
                            'Tap to show full ID',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: isSmallScreen ? 10 : 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  SizedBox(width: isSmallScreen ? 8 : 12),

                  // Copy Button
                  IconButton(
                    onPressed: () => _copyUniqueId(context),
                    icon: Icon(
                      Icons.copy,
                      color: QRideColors.primaryBlue,
                      size: isSmallScreen ? 18 : 20,
                    ),
                    tooltip: 'Copy Unique ID',
                    constraints: BoxConstraints(
                      minWidth: isSmallScreen ? 32 : 36,
                      minHeight: isSmallScreen ? 32 : 36,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: isSmallScreen ? 8 : 12),

            // Instructions
            Text(
              'Share this ID with friends so they can add you by searching your unique ID in the app.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 11 : 13,
              ),
            ),

            SizedBox(height: isSmallScreen ? 8 : 12),

            // Action Buttons
            Row(
              children: [
                // Share Button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _shareUniqueId(context),
                    icon: Icon(
                      Icons.share,
                      size: isSmallScreen ? 16 : 18,
                    ),
                    label: Text(
                      'Share ID',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 12 : 14,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: QRideColors.primaryBlue,
                      side: BorderSide(color: QRideColors.primaryBlue),
                      padding: EdgeInsets.symmetric(
                        vertical: isSmallScreen ? 8 : 12,
                      ),
                    ),
                  ),
                ),

                SizedBox(width: isSmallScreen ? 8 : 12),

                // Toggle View Button
                OutlinedButton.icon(
                  onPressed: () => _toggleIdView(context),
                  icon: Icon(
                    showFullId ? Icons.visibility_off : Icons.visibility,
                    size: isSmallScreen ? 16 : 18,
                  ),
                  label: Text(
                    showFullId ? 'Hide' : 'Show',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 12 : 14,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurfaceVariant,
                    side: BorderSide(color: theme.colorScheme.outline),
                    padding: EdgeInsets.symmetric(
                      vertical: isSmallScreen ? 8 : 12,
                      horizontal: isSmallScreen ? 12 : 16,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Copy unique ID to clipboard
  void _copyUniqueId(BuildContext context) {
    Clipboard.setData(ClipboardData(text: profile.fullUniqueId));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Unique ID copied to clipboard!'),
        backgroundColor: QRideColors.successLight,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Share unique ID
  void _shareUniqueId(BuildContext context) {
    // TODO: Implement share functionality using share_plus package
    // For now, just copy to clipboard
    Clipboard.setData(ClipboardData(text: profile.shareableUniqueId));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Shareable text copied to clipboard!'),
        backgroundColor: QRideColors.successLight,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Share',
          textColor: Colors.white,
          onPressed: () {
            // TODO: Open share dialog
          },
        ),
      ),
    );
  }

  /// Toggle ID view (this would need to be handled by parent widget)
  void _toggleIdView(BuildContext context) {
    // This is just for UI feedback - parent widget should handle state
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(showFullId ? 'ID hidden' : 'Full ID shown'),
        backgroundColor: QRideColors.primaryBlue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }
}

/// Stateful version that can toggle ID visibility
class StatefulUniqueIdWidget extends StatefulWidget {
  final Profile profile;

  const StatefulUniqueIdWidget({
    super.key,
    required this.profile,
  });

  @override
  State<StatefulUniqueIdWidget> createState() => _StatefulUniqueIdWidgetState();
}

class _StatefulUniqueIdWidgetState extends State<StatefulUniqueIdWidget> {
  bool _showFullId = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showFullId = !_showFullId;
        });
      },
      child: UniqueIdDisplayWidget(
        profile: widget.profile,
        showFullId: _showFullId,
      ),
    );
  }
}