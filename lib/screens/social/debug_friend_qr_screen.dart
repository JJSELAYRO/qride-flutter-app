import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';

import '../../api/auth_service.dart';
import '../../api/social_service.dart';
import '../../models/profile.dart';
import '../../models/user.dart';
import '../../theme/color_schemes.dart';

class DebugFriendQRScreen extends StatefulWidget {
  const DebugFriendQRScreen({super.key});

  @override
  State<DebugFriendQRScreen> createState() => _DebugFriendQRScreenState();
}

class _DebugFriendQRScreenState extends State<DebugFriendQRScreen> {
  Profile? _currentProfile;
  String? _qrData;
  String _testResult = '';
  final _testQRController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _testQRController.dispose();
    super.dispose();
  }

  void _loadProfile() {
    final socialService = Provider.of<SocialService>(context, listen: false);
    setState(() {
      _currentProfile = socialService.currentProfile;
      _qrData = _currentProfile?.qrCodeData;
    });
  }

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
                colors: QRideColors.primaryGradient,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(bounds),
          child: Text(
            'Debug Friend QR System',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Status Card
            _buildProfileStatusCard(theme, colorScheme),

            const SizedBox(height: 20),

            // My QR Code Card
            if (_currentProfile != null) _buildMyQRCard(theme, colorScheme),

            const SizedBox(height: 20),

            // Test QR Parsing Card
            _buildTestQRCard(theme, colorScheme),

            const SizedBox(height: 20),

            // Friend Requests Status
            _buildFriendRequestsCard(theme, colorScheme),

            const SizedBox(height: 20),

            // Debug Actions
            _buildDebugActionsCard(theme, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileStatusCard(ThemeData theme, ColorScheme colorScheme) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: colorScheme.primary),
                const SizedBox(width: 12),
                Text(
                  'Profile Status',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildStatusRow(
                'User Logged In', authService.currentUser != null, theme),
            _buildStatusRow('Profile Created', _currentProfile != null, theme),
            _buildStatusRow('QR Code Generated', _qrData != null, theme),
            _buildStatusRow(
                'Social Service Ready', socialService.isInitialized, theme),

            if (_currentProfile != null) ...[
              const Divider(),
              Text('Profile Details:',
                  style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Name: ${_currentProfile!.displayName}'),
              Text('Email: ${_currentProfile!.email}'),
              Text('UID: ${_currentProfile!.firebaseUid}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, bool isOk, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isOk ? Icons.check_circle : Icons.error,
            color: isOk ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(
            isOk ? 'OK' : 'ISSUE',
            style: TextStyle(
              color: isOk ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyQRCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.qr_code, color: colorScheme.primary),
                const SizedBox(width: 12),
                Text(
                  'My Friend QR Code',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: colorScheme.outline.withOpacity(0.3)),
                ),
                child: QrImageView(
                  data: _qrData!,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton(
                  onPressed: () => _copyToClipboard(_qrData!),
                  child: const Text('Copy QR Data'),
                ),
                ElevatedButton(
                  onPressed: () => _testMyOwnQR(),
                  child: const Text('Test My QR'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestQRCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.science, color: colorScheme.primary),
                const SizedBox(width: 12),
                Text(
                  'Test QR Parsing',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _testQRController,
              decoration: const InputDecoration(
                labelText: 'Paste QR Data to Test',
                hintText: 'Paste friend\'s QR data here...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _testQRParsing(),
                    child: const Text('Test Parse QR'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _testSendFriendRequest(),
                    child: const Text('Send Friend Request'),
                  ),
                ),
              ],
            ),

            if (_testResult.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Test Result:',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _testResult,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFriendRequestsCard(ThemeData theme, ColorScheme colorScheme) {
    return Consumer<SocialService>(
      builder: (context, socialService, _) {
        final pendingRequests = socialService.getPendingRequests();
        final sentRequests = socialService.getSentRequests();
        final friends = socialService.friends;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.people, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(
                      'Friend Requests Status',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildStatusRow(
                    'Pending Requests (Received)', pendingRequests.isNotEmpty,
                    theme),
                _buildStatusRow(
                    'Sent Requests', sentRequests.isNotEmpty, theme),
                _buildStatusRow('Friends', friends.isNotEmpty, theme),

                const SizedBox(height: 12),

                Text('Details:', style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold)),
                Text('• Pending: ${pendingRequests.length}'),
                Text('• Sent: ${sentRequests.length}'),
                Text('• Friends: ${friends.length}'),

                if (pendingRequests.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Pending Requests:',
                      style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold)),
                  ...pendingRequests.map((req) =>
                      Text('• From ${req.senderName} (${req.senderEmail})',
                          style: theme.textTheme.bodySmall)),
                ],

                if (sentRequests.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Sent Requests:',
                      style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold)),
                  ...sentRequests.map((req) =>
                      Text('• To ${req.receiverName} (${req.receiverEmail})',
                          style: theme.textTheme.bodySmall)),
                ],

                if (friends.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Friends:', style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold)),
                  ...friends.map((friend) =>
                      Text('• ${friend.displayName} (${friend.email})',
                          style: theme.textTheme.bodySmall)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDebugActionsCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.build, color: colorScheme.primary),
                const SizedBox(width: 12),
                Text(
                  'Debug Actions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: _createProfileIfNeeded,
                  child: const Text('Create Profile'),
                ),
                OutlinedButton(
                  onPressed: _refreshData,
                  child: const Text('Refresh Data'),
                ),
                OutlinedButton(
                  onPressed: _clearTestResult,
                  child: const Text('Clear Results'),
                ),
                // NEW: Clear user data button
                ElevatedButton(
                  onPressed: _clearUserData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Clear User Data'),
                ),
                // NEW: Create different user button
                ElevatedButton(
                  onPressed: _createDifferentUser,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Create Test User 2'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('QR data copied to clipboard')),
    );
  }

  // NEW: Clear user data method
  void _clearUserData() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);

      // Clear auth data
      await authService.signOut();

      // Clear all Hive boxes
      try {
        debugPrint('🗑️ Clearing all social data...');

        // Clear profiles box
        final profilesBox = Hive.box<Profile>('profiles');
        await profilesBox.clear();

        if (Hive.isBoxOpen('users')) {
          final usersBox = Hive.box<User>('users');
          await usersBox.clear();
        }

        if (Hive.isBoxOpen('friend_requests')) {
          final friendRequestsBox = Hive.box('friend_requests');
          await friendRequestsBox.clear();
        }
      } catch (hbErr) {
        // ignore error if box not found
      }

      if (mounted) {
        setState(() {
          _testResult =
          'User data cleared! Please restart app and create new account.';
          _currentProfile = null;
          _qrData = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'User data cleared! Please restart app and login with different account.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _testResult = 'Error clearing user data: ${e.toString()}';
        });
      }
    }
  }

  // NEW: Create different test user
  void _createDifferentUser() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);

      // Sign out current user first
      await authService.signOut();

      if (mounted) {
        setState(() {
          _testResult = 'Creating Test User 2...\n\n'
              'INSTRUCTIONS:\n'
              '1. Close this app\n'
              '2. Restart the app\n'
              '3. Register with:\n'
              '   Email: testuser2@qride.test\n'
              '   Name: Test User 2\n'
              '   Phone: 09281234567\n'
              '4. Create profile\n'
              '5. Test friend requests between devices';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please restart app and create Test User 2 account'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _testResult = 'Error: ${e.toString()}';
        });
      }
    }
  }

  void _testMyOwnQR() {
    if (_qrData == null) return;

    final profileData = Profile.parseQRData(_qrData!);
    setState(() {
      _testResult =
      'My QR Parse Result:\n${profileData?.toString() ?? 'Failed to parse'}';
    });
  }

  void _testQRParsing() {
    final qrData = _testQRController.text.trim();
    if (qrData.isEmpty) {
      setState(() {
        _testResult = 'Please enter QR data to test';
      });
      return;
    }

    try {
      final profileData = Profile.parseQRData(qrData);
      setState(() {
        _testResult = 'QR Parse Result:\n${profileData?.toString() ??
            'Failed to parse QR data'}';
      });
    } catch (e) {
      setState(() {
        _testResult = 'QR Parse Error:\n${e.toString()}';
      });
    }
  }

  void _testSendFriendRequest() async {
    final qrData = _testQRController.text.trim();
    if (qrData.isEmpty) {
      setState(() {
        _testResult = 'Please enter QR data to test';
      });
      return;
    }

    try {
      final socialService = Provider.of<SocialService>(context, listen: false);
      final result = await socialService.sendFriendRequest(qrData);

      setState(() {
        _testResult =
        'Friend Request Result:\nSuccess: ${result.success}\nMessage: ${result
            .message}';
      });
    } catch (e) {
      setState(() {
        _testResult = 'Friend Request Error:\n${e.toString()}';
      });
    }
  }

  void _createProfileIfNeeded() async {
    if (_currentProfile != null) {
      setState(() {
        _testResult = 'Profile already exists';
      });
      return;
    }

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final socialService = Provider.of<SocialService>(context, listen: false);

      final user = authService.currentUser;
      if (user == null) {
        setState(() {
          _testResult = 'No user logged in';
        });
        return;
      }

      final result = await socialService.createProfile(
        displayName: user.displayName ?? 'QRide User',
        email: user.email,
        phoneNumber: user.phoneNumber,
        emergencyContact: user.emergencyContact,
      );

      setState(() {
        _testResult =
        'Create Profile Result:\nSuccess: ${result.success}\nMessage: ${result
            .message}';
      });

      if (result.success) {
        _loadProfile();
      }
    } catch (e) {
      setState(() {
        _testResult = 'Create Profile Error:\n${e.toString()}';
      });
    }
  }

  void _refreshData() {
    _loadProfile();
    setState(() {
      _testResult = 'Data refreshed';
    });
  }

  void _clearTestResult() {
    setState(() {
      _testResult = '';
    });
  }
}