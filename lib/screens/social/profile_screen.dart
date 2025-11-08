import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

import '../../api/auth_service.dart';
import '../../api/social_service.dart';
import '../../models/profile.dart';
import '../../theme/color_schemes.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = false;
  bool _isEditing = false;
  bool _isUploading = false;

  /// 🔥 NEW: Safe SnackBar helper to prevent off-screen presentation errors
  void _showSafeSnackBar(String message, {bool isSuccess = true}) {
    if (!mounted) return;

    // Use context immediately and synchronously
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isSuccess
            ? QRideColors.successLight
            : Theme
            .of(context)
            .colorScheme
            .error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Shows a modal displaying user's QR code for easy sharing
  void _showMyQRCode() {
    final socialService = Provider.of<SocialService>(context, listen: false);
    final profile = socialService.currentProfile;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (profile == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.13),
                    blurRadius: 18,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(28),
              child: SingleChildScrollView(
                controller: scrollController,
                child: Column(
                  children: [
                    Container(
                      width: 50,
                      height: 6,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: colorScheme.onSurface.withOpacity(0.13),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          color: colorScheme.primary,
                          size: 26,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'My QR Code',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Friends can scan this QR to send you a friend request or view your profile',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: colorScheme.outline.withOpacity(0.20),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: QrImageView(
                        data: profile.qrCodeData,
                        version: QrVersions.auto,
                        size: 210,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SelectableText(
                      profile.displayName,
                      style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    if (profile.bio != null && profile.bio!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        profile.bio!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Close'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          foregroundColor: colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(color: colorScheme.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Build responsive profile image with proper fallback - NO OVERFLOW ISSUES
  Widget _buildResponsiveProfileImage(Profile profile,
      ColorScheme colorScheme) {
    if (profile.photoUrl != null && profile.photoUrl!.isNotEmpty) {
      final photoUrl = profile.photoUrl!;

      // Handle local file paths
      if (photoUrl.startsWith('/') || photoUrl.startsWith('file://')) {
        final filePath = photoUrl.startsWith('file://')
            ? photoUrl.substring(7)
            : photoUrl;
        final file = File(filePath);

        // Check if file exists offline
        if (file.existsSync()) {
          return Image.file(
            file,
            width: 120,
            height: 120,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _buildInitialsContainer(profile, colorScheme);
            },
          );
        }
      }

      // Handle network URLs
      return Image.network(
        photoUrl,
        width: 120,
        height: 120,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: colorScheme.surfaceVariant,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                    loadingProgress.expectedTotalBytes!
                    : null,
                valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildInitialsContainer(profile, colorScheme);
        },
      );
    }

    // Default to initials if no photo
    return _buildInitialsContainer(profile, colorScheme);
  }

  /// Build initials container with proper styling - RESPONSIVE
  Widget _buildInitialsContainer(Profile profile, ColorScheme colorScheme) {
    return Container(
      width: 120,
      height: 120,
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
          profile.initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  /// Initialize data and ensure social profile exists
  Future<void> _initializeData() async {
    final currentContext = context;
    final authService = Provider.of<AuthService>(currentContext, listen: false);
    final socialService = Provider.of<SocialService>(
        currentContext, listen: false);

    // 🔥 NEW: Ensure user has social profile when accessing profile screen
    await _ensureSocialProfileExists(authService, socialService);

    // Load initial profile form data after attempting profile creation
    if (mounted) {
      _loadProfileData();
    }
  }

  /// 🔥 NEW: Ensure user has a social profile
  Future<void> _ensureSocialProfileExists(AuthService authService,
      SocialService socialService) async {
    try {
      final currentUser = authService.currentUser;
      if (currentUser == null) return;

      // Initialize SocialService if needed with timeout
      if (!socialService.isInitialized) {
        debugPrint(
            '🔧 ProfileScreen: SocialService not initialized, initializing with timeout...');

        // Add timeout to prevent blocking the UI
        await socialService.initialize().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            debugPrint(
                '⏰ ProfileScreen: SocialService initialization timed out, continuing anyway...');
          },
        );
      }

      // Check if user already has a social profile
      if (socialService.currentProfile != null) {
        debugPrint('✅ ProfileScreen: User already has social profile');
        return;
      }

      if (kDebugMode) {
        print(
            'ProfileScreen: User missing social profile, creating automatically...');
      }

      // Create social profile automatically with timeout
      try {
        final profileCreationFuture = socialService.createProfile(
          displayName: currentUser.displayName ?? 'QRide User',
          email: currentUser.email,
          phoneNumber: currentUser.phoneNumber ?? '',
          emergencyContact: currentUser.emergencyContact ?? '',
          bio: 'Ready to connect safely on QRide!',
          isPublic: true,
        );

        final result = await profileCreationFuture.timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            debugPrint('⏰ ProfileScreen: Profile creation timed out');
            return SocialResult.failure(
                'Profile creation timed out - please try again later');
          },
        );

        if (result.success) {
          if (kDebugMode) {
            print('ProfileScreen: ✅ Social profile created automatically');
          }
          // Trigger rebuild to show the new profile
          if (mounted) {
            setState(() {});
          }
        } else {
          if (kDebugMode) {
            print('ProfileScreen: ⚠️ Social profile creation failed: ${result
                .message}');
          }
          // Don't block the UI - user can still use the app
        }
      } catch (e) {
        if (kDebugMode) {
          print('ProfileScreen: ⚠️ Error during profile creation: $e');
        }
        // Don't block the UI - user can still use the app
      }
    } catch (e) {
      if (kDebugMode) {
        print('ProfileScreen: ⚠️ Error ensuring social profile: $e');
      }
      // Don't block the UI - user can still access profile screen
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    _emergencyContactController.dispose();
    super.dispose();
  }

  void _loadProfileData() {
    if (!mounted) return;

    final currentContext = context;
    final socialService = Provider.of<SocialService>(
        currentContext, listen: false);
    final authService = Provider.of<AuthService>(currentContext, listen: false);

    final profile = socialService.currentProfile;
    if (profile != null) {
      _displayNameController.text = profile.displayName;
      _bioController.text = profile.bio ?? '';
      // 🔥 IMPROVED: Use profile data first, then fallback to AuthService data
      _phoneController.text = profile.phoneNumber?.isNotEmpty == true
          ? profile.phoneNumber!
          : authService.currentUser?.phoneNumber ?? '';
      _emergencyContactController.text =
      profile.emergencyContact?.isNotEmpty == true
          ? profile.emergencyContact!
          : authService.currentUser?.emergencyContact ?? '';
    } else {
      // Pre-fill with auth service data
      _displayNameController.text = authService.currentUser?.displayName ?? '';
      _phoneController.text = authService.currentUser?.phoneNumber ?? '';
      _emergencyContactController.text =
          authService.currentUser?.emergencyContact ?? '';
    }
  }

  /// Handles profile picture upload from gallery or camera
  Future<void> _uploadProfilePicture() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose Profile Picture',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Camera Option
                _buildImageSourceOption(
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  onTap: () => _pickImage(ImageSource.camera),
                ),
                // Gallery Option
                _buildImageSourceOption(
                  icon: Icons.photo_library_rounded,
                  label: 'Gallery',
                  onTap: () => _pickImage(ImageSource.gallery),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds individual image source option
  Widget _buildImageSourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        InkWell(
          onTap: () {
            Navigator.pop(context);
            onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colorScheme.primaryContainer.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Icon(
              icon,
              size: 40,
              color: colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  /// Picks image from specified source and uploads it
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (image != null) {
        if (!mounted) return;

        setState(() {
          _isUploading = true;
        });

        if (!mounted) return;

        final socialService = Provider.of<SocialService>(
            context, listen: false);
        final result = await socialService.uploadProfilePicture(image.path);

        if (!mounted) return;

        setState(() {
          _isUploading = false;
        });

        if (!mounted) return;

        _showSafeSnackBar(
          result.success
              ? 'Profile picture updated successfully'
              : 'Failed to upload profile picture',
          isSuccess: result.success,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });

        _showSafeSnackBar(
          'Error: ${e.toString()}',
          isSuccess: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Modern Header matching QRScanScreen
            _buildModernHeader(context, theme, colorScheme),

            Expanded(
              child: Consumer2<SocialService, AuthService>(
                builder: (context, socialService, authService, child) {
                  final profile = socialService.currentProfile;

                  if (profile == null) {
                    return _buildCreateProfileView(theme, colorScheme, authService);
                  }

                  return _buildProfileView(theme, colorScheme, profile);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds modern header matching QRScanScreen
  Widget _buildModernHeader(BuildContext context, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      color: colorScheme.surface,
      child: Padding(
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
                shaderCallback: (bounds) =>
                    LinearGradient(
                      colors: QRideColors.primaryGradient,
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ).createShader(bounds),
                child: Text(
                  'My Profile',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
              ),
            ),

            // Edit/Save Button
            Consumer<SocialService>(
              builder: (context, socialService, child) {
                if (socialService.currentProfile != null) {
                  return Container(
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.primaryContainer.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      onPressed: _isEditing ? _saveProfile : _toggleEditing,
                      icon: Icon(
                        _isEditing ? Icons.save_rounded : Icons.edit_rounded,
                        color: colorScheme.onPrimaryContainer,
                        size: 20,
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateProfileView(ThemeData theme, ColorScheme colorScheme, AuthService authService) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Welcome Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: QRideColors.primaryGradient[0].withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: colorScheme.onPrimary.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_add_rounded,
                    size: 40,
                    color: colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Create Your Social Profile',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Connect with other QRide users safely and securely',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimary.withOpacity(0.9),
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Profile Form
          Form(
            key: _formKey,
            child: Column(
              children: [
                _buildTextField(
                  controller: _displayNameController,
                  label: 'Display Name',
                  icon: Icons.person_rounded,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Display name is required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildTextField(
                  controller: _bioController,
                  label: 'Bio (Required for LGU Profile)',
                  icon: Icons.info_rounded,
                  maxLines: 3,
                  maxLength: 150,
                  validator: (value) {
                    if (value == null || value
                        .trim()
                        .isEmpty) {
                      return 'Bio is required for LGU community profile';
                    }
                    if (value
                        .trim()
                        .length < 10) {
                      return 'Please provide at least 10 characters for your bio';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  icon: Icons.phone_rounded,
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 20),

                _buildTextField(
                  controller: _emergencyContactController,
                  label: 'Emergency Contact',
                  icon: Icons.emergency_rounded,
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 32),

                // Create Profile Button
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: QRideColors.primaryGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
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
                    onPressed: _isLoading ? null : _createProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.all(20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isLoading)
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        else
                          Icon(Icons.person_add_alt_1_rounded),
                        const SizedBox(width: 12),
                        Text(
                          _isLoading ? 'Creating Profile...' : 'Create Profile',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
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

  Widget _buildProfileView(ThemeData theme, ColorScheme colorScheme, Profile profile) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Profile Header
          _buildProfileHeader(theme, colorScheme, profile),

          const SizedBox(height: 32),

          // QR Code Section
          _buildQRCodeSection(theme, colorScheme, profile),

          const SizedBox(height: 32),

          // QR Code sharing section after the profile stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.qr_code,
                        color: colorScheme.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'QR Code',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Share your QR code with friends to connect instantly',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _showMyQRCode(),
                      icon: const Icon(Icons.qr_code_2),
                      label: const Text('Show My QR Code'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Profile Details
          _buildProfileDetails(theme, colorScheme, profile),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(ThemeData theme, ColorScheme colorScheme, Profile profile) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Profile Avatar with edit functionality - RESPONSIVE FOR ALL PHONES
          Stack(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.primary,
                    width: 4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _isUploading
                    ? Container(
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        colorScheme.primary,
                      ),
                    ),
                  ),
                )
                    : ClipOval(
                  child: _buildResponsiveProfileImage(profile, colorScheme),
                ),
              ),

              // Edit Photo Button - FIXED POSITIONING FOR ALL SCREEN SIZES
              if (_isEditing)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colorScheme.background,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      onPressed: _isUploading ? null : _uploadProfilePicture,
                      icon: Icon(
                        Icons.camera_alt_rounded,
                        color: colorScheme.onPrimary,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 20),

          // User Name - RESPONSIVE TEXT SIZING
          Text(
            profile.displayName,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),

          // Bio Section - RESPONSIVE AND SCROLLABLE
          if (profile.bio != null && profile.bio!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              constraints: const BoxConstraints(maxHeight: 80),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: SingleChildScrollView(
                child: Text(
                  profile.bio!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Verified Badge - RESPONSIVE SIZE
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: QRideColors.successLight.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: QRideColors.successLight.withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  size: 16,
                  color: QRideColors.successLight,
                ),
                const SizedBox(width: 8),
                Text(
                  'Verified QRide User',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: QRideColors.successLight,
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

  Widget _buildQRCodeSection(ThemeData theme, ColorScheme colorScheme, Profile profile) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.qr_code_2_rounded,
                  color: colorScheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Your QR Code',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colorScheme.outline.withOpacity(0.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: QrImageView(
              data: profile.qrCodeData,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
            ),
          ),

          const SizedBox(height: 16),

          Text(
            'Share this QR code with other passengers to connect',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileDetails(ThemeData theme, ColorScheme colorScheme, Profile profile) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.info_rounded,
                  color: colorScheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Profile Details',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          if (_isEditing) ...[
            Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildTextField(
                    controller: _displayNameController,
                    label: 'Display Name',
                    icon: Icons.person_rounded,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _bioController,
                    label: 'Bio (Required for LGU Profile)',
                    icon: Icons.info_rounded,
                    maxLines: 3,
                    maxLength: 150,
                    validator: (value) {
                      if (value == null || value
                          .trim()
                          .isEmpty) {
                        return 'Bio is required for LGU community profile';
                      }
                      if (value
                          .trim()
                          .length < 10) {
                        return 'Please provide at least 10 characters for your bio';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _phoneController,
                    label: 'Phone Number',
                    icon: Icons.phone_rounded,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _emergencyContactController,
                    label: 'Emergency Contact',
                    icon: Icons.emergency_rounded,
                  ),
                ],
              ),
            ),
          ] else
            ...[
              _buildDetailRow(theme, colorScheme, Icons.email_rounded, 'Email', profile.email),
              if (profile.phoneNumber != null && profile.phoneNumber!.isNotEmpty)
                _buildDetailRow(theme, colorScheme, Icons.phone_rounded, 'Phone', profile.phoneNumber!),
              if (profile.emergencyContact != null && profile.emergencyContact!.isNotEmpty)
                _buildDetailRow(theme, colorScheme, Icons.emergency_rounded, 'Emergency Contact', profile.emergencyContact!),
            ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(ThemeData theme, ColorScheme colorScheme, IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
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


  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int? maxLines,
    int? maxLength,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines ?? 1,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: colorScheme.outline.withOpacity(0.3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: colorScheme.outline.withOpacity(0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: 2,
          ),
        ),
        filled: true,
        fillColor: colorScheme.surfaceVariant.withOpacity(0.3),
      ),
    );
  }

  void _toggleEditing() {
    setState(() {
      _isEditing = !_isEditing;
    });
  }

  Future<void> _createProfile() async {
    if (!_formKey.currentState!.validate()) return;

    // Capture context and mounted state before any async operations
    final currentContext = context;
    final isMounted = mounted;

    setState(() {
      _isLoading = true;
    });

    try {
      if (!isMounted) return;

      final socialService = Provider.of<SocialService>(
          currentContext, listen: false);
      final authService = Provider.of<AuthService>(
          currentContext, listen: false);

      // 🔥 FIX: Preserve existing phone number and emergency contact from AuthService if fields are empty
      final newPhoneNumber = _phoneController.text.trim();
      final newEmergencyContact = _emergencyContactController.text.trim();

      // Use existing data from AuthService if form fields are empty
      final finalPhoneNumber = newPhoneNumber.isNotEmpty
          ? newPhoneNumber
          : authService.currentUser?.phoneNumber;
      final finalEmergencyContact = newEmergencyContact.isNotEmpty
          ? newEmergencyContact
          : authService.currentUser?.emergencyContact;

      // Make bio field strictly required for LGU compliance
      final result = await socialService.createProfile(
        displayName: _displayNameController.text.trim(),
        email: authService.currentUser!.email,
        bio: _bioController.text.trim(),
        phoneNumber: finalPhoneNumber,
        emergencyContact: finalEmergencyContact,
      );

      if (mounted) {
        _showSafeSnackBar(result.message, isSuccess: result.success);
      }
    } catch (e) {
      if (mounted) {
        _showSafeSnackBar(
            'Error creating profile: $e', isSuccess: false);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    // Capture context before async operations
    final currentContext = context;

    setState(() {
      _isLoading = true;
    });

    try {
      final socialService = Provider.of<SocialService>(
          currentContext, listen: false);
      final currentProfile = socialService.currentProfile!;

      // 🔥 FIX: Preserve existing phone number and emergency contact if fields are empty
      final newPhoneNumber = _phoneController.text.trim();
      final newEmergencyContact = _emergencyContactController.text.trim();

      final updatedProfile = currentProfile.copyWith(
        displayName: _displayNameController.text.trim(),
        bio: _bioController.text.trim(),
        // 🔥 CRITICAL FIX: Only update phone number if new value is provided, otherwise keep existing
        phoneNumber: newPhoneNumber.isNotEmpty ? newPhoneNumber : currentProfile
            .phoneNumber,
        // 🔥 CRITICAL FIX: Only update emergency contact if new value is provided, otherwise keep existing
        emergencyContact: newEmergencyContact.isNotEmpty
            ? newEmergencyContact
            : currentProfile.emergencyContact,
        updatedAt: DateTime.now(),
      );

      final result = await socialService.updateProfile(updatedProfile);

      if (!mounted) return;

      if (result.success) {
        _toggleEditing();
        // 🔥 FIXED: Always show profile saved success message
        _showSafeSnackBar('✅ Profile saved successfully!', isSuccess: true);
      } else {
        _showSafeSnackBar(result.message, isSuccess: result.success);
      }
    } catch (e) {
      if (mounted) {
        _showSafeSnackBar(
            'Error updating profile: $e', isSuccess: false);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}