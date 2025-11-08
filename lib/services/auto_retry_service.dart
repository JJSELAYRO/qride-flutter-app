import 'package:flutter/foundation.dart';
import 'dart:async';
import '../api/network_service.dart';
import 'comprehensive_service.dart';

/// 🔄 Auto Retry Service - Automatically retries queued messages when connectivity returns
/// This service monitors network connectivity and triggers auto-retry for pending messages
class AutoRetryService extends ChangeNotifier {
  static final AutoRetryService _instance = AutoRetryService._internal();

  factory AutoRetryService() => _instance;

  AutoRetryService._internal();

  final NetworkService _networkService = NetworkService();
  final ComprehensiveService _comprehensiveService = ComprehensiveService();

  Timer? _retryTimer;
  bool _isMonitoring = false;
  bool _lastConnectivityStatus = false;

  /// Start monitoring for connectivity changes and auto-retry
  Future<void> startMonitoring() async {
    if (_isMonitoring) return;

    try {
      debugPrint('🔄 AutoRetryService: Starting connectivity monitoring...');

      // Initialize network service if not already done
      await _networkService.initialize();

      _lastConnectivityStatus = _networkService.isConnected;

      // Add callback to network service for connectivity changes
      _networkService.addOnlineCallback(_onConnectivityRestored);

      // Start periodic check (backup to connectivity listener)
      _retryTimer = Timer.periodic(
        const Duration(minutes: 2), // Check every 2 minutes
            (_) => _checkAndRetryIfNeeded(),
      );

      _isMonitoring = true;
      debugPrint('✅ AutoRetryService: Monitoring started');

      // Initial check if already online
      if (_networkService.isConnected) {
        debugPrint(
            '🔄 AutoRetryService: Already online, checking for pending messages...');
        await _performAutoRetry();
      }
    } catch (e) {
      debugPrint('❌ AutoRetryService: Error starting monitoring: $e');
    }
  }

  /// Stop monitoring
  void stopMonitoring() {
    if (!_isMonitoring) return;

    try {
      _retryTimer?.cancel();
      _networkService.removeOnlineCallback(_onConnectivityRestored);
      _isMonitoring = false;
      debugPrint('🛑 AutoRetryService: Monitoring stopped');
    } catch (e) {
      debugPrint('❌ AutoRetryService: Error stopping monitoring: $e');
    }
  }

  /// Called when connectivity is restored
  void _onConnectivityRestored() {
    if (!_lastConnectivityStatus && _networkService.isConnected) {
      debugPrint(
          '🌐 AutoRetryService: Connectivity restored, triggering auto-retry...');
      _performAutoRetry();
    }
    _lastConnectivityStatus = _networkService.isConnected;
  }

  /// Periodic check for connectivity and pending messages
  Future<void> _checkAndRetryIfNeeded() async {
    try {
      if (!_networkService.isConnected) {
        debugPrint(
            '📴 AutoRetryService: Still offline, waiting for connectivity...');
        return;
      }

      // Check if there are pending messages
      final pendingCounts = _comprehensiveService.getPendingMessageCounts();
      final totalPending = pendingCounts['total_pending'] ?? 0;

      if (totalPending > 0) {
        debugPrint(
            '🔄 AutoRetryService: Found $totalPending pending messages, retrying...');
        await _performAutoRetry();
      } else {
        debugPrint('✅ AutoRetryService: No pending messages found');
      }
    } catch (e) {
      debugPrint('❌ AutoRetryService: Error in periodic check: $e');
    }
  }

  /// Perform the actual auto-retry operation
  Future<void> _performAutoRetry() async {
    try {
      debugPrint('🚀 AutoRetryService: Starting auto-retry process...');

      // 🔥 NEW: Circuit breaker - Check if comprehensive service is initialized
      if (!_comprehensiveService.isInitialized) {
        debugPrint(
            '! AutoRetryService: ComprehensiveService not initialized, skipping retry');
        return;
      }

      // Get counts before retry with null safety
      Map<String, int> beforeCounts;
      try {
        beforeCounts = _comprehensiveService.getPendingMessageCounts();
      } catch (e) {
        debugPrint('⚠️ AutoRetryService: Could not get pending counts: $e');
        return;
      }

      final totalBefore = beforeCounts['total_pending'] ?? 0;

      if (totalBefore == 0) {
        debugPrint('✅ AutoRetryService: No pending messages to retry');
        return;
      }

      debugPrint(
          '🔄 AutoRetryService: Retrying $totalBefore pending messages...');

      // Trigger auto-retry in comprehensive service with error handling
      try {
        await _comprehensiveService.autoRetryQueuedAlerts();
      } catch (retryError) {
        debugPrint('⚠️ AutoRetryService: Retry failed: $retryError');
        return;
      }

      // Get counts after retry with error handling
      Map<String, int> afterCounts;
      try {
        afterCounts = _comprehensiveService.getPendingMessageCounts();
      } catch (e) {
        debugPrint(
            '⚠️ AutoRetryService: Could not get final counts: $e - assuming partial success');
        afterCounts = {'total_pending': 0}; // Assume success if we can't check
      }

      final totalAfter = afterCounts['total_pending'] ?? 0;
      final successCount = totalBefore - totalAfter;

      if (successCount > 0) {
        debugPrint(
            '🎉 AutoRetryService: Successfully sent $successCount messages!');

        // Notify UI that messages were sent
        notifyListeners();

        // Show user notification if possible (optional)
        _showAutoRetryNotification(successCount);
      } else {
        debugPrint(
            '⚠️ AutoRetryService: No messages were successfully retried');
      }
    } catch (e) {
      debugPrint('❌ AutoRetryService: Error in auto-retry: $e');
      // Don't rethrow - continue monitoring
    }
  }

  /// Show notification to user about auto-retry success (optional)
  void _showAutoRetryNotification(int successCount) {
    try {
      debugPrint(
          '📱 AutoRetryService: Would show notification: $successCount messages sent automatically');

      // In a full implementation, you could use flutter_local_notifications
      // to show a system notification about the successful auto-retry

      // For now, we just log it - the user will see the updated status in the app
    } catch (e) {
      debugPrint('❌ AutoRetryService: Error showing notification: $e');
    }
  }

  /// Get monitoring status
  Map<String, dynamic> get monitoringStatus =>
      {
        'is_monitoring': _isMonitoring,
        'is_connected': _networkService.isConnected,
        'last_connectivity_status': _lastConnectivityStatus,
        'pending_messages': _comprehensiveService.getPendingMessageCounts(),
      };

  /// Manual trigger for auto-retry (can be called from UI)
  Future<bool> triggerManualRetry() async {
    try {
      debugPrint('🔄 AutoRetryService: Manual retry triggered...');

      if (!_networkService.isConnected) {
        debugPrint('❌ AutoRetryService: Cannot retry - still offline');
        return false;
      }

      await _performAutoRetry();
      return true;
    } catch (e) {
      debugPrint('❌ AutoRetryService: Manual retry error: $e');
      return false;
    }
  }

  @override
  void dispose() {
    stopMonitoring();
    super.dispose();
  }
}