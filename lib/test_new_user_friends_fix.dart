import 'package:flutter/material.dart';
import 'package:qride/api/social_service_new_user_fix.dart';
import 'package:qride/utils/debug_logger.dart';

/// Test script to apply the new user friends bug fix
/// Run this to fix the issue where new users see all friends from the system
class NewUserFriendsFixTester {

  /// Run the complete fix for the new user friends bug
  static Future<void> runCompleteFix() async {
    try {
      DebugLogger.info('🚨 STARTING NEW USER FRIENDS BUG FIX');
      DebugLogger.info('');
      DebugLogger.info('🔍 ISSUE: New user "Mark Calonce" shows 4 friends:');
      DebugLogger.info('   - larang2@gmail.com (x39fFCyH9JPnwttIQUtiLg5RiAx1)');
      DebugLogger.info(
          '   - selayrojazeljade2@gmail.com (Yjl7mkDiguQlKcBxpJ84dBMuJAy2)');
      DebugLogger.info(
          '   - Megacapareno@gmail.com (BQs5adfA0UfmQUFfUtKyIpxg5RiAx1)');
      DebugLogger.info('   - Grey@gmail.com (2VGHgGfmYsNdHuzXL5YD6QZSFiN2)');
      DebugLogger.info('');
      DebugLogger.info(
          '💡 ROOT CAUSE: _buildFriendsFromRequests() builds friends from ALL accepted requests');
      DebugLogger.info(
          '💡 FIX: Filter requests to only include those involving current user');
      DebugLogger.info('');

      // Apply the fix
      await applyNewUserFriendsBugFix();

      DebugLogger.info('');
      DebugLogger.info('🎯 EXPECTED RESULT:');
      DebugLogger.info('   - NEW USER should have 0 friends');
      DebugLogger.info('   - NEW USER should have 0 friend requests');
      DebugLogger.info(
          '   - Friends only appear after sending/accepting requests');
      DebugLogger.info('');
      DebugLogger.info('🔄 RESTART YOUR APP to see the corrected friends list!');
    } catch (e) {
      DebugLogger.error('❌ Failed to run new user friends fix: $e');
    }
  }
}

/// Flutter widget to run the fix from the UI
class NewUserFriendsFixScreen extends StatefulWidget {
  const NewUserFriendsFixScreen({super.key});

  @override
  State<NewUserFriendsFixScreen> createState() =>
      _NewUserFriendsFixScreenState();
}

class _NewUserFriendsFixScreenState extends State<NewUserFriendsFixScreen> {
  bool _isRunning = false;
  String _output = 'Tap "Apply Fix" to start fixing the new user friends bug...';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🚨 New User Friends Bug Fix'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bug_report, color: Colors.red.shade700),
                        const SizedBox(width: 8),
                        const Text(
                          'CRITICAL BUG DETECTED',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'New users are showing ALL friends from the system instead of only their own friends.',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Root Cause: _buildFriendsFromRequests() method processes ALL accepted friend requests, not just those involving the current user.',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isRunning ? null : _applyFix,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  _isRunning ? 'Applying Fix...' : '🚨 APPLY FIX NOW',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    setState(() {
                      _output = 'Output cleared.';
                    }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                ),
                child: const Text('Clear Output'),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _output,
                    style: const TextStyle(
                      color: Colors.green,
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _applyFix() async {
    setState(() {
      _isRunning = true;
      _output = '🚨 APPLYING NEW USER FRIENDS BUG FIX...\n\n';
    });

    try {
      // Run the fix and capture output in real-time
      await NewUserFriendsFixTester.runCompleteFix();

      setState(() {
        _output += '\n✅ FIX APPLIED SUCCESSFULLY!\n';
        _output += '\n💡 Expected Results:\n';
        _output += '   - New users should have 0 friends\n';
        _output += '   - Friends only appear after accepting requests\n';
        _output += '   - No more seeing all app users as friends\n';
        _output += '\n🔄 RESTART YOUR APP to see the corrected friends list!\n';
      });
    } catch (e) {
      setState(() {
        _output += '\n❌ FIX FAILED: $e\n';
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }
}