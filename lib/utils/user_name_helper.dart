import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class UserNameHelper {
  /// Extract a proper display name from Firebase user or email with enhanced fallbacks
  static String extractDisplayName({
    String? firebaseDisplayName,
    String? email,
    String? existingDisplayName,
    String? phoneNumber, // 🔥 NEW: Additional data source
    String? userId, // 🔥 NEW: For intelligent ID-based names
  }) {
    // Priority 1: Firebase display name (if valid)
    if (isValidDisplayName(firebaseDisplayName)) {
      final formatted = formatDisplayName(firebaseDisplayName);
      if (kDebugMode) {
        debugPrint('✅ Using Firebase display name: $formatted');
      }
      return formatted;
    }

    // Priority 2: Existing display name (if valid)  
    if (isValidDisplayName(existingDisplayName)) {
      final formatted = formatDisplayName(existingDisplayName);
      if (kDebugMode) {
        debugPrint('✅ Using existing display name: $formatted');
      }
      return formatted;
    }

    // Priority 3: Extract from email
    if (email?.isNotEmpty == true) {
      final extractedName = _extractNameFromEmail(email!);
      if (isValidDisplayName(extractedName)) {
        final formatted = formatDisplayName(extractedName);
        if (kDebugMode) {
          debugPrint('✅ Extracted name from email ($email): $formatted');
        }
        return formatted;
      }
    }

    // Priority 4: Check session storage
    final sessionName = _getStoredDisplayName();
    if (isValidDisplayName(sessionName)) {
      final formatted = formatDisplayName(sessionName);
      if (kDebugMode) {
        debugPrint('✅ Using stored session name: $formatted');
      }
      return formatted;
    }

    // Priority 5: Generate from email username if available
    if (email?.contains('@') == true) {
      final username = email!.split('@').first;
      if (username.isNotEmpty && username.length > 1) {
        final generatedName = '${username[0].toUpperCase()}${username.substring(
            1).toLowerCase()}';
        if (kDebugMode) {
          debugPrint('✅ Generated name from email username: $generatedName');
        }
        return generatedName;
      }
    }

    // 🔥 NEW Priority 6: Enhanced email domain-based name generation
    if (email?.isNotEmpty == true) {
      final intelligentName = _generateIntelligentNameFromEmail(email!);
      if (isValidDisplayName(intelligentName)) {
        if (kDebugMode) {
          debugPrint(
              '✅ Generated intelligent name from email: $intelligentName');
        }
        return intelligentName;
      }
    }

    // 🔥 NEW Priority 7: Phone number-based name generation
    if (phoneNumber?.isNotEmpty == true) {
      final phoneBasedName = _generateNameFromPhoneNumber(phoneNumber!);
      if (isValidDisplayName(phoneBasedName)) {
        if (kDebugMode) {
          debugPrint('✅ Generated name from phone number: $phoneBasedName');
        }
        return phoneBasedName;
      }
    }

    // 🔥 NEW Priority 8: Intelligent ID-based name generation
    if (userId?.isNotEmpty == true) {
      final idBasedName = _generateNameFromUserId(userId!);
      if (isValidDisplayName(idBasedName)) {
        if (kDebugMode) {
          debugPrint('✅ Generated name from user ID: $idBasedName');
        }
        return idBasedName;
      }
    }

    // 🔥 NEW Priority 9: Contextual name generation based on available data
    final contextualName = _generateContextualName(
      email: email,
      phoneNumber: phoneNumber,
      userId: userId,
    );
    if (isValidDisplayName(contextualName)) {
      if (kDebugMode) {
        debugPrint('✅ Generated contextual name: $contextualName');
      }
      return contextualName;
    }

    // 🔥 ENHANCED Fallback: More intelligent default name (never generic "QRide User")
    final enhancedFallback = _generateEnhancedFallbackName(
      email: email,
      phoneNumber: phoneNumber,
      userId: userId,
    );

    if (kDebugMode) {
      debugPrint('⚠️ Using enhanced fallback name: $enhancedFallback');
    }
    return enhancedFallback;
  }

  /// Check if a display name is valid (not empty, null, or "Unknown")
  static bool isValidDisplayName(String? name) {
    if (name
        ?.trim()
        .isEmpty != false) {
      return false;
    }

    final trimmedName = name!.trim().toLowerCase();

    // Filter out common invalid names
    final invalidNames = [
      'null',
      'unknown',
      'undefined',
      'user',
      '',
      ' ',
      'anonymous',
      'guest',
      'temp',
      'test',
    ];

    // Check if the name is in the invalid list
    if (invalidNames.contains(trimmedName)) {
      if (kDebugMode) {
        debugPrint('❌ Invalid display name detected: $name');
      }
      return false;
    }

    // Check if name is too short (less than 2 characters)
    if (trimmedName.length < 2) {
      if (kDebugMode) {
        debugPrint('❌ Display name too short: $name');
      }
      return false;
    }

    // Check if name is just numbers
    if (RegExp(r'^\d+$').hasMatch(trimmedName)) {
      if (kDebugMode) {
        debugPrint('❌ Display name is just numbers: $name');
      }
      return false;
    }

    if (kDebugMode) {
      debugPrint('✅ Valid display name: $name');
    }
    return true;
  }

  /// Extract a formatted name from email address
  static String _extractNameFromEmail(String email) {
    try {
      final emailPart = email
          .split('@')
          .first;
      if (emailPart.isEmpty) return '';

      // Clean the email part but keep it as full name
      String cleanName = emailPart
          .replaceAll('.', ' ')
          .replaceAll('_', ' ')
          .replaceAll('-', ' ')
          .replaceAll(RegExp(r'\d+'), '') // Remove numbers
          .trim();

      // Don't split compound names - keep them as full name
      // Just format it properly with proper capitalization
      if (cleanName.isNotEmpty) {
        // For compound names like "selayrojazeljade", keep as single word but properly capitalized
        if (cleanName
            .split(' ')
            .length == 1) {
          // Single compound word - capitalize first letter only
          return '${cleanName[0].toUpperCase()}${cleanName
              .substring(1)
              .toLowerCase()}';
        }
      }

      // For names with spaces, capitalize each word
      return cleanName
          .split(' ')
          .where((word) => word.isNotEmpty)
          .map((word) =>
      word.isNotEmpty
          ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
          : '')
          .join(' ')
          .trim();
    } catch (e) {
      debugPrint('Email name extraction failed: $e');
      return '';
    }
  }

  /// 🔥 NEW: Enhanced email domain-based intelligent name generation
  static String _generateIntelligentNameFromEmail(String email) {
    try {
      final parts = email.split('@');
      if (parts.length != 2) return '';
      final username = parts[0];
      final domain = parts[1]
          .split('.')
          .first;
      if (username.isEmpty || domain.isEmpty) return '';

      // Example: "jane.doe@gmail.com" -> "Jane Doe from Gmail"
      final name = _extractNameFromEmail(email);
      if (isValidDisplayName(name) && domain.length > 2) {
        return '$name from ${domain[0].toUpperCase()}${domain.substring(1)}';
      }
    } catch (e) {
      debugPrint('Intelligent email name generation failed: $e');
    }
    return '';
  }

  /// 🔥 NEW: Phone number-based name generation
  static String _generateNameFromPhoneNumber(String phone) {
    try {
      // Example: "+639171234567" -> "User 4567"
      final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (digits.length >= 4) {
        final lastDigits = digits.substring(digits.length - 4);
        return 'User $lastDigits';
      }
    } catch (e) {
      debugPrint('Phone-based name generation failed: $e');
    }
    return '';
  }

  /// 🔥 NEW: UserID-based name generation  
  static String _generateNameFromUserId(String userId) {
    try {
      // Use last 4 chars for uniqueness
      if (userId.length >= 4) {
        final tail = userId.substring(userId.length - 4);
        return 'User $tail';
      }
    } catch (e) {
      debugPrint('UserID-based name generation failed: $e');
    }
    return '';
  }

  /// 🔥 NEW: Contextual name generation (combines available info)
  static String _generateContextualName({
    String? email,
    String? phoneNumber,
    String? userId
  }) {
    // Try different mixes for best available info
    final parts = <String>[];

    if (email != null && email.isNotEmpty) {
      final fromEmail = _extractNameFromEmail(email);
      if (isValidDisplayName(fromEmail)) parts.add(fromEmail);
    }

    if (phoneNumber != null && phoneNumber.isNotEmpty) {
      final digits = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
      if (digits.length >= 3) {
        parts.add('(${digits.substring(digits.length - 3)})');
      }
    }

    if (userId != null && userId.isNotEmpty && userId.length >= 3) {
      parts.add(userId.substring(userId.length - 3));
    }

    if (parts.isNotEmpty) {
      return parts.join(' ');
    }
    return '';
  }

  /// 🔥 NEW: Enhanced ultimate fallback name (NEVER returns generic "QRide User")
  static String _generateEnhancedFallbackName({
    String? email,
    String? phoneNumber,
    String? userId
  }) {
    // Try to create a meaningful composite user tag
    String tag = '';

    if (email != null && email.isNotEmpty) {
      tag = email
          .split('@')
          .first;
      if (tag.length > 8) tag = tag.substring(0, 8); // Limit length
    } else if (phoneNumber != null && phoneNumber.isNotEmpty) {
      tag = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
      if (tag.length > 4) tag = tag.substring(tag.length - 4);
    } else if (userId != null && userId.isNotEmpty) {
      tag = userId.length >= 4 ? userId.substring(userId.length - 4) : userId;
    } else {
      // Even if we have NO data, create a unique identifier
      tag = 'NewUser${DateTime
          .now()
          .millisecondsSinceEpoch % 10000}';
    }

    // Always ensure uniqueness in debug mode
    if (kDebugMode) {
      tag = '$tag${DateTime
          .now()
          .millisecondsSinceEpoch % 10000}';
    }

    // Return meaningful name, never generic
    return 'QRider_$tag';
  }

  /// Get stored display name from session
  static String? _getStoredDisplayName() {
    try {
      if (Hive.isBoxOpen('user_session')) {
        final sessionBox = Hive.box('user_session');
        return sessionBox.get('display_name') as String?;
      }
    } catch (e) {
      debugPrint('Session name retrieval failed: $e');
    }
    return null;
  }

  /// Store display name in session for quick access
  static Future<void> storeDisplayName(String displayName) async {
    try {
      if (isValidDisplayName(displayName)) {
        // 🔥 FIX: Ensure session box is open before using it
        Box sessionBox;
        if (Hive.isBoxOpen('user_session')) {
          sessionBox = Hive.box('user_session');
        } else {
          try {
            sessionBox = await Hive.openBox('user_session');
          } catch (e) {
            // If we can't open the session box, just skip saving
            if (kDebugMode) {
              debugPrint(
                  '⚠️ Could not open user_session box, skipping session save: $e');
            }
            return;
          }
        }

        await sessionBox.put('display_name', displayName);
        await sessionBox.put('last_updated', DateTime.now().toIso8601String());

        if (kDebugMode) {
          debugPrint('✅ Display name stored in session: $displayName');
        }
      }
    } catch (e) {
      debugPrint('Session name storage failed: $e');
    }
  }

  /// Generate safe initials from display name
  static String generateInitials(String displayName) {
    if (!isValidDisplayName(displayName)) {
      return 'QR';
    }

    try {
      final cleanName = displayName.trim();

      // Remove numbers and special characters for better initials
      final lettersOnly = cleanName.replaceAll(RegExp(r'[^a-zA-Z\s]'), '');

      // Split by spaces first
      final words = lettersOnly
          .split(' ')
          .where((word) => word.isNotEmpty)
          .toList();

      if (words.length >= 2) {
        // Use first letter of first two words (e.g., "Selay Roja" -> "SR")
        return '${words[0][0].toUpperCase()}${words[1][0].toUpperCase()}';
      } else if (words.isNotEmpty && words[0].isNotEmpty) {
        final word = words[0];

        // For single words, create meaningful initials
        if (word.length >= 2) {
          if (word.length <= 6) {
            // For short names like "Selay", use first two letters (e.g., "SE")
            return '${word[0].toUpperCase()}${word[1].toUpperCase()}';
          } else {
            // For longer single words, use first and middle letter (e.g., "Selayro" -> "SL")
            final middleIndex = word.length ~/ 2;
            return '${word[0].toUpperCase()}${word[middleIndex].toUpperCase()}';
          }
        } else {
          return '${word[0].toUpperCase()}R';
        }
      }

      // Fallback to first two characters
      if (cleanName.length >= 2) {
        return '${cleanName[0].toUpperCase()}${cleanName[1].toUpperCase()}';
      } else if (cleanName.isNotEmpty) {
        return '${cleanName[0].toUpperCase()}R';
      }
    } catch (e) {
      debugPrint('Initial generation failed: $e');
    }

    return 'QR';
  }

  /// Validate and format a display name
  static String formatDisplayName(String? input) {
    if (!isValidDisplayName(input)) {
      return 'QRide User';
    }

    try {
      return input!
          .trim()
          .split(' ')
          .map((word) =>
      word.isNotEmpty
          ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
          : '')
          .join(' ')
          .trim();
    } catch (e) {
      debugPrint('Name formatting failed: $e');
      return input!;
    }
  }
}