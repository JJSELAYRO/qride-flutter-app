import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore Error Handler - Gracefully handles Firestore permission and network errors
class FirestoreErrorHandler {
  /// Safely execute a Firestore set operation with error handling
  static Future<bool> safeSetDocument(DocumentReference docRef,
      Map<String, dynamic> data, {
        SetOptions? options,
        String? operationName,
  }) async {
    try {
      await docRef.set(data, options ?? SetOptions(merge: true));

      if (kDebugMode && operationName != null) {
        debugPrint('✅ Firestore: $operationName completed successfully');
      }

      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        if (kDebugMode) {
          debugPrint(
              '🔒 Firestore: Permission denied for $operationName - working offline');
          debugPrint(
              '💡 Solution: Update Firestore security rules and redeploy');
        }
      } else if (e.code == 'unavailable') {
        if (kDebugMode) {
          debugPrint(
              '📡 Firestore: Service unavailable for $operationName - working offline');
        }
      } else {
        if (kDebugMode) {
          debugPrint('❌ Firestore: Error in $operationName: ${e.message}');
        }
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Firestore: Unexpected error in $operationName: $e');
      }
      return false;
    }
  }

  /// Safely execute a Firestore get operation with error handling
  static Future<DocumentSnapshot?> safeGetDocument(DocumentReference docRef, {
    String? operationName,
  }) async {
    try {
      final doc = await docRef.get();

      if (kDebugMode && operationName != null) {
        debugPrint('✅ Firestore: $operationName read completed successfully');
      }

      return doc;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        if (kDebugMode) {
          debugPrint(
              '🔒 Firestore: Permission denied for $operationName - using fallback');
        }
      } else if (e.code == 'unavailable') {
        if (kDebugMode) {
          debugPrint(
              '📡 Firestore: Service unavailable for $operationName - using fallback');
        }
      } else {
        if (kDebugMode) {
          debugPrint('❌ Firestore: Error in $operationName: ${e.message}');
        }
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Firestore: Unexpected error in $operationName: $e');
      }
      return null;
    }
  }

  /// Check if an error is due to permissions and should be handled gracefully
  static bool isPermissionError(dynamic error) {
    if (error is FirebaseException) {
      return error.code == 'permission-denied';
    }
    return error.toString().toLowerCase().contains('permission');
  }

  /// Check if an error is due to network/availability issues
  static bool isNetworkError(dynamic error) {
    if (error is FirebaseException) {
      return error.code == 'unavailable' || error.code == 'deadline-exceeded';
    }
    final errorStr = error.toString().toLowerCase();
    return errorStr.contains('network') ||
        errorStr.contains('unavailable') ||
        errorStr.contains('timeout');
  }

  /// Get user-friendly error message
  static String getUserFriendlyError(dynamic error) {
    if (isPermissionError(error)) {
      return 'Working offline - data saved locally and will sync when permissions are updated';
    } else if (isNetworkError(error)) {
      return 'Working offline - data saved locally and will sync when connection improves';
    } else {
      return 'Saved locally - will sync when possible';
    }
  }
}

