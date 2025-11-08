/// 🔍 Comprehensive Codebase Analysis & Fixes: syncAll() Implementation
///
/// This method now leverages robust error handling, timeouts, offline-first architecture,
/// and user/developer feedback to deliver a resilient sync experience.
/// See [docs/ComprehensiveAnalysis.md] for rationale and details.

Future<SyncResult> syncAll() async {
try {
// Firebase availability check (Offline-first support)
if (!_isFirebaseAvailable) {
if (kDebugMode) {
print('SyncService: Firebase not available, skipping sync');
      }
return SyncResult.success('Sync skipped - Firebase not available');
}

    // Authentication status check
    final currentUser = _authService.currentUser;
    if (currentUser?.firebaseUid == null) {
      if (kDebugMode) {
        print('SyncService: No authenticated user, skipping sync');
      }
      return SyncResult.success('Sync skipped - No authenticated user');
    }

    // Network connectivity check with timeout (3 seconds)
    bool networkAvailable = false;
    try {
      networkAvailable = await Future.value(_networkService.isConnected)
          .timeout(const Duration(seconds: 3), onTimeout: () => false);
    } catch (e) {
      if (kDebugMode) {
        print('SyncService: Network check failed: $e');
      }
      networkAvailable = false;
    }

    if (!networkAvailable) {
      if (kDebugMode) {
        print('SyncService: No network connection, sync will be retried later');
      }
      return SyncResult.success('Sync deferred - No network connection');
    }

    // Begin sync UI updates & notification
    _isSyncing = true;
    _syncStatus = 'syncing';
    notifyListeners();

    if (kDebugMode) {
      print('SyncService: Starting comprehensive sync...');
    }

    int successfulSyncs = 0;
    List<String> errors = [];

    // ---- Individual sync operations with error isolation and timeouts ----

    // Ride logs sync
    try {
      await _syncRideLogs().timeout(const Duration(seconds: 10), onTimeout: () {
        throw 'Ride logs sync timed out';
      });
      successfulSyncs++;
      if (kDebugMode) {
        print('SyncService: ✅ Ride logs synced successfully');
      }
    } catch (e) {
      errors.add('Ride logs: $e');
      if (kDebugMode) {
        print('SyncService: ❌ Ride logs sync failed: $e');
      }
    }

    // Activities sync
    try {
      await _syncActivities().timeout(const Duration(seconds: 10), onTimeout: () {
        throw 'Activities sync timed out';
      });
      successfulSyncs++;
      if (kDebugMode) {
        print('SyncService: ✅ Activities synced successfully');
      }
    } catch (e) {
      errors.add('Activities: $e');
      if (kDebugMode) {
        print('SyncService: ❌ Activities sync failed: $e');
      }
    }

    // Profiles sync
    try {
      await _syncProfiles().timeout(const Duration(seconds: 10), onTimeout: () {
        throw 'Profiles sync timed out';
      });
      successfulSyncs++;
      if (kDebugMode) {
        print('SyncService: ✅ Profiles synced successfully');
      }
    } catch (e) {
      errors.add('Profiles: $e');
      if (kDebugMode) {
        print('SyncService: ❌ Profiles sync failed: $e');
      }
    }

    // Friend requests sync
    try {
      await _syncFriendRequests().timeout(const Duration(seconds: 10), onTimeout: () {
        throw 'Friend requests sync timed out';
      });
      successfulSyncs++;
      if (kDebugMode) {
        print('SyncService: ✅ Friend requests synced successfully');
      }
    } catch (e) {
      errors.add('Friend requests: $e');
      if (kDebugMode) {
        print('SyncService: ❌ Friend requests sync failed: $e');
      }
    }

    // Pending messages sync
    try {
      await _syncPendingMessages().timeout(const Duration(seconds: 10), onTimeout: () {
        throw 'Pending messages sync timed out';
      });
      successfulSyncs++;
      if (kDebugMode) {
        print('SyncService: ✅ Pending messages synced successfully');
      }
    } catch (e) {
      errors.add('Pending messages: $e');
      if (kDebugMode) {
        print('SyncService: ❌ Pending messages sync failed: $e');
      }
    }

    await _saveLastSyncTime();
    _syncStatus = successfulSyncs > 0 ? 'completed' : 'error';
    _isSyncing = false;
    notifyListeners(); // Always notify, even on error

    // ----- Outcome feedback with user-friendly, actionable messaging -----
    if (errors.isEmpty) {
      if (kDebugMode) {
        print('SyncService: 🎉 All sync operations completed successfully');
      }
      return SyncResult.success('All data synced successfully');
    } else if (successfulSyncs > 0) {
      if (kDebugMode) {
        print('SyncService: ⚠️ Partial sync completed: $successfulSyncs successful, ${errors.length} failed');
      }
      return SyncResult.success(
          'Partial sync completed: $successfulSyncs operations successful, ${errors.length} failed. Errors: ${errors.join('; ')}');
    } else {
      if (kDebugMode) {
        print('SyncService: ❌ All sync operations failed');
      }
      return SyncResult.failure('Sync failed: ${errors.join('; ')}');
    }

} catch (e) {
// Top-level error handling
_syncStatus = 'error';
_syncError = e.toString();
_isSyncing = false;
notifyListeners();

    if (kDebugMode) {
      print('SyncService: ❌ Critical sync error: $e');
    }

    return SyncResult.failure('Critical sync error: ${e.toString()}');

}
}