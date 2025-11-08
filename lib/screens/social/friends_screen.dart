import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../api/social_service.dart';
import '../../api/auth_service.dart';
import '../../services/comprehensive_service.dart'; // 🔥 NEW: Import ComprehensiveService
import '../../widgets/social_refresh_button.dart'; // 🔥 NEW: Import SocialRefreshButton
import '../../theme/color_schemes.dart';
import '../../models/profile.dart';
import '../../models/friend_request.dart';
import 'chat_screen.dart';
import 'enhanced_add_friend_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  MobileScannerController? _scannerController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  /// 🔥 NEW: Comprehensive service refresh
  Future<void> _refreshAllData(BuildContext context) async {
    final scaffold = ScaffoldMessenger.of(context);
    final comprehensiveService = Provider.of<ComprehensiveService>(
        context, listen: false);

    try {
      scaffold.showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
              ),
              SizedBox(width: 12),
              Text('Refreshing all friends & requests...'),
            ],
          ),
        ),
      );

      await comprehensiveService.forceRefreshAllData();

      if (mounted) {
        scaffold.clearSnackBars();
        scaffold.showSnackBar(
          const SnackBar(
            content: Text('Friends & requests refreshed successfully'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        scaffold.clearSnackBars();
        scaffold.showSnackBar(
          SnackBar(
            content: Text('Refresh failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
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
            'Friends',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _showAddFriendDialog,
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: QRideColors.primaryGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.person_add_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: QRideColors.primaryGradient[0],
          labelColor: QRideColors.primaryGradient[0],
          unselectedLabelColor: colorScheme.onSurfaceVariant,
          tabs: const [
            Tab(text: 'Friends', icon: Icon(Icons.people_rounded)),
            Tab(text: 'Requests', icon: Icon(Icons.inbox_rounded)),
            Tab(text: 'Sent', icon: Icon(Icons.send_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFriendsList(),
          _buildFriendRequests(),
          _buildSentRequests(),
        ],
      ),
    );
  }

  Widget _buildFriendsList() {
    return Consumer2<SocialService, ComprehensiveService>(
      builder: (context, socialService, comprehensiveService, child) {
        final friends = socialService.friends;

        return Column(
          children: [
            // 🔥 NEW: Use the SocialRefreshButton widget for refreshing friends data
            SocialRefreshButton(
              title: 'Friends list: Tap to refresh',
              subtitle: 'Get the latest changes from other users',
              onRefreshComplete: () {
                // Optionally do something after refresh completes
              },
            ),
            Expanded(
              child: friends.isEmpty
                  ? _buildEmptyState(
                icon: Icons.people_outline_rounded,
                title: 'No Friends Yet',
                subtitle: 'Add friends to send them safety messages directly through the app',
                actionText: 'Add Friend',
                onAction: _showAddFriendDialog,
              )
                  : RefreshIndicator(
                onRefresh: () async {
                  await _refreshAllData(context);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: friends.length,
                  itemBuilder: (context, index) {
                    final friend = friends[index];
                    return _buildFriendCard(friend);
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFriendRequests() {
    return Consumer2<SocialService, ComprehensiveService>(
      builder: (context, socialService, comprehensiveService, child) {
        final requests = socialService.getPendingRequests();

        return Column(
          children: [
            SocialRefreshButton(
              title: 'Friend requests: ${requests.length} pending',
              subtitle: 'Tap to refresh and get the latest friend requests',
              icon: Icons.info_outline,
              onRefreshComplete: () {
                // Optionally do something after refresh completes
              },
            ),
            Expanded(
              child: requests.isEmpty
                  ? _buildEmptyState(
                icon: Icons.inbox_outlined,
                title: 'No Friend Requests',
                subtitle: 'When someone sends you a friend request, it will appear here',
              )
                  : RefreshIndicator(
                onRefresh: () async {
                  await _refreshAllData(context);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final request = requests[index];
                    return _buildRequestCard(request, isIncoming: true);
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSentRequests() {
    return Consumer<SocialService>(
      builder: (context, socialService, child) {
        final requests = socialService.getSentRequests();

        if (requests.isEmpty) {
          return _buildEmptyState(
            icon: Icons.send_outlined,
            title: 'No Sent Requests',
            subtitle: 'Friend requests you send will appear here',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            return _buildRequestCard(request, isIncoming: false);
          },
        );
      },
    );
  }

  Widget _buildFriendCard(Profile friend) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor: QRideColors.primaryGradient[0].withOpacity(0.1),
          backgroundImage: friend.photoUrl != null ? NetworkImage(
              friend.photoUrl!) : null,
          child: friend.photoUrl == null
              ? Text(
            friend.initials,
            style: theme.textTheme.titleMedium?.copyWith(
              color: QRideColors.primaryGradient[0],
              fontWeight: FontWeight.bold,
            ),
          )
              : null,
        ),
        title: Text(
          friend.displayName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(friend.email),
            if (friend.phoneNumber != null) ...[
              const SizedBox(height: 2),
              Text(
                friend.phoneNumber!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        trailing: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: 'Chat',
              icon: Icon(
                  Icons.chat_rounded, color: QRideColors.primaryGradient[0]),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (context) => ChatScreen(friend: friend)),
                );
              },
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'message':
                    _sendTestMessage(friend);
                    break;
                  case 'remove':
                    _removeFriend(friend);
                    break;
                }
              },
              itemBuilder: (context) =>
              [
                const PopupMenuItem(
                  value: 'message',
                  child: ListTile(
                    leading: Icon(Icons.message_rounded),
                    title: Text('Send Test Message'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'remove',
                  child: ListTile(
                    leading: Icon(
                        Icons.person_remove_rounded, color: Colors.red),
                    title: Text(
                        'Remove Friend', style: TextStyle(color: Colors.red)),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestCard(FriendRequest request, {required bool isIncoming}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final otherUser = request.getOtherUser(
        Provider
            .of<AuthService>(context, listen: false)
            .currentUser
            ?.firebaseUid ?? '');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: QRideColors.primaryGradient[0].withOpacity(
                      0.1),
                  backgroundImage: otherUser['photoUrl'] != null ? NetworkImage(
                      otherUser['photoUrl']) : null,
                  child: otherUser['photoUrl'] == null
                      ? Text(
                    _getInitials(otherUser['name']),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: QRideColors.primaryGradient[0],
                      fontWeight: FontWeight.bold,
                    ),
                  )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        otherUser['name'],
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        otherUser['email'],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isIncoming ? Colors.green.withOpacity(0.1) : Colors
                        .blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isIncoming ? 'Incoming' : 'Sent',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isIncoming ? Colors.green : Colors.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (request.message != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  request.message!,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (isIncoming) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _declineFriendRequest(request.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(color: colorScheme.error),
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _acceptFriendRequest(request.id),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: QRideColors.primaryGradient[0],
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ] else
              ...[
                Text(
                  'Sent ${_formatTimeAgo(request.createdAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionText,
    VoidCallback? onAction,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 60,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: QRideColors.primaryGradient,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 16),
                  ),
                  child: Text(actionText),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddFriendDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const EnhancedAddFriendScreen(),
      ),
    );
  }

  Future<void> _acceptFriendRequest(String requestId) async {
    final scaffold = ScaffoldMessenger.of(context);
    final socialService = Provider.of<SocialService>(context, listen: false);

    try {
      final result = await socialService.acceptFriendRequest(requestId);

      if (mounted) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.success ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text('Error accepting request: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _declineFriendRequest(String requestId) async {
    final scaffold = ScaffoldMessenger.of(context);
    final socialService = Provider.of<SocialService>(context, listen: false);

    try {
      final result = await socialService.declineFriendRequest(requestId);

      if (mounted) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.success ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text('Error declining request: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _sendTestMessage(Profile friend) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Test message to ${friend.displayName} - Coming soon!'),
      ),
    );
  }

  void _removeFriend(Profile friend) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text('Remove Friend'),
            content: Text('Are you sure you want to remove ${friend
                .displayName} from your friends list?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();

                  final scaffold = ScaffoldMessenger.of(context);
                  final socialService = Provider.of<SocialService>(
                      context, listen: false);

                  if (mounted) {
                    scaffold.showSnackBar(
                      const SnackBar(
                        content: Row(
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 12),
                            Text('Removing friend...'),
                          ],
                        ),
                      ),
                    );
                  }

                  try {
                    final result = await socialService.removeFriend(
                        friend.firebaseUid);

                    if (mounted) {
                      scaffold.clearSnackBars();
                      scaffold.showSnackBar(
                        SnackBar(
                          content: Text(result.message),
                          backgroundColor: result.success
                              ? Colors.green
                              : Colors.red,
                          action: result.success
                              ? null
                              : SnackBarAction(
                            label: 'Retry',
                            onPressed: () => _removeFriend(friend),
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      scaffold.clearSnackBars();
                      scaffold.showSnackBar(
                        SnackBar(
                          content: Text('Error removing friend: $e'),
                          backgroundColor: Colors.red,
                          action: SnackBarAction(
                            label: 'Retry',
                            onPressed: () => _removeFriend(friend),
                          ),
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Remove'),
              ),
            ],
          ),
    );
  }

  String _getInitials(String name) {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return 'U';
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }
}