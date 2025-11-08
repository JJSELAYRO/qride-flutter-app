import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service_fixed.dart';

/// 🔥 Complete Firestore Integration Example
/// Demonstrates proper authentication, messaging, and profile management
class FirestoreIntegrationExample extends StatefulWidget {
  const FirestoreIntegrationExample({super.key});

  @override
  State<FirestoreIntegrationExample> createState() =>
      _FirestoreIntegrationExampleState();
}

class _FirestoreIntegrationExampleState
    extends State<FirestoreIntegrationExample> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emergencyController = TextEditingController();
  final _messageController = TextEditingController();

  bool _isLoading = false;
  String _status = 'Not authenticated';
  User? _currentUser;
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _friendRequests = [];

  @override
  void initState() {
    super.initState();
    _checkAuthState();
    _setupListeners();
  }

  void _checkAuthState() {
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      setState(() {
        _currentUser = user;
        _status =
        user != null ? 'Authenticated as ${user.email}' : 'Not authenticated';
      });

      if (user != null) {
        _setupFirestoreListeners();
      }
    });
  }

  void _setupListeners() {
    // This will be called when user signs in
  }

  void _setupFirestoreListeners() {
    if (!FirestoreService.isAuthenticated) return;

    // Listen to messages
    final messagesStream = FirestoreService.listenToMessages();
    messagesStream?.listen((QuerySnapshot snapshot) {
      setState(() {
        _messages = snapshot.docs
            .map((doc) =>
        {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        })
            .toList();
      });
    });

    // Listen to friend requests
    final friendRequestsStream = FirestoreService.listenToFriendRequests();
    friendRequestsStream?.listen((QuerySnapshot snapshot) {
      setState(() {
        _friendRequests = snapshot.docs
            .map((doc) =>
        {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        })
            .toList();
      });
    });
  }

  Future<void> _signUp() async {
    if (_emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _nameController.text.isEmpty) {
      _showMessage('Please fill in all required fields');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Create Firebase user
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (credential.user != null) {
        // Update display name
        await credential.user!.updateDisplayName(_nameController.text.trim());

        // Register user profile in Firestore
        final result = await FirestoreService.registerUser(
          realName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          emergencyNumber: _emergencyController.text.trim(),
        );

        if (result.success) {
          _showMessage('Account created successfully!');
          _clearForm();
        } else {
          _showMessage('Profile registration failed: ${result.message}');
        }
      }
    } on FirebaseAuthException catch (e) {
      _showMessage('Sign up failed: ${_getAuthErrorMessage(e)}');
    } catch (e) {
      _showMessage('Error: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _signIn() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showMessage('Please enter email and password');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      _showMessage('Signed in successfully!');
      _clearForm();
    } on FirebaseAuthException catch (e) {
      _showMessage('Sign in failed: ${_getAuthErrorMessage(e)}');
    } catch (e) {
      _showMessage('Error: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      setState(() {
        _messages.clear();
        _friendRequests.clear();
      });
      _showMessage('Signed out successfully');
    } catch (e) {
      _showMessage('Sign out failed: $e');
    }
  }

  Future<void> _testFirestoreConnection() async {
    setState(() => _isLoading = true);

    final result = await FirestoreService.testConnection();
    _showMessage(result.success ?
    '✅ Firestore connection successful!' :
    '❌ Firestore connection failed: ${result.message}');

    setState(() => _isLoading = false);
  }

  Future<void> _sendTestMessage() async {
    if (_messageController.text.isEmpty) {
      _showMessage('Please enter a message');
      return;
    }

    if (!FirestoreService.isAuthenticated) {
      _showMessage('Please sign in first');
      return;
    }

    setState(() => _isLoading = true);

    // For demo, send message to yourself
    final result = await FirestoreService.sendMessage(
      recipientId: FirestoreService.currentUserId!,
      content: _messageController.text.trim(),
      messageType: 'test_message',
    );

    _showMessage(result.success ?
    '✅ Message sent successfully!' :
    '❌ Message failed: ${result.message}');

    if (result.success) {
      _messageController.clear();
    }

    setState(() => _isLoading = false);
  }

  Future<void> _logTestActivity() async {
    if (!FirestoreService.isAuthenticated) {
      _showMessage('Please sign in first');
      return;
    }

    setState(() => _isLoading = true);

    final result = await FirestoreService.logActivity(
      action: 'test_activity',
      details: 'Testing Firestore integration from Flutter app',
      metadata: {
        'timestamp': DateTime.now().toIso8601String(),
        'platform': 'flutter',
        'test': true,
      },
    );

    _showMessage(result.success ?
    '✅ Activity logged successfully!' :
    '❌ Activity logging failed: ${result.message}');

    setState(() => _isLoading = false);
  }

  void _clearForm() {
    _emailController.clear();
    _passwordController.clear();
    _nameController.clear();
    _phoneController.clear();
    _emergencyController.clear();
    _messageController.clear();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'Email already in use';
      case 'weak-password':
        return 'Password is too weak';
      case 'invalid-email':
        return 'Invalid email address';
      default:
        return e.message ?? 'Authentication error';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firestore Integration Test'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card
            Card(
              color: _currentUser != null ? Colors.green[50] : Colors.red[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Authentication Status',
                      style: Theme
                          .of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(_status),
                    if (_currentUser != null) ...[
                      const SizedBox(height: 8),
                      Text('User ID: ${_currentUser!.uid}'),
                      Text('Email: ${_currentUser!.email}'),
                      Text('Display Name: ${_currentUser!.displayName ??
                          'Not set'}'),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Authentication Section
            if (_currentUser == null) ...[
              Text(
                'Sign Up / Sign In',
                style: Theme
                    .of(context)
                    .textTheme
                    .headlineSmall,
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'Password *',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name * (for sign up)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number (for sign up)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _emergencyController,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact (for sign up)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signUp,
                      child: const Text('Sign Up'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signIn,
                      child: const Text('Sign In'),
                    ),
                  ),
                ],
              ),
            ] else
              ...[
                // Authenticated User Section
                Text(
                  'Firestore Operations',
                  style: Theme
                      .of(context)
                      .textTheme
                      .headlineSmall,
                ),
                const SizedBox(height: 16),

                ElevatedButton(
                  onPressed: _isLoading ? null : _testFirestoreConnection,
                  child: const Text('Test Firestore Connection'),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    labelText: 'Test Message',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),

                ElevatedButton(
                  onPressed: _isLoading ? null : _sendTestMessage,
                  child: const Text('Send Test Message'),
                ),
                const SizedBox(height: 12),

                ElevatedButton(
                  onPressed: _isLoading ? null : _logTestActivity,
                  child: const Text('Log Test Activity'),
                ),
                const SizedBox(height: 12),

                ElevatedButton(
                  onPressed: _signOut,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Sign Out'),
                ),

                const SizedBox(height: 20),

                // Messages Section
                Text(
                  'Messages (${_messages.length})',
                  style: Theme
                      .of(context)
                      .textTheme
                      .titleMedium,
                ),
                const SizedBox(height: 8),

                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _messages.isEmpty
                      ? const Center(child: Text('No messages'))
                      : ListView.builder(
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return ListTile(
                        title: Text(message['content'] ?? 'No content'),
                        subtitle: Text(
                          'Type: ${message['messageType'] ?? 'unknown'} | '
                              'Status: ${message['status'] ?? 'unknown'}',
                        ),
                        dense: true,
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Friend Requests Section
                Text(
                  'Friend Requests (${_friendRequests.length})',
                  style: Theme
                      .of(context)
                      .textTheme
                      .titleMedium,
                ),
                const SizedBox(height: 8),

                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _friendRequests.isEmpty
                      ? const Center(child: Text('No friend requests'))
                      : ListView.builder(
                    itemCount: _friendRequests.length,
                    itemBuilder: (context, index) {
                      final request = _friendRequests[index];
                      return ListTile(
                        title: Text('From: ${request['fromUserId'] ??
                            'Unknown'}'),
                        subtitle: Text('Status: ${request['status'] ??
                            'unknown'}'),
                        dense: true,
                      );
                    },
                  ),
                ),
              ],

            const SizedBox(height: 20),

            // Loading Indicator
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emergencyController.dispose();
    _messageController.dispose();
    super.dispose();
  }
}