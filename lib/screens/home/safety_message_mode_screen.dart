import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

import '../../api/auth_service.dart';
import '../../api/network_service.dart';
import '../../api/social_service.dart';
import '../../api/sms_service.dart';
import '../../api/activity_service.dart';
import '../../models/ride_log.dart';
import '../../models/user.dart';
import '../../theme/color_schemes.dart';
import '../../utils/size_config.dart';
import '../../utils/profile_sync_helper.dart';
import 'friend_selection_screen.dart';

class SafetyMessageModeScreen extends StatefulWidget {
  final Map<String, dynamic> driverData;

  const SafetyMessageModeScreen({
    super.key,
    required this.driverData,
  });

  @override
  State<SafetyMessageModeScreen> createState() =>
      _SafetyMessageModeScreenState();
}

class _SafetyMessageModeScreenState extends State<SafetyMessageModeScreen> {
  bool _isLoading = false;
  String? _selectedMode;

  /// Smart preview builder for current selection in the send button area.
  Widget _buildSmartPreview(NetworkService networkService,
      SocialService socialService, AuthService authService) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final friendCount = socialService.friends.length;
    final hasFriends = friendCount > 0;
    final isOnline = networkService.isConnected;

    // 🔥 FIX: Use emergency contact from social profile if available
    String? emergencyContact = authService.currentUser?.emergencyContact;

    // If auth service doesn't have emergency contact, try social service
    if ((emergencyContact == null || emergencyContact.isEmpty) &&
        socialService.currentProfile?.emergencyContact != null &&
        socialService.currentProfile!.emergencyContact!.isNotEmpty) {
      emergencyContact = socialService.currentProfile!.emergencyContact;

      // Sync it to auth service for future use (non-blocking)
      _asyncSyncEmergencyContact(socialService, authService);
    }

    final hasEmergencyContact = emergencyContact?.isNotEmpty ?? false;

    String title = '';
    String message = '';
    IconData icon = Icons.help_outline_rounded;
    Color iconColor = _getSelectedModeColor();

    switch (_selectedMode) {
      case 'app_to_app':
        title = 'App Messaging';
        icon = Icons.phone_android_rounded;
        iconColor = QRideColors.successLight;
        if (hasFriends && isOnline) {
          message =
          'You can select which of your $friendCount friend${friendCount == 1
              ? ''
              : 's'} to notify via QRide app. Free, secure, and recommended while online.';
        } else if (hasFriends && !isOnline) {
          message =
          'App messaging will be queued and sent to your selected friends once you regain internet connection.';
        } else {
          message =
          'No friends to notify. Add friends in your QRide app to use this feature.';
        }
        break;
      case 'sms':
        title = 'SMS to Emergency Contact';
        icon = Icons.sms_rounded;
        iconColor = Colors.orange;
        if (hasEmergencyContact) {
          if (!isOnline) {
            message =
            'Your safety alert will be sent via SMS to your emergency contact ($emergencyContact). This uses YOUR load/promo and works even offline.';
          } else {
            message =
            'Your safety alert will be sent via SMS to your emergency contact ($emergencyContact). This uses your load/promo; it is reliable if you have UNLI TEXT.';
          }
        } else {
          message =
          'No emergency contact set. Set your emergency contact to use this feature.';
        }
        break;
      case 'auto':
        title = 'Auto Mode';
        icon = Icons.auto_mode_rounded;
        iconColor = colorScheme.primary;
        if (isOnline && hasFriends) {
          message =
          'Smart selection: You are ONLINE and have friends added. Safety alert will be sent via app messaging to friends for FREE.';
        } else if (!isOnline && hasEmergencyContact) {
          message =
          'Smart selection: You are OFFLINE or not connected to the internet. Safety alert will be sent via SMS to your emergency contact ($emergencyContact).';
        } else if (hasEmergencyContact) {
          message =
          'Smart selection: No friends online. SMS will be used to notify your emergency contact ($emergencyContact).';
        } else if (hasFriends) {
          message =
          'Smart selection: Only friends available. App alert will be sent to your friends as soon as you\'re online.';
        } else {
          message =
          'Smart selection: No available contacts. Please add friends or emergency contact.';
        }
        break;
      default:
        title = 'No Selection';
        icon = Icons.help_outline_rounded;
        message =
        'Please select a safety alert method to see what will happen.';
        break;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(SizeConfig.wp(2)),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconColor.withOpacity(0.12),
          ),
          child: Icon(icon, color: iconColor, size: SizeConfig.wp(6)),
        ),
        SizedBox(width: SizeConfig.wp(3)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  )),
              SizedBox(height: 2),
              Text(message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  )),
            ],
          ),
        ),
      ],
    );
  }

  // Helper functions for dynamic mode info in UI
  Color _getSelectedModeColor() {
    switch (_selectedMode) {
      case 'app_to_app':
        return QRideColors.successLight;
      case 'sms':
        return Colors.orange;
      case 'auto':
        return Theme
            .of(context)
            .colorScheme
            .primary;
      default:
        return Theme
            .of(context)
            .colorScheme
            .onSurfaceVariant;
    }
  }

  /// Non-blocking async emergency contact sync for preview UI
  Future<void> _asyncSyncEmergencyContact(SocialService socialService,
      AuthService authService) async {
    try {
      final profileContact = socialService.currentProfile?.emergencyContact;
      final currentUser = authService.currentUser;
      if (profileContact != null &&
          profileContact.isNotEmpty &&
          currentUser != null &&
          (currentUser.emergencyContact == null ||
              currentUser.emergencyContact!.isEmpty)) {
        final updatedUser = currentUser.copyWith(
          emergencyContact: profileContact,
          updatedAt: DateTime.now(),
        );
        await authService.updateCurrentUser(updatedUser);
      }
    } catch (_) {}
  }

  IconData _getSelectedModeIcon() {
    switch (_selectedMode) {
      case 'app_to_app':
        return Icons.phone_android_rounded;
      case 'sms':
        return Icons.sms_rounded;
      case 'auto':
        return Icons.auto_mode_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  String _getSelectedModeDisplayName() {
    switch (_selectedMode) {
      case 'app_to_app':
        return 'App-to-App';
      case 'sms':
        return 'SMS';
      case 'auto':
        return 'Auto Mode';
      default:
        return 'Auto';
    }
  }

  @override
  void initState() {
    super.initState();
    // Auto-select the best mode based on current status
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoSelectBestMode();
    });
  }

  void _autoSelectBestMode() {
    final networkService = Provider.of<NetworkService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);

    // Check available options
    final hasInternet = networkService.isConnected;
    final hasFriends = socialService.friends.isNotEmpty;
    final hasEmergencyContact = authService.currentUser?.emergencyContact
        ?.isNotEmpty ?? false;

    if (kDebugMode) {
      print(
          'SafetyMode: Auto selection - Internet: $hasInternet, Friends: $hasFriends, Emergency Contact: $hasEmergencyContact');
    }

    // Smart auto-selection based on connectivity and available options
    if (hasInternet && hasFriends) {
      // Online with friends - prefer app-to-app
      setState(() {
        _selectedMode = 'app_to_app';
      });
      if (kDebugMode) {
        print('SafetyMode: Auto-selected app_to_app (online with friends)');
      }
    } else if (!hasInternet && hasEmergencyContact) {
      // Offline with emergency contact - prefer SMS
      setState(() {
        _selectedMode = 'sms';
      });
      if (kDebugMode) {
        print('SafetyMode: Auto-selected SMS (offline with emergency contact)');
      }
    } else if (hasEmergencyContact) {
      // Has emergency contact but no friends or poor internet - use SMS
      setState(() {
        _selectedMode = 'sms';
      });
      if (kDebugMode) {
        print('SafetyMode: Auto-selected SMS (has emergency contact)');
      }
    } else {
      // Default to auto mode for manual selection
      setState(() {
        _selectedMode = 'auto';
      });
      if (kDebugMode) {
        print('SafetyMode: Auto-selected auto mode (no clear preference)');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SizeConfig.init(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Safety Alert Mode'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context, false),
          icon: Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(SizeConfig.wp(5)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Driver Information Card
                    _buildDriverInfoCard(theme, colorScheme),

                    SizedBox(height: SizeConfig.hp(3)),

                    // Mode Selection Title
                    Row(
                      children: [
                        Text(
                          'Choose Safety Alert Method',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const Spacer(),
                        if (_selectedMode != null)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: SizeConfig.wp(3),
                              vertical: SizeConfig.hp(0.5),
                            ),
                            decoration: BoxDecoration(
                              color: _getSelectedModeColor().withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _getSelectedModeColor(),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _getSelectedModeIcon(),
                                  color: _getSelectedModeColor(),
                                  size: 16,
                                ),
                                SizedBox(width: SizeConfig.wp(1)),
                                Text(
                                  _getSelectedModeDisplayName(),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: _getSelectedModeColor(),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),

                    SizedBox(height: SizeConfig.hp(1)),

                    Consumer<NetworkService>(
                      builder: (context, networkService, child) {
                        return Text(
                          networkService.isConnected
                              ? 'Select how you want to notify your emergency contacts about this ride:'
                              : 'You are offline. SMS is recommended for reliable delivery without internet.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: networkService.isConnected
                                ? colorScheme.onSurfaceVariant
                                : Colors.orange.shade700,
                            fontWeight: networkService.isConnected
                                ? FontWeight.normal
                                : FontWeight.w500,
                          ),
                        );
                      },
                    ),

                    SizedBox(height: SizeConfig.hp(3)),

                    // Mode Options
                    _buildModeOptions(theme, colorScheme),
                  ],
                ),
              ),
            ),

            // Bottom Action Button
            Container(
              padding: EdgeInsets.all(SizeConfig.wp(5)),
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
                  // Smart Preview of what will happen
                  if (_selectedMode != null)
                    Container(
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: SizeConfig.hp(2)),
                      padding: EdgeInsets.all(SizeConfig.wp(4)),
                      decoration: BoxDecoration(
                        color: _getSelectedModeColor().withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getSelectedModeColor().withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Consumer3<NetworkService,
                          SocialService,
                          AuthService>(
                        builder: (context, networkService, socialService,
                            authService, child) {
                          return _buildSmartPreview(
                              networkService, socialService, authService);
                        },
                      ),
                    ),

                  // Send Button
                  SizedBox(
                    width: double.infinity,
                    height: SizeConfig.hp(6),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: QRideColors.primaryGradient,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _selectedMode != null && !_isLoading
                            ? _sendSafetyAlert
                            : null,
                        icon: _isLoading
                            ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white),
                          ),
                        )
                            : Icon(Icons.send_rounded, size: 20),
                        label: Text(
                          _isLoading ? 'Sending...' : 'Send Safety Alert',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white,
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

                  // Cancel Button
                  SizedBox(
                    width: double.infinity,
                    height: SizeConfig.hp(5.5),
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
                      child: Text('Skip Safety Alert'),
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

  Widget _buildDriverInfoCard(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      children: [
        // Network Status Indicator
        Consumer<NetworkService>(
          builder: (context, networkService, child) {
            final isOnline = networkService.isConnected;
            return Container(
              margin: EdgeInsets.only(bottom: SizeConfig.hp(2)),
              padding: EdgeInsets.symmetric(
                  horizontal: SizeConfig.wp(4),
                  vertical: SizeConfig.hp(1)
              ),
              decoration: BoxDecoration(
                color: isOnline
                    ? Colors.green.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isOnline ? Colors.green : Colors.orange,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                    color: isOnline ? Colors.green : Colors.orange,
                    size: SizeConfig.wp(4),
                  ),
                  SizedBox(width: SizeConfig.wp(2)),
                  Expanded(
                    child: Text(
                      isOnline
                          ? 'ONLINE - App messaging available'
                          : 'OFFLINE - SMS recommended',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isOnline ? Colors.green.shade700 : Colors.orange
                            .shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  // Refresh connectivity button
                  GestureDetector(
                    onTap: () async {
                      // Store ScaffoldMessenger before async gap to avoid context misuse
                      final scaffoldMessenger = ScaffoldMessenger.of(context);

                      // Force refresh connectivity status
                      await networkService.checkConnection();
                      // Also refresh auto-selection
                      _autoSelectBestMode();

                      // Show feedback
                      if (mounted) {
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Text('Network status refreshed'),
                            duration: Duration(seconds: 1),
                            backgroundColor: networkService.isConnected ? Colors
                                .green : Colors.orange,
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.all(SizeConfig.wp(1.5)),
                      decoration: BoxDecoration(
                        color: (isOnline ? Colors.green : Colors.orange)
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.refresh_rounded,
                        color: isOnline ? Colors.green : Colors.orange,
                        size: SizeConfig.wp(4),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // Driver Info Card
        Container(
          padding: EdgeInsets.all(SizeConfig.wp(4)),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.primaryContainer.withOpacity(0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(SizeConfig.wp(2)),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.local_taxi_rounded,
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
                          'Ride Started',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                        Text(
                          'Driver QR code scanned successfully',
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

              // Driver Details
              _buildInfoRow('Driver', widget.driverData['name'] ?? 'Unknown',
                  Icons.person_rounded, theme),
              _buildInfoRow('Vehicle', widget.driverData['plate'] ?? 'Unknown',
                  Icons.directions_car_rounded, theme),
              _buildInfoRow('Permit', widget.driverData['permit'] ?? 'Unknown',
                  Icons.card_membership_rounded, theme),
              _buildInfoRow('Time', DateTime.now().toString().substring(0, 16),
                  Icons.access_time_rounded, theme),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon,
      ThemeData theme) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: SizeConfig.hp(0.5)),
      child: Row(
        children: [
          Icon(
            icon,
            size: SizeConfig.wp(4),
            color: theme.colorScheme.onSurfaceVariant,
          ),
          SizedBox(width: SizeConfig.wp(2)),
          Text(
            '$label: ',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeOptions(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      children: [
        // App-to-App Mode
        Consumer2<SocialService, NetworkService>(
          builder: (context, socialService, networkService, child) {
            final friendCount = socialService.friends.length;
            final isOnline = networkService.isConnected;
            final isAvailable = friendCount > 0;
            final isRecommendedForOnline = isAvailable && isOnline;

            return _buildModeCard(
              mode: 'app_to_app',
              title: 'App-to-App Messaging',
              subtitle: isAvailable
                  ? isOnline
                  ? '✅ RECOMMENDED ONLINE: Choose from $friendCount friend${friendCount ==
                  1 ? '' : 's'} to notify instantly'
                  : '⚠️ OFFLINE: Choose friends to notify (when online)'
                  : 'No friends added yet',
              icon: Icons.phone_android_rounded,
              iconColor: isRecommendedForOnline
                  ? QRideColors.successLight
                  : isAvailable && !isOnline
                  ? Colors.orange
                  : colorScheme.onSurfaceVariant,
              isAvailable: isAvailable,
              isRecommended: isRecommendedForOnline,
              theme: theme,
              colorScheme: colorScheme,
            );
          },
        ),

        SizedBox(height: SizeConfig.hp(2)),

        // SMS Mode
        Consumer3<AuthService, NetworkService, SocialService>(
          builder: (context, authService, networkService, socialService,
              child) {
            // 🔥 FIX: Use emergency contact from social profile if auth doesn't have it
            String? emergencyContact = authService.currentUser
                ?.emergencyContact;

            if ((emergencyContact == null || emergencyContact.isEmpty) &&
                socialService.currentProfile?.emergencyContact != null &&
                socialService.currentProfile!.emergencyContact!.isNotEmpty) {
              emergencyContact = socialService.currentProfile!.emergencyContact;
            }

            final hasEmergencyContact = emergencyContact?.isNotEmpty ?? false;
            final isOnline = networkService.isConnected;
            final isRecommendedForOffline = hasEmergencyContact && !isOnline;

            return _buildModeCard(
              mode: 'sms',
              title: 'SMS to Emergency Contact',
              subtitle: hasEmergencyContact
                  ? !isOnline
                  ? '✅ RECOMMENDED OFFLINE: Uses YOUR load/promo • Works without internet\n👉 $emergencyContact'
                  : '📱 BACKUP OPTION: Uses YOUR load/promo • FREE with UNLI TEXT\n👉 $emergencyContact'
                  : 'No emergency contact set',
              icon: Icons.sms_rounded,
              iconColor: isRecommendedForOffline
                  ? QRideColors.successLight
                  : hasEmergencyContact && isOnline
                  ? Colors.orange
                  : colorScheme.onSurfaceVariant,
              isAvailable: hasEmergencyContact,
              isRecommended: isRecommendedForOffline,
              theme: theme,
              colorScheme: colorScheme,
            );
          },
        ),

        SizedBox(height: SizeConfig.hp(2)),

        // Auto Mode
        Consumer<NetworkService>(
          builder: (context, networkService, child) {
            final isOnline = networkService.isConnected;

            return _buildModeCard(
              mode: 'auto',
              title: 'Auto Mode (Smart Selection)',
              subtitle: isOnline
                  ? '🟢 ONLINE: Will prioritize App-to-App messaging'
                  : '🔴 OFFLINE: Will prioritize SMS messaging',
              icon: Icons.auto_mode_rounded,
              iconColor: colorScheme.primary,
              isAvailable: true,
              isRecommended: true,
              theme: theme,
              colorScheme: colorScheme,
            );
          },
        ),
      ],
    );
  }

  Widget _buildModeCard({
    required String mode,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool isAvailable,
    required bool isRecommended,
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    final isSelected = _selectedMode == mode;

    return GestureDetector(
      onTap: isAvailable ? () => setState(() => _selectedMode = mode) : null,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        padding: EdgeInsets.all(SizeConfig.wp(4)),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer.withOpacity(0.2)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : isAvailable
                ? colorScheme.outlineVariant
                : colorScheme.outlineVariant.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Radio Button
            Radio<String>(
              value: mode,
              groupValue: _selectedMode,
              onChanged: isAvailable ? (value) =>
                  setState(() => _selectedMode = value) : null,
              activeColor: colorScheme.primary,
            ),

            SizedBox(width: SizeConfig.wp(2)),

            // Icon
            Container(
              padding: EdgeInsets.all(SizeConfig.wp(2)),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: SizeConfig.wp(6),
              ),
            ),

            SizedBox(width: SizeConfig.wp(3)),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isAvailable
                                ? colorScheme.onSurface
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (isRecommended && isAvailable)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: SizeConfig.wp(2),
                            vertical: SizeConfig.hp(0.3),
                          ),
                          decoration: BoxDecoration(
                            color: QRideColors.successLight.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'RECOMMENDED',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: QRideColors.successLight,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: SizeConfig.hp(0.3)),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isAvailable
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurfaceVariant.withOpacity(0.7),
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

  Future<void> _sendSafetyAlert() async {
    if (_selectedMode == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final socialService = Provider.of<SocialService>(context, listen: false);
      final networkService = Provider.of<NetworkService>(
          context, listen: false);

      final currentUser = authService.currentUser;
      if (currentUser == null) {
        throw Exception('No user logged in');
      }

      String resultMessage = '';
      bool success = false;

      switch (_selectedMode!) {
        case 'app_to_app':
          resultMessage = await _sendAppToAppMessages();
          success = true;
          break;

        case 'sms':
          final result = await _sendSMSMessages();
          resultMessage = result.message;
          success = result.success;
          break;

        case 'auto':
        // Smart selection logic based on connectivity and available options
          final hasFriends = socialService.friends.isNotEmpty;
          final hasEmergencyContact = currentUser.emergencyContact
              ?.isNotEmpty ?? false;

          if (kDebugMode) {
            print('SafetyMode: Auto mode - Online: ${networkService
                .isConnected}, Friends: $hasFriends, Emergency Contact: $hasEmergencyContact');
          }

          if (networkService.isConnected && hasFriends) {
            // Online with friends - use app-to-app
            if (kDebugMode) {
              print(
                  'SafetyMode: Auto mode selected app-to-app (online + friends)');
            }
            resultMessage = await _sendAppToAppMessages();
            success = true;
          } else if (!networkService.isConnected && hasEmergencyContact) {
            // Offline with emergency contact - use SMS
            if (kDebugMode) {
              print(
                  'SafetyMode: Auto mode selected SMS (offline + emergency contact)');
            }
            final result = await _sendSMSMessages();
            resultMessage = result.message;
            success = result.success;
          } else if (hasEmergencyContact) {
            // Has emergency contact but no friends - use SMS as backup
            if (kDebugMode) {
              print(
                  'SafetyMode: Auto mode selected SMS (backup - has emergency contact)');
            }
            final result = await _sendSMSMessages();
            resultMessage = result.message;
            success = result.success;
          } else if (hasFriends) {
            // Has friends but offline - try app-to-app anyway
            if (kDebugMode) {
              print(
                  'SafetyMode: Auto mode selected app-to-app (has friends, will queue if offline)');
            }
            resultMessage = await _sendAppToAppMessages();
            success = true;
          } else {
            // No options available
            throw Exception(
                'No available messaging methods. Please add friends or set emergency contact.');
          }
          break;
      }

      // Save ride log
      await _saveRideLog();

      // Show success dialog
      if (mounted) {
        await _showResultDialog(success, resultMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('SafetyMode: Error sending alert: $e');
      }

      if (mounted) {
        await _showResultDialog(
            false, 'Failed to send safety alert: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<String> _sendAppToAppMessages() async {
    final socialService = Provider.of<SocialService>(context, listen: false);
    final friends = socialService.friends;

    if (friends.isEmpty) {
      throw Exception('No friends available for app-to-app messaging');
    }

    // 🔥 NEW: Navigate to friend selection screen instead of sending to all
    final alertMessage = _generateAppMessage();

    if (mounted) {
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) =>
              FriendSelectionScreen(
                driverData: widget.driverData,
                alertMessage: alertMessage,
              ),
        ),
      );

      if (result == true) {
        // User successfully sent messages to selected friends
        return 'Safety alerts sent to selected friends via app messaging.';
      } else {
        // User cancelled or no friends selected
        return 'Friend selection cancelled. No alerts sent.';
      }
    }

    return 'Failed to open friend selection.';
  }

  Future<SMSResult> _sendSMSMessages() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final smsService = Provider.of<SMSService>(context, listen: false);
    final networkService = Provider.of<NetworkService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);

    // 🔥 FIX: Sync emergency contact from social profile to auth service
    try {
      debugPrint(
          '🔧 SafetyMode: Syncing emergency contact from social profile...');

      if (socialService.currentProfile?.emergencyContact != null &&
          socialService.currentProfile!.emergencyContact!.isNotEmpty) {
        final currentUser = authService.currentUser;
        if (currentUser != null) {
          // Update auth service with emergency contact from social profile
          final updatedUser = currentUser.copyWith(
            emergencyContact: socialService.currentProfile!.emergencyContact,
            updatedAt: DateTime.now(),
          );

          await authService.updateCurrentUser(updatedUser);

          debugPrint(
              '✅ SafetyMode: Emergency contact synced from social profile - ${socialService
                  .currentProfile!.emergencyContact}');
        }
      }
    } catch (syncError) {
      debugPrint('⚠️ SafetyMode: Emergency contact sync warning: $syncError');
    }

    final emergencyContact = authService.currentUser?.emergencyContact;
    if (emergencyContact == null || emergencyContact.isEmpty) {
      throw Exception('No emergency contact available');
    }

    // Enhanced passenger name resolution using ProfileSyncHelper
    final currentUser = authService.currentUser;
    String resolvedPassengerName = 'Passenger';

    if (currentUser != null) {
      try {
        // Use timeout to prevent hanging on profile sync
        resolvedPassengerName =
        await ProfileSyncHelper.syncAndGetPassengerName(currentUser).timeout(
          const Duration(seconds: 3),
          onTimeout: () {
            if (kDebugMode) {
              print('SafetyMode: Profile sync timeout - using fallback name');
            }
            return currentUser.displayName ?? currentUser.email
                .split('@')
                .first;
          },
        );
      } catch (e) {
        if (kDebugMode) {
          print('SafetyMode: Profile sync error: $e - using fallback name');
        }
        resolvedPassengerName = currentUser.displayName ?? currentUser.email
            .split('@')
            .first;
      }
    }

    debugPrint('🔥 SafetyMode: Using passenger name: $resolvedPassengerName');

    // Skip balance check in offline mode or for faster performance
    final skipBalanceCheck = !networkService.isConnected;

    if (kDebugMode) {
      print('SafetyMode: Network connected: ${networkService.isConnected}');
      print('SafetyMode: Skipping balance check: $skipBalanceCheck');
    }

    return await smsService.sendSafetyMessage(
      emergencyContacts: [emergencyContact],
      driverName: widget.driverData['name'] ?? 'Unknown Driver',
      plateNumber: widget.driverData['plate'] ?? 'Unknown',
      mtopNumber: widget.driverData['permit'] ?? 'Unknown',
      location: 'Current Location',
      rideTime: DateTime.now(),
      passengerName: resolvedPassengerName,
      skipBalanceCheck: skipBalanceCheck, // Skip slow balance checks for better performance
    );
  }

  String _generateAppMessage() {
    return '''🚨 QRide Safety Alert 🚨

I've started a ride and wanted to share the details for safety:

👤 Driver: ${widget.driverData['name'] ?? 'Unknown'}
🚙 Vehicle: ${widget.driverData['plate'] ?? 'Unknown'}
📋 Permit: ${widget.driverData['permit'] ?? 'Unknown'}
🕐 Started: ${DateTime.now().toString().substring(0, 16)}

If you don't hear from me within 2 hours, please check on me.

Sent automatically by QRide Safety App.''';
  }

  Future<void> _saveRideLog() async {
    try {
      // Get services at the beginning to avoid async gaps
      final authService = Provider.of<AuthService>(context, listen: false);
      final activityService = Provider.of<ActivityService>(
          context, listen: false);
      final currentUser = authService.currentUser;

      if (currentUser == null) {
        if (kDebugMode) {
          print('SafetyMode: Cannot save ride log - no current user');
        }
        return;
      }

      // 🔥 Enhanced: Use ProfileSyncHelper for consistent passenger name resolution
      final resolvedPassengerName = await ProfileSyncHelper
          .syncAndGetPassengerName(currentUser);

      if (kDebugMode) {
        print(
            'SafetyMode: Enhanced ride log with passenger: $resolvedPassengerName');
      }

      // Create enhanced ride log with resolved passenger name
      final rideLog = RideLog(
        id: DateTime
            .now()
            .millisecondsSinceEpoch
            .toString(),
        userId: currentUser.id,
        driverName: widget.driverData['name'] ?? 'Unknown Driver',
        plateNumber: widget.driverData['plate'] ?? 'Unknown',
        mtopNumber: widget.driverData['permit'] ?? 'Unknown',
        rideStartTime: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        messageSent: true,
        messageStatus: _selectedMode,
      );

      // Try to use ActivityService for comprehensive logging with enhanced syncing

      try {
        // Log comprehensive ride scan activity with resolved name
        final activityId = await activityService.addRideScanActivity(
          user: currentUser,
          rideLog: rideLog,
          alertMode: _selectedMode,
        );

        if (kDebugMode) {
          print('SafetyMode: ✅ COMPREHENSIVE LOGGING COMPLETED');
          print('  📱 Activity ID: $activityId');
          print('  👤 Passenger: $resolvedPassengerName');
          print('  🚗 Driver: ${widget.driverData['name']}');
          print('  🚙 Vehicle: ${widget.driverData['plate']} (${widget
              .driverData['permit']})');
          print('  📡 Alert Mode: $_selectedMode');
          print('  🔥 Profile synced to Firestore for admin monitoring');
        }
      } catch (activityError) {
        if (kDebugMode) {
          print('SafetyMode: ⚠️ ActivityService error: $activityError');
          print('SafetyMode: 📊 Ride data preserved locally:');
          print('  👤 Passenger: $resolvedPassengerName');
          print('  🚗 Driver: ${widget.driverData['name']}');
          print('  🚙 Vehicle: ${widget.driverData['plate']}');
        }

        // 🔥 Enhanced: Create a manual activity log as fallback
        await _createFallbackActivityLog(
            currentUser, resolvedPassengerName, rideLog);
      }
    } catch (e) {
      if (kDebugMode) {
        print('SafetyMode: ❌ Error saving ride log: $e');
      }
    }
  }

  /// Create a fallback activity log when ActivityService fails
  Future<void> _createFallbackActivityLog(User user, String passengerName,
      RideLog rideLog) async {
    try {
      // 🔥 Direct sync to Firestore for admin monitoring (bypass ActivityService)
      final firestore = FirebaseFirestore.instance;

      final fallbackActivityData = {
        'userId': user.firebaseUid ?? user.id,
        'passengerName': passengerName,
        'passengerEmail': user.email,
        'driverName': widget.driverData['name'] ?? 'Unknown Driver',
        'plateNumber': widget.driverData['plate'] ?? 'Unknown',
        'permitNumber': widget.driverData['permit'] ?? 'Unknown',
        'rideTime': FieldValue.serverTimestamp(),
        'alertMode': _selectedMode,
        'activityType': 'qr_scan',
        'status': 'completed',
        'source': 'fallback_direct_sync',
        'timestamp': FieldValue.serverTimestamp(),
        'messageSent': true,
        'messageStatus': _selectedMode,
      };

      // Save to global activities collection for admin monitoring
      await firestore
          .collection('global_activities')
          .add(fallbackActivityData);

      // Save to user's activities collection  
      await firestore
          .collection('users')
          .doc(user.firebaseUid ?? user.id)
          .collection('activities')
          .add(fallbackActivityData);

      // Save to ride history for web admin
      await firestore
          .collection('rideHistory')
          .add(fallbackActivityData);

      if (kDebugMode) {
        print('SafetyMode: ✅ Fallback activity log created successfully');
        print('  📊 Synced to Firestore for admin monitoring');
        print('  👤 Passenger: $passengerName');
      }
    } catch (e) {
      if (kDebugMode) {
        print('SafetyMode: ❌ Fallback activity log also failed: $e');
      }
    }
  }

  Future<void> _showResultDialog(bool success, String message) async {
    if (!mounted) return;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Determine if this is an SMS-related result
    bool isSMSResult = _selectedMode == 'sms' ||
        message.toLowerCase().contains('sms');

    // Determine the dialog type based on the message content
    bool isBalanceIssue = message.toLowerCase().contains('load balance') ||
        message.toLowerCase().contains('insufficient') ||
        message.toLowerCase().contains('promo');

    bool isNetworkIssue = message.toLowerCase().contains('network') ||
        message.toLowerCase().contains('signal');

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(
                  success
                      ? Icons.check_circle_rounded
                      : isBalanceIssue
                      ? Icons.account_balance_wallet_rounded
                      : isNetworkIssue
                      ? Icons.signal_wifi_off_rounded
                      : Icons.error_outline_rounded,
                  color: success
                      ? QRideColors.successLight
                      : isBalanceIssue
                      ? Colors.orange
                      : isNetworkIssue
                      ? Colors.blue
                      : colorScheme.error,
                  size: 28,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                success
                    ? '✅ SMS Sent Successfully!'
                    : isBalanceIssue
                    ? '💰 Load Balance Issue'
                    : isNetworkIssue
                    ? '📶 Network Issue'
                    : '❌ SMS Failed',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: success ? QRideColors.successLight : null,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main message
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: success
                      ? Colors.green.withOpacity(0.1)
                      : isBalanceIssue
                      ? Colors.orange.withOpacity(0.1)
                      : isNetworkIssue
                      ? Colors.blue.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: success
                        ? Colors.green.withOpacity(0.3)
                        : isBalanceIssue
                        ? Colors.orange.withOpacity(0.3)
                        : isNetworkIssue
                        ? Colors.blue.withOpacity(0.3)
                        : Colors.red.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: success
                        ? Colors.green.shade800
                        : isBalanceIssue
                        ? Colors.orange.shade800
                        : isNetworkIssue
                        ? Colors.blue.shade800
                        : Colors.red.shade800,
                  ),
                ),
              ),

              SizedBox(height: 16),

              // Emergency contact info (always show for SMS)
              if (isSMSResult) ...[
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.contact_emergency_rounded,
                          color: colorScheme.primary, size: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Emergency Contact',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Consumer<AuthService>(
                              builder: (context, authService, child) {
                                final contact = authService.currentUser
                                    ?.emergencyContact ?? 'Not set';
                                return Text(
                                  contact,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12),
              ],

              // Additional guidance based on result type
              if (!success) ...[
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.lightbulb_outline_rounded,
                              color: Colors.blue, size: 16),
                          SizedBox(width: 8),
                          Text(
                            isBalanceIssue
                                ? 'How to Fix Load Balance Issues'
                                : isNetworkIssue
                                ? 'How to Fix Network Issues'
                                : 'What You Can Do',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        isBalanceIssue
                            ? '• Load your account at any retailer\n'
                            '• Activate UNLI TEXT promo\n'
                            '• Use GCash, PayMaya, or banking apps\n'
                            '• Check with Globe/Smart/TNT/DITO'
                            : isNetworkIssue
                            ? '• Move to an area with better signal\n'
                            '• Check if mobile data is enabled\n'
                            '• Restart your phone\n'
                            '• Try again in a few minutes'
                            : '• Check your emergency contact number\n'
                            '• Verify SMS permissions in Settings\n'
                            '• Try restarting the app\n'
                            '• Contact support if issue persists',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.blue.shade700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12),
              ],

              // Ride tracking status (always show)
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: QRideColors.successLight.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: QRideColors.successLight.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.my_location_rounded,
                        color: QRideColors.successLight, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🔒 You Are Being Tracked',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: QRideColors.successLight,
                            ),
                          ),
                          Text(
                            'Your ride is logged and being monitored for safety, regardless of SMS status.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: QRideColors.successLight.withOpacity(0.8),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          // Back to Dashboard button (primary action)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop(); // Close dialog
                Navigator.of(context).pop(true); // Return to QR scanner
                // Navigate back to dashboard
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/dashboard',
                      (route) => false,
                );
              },
              icon: Icon(
                  Icons.dashboard_rounded, color: Colors.white, size: 18),
              label: Text(
                'Back to Dashboard',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          SizedBox(height: 8),

          // Secondary action based on success/failure
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop(); // Close dialog
                if (!success && isBalanceIssue) {
                  // Navigate to emergency contacts to check balance
                  Navigator.of(context).pushNamed('/emergency-contacts');
                } else if (!success) {
                  // Try again
                  setState(() {
                    _selectedMode = 'sms';
                  });
                } else {
                  // View ride history
                  Navigator.of(context).pushNamed('/ride-history');
                }
              },
              icon: Icon(
                !success && isBalanceIssue
                    ? Icons.account_balance_wallet_rounded
                    : !success
                    ? Icons.refresh_rounded
                    : Icons.history_rounded,
                size: 18,
              ),
              label: Text(
                !success && isBalanceIssue
                    ? 'Check Balance Status'
                    : !success
                    ? 'Try Again'
                    : 'View Ride History',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.primary,
                side: BorderSide(color: colorScheme.primary),
                padding: EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}