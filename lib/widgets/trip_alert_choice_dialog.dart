import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/comprehensive_service.dart';
import '../api/emergency_contact_service.dart';
import '../api/auth_service.dart';
import '../models/trip_alert.dart';
import '../api/network_service.dart';
import '../models/profile.dart';

/// 🔥 Trip Alert Choice Dialog with Smart Recommendations and Friend Selection
class TripAlertChoiceDialog extends StatefulWidget {
  final String tripDetails;
  final String driverName;
  final String plateNumber;
  final String mtopNumber;

  const TripAlertChoiceDialog({
    super.key,
    required this.tripDetails,
    required this.driverName,
    required this.plateNumber,
    required this.mtopNumber,
  });

  @override
  State<TripAlertChoiceDialog> createState() => _TripAlertChoiceDialogState();
}

class _TripAlertChoiceDialogState extends State<TripAlertChoiceDialog> {
  TripAlertMethod? _selectedMethod;
  TripAlertRecommendation? _recommendation;
  SmartAlertOptions? _alertOptions;

  // 🔥 NEW: Friend selection state
  List<Profile> _availableFriends = [];
  Set<String> _selectedFriendIds = <String>{};
  bool _selectAllFriends = true; // Default to all friends selected

  // ENHANCED: New loading and error fields for fast alert option loading
  bool _isLoading = false;
  String? _error;

  bool _loading = true; // legacy
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    debugPrint('🔧 TripAlertChoiceDialog: initState called');
    debugPrint('   Driver: ${widget.driverName}');
    debugPrint('   Plate: ${widget.plateNumber}');
    debugPrint('   MTOP: ${widget.mtopNumber}');
    // ENHANCED: Start fast alert options load first, then recommendation load
    _loadAlertOptions().then((_) {
      // You may keep _loadRecommendation if necessary for additional logic, or refactor
      _loadRecommendation();
    });
  }

  // 🔥 NEW: Add the missing _sendAlert method (with friend selection support)
  Future<void> _sendAlert() async {
    if (_selectedMethod == null) return;

    // Handle manual SMS method
    if (_selectedMethod == TripAlertMethod.manualSms) {
      await _sendManualSms();
      return;
    }

    try {
      debugPrint('🚨 TripAlertChoiceDialog: Sending alert...');
      debugPrint('   Method: ${_selectedMethod == TripAlertMethod.appToApp
          ? "App-to-App"
          : "Manual SMS"}');
      debugPrint('   Driver: ${widget.driverName}');
      debugPrint('   Plate: ${widget.plateNumber}');
      debugPrint('   MTOP: ${widget.mtopNumber}');

      final comprehensiveService = Provider.of<ComprehensiveService>(
        context,
        listen: false,
      );

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
        const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Sending alert...'),
            ],
          ),
        ),
      );

      // If app-to-app, provide selected friends for sending
      if (_selectedMethod == TripAlertMethod.appToApp) {
        // Only send to selected friends
        if (_selectedFriendIds.isNotEmpty) {
          // Friends are selected, continue with alert
        } else {
          // No friends selected -- this should not happen; fallback: do not send
          Navigator.pop(context); // close loading dialog
          showDialog(
            context: context,
            builder: (context) =>
                AlertDialog(
                  title: const Text('No Friends Selected'),
                  content: const Text(
                      'Please select at least one QRide friend to send the alert.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
          );
          return;
        }
      }

      // Send the alert using the selected method and friends
      final result = await comprehensiveService.sendTripAlertWithChoice(
        tripDetails: widget.tripDetails,
        driverName: widget.driverName,
        plateNumber: widget.plateNumber,
        mtopNumber: widget.mtopNumber,
        method: _selectedMethod == TripAlertMethod.manualSms
            ? TripAlertMethod.manualSms
            : _selectedMethod!,
        selectedFriendIds: _selectedMethod == TripAlertMethod.appToApp
            ? _selectedFriendIds.toList()
            : null, // Only pass friend IDs for app-to-app alerts
      );

      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);
      }

      // Show result dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) =>
              AlertDialog(
                title: Text(result.success ? 'Alert Sent' : 'Alert Failed'),
                content: Text(result.message),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context); // Close result dialog
                      Navigator.pop(context); // Close choice dialog
                    },
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }

      debugPrint('✅ TripAlertChoiceDialog: Alert sending completed');
    } catch (e) {
      debugPrint('❌ TripAlertChoiceDialog: Error sending alert: $e');

      // Close loading dialog if still open
      if (mounted) {
        Navigator.pop(context);
      }

      // Show error dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) =>
              AlertDialog(
                title: const Text('Error'),
                content: Text('Failed to send alert: ${e.toString()}'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    }
  }

  /// NEW: Manual SMS - Launch messaging app with pre-filled message to emergency contacts
  Future<void> _sendManualSms() async {
    try {
      debugPrint('📲 TripAlertChoiceDialog: Initiating manual SMS send...');
      final emergencyContactService = Provider.of<EmergencyContactService>(
        context,
        listen: false,
      );

      // Get up-to-date emergency contacts (phone numbers)
      List<String> numbers = [];
      if (emergencyContactService.emergencyContacts.isNotEmpty) {
        numbers = emergencyContactService.emergencyContacts;
      }

      // Fall back to AuthService user profile if necessary
      if (numbers.isEmpty) {
        final authService = Provider.of<AuthService>(context, listen: false);
        final contact = authService.currentUser?.emergencyContact;
        if (contact != null && contact.isNotEmpty) {
          numbers.add(contact);
        }
      }
      if (numbers.isEmpty) {
        // Warn and abort if no contacts found
        showDialog(
          context: context,
          builder: (context) =>
              AlertDialog(
                title: const Text('No Emergency Contacts'),
                content: const Text(
                    'No emergency contact numbers found. Please add at least one emergency contact in settings.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
        return;
      }

      // Format sms: url scheme - device native
      String body = Uri.encodeComponent('🚨 QRIDE TRIP ALERT\n'
          'Trip Details: ${widget.tripDetails}\n'
          'Driver: ${widget.driverName}\n'
          'Plate: ${widget.plateNumber}\n'
          'MTOP: ${widget.mtopNumber}\n'
          '\n---\nThis message was manually prepared via QRide app.\n');

      // Use first contact if multiple, or join if platform supports multiple
      String recipients = numbers.join(',');
      // On Android, comma-separated, on iOS: only one number per sms: URL

      String smsUrl;
      if (Theme
          .of(context)
          .platform == TargetPlatform.iOS) {
        smsUrl = 'sms:${numbers.first}?&body=$body';
      } else {
        smsUrl = 'sms:$recipients?body=$body';
      }

      final uri = Uri.parse(smsUrl);

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        Navigator.pop(context); // Close dialog after launching
      } else {
        showDialog(
          context: context,
          builder: (context) =>
              AlertDialog(
                title: const Text('Error'),
                content: const Text('Could not open SMS app.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    } catch (e) {
      debugPrint('❌ TripAlertChoiceDialog: Failed to launch manual SMS: $e');
      showDialog(
        context: context,
        builder: (context) =>
            AlertDialog(
              title: const Text('Error'),
              content: Text('Could not start manual SMS: $e'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
      );
    }
  }

  /// 🔥 ENHANCED: Load alert options with fast timeout to prevent long waits
  Future<void> _loadAlertOptions() async {
    if (!mounted) return;

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      debugPrint(
          '🔄 TripAlertChoiceDialog: Loading alert options with fast timeout...');

      // 🔥 CRITICAL FIX: Add 2-second timeout to prevent long waits
      final comprehensiveService = Provider.of<ComprehensiveService>(
          context, listen: false);
      final alertOptions = await comprehensiveService
          .getSmartAlertOptions()
          .timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          debugPrint(
              '⏰ TripAlertChoiceDialog: Alert options loading timed out, using fallback');
          // Return fallback options if loading takes too long
          return SmartAlertOptions(
            isOnline: true,
            // Assume online if check times out
            canUseSocial: false,
            // Conservative fallback
            canUseSMS: true,
            // Assume SMS is available
            friendsCount: 0,
            emergencyContactsCount: 1,
            // Assume at least one
            recommendedMethod: TripAlertMethod.manualSms,
          );
        },
      );

      if (!mounted) return;

      // 🔥 NEW: Propagate data changes faster (reduced from 800ms to 200ms)
      await Future.delayed(const Duration(milliseconds: 200));

      if (!mounted) return;

      setState(() {
        _alertOptions = alertOptions;
        _isLoading = false;
      });

      debugPrint('✅ TripAlertChoiceDialog: Alert options loaded successfully');
      debugPrint('   - Can use social: ${alertOptions.canUseSocial}');
      debugPrint('   - Can use SMS: ${alertOptions.canUseSMS}');
      debugPrint('   - Is online: ${alertOptions.isOnline}');
      debugPrint('   - Friends: ${alertOptions.friendsCount}');
      debugPrint(
          '   - Emergency contacts: ${alertOptions.emergencyContactsCount}');
    } catch (e) {
      debugPrint('❌ TripAlertChoiceDialog: Error loading alert options: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = 'Could not load alert options. Please try again.';
      });
    }
  }

  Future<void> _loadRecommendation() async {
    if (!mounted) return;

    debugPrint('🔧 TripAlertChoiceDialog: _loadRecommendation started');

    try {
      final comprehensiveService = Provider.of<ComprehensiveService>(
        context,
        listen: false,
      );
      final networkService = Provider.of<NetworkService>(
        context,
        listen: false,
      );

      // 🔥 CRITICAL FIX: Enhanced emergency contact loading sequence with multiple fallbacks
      final emergencyContactService = Provider.of<EmergencyContactService>(
        context,
        listen: false,
      );
      final authService = Provider.of<AuthService>(context, listen: false);

      debugPrint(
          '🔧 TripAlertChoiceDialog: Enhanced emergency contact loading sequence...');

      // 🔥 CRITICAL FIX: Add timeout to prevent long loading times
      // Step 1: Force refresh emergency contacts from all sources (with timeout)
      try {
        await emergencyContactService.refreshEmergencyContacts()
            .timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('⚠️ Timeout refreshing emergency contacts: $e');
      }

      // Step 2: Force refresh comprehensive service data (with timeout)
      try {
        await comprehensiveService.forceRefreshAllData()
            .timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('⚠️ Timeout refreshing comprehensive service: $e');
      }

      // Step 3: Additional sync attempts if emergency contacts are still empty
      if (emergencyContactService.emergencyContacts.isEmpty) {
        debugPrint(
            '⚠️ TripAlertChoiceDialog: No emergency contacts found, attempting multiple sync methods...');

        // Method 1: Check AuthService for emergency contact
        final currentUser = authService.currentUser;
        final emergencyContact = currentUser?.emergencyContact;
        if (emergencyContact != null && emergencyContact.isNotEmpty) {
          debugPrint(
              '🔄 TripAlertChoiceDialog: Found emergency contact in AuthService, syncing...');
          try {
            await emergencyContactService.forceSyncToAllSystems(
                emergencyContact)
                .timeout(const Duration(seconds: 2));
            await emergencyContactService.refreshEmergencyContacts()
                .timeout(const Duration(seconds: 2));
          } catch (e) {
            debugPrint('⚠️ Timeout syncing AuthService emergency contact: $e');
          }
        }

        // Method 2: Check ComprehensiveService for emergency contacts
        final comprehensiveEmergencyContacts = comprehensiveService
            .emergencyContacts;
        if (comprehensiveEmergencyContacts.isNotEmpty) {
          debugPrint(
              '🔄 TripAlertChoiceDialog: Found ${comprehensiveEmergencyContacts
                  .length} contacts in ComprehensiveService, syncing...');
          for (final contact in comprehensiveEmergencyContacts) {
            try {
              await emergencyContactService.forceSyncToAllSystems(contact.phone)
                  .timeout(const Duration(seconds: 1));
            } catch (e) {
              debugPrint('⚠️ Timeout syncing ComprehensiveService contact: $e');
            }
          }
          try {
            await emergencyContactService.refreshEmergencyContacts()
                .timeout(const Duration(seconds: 2));
          } catch (e) {
            debugPrint(
                '⚠️ Timeout refreshing ComprehensiveService contacts: $e');
          }
        }

        // Method 3: Manual sync from user profile data if available
        if (emergencyContactService.emergencyContacts.isEmpty) {
          debugPrint(
              '🔄 TripAlertChoiceDialog: Still no contacts, trying manual profile sync...');
          try {
            await emergencyContactService.syncFromUserAndProfile(
              authService: authService,
            ).timeout(const Duration(seconds: 2));
            await emergencyContactService.refreshEmergencyContacts()
                .timeout(const Duration(seconds: 2));
            debugPrint(
                '✅ TripAlertChoiceDialog: Manual profile sync completed');
          } catch (manualSyncError) {
            debugPrint(
                '❌ TripAlertChoiceDialog: Manual profile sync failed: $manualSyncError');
          }
        }
      }

      // Step 4: Reduced wait for data propagation (from 800ms to 300ms)
      await Future.delayed(const Duration(milliseconds: 300));

      // Get current network status
      _isOffline = !networkService.isConnected;

      // CRITICAL: Load friends list for selection if any exist in comprehensiveService
      List<Profile> friendProfiles =
      comprehensiveService.friends.whereType<Profile>().toList();

      // Defensive: Ensure we are not using null and use empty list when appropriate
      friendProfiles =
          friendProfiles
              .where((f) => f.id.isNotEmpty)
              .toList();

      // Default: Select all friends
      Set<String> allFriendIds = friendProfiles.map((f) => f.id).toSet();

      // 🔥 CRITICAL FIX: Add timeout for alert options and recommendations
      SmartAlertOptions? alertOptions;
      TripAlertRecommendation? recommendation;
      try {
        alertOptions = await comprehensiveService.getSmartAlertOptions()
            .timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('⚠️ Timeout getting SmartAlertOptions: $e');
      }
      try {
        recommendation = await comprehensiveService
            .getTripAlertRecommendation()
            .timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('⚠️ Timeout getting TripAlertRecommendation: $e');
      }

      // 🔥 ENHANCED DEBUG: Show comprehensive data state for debugging
      debugPrint(
          '🔧 TripAlertChoiceDialog: COMPREHENSIVE DATA STATE AFTER LOADING:');
      debugPrint('   Alert Options: ${alertOptions?.toString()}');
      debugPrint('   Recommendation: ${recommendation
          ?.recommendedMethod} - ${recommendation?.reason}');
      debugPrint('   Can use social: ${alertOptions?.canUseSocial}');
      debugPrint('   Can use manual SMS: ${alertOptions?.canUseSMS}');
      debugPrint('   Friends count: ${alertOptions?.friendsCount}');
      debugPrint('   Emergency contacts (AlertOptions): ${alertOptions
          ?.emergencyContactsCount}');

      // Additional detailed logging for emergency contacts
      final finalEmergencyContactCount = emergencyContactService
          .emergencyContacts.length;
      final finalComprehensiveContactCount = comprehensiveService
          .emergencyContacts.length;

      debugPrint('📊 DETAILED EMERGENCY CONTACT STATE:');
      debugPrint(
          '   EmergencyContactService: $finalEmergencyContactCount contacts');
      debugPrint(
          '   ComprehensiveService: $finalComprehensiveContactCount contacts');

      // Log individual emergency contacts for debugging
      if (finalEmergencyContactCount > 0) {
        debugPrint('📋 EmergencyContactService contacts:');
        for (int i = 0; i <
            emergencyContactService.emergencyContacts.length; i++) {
          final contact = emergencyContactService.emergencyContacts[i];
          debugPrint('   ${i + 1}. "$contact" (Length: ${contact.length}, Valid: ${contact.isNotEmpty})');
        }
      } else {
        debugPrint('❌ EmergencyContactService: No contacts found');
        debugPrint(
            '⚠️ This indicates a data loading issue that needs to be resolved');
      }

      if (finalComprehensiveContactCount > 0) {
        debugPrint('📋 ComprehensiveService emergency contacts:');
        for (int i = 0; i <
            comprehensiveService.emergencyContacts.length; i++) {
          final contact = comprehensiveService.emergencyContacts[i];
          debugPrint('   ${i + 1}. ${contact.name} - "${contact
              .phone}" (Valid: ${contact.phone.isNotEmpty})');
        }
      } else {
        debugPrint('❌ ComprehensiveService: No emergency contacts found');
      }

      // 🔥 CRITICAL FIX: Special handling when no contacts are available after all attempts
      if ((alertOptions?.emergencyContactsCount ?? 0) == 0 &&
          (alertOptions?.friendsCount ?? 0) == 0) {
        debugPrint(
            '❌ TripAlertChoiceDialog: NO CONTACTS AVAILABLE after enhanced loading sequence');

        // Check if user has configured contacts but they're not being loaded properly
        final currentUser = authService.currentUser;
        final emergencyContact = currentUser?.emergencyContact;
        if (emergencyContact != null && emergencyContact.isNotEmpty) {
          debugPrint(
              '🔍 DIAGNOSTIC: User has emergency contact configured but not loading properly');
          debugPrint('   AuthService emergency contact: "$emergencyContact"');

          // Create a diagnostic recommendation
          if (mounted) {
            setState(() {
              _alertOptions = SmartAlertOptions(
                isOnline: !_isOffline,
                canUseSocial: false,
                canUseSMS: false,
                friendsCount: 0,
                emergencyContactsCount: 0,
                recommendedMethod: TripAlertMethod.manualSms,
              );
              _recommendation = TripAlertRecommendation(
                recommendedMethod: TripAlertMethod.manualSms,
                reason: 'Emergency contact detected but not loading properly. Please restart the app or check Settings > Emergency Contacts.',
                confidence: 'Low',
                alternativeAvailable: false,
                coverageDetails: {
                  'qride_friends': 0,
                  'emergency_contacts': 0,
                  'online_status': !_isOffline,
                  'diagnostic': 'Data loading issue detected',
                  'user_has_contact_configured': true,
                  'configured_contact': emergencyContact,
                },
              );
              _selectedMethod = TripAlertMethod.manualSms;
              _loading = false;
              _availableFriends = [];
              _selectedFriendIds = <String>{};
            });
          }
          return;
        }

        // No contacts configured at all
        if (mounted) {
          setState(() {
            _alertOptions = SmartAlertOptions(
              isOnline: !_isOffline,
              canUseSocial: false,
              canUseSMS: false,
              friendsCount: 0,
              emergencyContactsCount: 0,
              recommendedMethod: TripAlertMethod.manualSms,
            );
            _recommendation = TripAlertRecommendation(
              recommendedMethod: TripAlertMethod.manualSms,
              reason: 'No emergency contacts or friends configured. Please add contacts in Settings before using trip alerts.',
              confidence: 'Low',
              alternativeAvailable: false,
              coverageDetails: {
                'qride_friends': 0,
                'emergency_contacts': 0,
                'online_status': !_isOffline,
                'error': 'No contacts configured'
              },
            );
            _selectedMethod = TripAlertMethod.manualSms;
            _loading = false;
            _availableFriends = [];
            _selectedFriendIds = <String>{};
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _alertOptions = alertOptions;
          _recommendation = recommendation;
          _selectedMethod = recommendation?.recommendedMethod;
          _loading = false;
          _availableFriends = friendProfiles;
          _selectedFriendIds = allFriendIds; // Default all selected initially
          _selectAllFriends = true;
        });
      }

      debugPrint('🔧 TripAlertChoiceDialog: _loadRecommendation finished');
    } catch (e) {
      debugPrint('❌ TripAlertChoiceDialog: Error loading recommendation: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          // Provide fallback recommendation
          _recommendation = TripAlertRecommendation(
            recommendedMethod: TripAlertMethod.manualSms,
            reason: 'Error loading alert options. Please check your settings and try again.',
            confidence: 'Low',
            alternativeAvailable: false,
            coverageDetails: {
              'error': e.toString(),
            },
          );
          _selectedMethod = TripAlertMethod.manualSms;
          _availableFriends = [];
          _selectedFriendIds = <String>{};
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // ENHANCED: Show improved fast-loading and error handling UI
    if (_isLoading) {
      return Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading alert options...'),
            ],
          ),
        ),
      );
    }
    if (_error != null) {
      return Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error, color: Colors.red, size: 40),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.red, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text(
                    'Close', style: TextStyle(color: Colors.black)),
              ),
            ],
          ),
        ),
      );
    }

    if (_loading) {
      return Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Analyzing your alert options...'),
            ],
          ),
        ),
      );
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600, maxWidth: 400),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with online/offline status
                _buildHeader(context),
                const SizedBox(height: 16),

                // Smart Recommendation
                if (_recommendation != null && _alertOptions != null) ...[
                  _buildSmartRecommendation(),
                  const SizedBox(height: 16),
                ],

                // Offline Mode Alert (if applicable)
                if (_isOffline) ...[
                  _buildOfflineModeAlert(),
                  const SizedBox(height: 16),
                ],

                // Method Selection
                const Text(
                  'Select Alert Method:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // App-to-App Option
                _buildMethodOption(
                  method: TripAlertMethod.appToApp,
                  title: 'QRide Friends Chat',
                  subtitle: _isOffline
                      ? 'Will queue for auto-send when online'
                      : 'Send instant messages to your QRide friends',
                  color: Colors.blue,
                  isRecommended: _recommendation?.recommendedMethod ==
                      TripAlertMethod.appToApp,
                  isAvailable: _alertOptions?.canUseSocial ?? false,
                  extraWidget: _buildFriendSelectWidget(), // NEW: friend select
                ),
                const SizedBox(height: 8),

                // Manual SMS Option (previously SMS Option)
                _buildManualSmsOption(),

                const SizedBox(height: 20),

                // Action Buttons - Fixed layout to prevent overflow
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMethodOption({
    required TripAlertMethod method,
    required String title,
    required String subtitle,
    required Color color,
    required bool isRecommended,
    required bool isAvailable,
    Widget? extraWidget, // NEW: friend selection
  }) {
    final isSelected = _selectedMethod == method;
    final isDisabled = !isAvailable;

    return GestureDetector(
      onTap: isDisabled ? null : () => setState(() => _selectedMethod = method),
      child: Opacity(
        opacity: isDisabled ? 0.5 : 1.0,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.1) : Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : (isDisabled
                  ? Colors.grey[300]!
                  : Colors.grey[300]!),
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title row with recommendation badge and radio
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? color : (isDisabled
                            ? Colors.grey
                            : Colors.black87),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isRecommended) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'RECOMMENDED',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Radio<TripAlertMethod>(
                    value: method,
                    groupValue: _selectedMethod,
                    onChanged: isDisabled ? null : (value) =>
                        setState(() => _selectedMethod = value),
                    activeColor: color,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // Subtitle
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: isDisabled ? Colors.grey : Colors.grey[600],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (!isAvailable) ...[
                const SizedBox(height: 4),
                Text(
                  method == TripAlertMethod.appToApp
                      ? 'Add QRide friends to enable'
                      : _getEmergencyContactMessage(),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              // NEW: Friend Selection widget when method == appToApp and is selected and is available
              if (method == TripAlertMethod.appToApp && isSelected &&
                  isAvailable)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: extraWidget ?? const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Widget for the Manual SMS option
  Widget _buildManualSmsOption() {
    final isSelected = _selectedMethod == TripAlertMethod.manualSms;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = TripAlertMethod.manualSms),
      child: Opacity(
        opacity: 1.0,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? Colors.deepPurple.withOpacity(0.09) : Colors
                .grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.deepPurple : Colors.grey[300]!,
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Manual SMS (via Phone App)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Radio<TripAlertMethod>(
                    value: TripAlertMethod.manualSms,
                    groupValue: _selectedMethod,
                    onChanged: (_) =>
                        setState(() =>
                        _selectedMethod = TripAlertMethod.manualSms),
                    activeColor: Colors.deepPurple,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Open your SMS app to review and send the message manually to your contacts. Data or balance required for sending SMS.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.deepPurple,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              const Text(
                '🚨 Use if auto-send is disabled or you want to edit the message.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.deepPurple,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Widget to allow friend selection for app-to-app alert
  Widget _buildFriendSelectWidget() {
    // If not available or no friends, show nothing
    if (_availableFriends.isEmpty) {
      return const Text(
        'No QRide friends available. You must add QRide friends to use this alert method.',
        style: TextStyle(
            color: Colors.red, fontSize: 13, fontStyle: FontStyle.italic),
      );
    }
    // Build friend list with checkboxes
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Checkbox(
              value: _selectAllFriends,
              onChanged: (checked) {
                setState(() {
                  _selectAllFriends = checked!;
                  if (_selectAllFriends) {
                    _selectedFriendIds = _availableFriends
                        .where((p) => p.id.isNotEmpty)
                        .map((p) => p.id)
                        .toSet();
                  } else {
                    _selectedFriendIds.clear();
                  }
                });
              },
            ),
            const Text(
              'Select All Friends',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 10),
            Text(
              '(${_selectedFriendIds.length}/${_availableFriends.length})',
              style: const TextStyle(fontSize: 12, color: Colors.blue),
            ),
          ],
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 120,
          child: Scrollbar(
            radius: const Radius.circular(10),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _availableFriends.length,
              itemBuilder: (context, idx) {
                final friend = _availableFriends[idx];
                final id = friend.id;
                final photoUrl = friend.photoUrl ?? '';
                final checked = _selectedFriendIds.contains(id);

                return CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  value: checked,
                  onChanged: (bool? value) {
                    setState(() {
                      if (value == true) {
                        _selectedFriendIds.add(id);
                        if (_selectedFriendIds.length ==
                            _availableFriends.length) {
                          _selectAllFriends = true;
                        } else {
                          _selectAllFriends = false;
                        }
                      } else {
                        _selectedFriendIds.remove(id);
                        _selectAllFriends = false;
                      }
                    });
                  },
                  title: Row(
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor:
                        photoUrl.isEmpty ? Colors.blue.shade600 : null,
                        backgroundImage: (photoUrl.isNotEmpty)
                            ? NetworkImage(photoUrl)
                            : null,
                        child: photoUrl.isEmpty
                            ? Text(
                          friend.initials,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _getFriendDisplayName(friend),
                          style: const TextStyle(fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 0.0),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 2),
        if (_selectedFriendIds.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Text(
              '⚠️ Select at least one friend to send the alert.',
              style: TextStyle(
                  color: Colors.red, fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ),
      ],
    );
  }

  /// Helper to get best friend display name with fallback
  String _getFriendDisplayName(Profile friend) {
    // First try displayName
    if (friend.displayName
        .trim()
        .isNotEmpty && friend.displayName != 'Unnamed') {
      return friend.displayName;
    }

    // Try to get name from email if displayName is poor
    if (friend.email.isNotEmpty && friend.email.contains('@')) {
      final emailPart = friend.email
          .split('@')
          .first;
      if (emailPart.isNotEmpty && emailPart.length > 2) {
        // Convert email username to a readable name
        final cleanName = emailPart
            .replaceAll('.', ' ')
            .replaceAll('_', ' ')
            .replaceAll('-', ' ')
            .split(' ')
            .map((word) =>
        word.isNotEmpty
            ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
            : '')
            .join(' ')
            .trim();
        if (cleanName.isNotEmpty) {
          return cleanName;
        }
      }
    }

    // Try username as fallback
    if (friend.username?.isNotEmpty == true) {
      return friend.username!;
    }

    // Last resort - show partial Firebase UID for identification
    if (friend.firebaseUid.length > 8) {
      return 'Friend (${friend.firebaseUid.substring(0, 8)})';
    }

    return 'Friend';
  }

  /// Helper method to get emergency contact error message
  String _getEmergencyContactMessage() {
    return 'No emergency contacts found.\nTap "Settings" > "Emergency Contacts" to add and enable manual SMS alerts.';
  }

  Widget _buildCoverageChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Color _getConfidenceColor(String confidence) {
    switch (confidence.toLowerCase()) {
      case 'high':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title row
        Row(
          children: [
            const Expanded(
              child: Text(
                'Trip Alert Method',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            // Online/Offline indicator - compact design
            Consumer<NetworkService>(
              builder: (context, networkService, child) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: networkService.isConnected ? Colors.green : Colors
                        .red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    networkService.isConnected ? 'Online' : 'Offline',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Choose how to notify your contacts',
          style: TextStyle(color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildSmartRecommendation() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _getConfidenceColor(_recommendation!.confidence).withOpacity(
            0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getConfidenceColor(_recommendation!.confidence),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fixed recommendation header
          Row(
            children: [
              Expanded(
                child: Text(
                  'Smart Recommendation',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _getConfidenceColor(_recommendation!.confidence),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getConfidenceColor(_recommendation!.confidence),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _recommendation!.confidence,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _recommendation!.reason,
            style: const TextStyle(fontSize: 14),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _buildCoverageChip(
                'QRide Friends',
                _recommendation!.coverageDetails['qride_friends'] ?? 0,
                Colors.blue,
              ),
              _buildCoverageChip(
                'Emergency Contacts',
                _recommendation!.coverageDetails['emergency_contacts'] ?? 0,
                Colors.red,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineModeAlert() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Offline Mode Active',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Smart offline-first system is active:',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildOfflineFeature(
                  'SMS: Attempted immediately (works without internet)'),
              _buildOfflineFeature(
                  'App Messages: Queued for auto-send when online'),
              _buildOfflineFeature(
                  'No manual resend needed - fully automatic!'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineFeature(String feature) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '• $feature',
        style: const TextStyle(fontSize: 12),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Send Alert Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _selectedMethod != null ? _sendAlert : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Send Alert',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Cancel Button
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ),
      ],
    );
  }
}