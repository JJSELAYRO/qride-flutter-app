import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/comprehensive_service.dart';
import '../../models/chat_message.dart';
import '../../api/network_service.dart';

/// 🔥 Pending Messages Screen - Shows queued offline messages
/// Allows users to see and manually retry failed/pending messages
class PendingMessagesScreen extends StatefulWidget {
  const PendingMessagesScreen({super.key});

  @override
  State<PendingMessagesScreen> createState() => _PendingMessagesScreenState();
}

class _PendingMessagesScreenState extends State<PendingMessagesScreen> {
  bool _isRetrying = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Messages'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          Consumer<NetworkService>(
            builder: (context, networkService, child) {
              return Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: networkService.isConnected ? Colors.green : Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      networkService.isConnected
                          ? Icons.wifi
                          : Icons.wifi_off,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      networkService.isConnected ? 'Online' : 'Offline',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<ComprehensiveService>(
        builder: (context, comprehensiveService, child) {
          final pendingCounts = comprehensiveService.getPendingMessageCounts();
          final pendingMessages = comprehensiveService.chatMessages
              .where((msg) => !msg.isSynced)
              .toList();

          // Sort by timestamp descending (newest first)
          pendingMessages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          return Column(
            children: [
              // Status card
              _buildStatusCard(context, pendingCounts),

              // Pending messages list
              Expanded(
                child: pendingMessages.isEmpty
                    ? _buildEmptyState(context)
                    : _buildMessagesList(
                    context, pendingMessages, comprehensiveService),
              ),
            ],
          );
        },
      ),
      floatingActionButton: Consumer2<ComprehensiveService, NetworkService>(
        builder: (context, comprehensiveService, networkService, child) {
          final pendingCounts = comprehensiveService.getPendingMessageCounts();

          if (pendingCounts['total_pending']! > 0 &&
              networkService.isConnected) {
            return FloatingActionButton.extended(
              onPressed: _isRetrying ? null : () =>
                  _retryAllPending(comprehensiveService),
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              icon: _isRetrying
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
                  : const Icon(Icons.refresh),
              label: Text(_isRetrying ? 'Retrying...' : 'Retry All'),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context,
      Map<String, int> pendingCounts) {
    final totalPending = pendingCounts['total_pending']!;
    final pendingSocial = pendingCounts['pending_social']!;
    final pendingSMS = pendingCounts['pending_sms']!;

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  totalPending > 0 ? Icons.schedule : Icons.check_circle,
                  color: totalPending > 0 ? Colors.orange : Colors.green,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        totalPending > 0
                            ? 'Messages Queued for Auto-Send'
                            : 'All Messages Sent',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        totalPending > 0
                            ? '$totalPending messages waiting for connection'
                            : 'No pending messages',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (totalPending > 0) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatusChip(
                    'App Messages',
                    pendingSocial,
                    Icons.chat_bubble,
                    Colors.blue,
                  ),
                  _buildStatusChip(
                    'SMS Messages',
                    pendingSMS,
                    Icons.sms,
                    Colors.green,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Pending Messages',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'All your messages have been sent successfully!\n\nWhen you send messages offline, they\'ll appear here until they\'re automatically sent when you reconnect.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList(BuildContext context, List<ChatMessage> messages,
      ComprehensiveService service) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return _buildMessageCard(context, message, service);
      },
    );
  }

  Widget _buildMessageCard(BuildContext context, ChatMessage message,
      ComprehensiveService service) {
    final isEmergency = message.type == ChatMessageType.emergency;
    final timeSince = DateTime.now().difference(message.timestamp);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isEmergency
                ? Colors.red.withOpacity(0.1)
                : Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            isEmergency ? Icons.emergency : Icons.chat_bubble_outline,
            color: isEmergency ? Colors.red : Colors.blue,
            size: 20,
          ),
        ),
        title: Text(
          isEmergency ? 'Emergency Alert' : 'Chat Message',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              message.text.length > 100
                  ? '${message.text.substring(0, 100)}...'
                  : message.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.schedule, size: 14, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  _formatTimeSince(timeSince),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Consumer<NetworkService>(
          builder: (context, networkService, child) {
            return ElevatedButton(
              onPressed: networkService.isConnected
                  ? () => _retryMessage(service, message.id)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
              ),
              child: const Text('Retry'),
            );
          },
        ),
        isThreeLine: true,
      ),
    );
  }

  String _formatTimeSince(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}d ago';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ago';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Future<void> _retryMessage(ComprehensiveService service,
      String messageId) async {
    try {
      setState(() => _isRetrying = true);

      final result = await service.retryPendingMessage(messageId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result
                ? 'Message sent successfully!'
                : 'Failed to send message. Please try again.'),
            backgroundColor: result ? Colors.green : Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error retrying message: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }

  Future<void> _retryAllPending(ComprehensiveService service) async {
    try {
      setState(() => _isRetrying = true);

      // Trigger auto-retry for all pending messages
      await service.autoRetryQueuedAlerts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All pending messages have been processed!'),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error retrying messages: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }
}