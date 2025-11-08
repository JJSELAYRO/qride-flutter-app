import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api/social_service.dart';
import '../../models/profile.dart';
import '../../theme/qride_theme.dart';
import '../../utils/size_config.dart';

/// 🔥 Friend Profile Screen - Centralized Add Friend System
/// Shows scanned user profile with "Add Friend" button
/// Implements: User A scans User B → shows profile → tap "Add Friend" → centralized Firestore
class FriendProfileScreen extends StatefulWidget {
  final Profile scannedProfile;
  final String? qrData;

  const FriendProfileScreen({
    super.key,
    required this.scannedProfile,
    this.qrData,
  });

  @override
  State<FriendProfileScreen> createState() => _FriendProfileScreenState();
}

class _FriendProfileScreenState extends State<FriendProfileScreen> {
  bool _isLoading = false;
  String? _statusMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: ShaderMask(
          shaderCallback: (bounds) =>
              LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.secondary,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(bounds),
          child: Text(
            'User Profile',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(SizeConfig.wp(4)),
        child: Column(
          children: [
            // Profile Card - Centralized Design
            _buildProfileCard(theme, colorScheme),

            SizedBox(height: SizeConfig.hp(3)),

            // Add Friend Button - Centralized Action
            _buildAddFriendButton(theme, colorScheme),

            if (_statusMessage != null) ...[
              SizedBox(height: SizeConfig.hp(2)),
              _buildStatusMessage(theme, colorScheme),
            ],

            SizedBox(height: SizeConfig.hp(3)),

            // Real Friend-to-Friend Info
            _buildCentralizedInfo(theme, colorScheme),
          ],
        ),
      ),
    );
  }

  /// Profile Card matching your centralized design concept
  Widget _buildProfileCard(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(SizeConfig.wp(6)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary.withOpacity(0.06),
            colorScheme.secondary.withOpacity(0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Avatar
          Container(
            width: SizeConfig.wp(24),
            height: SizeConfig.wp(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.secondary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: widget.scannedProfile.photoUrl != null
                ? ClipOval(
              child: Image.network(
                widget.scannedProfile.photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildAvatarFallback(),
              ),
            )
                : _buildAvatarFallback(),
          ),

          SizedBox(height: SizeConfig.hp(2)),

          // Display Name
          Text(
            widget.scannedProfile.displayName,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: SizeConfig.hp(1)),

          // Username (if available)
          if (widget.scannedProfile.username != null)
            Text(
              '@${widget.scannedProfile.username}',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.secondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),

          SizedBox(height: SizeConfig.hp(1.5)),

          // Email
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: SizeConfig.wp(4),
              vertical: SizeConfig.hp(1),
            ),
            decoration: BoxDecoration(
              color: colorScheme.surfaceVariant.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.scannedProfile.email,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          // Bio (if available)
          if (widget.scannedProfile.bio != null &&
              widget.scannedProfile.bio!.isNotEmpty) ...[
            SizedBox(height: SizeConfig.hp(2)),
            Text(
              widget.scannedProfile.bio!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withOpacity(0.8),
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  /// Avatar fallback with initials
  Widget _buildAvatarFallback() {
    return Center(
      child: Text(
        widget.scannedProfile.initials,
        style: TextStyle(
          fontSize: SizeConfig.wp(8),
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  /// Add Friend Button - Centralized System
  Widget _buildAddFriendButton(ThemeData theme, ColorScheme colorScheme) {
    return SizedBox(
      width: double.infinity,
      height: SizeConfig.hp(7),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _sendFriendRequest,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 5,
          shadowColor: theme.colorScheme.primary.withOpacity(0.3),
        ),
        child: _isLoading
            ? SizedBox(
          width: SizeConfig.wp(6),
          height: SizeConfig.wp(6),
          child: const CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_add,
              size: SizeConfig.wp(6),
            ),
            SizedBox(width: SizeConfig.wp(2)),
            Text(
              'Add Friend',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: SizeConfig.wp(4.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Status Message Display
  Widget _buildStatusMessage(ThemeData theme, ColorScheme colorScheme) {
    final isSuccess = _statusMessage!.contains('success') ||
        _statusMessage!.contains('sent');

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(SizeConfig.wp(4)),
      decoration: BoxDecoration(
        color: isSuccess
            ? Colors.green.withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSuccess ? Colors.green : Colors.orange,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isSuccess ? Icons.check_circle : Icons.info,
            color: isSuccess ? Colors.green : Colors.orange,
            size: SizeConfig.wp(5),
          ),
          SizedBox(width: SizeConfig.wp(3)),
          Expanded(
            child: Text(
              _statusMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isSuccess ? Colors.green[700] : Colors.orange[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Centralized System Information
  Widget _buildCentralizedInfo(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(SizeConfig.wp(4)),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud_sync,
                color: theme.colorScheme.primary,
                size: SizeConfig.wp(5),
              ),
              SizedBox(width: SizeConfig.wp(2)),
              Text(
                'Centralized Friend System',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),

          SizedBox(height: SizeConfig.hp(1.5)),

          Text(
            '• Friend request syncs across all devices\n'
                '• Real-time notifications via Firestore\n'
                '• Works with 30, 100, or 1,000+ users\n'
                '• No need to be on same network',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withOpacity(0.7),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Send Friend Request - Centralized Implementation
  Future<void> _sendFriendRequest() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    try {
      final socialService = Provider.of<SocialService>(context, listen: false);

      // Use QR data if available, otherwise use profile data
      final result = widget.qrData != null
          ? await socialService.sendFriendRequest(widget.qrData!)
          : await socialService.sendFriendRequestToCentralized(
        targetUserUid: widget.scannedProfile.firebaseUid,
        targetDisplayName: widget.scannedProfile.displayName,
        targetEmail: widget.scannedProfile.email,
        targetUsername: widget.scannedProfile.username,
        message: 'Hi! I\'d like to add you as a friend.',
      );

      setState(() {
        _statusMessage = result.message;
        _isLoading = false;
      });

      // Show success dialog for better UX
      if (result.success) {
        _showSuccessDialog();
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  /// Success Dialog
  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) =>
          Dialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24)),
            elevation: 8,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Success icon
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.green,
                          Colors.green.withOpacity(0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),

              // Title
              Text(
                'Friend Request Sent!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: QRideTheme.darkGray,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Message
              Text(
                '${widget.scannedProfile
                    .displayName} will receive your friend request in real-time. They can accept or decline it from their app.',
                style: TextStyle(
                  fontSize: 16,
                  color: QRideTheme.mediumGray,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Action button
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [
                          Theme
                              .of(context)
                              .colorScheme
                              .primary,
                          Theme
                              .of(context)
                              .colorScheme
                              .secondary,
                        ]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Theme
                            .of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop(); // Close dialog
                      Navigator.of(context).pop(); // Return to previous screen
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'OK',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}