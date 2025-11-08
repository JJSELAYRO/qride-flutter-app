import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../api/auth_service.dart';
import '../../api/social_service.dart';
import '../../models/profile.dart';
import '../../theme/qride_theme.dart';
import '../../services/firestore_service.dart';

class EnhancedAddFriendScreen extends StatefulWidget {
  const EnhancedAddFriendScreen({super.key});

  @override
  State<EnhancedAddFriendScreen> createState() =>
      _EnhancedAddFriendScreenState();
}

class _EnhancedAddFriendScreenState extends State<EnhancedAddFriendScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  MobileScannerController? qrController;

  final TextEditingController _uniqueIdController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();

  Profile? _searchResult;
  bool _isSearching = false;
  String? _searchError;

  bool _isProcessingQR = false;
  String? _lastScannedQR;
  DateTime? _lastScanTime;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    qrController?.dispose();
    _uniqueIdController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery
        .of(context)
        .size;
    final isSmallScreen = screenSize.width < 380;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        title: const Text('Add Friend'),
        backgroundColor: QRideColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: Icon(Icons.qr_code_scanner, size: isSmallScreen ? 18 : 22),
              text: 'QR Scan',
            ),
            Tab(
              icon: Icon(Icons.tag, size: isSmallScreen ? 18 : 22),
              text: 'Unique ID',
            ),
            Tab(
              icon: Icon(Icons.email, size: isSmallScreen ? 18 : 22),
              text: 'Email',
            ),
            Tab(
              icon: Icon(Icons.person, size: isSmallScreen ? 18 : 22),
              text: 'Username',
            ),
          ],
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: TextStyle(fontSize: isSmallScreen ? 11 : 14),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildQRScannerTab(context, theme, isSmallScreen),
          _buildUniqueIdSearchTab(context, theme, isSmallScreen),
          _buildEmailSearchTab(context, theme, isSmallScreen),
          _buildUsernameSearchTab(context, theme, isSmallScreen),
        ],
      ),
    );
  }

  Widget _buildQRScannerTab(BuildContext context, ThemeData theme,
      bool isSmallScreen) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
          color: QRideColors.primaryBlue.withOpacity(0.1),
          child: Column(
            children: [
              Icon(
                Icons.qr_code_scanner,
                size: isSmallScreen ? 32 : 40,
                color: QRideColors.primaryBlue,
              ),
              SizedBox(height: isSmallScreen ? 8 : 12),
              Text(
                'Scan Friend\'s QR Code',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: QRideColors.primaryBlue,
                  fontSize: isSmallScreen ? 16 : 18,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Point your camera at your friend\'s QR code to send a friend request instantly',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: isSmallScreen ? 12 : 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: EdgeInsets.all(isSmallScreen ? 16 : 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: QRideColors.primaryBlue,
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: MobileScanner(
                controller: qrController ??= MobileScannerController(
                  formats: [BarcodeFormat.qrCode],
                ),
                fit: BoxFit.contain,
                onDetect: _onBarcodeDetect,
              ),
            ),
          ),
        ),
        if (_isProcessingQR)
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: QRideColors.primaryBlue),
                SizedBox(width: 16),
                Text(
                  'Processing QR code...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: QRideColors.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
          child: ElevatedButton.icon(
            onPressed: () async {
              try {
                await qrController?.toggleTorch();
              } catch (e) {
                debugPrint('Error toggling torch: $e');
              }
            },
            icon: const Icon(Icons.flash_on),
            label: const Text('Toggle Flash'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              foregroundColor: theme.colorScheme.onSurface,
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 20 : 24,
                vertical: isSmallScreen ? 12 : 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUniqueIdSearchTab(BuildContext context, ThemeData theme,
      bool isSmallScreen) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchInstructions(
            theme: theme,
            isSmallScreen: isSmallScreen,
            icon: Icons.tag,
            title: 'Search by Unique ID',
            description: 'Enter your friend\'s unique Firebase UID to find and add them',
            example: 'Example: kJ2n9mK4j5L8p7Q1r6T3',
          ),
          SizedBox(height: isSmallScreen ? 20 : 24),
          _buildSearchInput(
            controller: _uniqueIdController,
            theme: theme,
            isSmallScreen: isSmallScreen,
            hintText: 'Enter Unique ID (Firebase UID)',
            icon: Icons.tag,
            onSearch: () => _searchByUniqueId(),
          ),
          SizedBox(height: isSmallScreen ? 16 : 20),
          if (_searchResult != null) _buildSearchResult(theme, isSmallScreen),
          if (_searchError != null) _buildSearchError(theme, isSmallScreen),
        ],
      ),
    );
  }

  Widget _buildEmailSearchTab(BuildContext context, ThemeData theme,
      bool isSmallScreen) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchInstructions(
            theme: theme,
            isSmallScreen: isSmallScreen,
            icon: Icons.email,
            title: 'Search by Email',
            description: 'Enter your friend\'s email address to find them',
            example: 'Example: friend@gmail.com',
          ),
          SizedBox(height: isSmallScreen ? 20 : 24),
          _buildSearchInput(
            controller: _emailController,
            theme: theme,
            isSmallScreen: isSmallScreen,
            hintText: 'Enter email address',
            icon: Icons.email,
            keyboardType: TextInputType.emailAddress,
            onSearch: () => _searchByEmail(),
          ),
          SizedBox(height: isSmallScreen ? 16 : 20),
          if (_searchResult != null) _buildSearchResult(theme, isSmallScreen),
          if (_searchError != null) _buildSearchError(theme, isSmallScreen),
        ],
      ),
    );
  }

  Widget _buildUsernameSearchTab(BuildContext context, ThemeData theme,
      bool isSmallScreen) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchInstructions(
            theme: theme,
            isSmallScreen: isSmallScreen,
            icon: Icons.person,
            title: 'Search by Username',
            description: 'Enter your friend\'s username to find them',
            example: 'Example: @maria_santos',
          ),
          SizedBox(height: isSmallScreen ? 20 : 24),
          _buildSearchInput(
            controller: _usernameController,
            theme: theme,
            isSmallScreen: isSmallScreen,
            hintText: 'Enter username (with or without @)',
            icon: Icons.person,
            onSearch: () => _searchByUsername(),
          ),
          SizedBox(height: isSmallScreen ? 16 : 20),
          if (_searchResult != null) _buildSearchResult(theme, isSmallScreen),
          if (_searchError != null) _buildSearchError(theme, isSmallScreen),
        ],
      ),
    );
  }

  Widget _buildSearchInstructions({
    required ThemeData theme,
    required bool isSmallScreen,
    required IconData icon,
    required String title,
    required String description,
    required String example,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      decoration: BoxDecoration(
        color: QRideColors.primaryBlue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: QRideColors.primaryBlue.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: isSmallScreen ? 32 : 40,
            color: QRideColors.primaryBlue,
          ),
          SizedBox(height: isSmallScreen ? 8 : 12),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: QRideColors.primaryBlue,
              fontSize: isSmallScreen ? 16 : 18,
            ),
          ),
          SizedBox(height: 4),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: isSmallScreen ? 12 : 14,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              example,
              style: theme.textTheme.bodySmall?.copyWith(
                color: QRideColors.primaryBlue,
                fontWeight: FontWeight.w500,
                fontSize: isSmallScreen ? 11 : 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchInput({
    required TextEditingController controller,
    required ThemeData theme,
    required bool isSmallScreen,
    required String hintText,
    required IconData icon,
    TextInputType? keyboardType,
    required VoidCallback onSearch,
  }) {
    return Column(
      children: [
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: isSmallScreen ? 14 : 16,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(icon, color: QRideColors.primaryBlue),
            suffixIcon: IconButton(
              onPressed: onSearch,
              icon: Icon(
                _isSearching ? Icons.hourglass_empty : Icons.search,
                color: QRideColors.primaryBlue,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.colorScheme.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: QRideColors.primaryBlue, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 12 : 16,
              vertical: isSmallScreen ? 12 : 16,
            ),
          ),
          onSubmitted: (_) => onSearch(),
        ),
        SizedBox(height: isSmallScreen ? 12 : 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isSearching ? null : onSearch,
            icon: Icon(_isSearching ? Icons.hourglass_empty : Icons.search),
            label: Text(_isSearching ? 'Searching...' : 'Search Friend'),
            style: ElevatedButton.styleFrom(
              backgroundColor: QRideColors.primaryBlue,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                vertical: isSmallScreen ? 12 : 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResult(ThemeData theme, bool isSmallScreen) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: isSmallScreen ? 24 : 30,
                  backgroundColor: QRideColors.primaryBlue,
                  child: Text(
                    _searchResult!.initials,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: isSmallScreen ? 14 : 18,
                    ),
                  ),
                ),
                SizedBox(width: isSmallScreen ? 12 : 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _searchResult!.displayName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: isSmallScreen ? 16 : 18,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        _searchResult!.email,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: isSmallScreen ? 12 : 14,
                        ),
                      ),
                      if (_searchResult!.username != null) ...[
                        SizedBox(height: 2),
                        Text(
                          '@${_searchResult!.username}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: QRideColors.primaryBlue,
                            fontWeight: FontWeight.w500,
                            fontSize: isSmallScreen ? 12 : 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (_searchResult!.bio != null) ...[
              SizedBox(height: isSmallScreen ? 12 : 16),
              Text(
                _searchResult!.bio!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: isSmallScreen ? 13 : 15,
                ),
              ),
            ],
            SizedBox(height: isSmallScreen ? 16 : 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _sendFriendRequest(),
                icon: const Icon(Icons.person_add),
                label: const Text('Send Friend Request'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: QRideColors.success,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    vertical: isSmallScreen ? 12 : 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchError(ThemeData theme, bool isSmallScreen) {
    return Card(
      elevation: 4,
      color: theme.colorScheme.errorContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: theme.colorScheme.error,
              size: isSmallScreen ? 20 : 24,
            ),
            SizedBox(width: isSmallScreen ? 8 : 12),
            Expanded(
              child: Text(
                _searchError!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                  fontSize: isSmallScreen ? 13 : 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onBarcodeDetect(BarcodeCapture capture) async {
    if (_isProcessingQR) {
      return;
    }

    // Cache all context-dependent services at the very beginning, before any async operations
    final socialService = Provider.of<SocialService>(context, listen: false);
    final navigator = Navigator.of(context);

    final barcode = capture.barcodes.first;
    if (barcode.rawValue == null || barcode.rawValue!.isEmpty) {
      _showError('Invalid QR code. Please scan a valid QRide profile QR code.');
      return;
    }

    final qrData = barcode.rawValue!;

    // Add debounce protection to prevent multiple scans
    final now = DateTime.now();
    if (_lastScannedQR == qrData && _lastScanTime != null &&
        now.difference(_lastScanTime!) < Duration(seconds: 3)) {
      return;
    }

    _isProcessingQR = true;
    _lastScannedQR = qrData;
    _lastScanTime = now;

    // Update UI to show processing
    if (mounted) {
      setState(() {});
    }

    // Stop scanner while processing
    try {
      await qrController?.stop();
    } catch (e) {
      debugPrint('Error stopping scanner: $e');
    }

    try {
      debugPrint('🔍 AddFriend: Processing QR data: ${qrData.substring(
          0, qrData.length > 100 ? 100 : qrData.length)}...');

      // Parse QR code data with comprehensive error handling
      final profileData = Profile.parseQRData(qrData);

      if (profileData == null) {
        _showError(
            'Invalid QR code format. Please scan a QRide profile QR code.');
        return;
      }

      // Validate required fields
      final targetUid = profileData['uid'] as String?;
      final targetName = profileData['name'] as String?;
      final targetEmail = profileData['email'] as String?;

      if (targetUid == null || targetUid.isEmpty ||
          targetName == null || targetName.isEmpty) {
        _showError(
            'Invalid profile data in QR code. Please ask your friend to generate a new QR code.');
        return;
      }

      debugPrint(
          '✅ AddFriend: Valid profile data found - $targetName ($targetEmail)');

      // Show processing dialog
      if (mounted) {
        _showProcessingDialog();
      }

      // Send friend request using the centralized method
      final result = await socialService.sendFriendRequestToCentralized(
        targetUserUid: targetUid,
        targetDisplayName: targetName,
        targetEmail: targetEmail ?? 'No email provided',
        targetUsername: profileData['username'] as String?,
        message: 'Hi! I scanned your QR code and would like to add you as a friend on QRide.',
      );

      // Close processing dialog and show result, with mounted checks
      if (!mounted) return;
      navigator.pop(); // Close processing dialog

      if (!mounted) return;
      if (result.success) {
        setState(() {
          _searchResult = null;
          _searchError = null;
        });
        // Navigation handled via callback or state change instead of direct context usage
        Future.microtask(() {
          if (mounted) {
            _showSuccessDialog(result.message);
          }
        });
      } else {
        setState(() {
          _searchError = result.message;
        });
      }

    } catch (e) {
      debugPrint('❌ AddFriend: Error processing QR code: $e');
      if (mounted) {
        if (navigator.canPop()) {
          navigator.pop(); // Close processing dialog if open
        }
        // Use setState instead of _showError to avoid context issues
        setState(() {
          _searchError = 'Error processing QR code: ${e.toString()}';
          _isSearching = false;
        });
      }
    } finally {
      // Reset processing flag after delay to prevent immediate re-scan
      Future.delayed(Duration(seconds: 2), () {
        _isProcessingQR = false;
        if (mounted) {
          setState(() {});
          try {
            qrController?.start(); // Resume scanner
          } catch (e) {
            debugPrint('Error starting scanner: $e');
          }
        }
      });
    }
  }

  Future<void> _searchByUniqueId({String? uid}) async {
    final searchUid = uid ?? _uniqueIdController.text.trim();

    if (searchUid.isEmpty) {
      _showError('Please enter a unique ID');
      return;
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
      _searchResult = null;
    });

    try {
      final doc = await FirestoreService.getUserProfile(searchUid);

      if (doc != null && doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final resolvedName = _resolveUserName(data);

        final profile = Profile(
          id: doc.id,
          userId: searchUid,
          firebaseUid: searchUid,
          displayName: resolvedName,
          email: data['email'] ?? '',
          phoneNumber: data['phone'],
          emergencyContact: data['emergencyNumber'],
          qrCodeData: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          bio: data['bio'],
          username: data['username'],
        );

        setState(() {
          _searchResult = profile;
          _isSearching = false;
        });
      } else {
        _showError('User not found with this unique ID');
      }
    } catch (e) {
      _showError('Error searching: ${e.toString()}');
    }
  }

  Future<void> _searchByEmail() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showError('Please enter an email address');
      return;
    }

    if (!email.contains('@')) {
      _showError('Please enter a valid email address');
      return;
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
      _searchResult = null;
    });

    try {
      final querySnapshot = await FirestoreService.db
          .collection('profiles')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        final data = doc.data();
        final resolvedName = _resolveUserName(data);

        final profile = Profile(
          id: doc.id,
          userId: doc.id,
          firebaseUid: doc.id,
          displayName: resolvedName,
          email: data['email'] ?? '',
          phoneNumber: data['phone'],
          emergencyContact: data['emergencyNumber'],
          qrCodeData: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          bio: data['bio'],
          username: data['username'],
        );

        setState(() {
          _searchResult = profile;
          _isSearching = false;
        });
      } else {
        _showError('User not found with this email address');
      }
    } catch (e) {
      _showError('Error searching: ${e.toString()}');
    }
  }

  Future<void> _searchByUsername() async {
    String username = _usernameController.text.trim();

    if (username.isEmpty) {
      _showError('Please enter a username');
      return;
    }

    if (username.startsWith('@')) {
      username = username.substring(1);
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
      _searchResult = null;
    });

    try {
      final querySnapshot = await FirestoreService.db
          .collection('profiles')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        final data = doc.data();
        final resolvedName = _resolveUserName(data);

        final profile = Profile(
          id: doc.id,
          userId: doc.id,
          firebaseUid: doc.id,
          displayName: resolvedName,
          email: data['email'] ?? '',
          phoneNumber: data['phone'],
          emergencyContact: data['emergencyNumber'],
          qrCodeData: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          bio: data['bio'],
          username: data['username'],
        );

        setState(() {
          _searchResult = profile;
          _isSearching = false;
        });
      } else {
        _showError('User not found with this username');
      }
    } catch (e) {
      _showError('Error searching: ${e.toString()}');
    }
  }

  String _resolveUserName(Map<String, dynamic> data) {
    final possibleNames = [
      data['displayName']?.toString().trim(),
      data['realName']?.toString().trim(),
      data['name']?.toString().trim(),
      data['fullName']?.toString().trim(),
      data['firstName']?.toString().trim(),
    ];

    for (final name in possibleNames) {
      if (_isValidDisplayName(name)) {
        debugPrint(
            '✅ Enhanced name resolution: Using "$name" from Firestore data');
        return name!;
      }
    }

    final email = data['email']?.toString();
    if (email != null && email.contains('@') && email.contains('.')) {
      final emailParts = email.split('@');
      if (emailParts.isNotEmpty) {
        final emailName = emailParts[0]
            .replaceAll(RegExp(r'[0-9._-]'), ' ')
            .trim()
            .split(' ')
            .where((part) => part.isNotEmpty)
            .map((part) =>
        part[0].toUpperCase() + part.substring(1).toLowerCase())
            .join(' ');

        if (_isValidDisplayName(emailName)) {
          debugPrint(
              '✅ Enhanced name resolution: Using email-based name "$emailName"');
          return emailName;
        }
      }
    }

    final username = data['username']?.toString().trim();
    if (_isValidDisplayName(username) && !username!.contains('user') &&
        !username.contains('profile')) {
      debugPrint('✅ Enhanced name resolution: Using username "$username"');
      return username;
    }

    debugPrint(
        '❌ Enhanced name resolution: No valid name found, falling back to Unknown User');
    debugPrint('   Available data: ${data.keys.toList()}');

    return 'Unknown User';
  }

  bool _isValidDisplayName(String? name) {
    return name != null &&
        name.isNotEmpty &&
        name != 'null' &&
        name != 'undefined' &&
        name.toLowerCase() != 'unknown user' &&
        name.toLowerCase() != 'unknown' &&
        name.length > 1 &&
        name.length < 50 &&
        !name.contains(RegExp(r'^[0-9]+$'));
  }

  Future<void> _sendFriendRequest() async {
    if (_searchResult == null) return;

    // Cache all context dependencies before async operations
    final authService = Provider.of<AuthService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);

    if (_searchResult!.firebaseUid == authService.currentUserId) {
      _showError('You cannot add yourself as a friend');
      return;
    }

    try {
      final result = await socialService.sendFriendRequestToCentralized(
        targetUserUid: _searchResult!.firebaseUid,
        targetDisplayName: _searchResult!.displayName,
        targetEmail: _searchResult!.email,
        targetUsername: _searchResult!.username,
        message: 'Hi! I would like to add you as a friend on QRide.',
      );

      // Use setState for UI updates instead of context-dependent operations
      if (mounted) {
        if (result.success) {
          final friendName = _searchResult!.displayName;

          setState(() {
            _searchResult = null;
            _searchError = null;
          });

          // Use microtask to avoid context usage after async
          Future.microtask(() {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Friend request sent to $friendName!'),
                  backgroundColor: QRideColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              Navigator.of(context).pop();
            }
          });
        } else {
          _showError('Failed to send friend request: ${result.message}');
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Failed to send friend request: ${e.toString()}');
      }
    }
  }

  void _showError(String message) {
    setState(() {
      _searchError = message;
      _isSearching = false;
    });
  }

  void _showProcessingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: QRideColors.primaryBlue),
                SizedBox(height: 16),
                Text(
                  'Processing QR Code...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Sending friend request',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _showSuccessDialog(String message) {
    if (!mounted) return;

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
                          QRideColors.success,
                          QRideColors.success.withOpacity(0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: QRideColors.success.withOpacity(0.3),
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
                'Success!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: QRideColors.darkGray,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Message
              Text(
                message,
                style: TextStyle(
                  fontSize: 16,
                  color: QRideColors.mediumGray,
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
                        colors: QRideColors.primaryGradient),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: QRideColors.primaryBlue.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      final navigator = Navigator.of(context);
                      navigator.pop(); // Close success dialog
                      navigator.pop(); // Return to previous screen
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
                      'Great!',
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