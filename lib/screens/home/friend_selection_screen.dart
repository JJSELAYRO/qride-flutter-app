import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/social_service.dart';
import '../../api/message_service.dart';
import '../../models/profile.dart';
import '../../theme/color_schemes.dart';
import '../../utils/size_config.dart';

class FriendSelectionScreen extends StatefulWidget {
  final Map<String, dynamic> driverData;
  final String alertMessage;

  const FriendSelectionScreen({
    super.key,
    required this.driverData,
    required this.alertMessage,
  });

  @override
  State<FriendSelectionScreen> createState() => _FriendSelectionScreenState();
}

class _FriendSelectionScreenState extends State<FriendSelectionScreen> {
  final Set<String> _selectedFriendIds = <String>{};
  bool _isLoading = false;
  bool _selectAll = false;

  @override
  Widget build(BuildContext context) {
    SizeConfig.init(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Select Friends'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        actions: [
          TextButton(
            onPressed: _toggleSelectAll,
            child: Text(
              _selectAll ? 'Deselect All' : 'Select All',
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header with driver info and message preview
            _buildHeaderCard(theme, colorScheme),

            // Friends list
            Expanded(
              child: Consumer<SocialService>(
                builder: (context, socialService, child) {
                  final friends = socialService.friends;

                  if (friends.isEmpty) {
                    return _buildEmptyState(theme, colorScheme);
                  }

                  return ListView.builder(
                    padding: EdgeInsets.all(SizeConfig.wp(4)),
                    itemCount: friends.length,
                    itemBuilder: (context, index) {
                      final friend = friends[index];
                      return _buildFriendSelectionCard(
                        friend, theme, colorScheme,
                      );
                    },
                  );
                },
              ),
            ),

            // Bottom action buttons
            _buildBottomActions(theme, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      margin: EdgeInsets.all(SizeConfig.wp(4)),
      padding: EdgeInsets.all(SizeConfig.wp(4)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: QRideColors.primaryGradient
              .map((c) => c.withOpacity(0.1))
              .toList(),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.primary.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(SizeConfig.wp(2.5)),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.people_alt_rounded,
                  color: colorScheme.primary,
                  size: SizeConfig.wp(6),
                ),
              ),
              SizedBox(width: SizeConfig.wp(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Friends to Notify',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    Text(
                      'Choose which friends should receive your safety alert',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: SizeConfig.hp(2)),

          // Selection counter
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: SizeConfig.wp(3),
              vertical: SizeConfig.hp(1),
            ),
            decoration: BoxDecoration(
              color: colorScheme.surfaceVariant.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_box_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
                SizedBox(width: SizeConfig.wp(2)),
                Text(
                  '${_selectedFriendIds.length} friend${_selectedFriendIds
                      .length == 1 ? '' : 's'} selected',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (_selectedFriendIds.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: SizeConfig.wp(2),
                      vertical: SizeConfig.hp(0.3),
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Ready to Send',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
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

  Widget _buildFriendSelectionCard(Profile friend, ThemeData theme,
      ColorScheme colorScheme) {
    final isSelected = _selectedFriendIds.contains(friend.firebaseUid);

    return Container(
      margin: EdgeInsets.only(bottom: SizeConfig.hp(1.5)),
      decoration: BoxDecoration(
        color: isSelected
            ? colorScheme.primaryContainer.withOpacity(0.3)
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? colorScheme.primary
              : colorScheme.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.all(SizeConfig.wp(4)),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.primary.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: 24,
            backgroundImage: friend.photoUrl != null
                ? NetworkImage(friend.photoUrl!)
                : null,
            backgroundColor: colorScheme.primaryContainer,
            child: friend.photoUrl == null
                ? Text(
              friend.initials,
              style: TextStyle(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            )
                : null,
          ),
        ),
        title: Text(
          friend.displayName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: isSelected ? colorScheme.primary : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (friend.email.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                friend.email,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.primary.withOpacity(0.2)
                    : QRideColors.successLight.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected
                      ? colorScheme.primary
                      : QRideColors.successLight.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? Icons.check_circle_rounded : Icons
                        .verified_rounded,
                    size: 12,
                    color: isSelected ? colorScheme.primary : QRideColors
                        .successLight,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isSelected ? 'Selected' : 'Available',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isSelected ? colorScheme.primary : QRideColors
                          .successLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        trailing: Checkbox(
          value: isSelected,
          onChanged: (bool? value) {
            _toggleFriendSelection(friend.firebaseUid);
          },
          activeColor: colorScheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        onTap: () => _toggleFriendSelection(friend.firebaseUid),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(SizeConfig.wp(8)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.people_outline_rounded,
                size: 48,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: SizeConfig.hp(3)),
            Text(
              'No Friends Available',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: SizeConfig.hp(1)),
            Text(
              'Add friends to your QRide network to send them safety alerts during rides.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: SizeConfig.hp(3)),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/social');
              },
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Add Friends'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: EdgeInsets.symmetric(
                  horizontal: SizeConfig.wp(6),
                  vertical: SizeConfig.hp(1.5),
                ),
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

  Widget _buildBottomActions(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: EdgeInsets.all(SizeConfig.wp(4)),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant,
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Preview of what will be sent
          if (_selectedFriendIds.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(SizeConfig.wp(3)),
              margin: EdgeInsets.only(bottom: SizeConfig.hp(2)),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.preview_rounded,
                        color: colorScheme.primary,
                        size: 16,
                      ),
                      SizedBox(width: SizeConfig.wp(2)),
                      Text(
                        'Message Preview',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: SizeConfig.hp(1)),
                  Text(
                    'Safety alert will be sent to ${_selectedFriendIds
                        .length} selected friend${_selectedFriendIds.length == 1
                        ? ''
                        : 's'} about your ride with ${widget
                        .driverData['name'] ?? 'Unknown Driver'}.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Send button
          SizedBox(
            width: double.infinity,
            height: SizeConfig.hp(6),
            child: Container(
              decoration: BoxDecoration(
                gradient: _selectedFriendIds.isNotEmpty
                    ? LinearGradient(
                  colors: QRideColors.primaryGradient,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
                    : null,
                color: _selectedFriendIds.isEmpty
                    ? colorScheme.surfaceVariant
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton.icon(
                onPressed: _selectedFriendIds.isNotEmpty && !_isLoading
                    ? _sendSelectedAlerts
                    : null,
                icon: _isLoading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                    : Icon(
                  Icons.send_rounded,
                  size: 20,
                ),
                label: Text(
                  _isLoading
                      ? 'Sending...'
                      : _selectedFriendIds.isEmpty
                      ? 'Select Friends to Send'
                      : 'Send to ${_selectedFriendIds
                      .length} Friend${_selectedFriendIds.length == 1
                      ? ''
                      : 's'}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: _selectedFriendIds.isNotEmpty
                        ? Colors.white
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),

          SizedBox(height: SizeConfig.hp(1)),

          // Skip button
          SizedBox(
            width: double.infinity,
            height: SizeConfig.hp(5),
            child: OutlinedButton(
              onPressed: _isLoading ? null : () =>
                  Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.onSurfaceVariant,
                side: BorderSide(color: colorScheme.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Skip Friend Alerts'),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleFriendSelection(String friendId) {
    setState(() {
      if (_selectedFriendIds.contains(friendId)) {
        _selectedFriendIds.remove(friendId);
      } else {
        _selectedFriendIds.add(friendId);
      }

      // Update select all state
      final socialService = Provider.of<SocialService>(context, listen: false);
      _selectAll = _selectedFriendIds.length == socialService.friends.length;
    });
  }

  void _toggleSelectAll() {
    final socialService = Provider.of<SocialService>(context, listen: false);
    final allFriendIds = socialService.friends
        .map((f) => f.firebaseUid)
        .toSet();

    setState(() {
      if (_selectAll) {
        _selectedFriendIds.clear();
        _selectAll = false;
      } else {
        _selectedFriendIds.addAll(allFriendIds);
        _selectAll = true;
      }
    });
  }

  Future<void> _sendSelectedAlerts() async {
    if (_selectedFriendIds.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final messageService = MessageService();

      // Use the new batch sending method
      final result = await messageService.sendEmergencyMessageToSelectedFriends(
        _selectedFriendIds.toList(),
        widget.alertMessage,
      );

      final successCount = result['successCount'] as int;
      final failureCount = result['failureCount'] as int;

      if (mounted) {
        // Show result and return to previous screen
        await _showResultDialog(successCount, failureCount);
        Navigator.pop(context, result['success'] as bool);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending alerts: $e'),
            backgroundColor: Theme
                .of(context)
                .colorScheme
                .error,
          ),
        );
        Navigator.pop(context, false);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showResultDialog(int successCount, int failureCount) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final totalCount = successCount + failureCount;

    await showDialog(
      context: context,
      barrierDismissible: false,
        builder: (ctx) =>
            AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                title: Row(
                  children: [
                    Icon(
                      successCount == totalCount
                          ? Icons.check_circle_rounded
                          : failureCount == totalCount
                      ? Icons.error_outline_rounded
                  : Icons.warning_rounded,
              color: successCount == totalCount
                  ? QRideColors.successLight
                  : failureCount == totalCount
                      ? colorScheme.error
                      : Colors.orange,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                successCount == totalCount
                    ? 'Alerts Sent Successfully!'
                    : failureCount == totalCount
                    ? 'Failed to Send Alerts'
                    : 'Partially Sent',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Text(
            'Alert Results:',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
              children: [
                Icon(
                    Icons.check_circle_outline, color: QRideColors.successLight,
                    size: 20),
                const SizedBox(width: 8),
                Text('Successfully sent: $successCount'),
              ],
            ),
          if (failureCount > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.error_outline, color: colorScheme.error, size: 20),
                const SizedBox(width: 8),
                Text('Failed to send: $failureCount'),
              ],
            ),
          ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: QRideColors.successLight.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: QRideColors.successLight.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.security_rounded,
                    color: QRideColors.successLight,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your ride is being tracked for safety regardless of message status.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: QRideColors.successLight.withOpacity(0.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: QRideColors.primaryGradient,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}