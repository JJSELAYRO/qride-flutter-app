class EmergencyConfig {
  // Emergency Contact Configuration
  static const int maxEmergencyContacts = 5;
  static const List<String> _defaultEmergencyNumbers = [
    '09123456789', // Replace with actual emergency numbers
    '09987654321',
  ];

  // 🔥 NEW: SMS API Configuration (Provider-based, not using user's load)
  static const Map<String, dynamic> smsApiConfig = {
    // Semaphore SMS API Configuration (Philippines)
    'provider': 'semaphore',
    'apiUrl': 'https://api.semaphore.co/api/v4/messages',
    'apiKey': 'YOUR_SEMAPHORE_API_KEY',
    // Replace with your actual API key
    'senderId': 'QRide',
    // Your sender name (if supported by provider)

    // Alternative providers (uncomment to use)
    // 'provider': 'twilio',
    // 'apiUrl': 'https://api.twilio.com/2010-04-01/Accounts/YOUR_ACCOUNT_SID/Messages.json',
    // 'accountSid': 'YOUR_TWILIO_ACCOUNT_SID',
    // 'authToken': 'YOUR_TWILIO_AUTH_TOKEN',
    // 'fromNumber': '+1234567890',

    // SMS Settings
    'maxMessageLength': 160,
    'retryAttempts': 3,
    'timeoutSeconds': 10,
  };

  // Emergency Message Templates
  static const Map<String, String> messageTemplates = {
    'rideStart':
        'EMERGENCY: Passenger {passengerName} started ride on {date} {time} with driver {driverName}, plate# {plateNumber}, permit# {mtopNumber}. Location: {location}. From QRide Safety System.',
    'rideStartShort':
        'Passenger {passengerName} ride on {date} {time} driver {driverName} plate# {plateNumber} permit# {mtopNumber} - QRide Alert',
    'emergency':
        'EMERGENCY ALERT: {passengerName} needs help! Last known location: {location}. Time: {time}. Please check on them immediately. - QRide Safety',
  };

  // Test/Development Configuration
  static const bool useTestMode = true; // Set to false in production
  static const List<String> testNumbers = [
    '09123456789', // Your test number
    // Add more test numbers for development
  ];

  // =================================================================
  // VALIDATION HELPERS
  // =================================================================

  /// Validates if a phone number is a valid Philippine mobile number
  static bool isValidPhilippineNumber(String phoneNumber) {
    // Remove all non-digit characters
    final digitsOnly = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

    // Check for valid Philippine mobile number patterns
    // Format: 09XXXXXXXXX (11 digits) or 639XXXXXXXXX (12 digits)
    if (digitsOnly.length == 11 && digitsOnly.startsWith('09')) {
      return true;
    } else if (digitsOnly.length == 12 && digitsOnly.startsWith('63')) {
      return true;
    }

    return false;
  }

  /// Normalizes a Philippine phone number to standard format (09XXXXXXXXX)
  static String normalizePhilippineNumber(String phoneNumber) {
    // Remove all non-digit characters except +
    String normalized = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    // Handle different formats
    if (normalized.startsWith('+63')) {
      normalized = '0${normalized.substring(3)}';
    } else if (normalized.startsWith('63') && normalized.length == 12) {
      normalized = '0${normalized.substring(2)}';
    }

    return normalized;
  }

  // =================================================================
  // EMERGENCY CONTACTS MANAGEMENT
  // =================================================================

  /// Gets default emergency contacts based on user preference or location
  static List<String> getDefaultEmergencyContacts() {
    return List.from(_defaultEmergencyNumbers);
  }

  /// Gets test emergency contacts for development/testing
  static List<String> getTestEmergencyContacts() {
    return List.from(testNumbers);
  }

  /// Formats ride start notification with actual data including passenger name
  static String formatRideStartMessage({
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    required String location,
    required DateTime timestamp,
    String? passengerName,
  }) {
    // Get the appropriate template
    final template = messageTemplates['rideStart']!;

    // Format the timestamp
    final formattedTime = _formatTime(timestamp);
    final formattedDate = _formatDate(timestamp);
    final passenger = passengerName ?? "Passenger";

    return template
        .replaceAll('{passengerName}', passenger)
        .replaceAll('{date}', formattedDate)
        .replaceAll('{time}', formattedTime)
        .replaceAll('{driverName}', driverName)
        .replaceAll('{plateNumber}', plateNumber)
        .replaceAll('{mtopNumber}', mtopNumber)
        .replaceAll('{location}', location);
  }

  /// Format time helper method
  static String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:$minute $period';
  }

  /// Format date helper method
  static String _formatDate(DateTime dateTime) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year}';
  }

  /// Format emergency contact for display
  static String formatEmergencyContactForDisplay(String contact) {
    final normalized = normalizePhilippineNumber(contact);

    // Format as: 0917 123 4567
    if (normalized.length == 11 && normalized.startsWith('09')) {
      return '${normalized.substring(0, 4)} ${normalized.substring(
          4, 7)} ${normalized.substring(7)}';
    }

    return normalized;
  }

  /// Gets the appropriate SMS service number for a carrier
  /// This is used by balance detection service for carrier-specific SMS codes
  static String getSMSServiceNumber(String carrier, String service) {
    // Philippine carrier SMS service numbers
    switch (carrier.toLowerCase()) {
      case 'globe':
        return service == 'balance' ? '8080' : '8080';
      case 'smart':
        return service == 'balance' ? '214' : '214';
      case 'tnt':
      case 'talk n text':
        return service == 'balance' ? '214' : '214';
      case 'dito':
        return service == 'balance' ? '155' : '155';
      case 'sun':
        return service == 'balance' ? '123' : '123';
      default:
        return '8080'; // Default to Globe
    }
  }
}