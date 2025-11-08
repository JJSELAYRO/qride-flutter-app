import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../../api/auth_service.dart';
import '../../services/comprehensive_service.dart';
import '../../models/profile.dart';
import '../../models/chat_message.dart';
import '../../theme/color_schemes.dart';

class ChatScreen extends StatefulWidget {
  final Profile friend;

  const ChatScreen({super.key, required this.friend});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;
  StreamSubscription<QuerySnapshot>? _messagesSubscription;
  String? _currentUserId;

  // 🔥 NEW: Track processed message IDs to prevent duplicates
  final Set<String> _processedMessageIds = <String>{};
  final Set<String> _optimisticMessageIds = <String>{};

  @override
  void initState() {
    super.initState();
    _initializeAndLoadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messagesSubscription?.cancel();
    super.dispose();
  }

  /// Initialize ComprehensiveService and load messages with real-time listener
  Future<void> _initializeAndLoadMessages() async {
    try {
      // Store context reference before async operations
      final contextRef = context;
      final comprehensiveService = Provider.of<ComprehensiveService>(
        contextRef,
        listen: false,
      );

      // Ensure AuthService is initialized first
      final authService = Provider.of<AuthService>(contextRef, listen: false);
      if (!authService.isInitialized) {
        debugPrint('🔧 ChatScreen: Initializing AuthService...');
        await authService.initialize();
      }

      // Wait for authentication to be ready
      if (!authService.isLoggedIn) {
        debugPrint('❌ ChatScreen: User not logged in, cannot initialize chat');
        // Ensure context usage is safe by checking mounted
        if (!mounted) return;
        final navigator = Navigator.of(context);
        if (navigator.canPop()) {
          navigator.pop();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to access chat'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Get current user ID for filtering messages
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser != null) {
        _currentUserId = firebaseUser.uid;
      }

      // Ensure ComprehensiveService is initialized for current user
      if (!comprehensiveService.isInitialized) {
        debugPrint('🔧 ChatScreen: Initializing ComprehensiveService...');
        await comprehensiveService.initialize();
      }

      // Refresh service data for current user to ensure profile is loaded
      await comprehensiveService.refreshForCurrentUser();

      debugPrint('✅ ChatScreen: All services initialized and refreshed');

      // 🔥 FIXED: Load chat history first, then setup real-time listener
      await _loadChatHistory();
      _setupRealtimeMessageListener();
    } catch (e) {
      debugPrint('❌ ChatScreen: Error initializing services: $e');
      // Still try to load history and setup listener if possible
      await _loadChatHistory();
      _setupRealtimeMessageListener();
    }
  }

  /// Setup real-time Firebase listener for messages
  void _setupRealtimeMessageListener() {
    if (_currentUserId == null) return;

    try {
      debugPrint('🔧 ChatScreen: Setting up real-time message listener...');
      debugPrint('   Current User: $_currentUserId');
      debugPrint('   Friend: ${widget.friend.firebaseUid}');

      // Cancel existing subscription if any
      _messagesSubscription?.cancel();

      // Listen to messages between current user and friend
      _messagesSubscription = FirebaseFirestore.instance
          .collection('messages')
          .where('participants', arrayContains: _currentUserId)
          .orderBy('timestamp', descending: false)
          .snapshots()
          .listen(
            (snapshot) {
          _handleRealtimeMessages(snapshot);
        },
        onError: (error) {
          debugPrint('❌ ChatScreen: Firebase listener error: $error');
          // Continue with existing messages - don't reload
        },
      );

      debugPrint('✅ ChatScreen: Real-time listener setup complete');
    } catch (e) {
      debugPrint('❌ ChatScreen: Error setting up listener: $e');
    }
  }

  /// Handle real-time messages from Firebase
  void _handleRealtimeMessages(QuerySnapshot snapshot) {
    try {
      final List<ChatMessage> newMessages = [];

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        // Only include messages between current user and friend
        final senderId = data['senderId'] as String?;
        final receiverId = data['receiverId'] as String?;

        if ((senderId == _currentUserId &&
            receiverId == widget.friend.firebaseUid) ||
            (senderId == widget.friend.firebaseUid &&
                receiverId == _currentUserId)) {
          final firebaseId = doc.id;
          final messageText = data['text'] ?? '';
          final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ??
              DateTime.now();

          // 🔥 CRITICAL FIX: Enhanced duplicate prevention
          // Skip if we've already processed this Firebase document
          if (_processedMessageIds.contains(firebaseId)) {
            continue;
          }

          // Skip if this is an optimistic message that we sent
          final messageId = data['messageId'] as String?;
          if (messageId != null && _optimisticMessageIds.contains(messageId)) {
            debugPrint('🔄 ChatScreen: Removing optimistic message: $messageId');
            // Remove the optimistic version and add the Firebase version
            setState(() {
              _messages.removeWhere((msg) => msg.id == messageId);
              _optimisticMessageIds.remove(messageId);
            });
          }

          // Create content-based duplicate check
          final isDuplicate = _messages.any((existingMsg) =>
          existingMsg.senderId == senderId &&
              existingMsg.receiverId == receiverId &&
              existingMsg.text.trim() == messageText.trim() &&
              (timestamp
                  .difference(existingMsg.timestamp)
                  .abs()
                  .inSeconds < 30)
          );

          if (isDuplicate) {
            debugPrint('🔄 ChatScreen: Skipping duplicate content message');
            continue;
          }

          final message = ChatMessage(
            id: firebaseId,
            senderId: senderId ?? '',
            receiverId: receiverId ?? '',
            text: messageText,
            timestamp: timestamp,
            type: ChatMessageType.text,
            isRead: data['isRead'] ?? false,
            isSynced: true,
            firebaseId: firebaseId,
          );

          newMessages.add(message);
          _processedMessageIds.add(firebaseId);
        }
      }

      // 🔥 FIXED: Only add truly new messages
      if (newMessages.isNotEmpty && mounted) {
        debugPrint('🔄 ChatScreen: Adding ${newMessages
            .length} new real-time messages');

        setState(() {
          _messages.addAll(newMessages);
          // Sort messages by timestamp
          _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        });

        _scrollToBottom();
      }

    } catch (e) {
      debugPrint('❌ ChatScreen: Error handling real-time messages: $e');
    }
  }


  Future<void> _sendMessage() async {
    final messageText = _messageController.text.trim();
    if (messageText.isEmpty || _isSending || _currentUserId == null) return;

    // Store context reference before async operations
    final contextRef = context;

    // Check authentication before sending
    final authService = Provider.of<AuthService>(contextRef, listen: false);
    if (!authService.isLoggedIn) {
      if (!mounted) return;
      ScaffoldMessenger.of(contextRef).showSnackBar(
        SnackBar(
          content: const Text('Please login to send messages'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    setState(() => _isSending = true);
    _messageController.clear();

    // 🔥 FIXED: Better optimistic message handling with unique ID
    final timestamp = DateTime.now();
    final optimisticId = 'temp_${_currentUserId}_${timestamp
        .millisecondsSinceEpoch}_${messageText.hashCode}';

    final optimisticMessage = ChatMessage(
      id: optimisticId,
      senderId: _currentUserId!,
      receiverId: widget.friend.firebaseUid,
      text: messageText,
      timestamp: timestamp,
      type: ChatMessageType.text,
      isRead: false,
      isSynced: false,
      firebaseId: null,
    );

    // Add optimistic message and track it
    setState(() {
      _messages.add(optimisticMessage);
      _optimisticMessageIds.add(optimisticId);
    });
    _scrollToBottom();

    try {
      debugPrint('🔧 ChatScreen: Sending message...');
      debugPrint('   From: $_currentUserId');
      debugPrint('   To: ${widget.friend.firebaseUid}');
      debugPrint('   Text: $messageText');

      // 🔥 FIXED: Send to Firebase with messageId for tracking
      final docRef = await FirebaseFirestore.instance
          .collection('messages')
          .add({
        'senderId': _currentUserId,
        'receiverId': widget.friend.firebaseUid,
        'text': messageText,
        'timestamp': FieldValue.serverTimestamp(),
        'participants': [_currentUserId, widget.friend.firebaseUid],
        'isRead': false,
        'type': 'text',
        'messageId': optimisticId, // Track optimistic message
        'createdAt': FieldValue.serverTimestamp(),
      });

      debugPrint(
          '✅ ChatScreen: Message sent successfully to Firebase with ID: ${docRef
              .id}');

      // 🔥 FIXED: Don't remove optimistic message here - let real-time listener handle it
      // The listener will detect the messageId match and replace the optimistic message

      // 🔥 FIXED: Save to ComprehensiveService for history persistence
      try {
        final comprehensiveService = Provider.of<ComprehensiveService>(
          contextRef,
          listen: false,
        );

        await comprehensiveService.sendChatMessage(
          receiverId: widget.friend.firebaseUid,
          text: messageText,
          type: ChatMessageType.text,
        );

        debugPrint(
            '✅ ChatScreen: Message saved to comprehensive service for history');
      } catch (serviceError) {
        debugPrint(
            '⚠️ ChatScreen: Could not save to comprehensive service: $serviceError');
        // Continue anyway - Firebase has the message
      }

    } catch (e) {
      debugPrint('❌ ChatScreen: Error sending message to Firebase: $e');

      // 🔥 FIXED: Remove failed optimistic message
      setState(() {
        _messages.removeWhere((msg) => msg.id == optimisticId);
        _optimisticMessageIds.remove(optimisticId);
      });

      // Try comprehensive service as fallback
      bool usedFallback = false;
      try {
        final comprehensiveService = Provider.of<ComprehensiveService>(
            contextRef, listen: false);

        if (!comprehensiveService.isInitialized) {
          await comprehensiveService.initialize();
          await comprehensiveService.refreshForCurrentUser();
        }

        final result = await comprehensiveService.sendChatMessage(
          receiverId: widget.friend.firebaseUid,
          text: messageText,
          type: ChatMessageType.text,
        );

        if (result.success) {
          debugPrint('✅ ChatScreen: Message sent successfully via fallback');
          usedFallback = true;

          // Reload messages to show the fallback message
          await _loadChatHistory();

          // Use contextRef (captured at start of async block) and check mounted before using UI calls
          if (mounted) {
            ScaffoldMessenger.of(contextRef).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, color: Colors.white,
                        size: 20),
                    SizedBox(width: 12),
                    Text('Message sent (offline mode)'),
                  ],
                ),
                backgroundColor: Colors.orange,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      } catch (fallbackError) {
        debugPrint('❌ ChatScreen: Fallback error: $fallbackError');
      }

      // Show error if no fallback was used
      if (!usedFallback) {
        _messageController.text = messageText;

        String errorMessage = 'Failed to send message. Please try again.';
        if (e.toString().contains('permission-denied')) {
          errorMessage =
          'Permission denied. Please check your connection and try again.';
        } else if (e.toString().contains('network') ||
            e.toString().contains('UNAVAILABLE')) {
          errorMessage = 'Network error. Please check your connection.';
        } else if (e.toString().contains('unauthenticated')) {
          errorMessage = 'Authentication error. Please login again.';
        }

        if (mounted) {
          ScaffoldMessenger.of(contextRef).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                      Icons.error_outline, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text(errorMessage)),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(contextRef).hideCurrentSnackBar();
                      _sendMessage();
                    },
                    child: const Text(
                        'Retry', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } finally {
      setState(() => _isSending = false);
    }
  }


  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: QRideColors.primaryGradient[0],
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white.withOpacity(0.2),
              backgroundImage: widget.friend.photoUrl != null
                  ? NetworkImage(widget.friend.photoUrl!)
                  : null,
              child: widget.friend.photoUrl == null
                  ? Text(
                widget.friend.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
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
                    widget.friend.displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'QRide Friend',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // 🔥 NEW: Add refresh button for manual history reload
          IconButton(
            onPressed: _isLoading ? null : () async {
              debugPrint('🔄 ChatScreen: Manual refresh triggered');
              await _loadChatHistory();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Chat history refreshed'),
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            icon: _isLoading
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh chat history',
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages area
          Expanded(
            child: _isLoading && _messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),

          // Message input area
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Message icon with subtle animation
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.shade100,
              border: Border.all(
                color: Colors.grey.shade300,
                width: 2,
              ),
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 60,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 32),

          // Main text - properly centered
          Text(
            'Start chatting with',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),

          // Friend name - highlighted
          Text(
            widget.friend.displayName,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: QRideColors.primaryGradient[0],
              height: 1.3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // Description text - properly spaced
          Container(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Text(
              'Your messages will be saved in chat history.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),

          // Optional: Add a subtle prompt
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: QRideColors.primaryGradient[0].withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: QRideColors.primaryGradient[0].withOpacity(0.2),
              ),
            ),
            child: Text(
              'Send your first message below 👇',
              style: TextStyle(
                fontSize: 13,
                color: QRideColors.primaryGradient[0],
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final isMe = message.senderId == authService.currentUser?.firebaseUid;

    // 🔥 NEW: Show visual indicator for optimistic messages
    final isOptimistic = _optimisticMessageIds.contains(message.id);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery
              .of(context)
              .size
              .width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment
              .start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isMe
                    ? (isOptimistic
                    ? QRideColors.primaryGradient[0].withOpacity(0.7)
                    : QRideColors.primaryGradient[0])
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(20).copyWith(
                  bottomRight: isMe ? const Radius.circular(4) : null,
                  bottomLeft: !isMe ? const Radius.circular(4) : null,
                ),
                border: isOptimistic
                    ? Border.all(color: Colors.white.withOpacity(0.5), width: 1)
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      message.text,
                      style: TextStyle(
                        color: isMe ? Colors.white : Colors.black87,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (isOptimistic) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(message.timestamp),
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                  ),
                ),
                if (isOptimistic) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.access_time,
                    size: 12,
                    color: Colors.grey.shade500,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: _messageController,
                decoration: const InputDecoration(
                  hintText: 'Type a message...',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: QRideColors.primaryGradient,
              ),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _isSending ? null : _sendMessage,
              icon: _isSending
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(
                Icons.send_rounded,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  /// 🔥 NEW: Load chat history from comprehensive service
  Future<void> _loadChatHistory() async {
    if (_currentUserId == null) return;

    setState(() => _isLoading = true);

    final contextRef = context;
    try {
      debugPrint('🔄 ChatScreen: Loading chat history...');
      debugPrint('   Current User: $_currentUserId');
      debugPrint('   Friend: ${widget.friend.firebaseUid}');

      final comprehensiveService = Provider.of<ComprehensiveService>(
        contextRef,
        listen: false,
      );

      // Get chat messages from comprehensive service
      final messages = comprehensiveService.getChatMessagesWithFriend(
        widget.friend.firebaseUid,
      );

      debugPrint(
          '📱 ChatScreen: Loaded ${messages.length} messages from history');

      if (mounted) {
        setState(() {
          _messages = List<ChatMessage>.from(messages);
          _isLoading = false;
        });

        // Track loaded message IDs to prevent duplicates
        for (final message in _messages) {
          _processedMessageIds.add(message.id);
          if (message.firebaseId != null) {
            _processedMessageIds.add(message.firebaseId!);
          }
        }

        _scrollToBottom();
        debugPrint('✅ ChatScreen: Chat history loaded successfully');
      }
    } catch (e) {
      debugPrint('❌ ChatScreen: Error loading chat history: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}