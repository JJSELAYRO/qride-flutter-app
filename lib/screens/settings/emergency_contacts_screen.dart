import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/auth_service.dart';
import '../../api/emergency_contact_service.dart';
import '../../api/sms_service.dart';
import '../../api/social_service.dart';
import '../../models/user.dart';
import '../../theme/color_schemes.dart';
import '../../utils/profile_sync_helper.dart';
import '../../config/emergency_config.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  bool _isLoading = false;
  User? _currentUser;
  final _emergencyContactController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void dispose() {
    _emergencyContactController.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    try {
      // Wait for the provider to be available in the context
      await Future.delayed(const Duration(milliseconds: 100));

      if (!mounted) return;

      // Cache context dependencies before any awaits (don't access context across async gaps)
      final emergencyService = context.read<EmergencyContactService>();
      final authService = context.read<AuthService>();

      await emergencyService.initialize();
      await emergencyService.syncFromUserAndProfile(authService: authService);

      if (mounted) {
        _loadCurrentUser();
      }
    } catch (e) {
      debugPrint('❌ EmergencyContactsScreen: Error initializing services: $e');
      if (mounted) {
        _loadCurrentUser(); // Try to load anyway
      }
    }
  }

  void _loadCurrentUser() {
    try {
      final authService = context.read<AuthService>();
      setState(() {
        _currentUser = authService.currentUser;
        if (_currentUser?.emergencyContact != null) {
          _emergencyContactController.text = _currentUser!.emergencyContact!;
        }
      });
    } catch (e) {
      debugPrint('❌ EmergencyContactsScreen: Error loading current user: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: ShaderMask(
          shaderCallback: (bounds) =>
              LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(bounds),
          child: Text(
            'Emergency Contacts',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        actions: [
          Consumer<EmergencyContactService>(
            builder: (context, emergencyService, _) {
              if (emergencyService.emergencyContacts.isNotEmpty) {
                return IconButton(
                  onPressed: _showAddContactDialog,
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: 'Add Emergency Contact',
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: SafeArea( // 🔥 FIX: Add SafeArea to prevent overflow
        child: LayoutBuilder( // 🔥 FIX: Use LayoutBuilder for responsive design
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox( // 🔥 FIX: Constrain the content height
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32, // Account for padding
                ),
                child: IntrinsicHeight( // 🔥 FIX: Use IntrinsicHeight for flexible layout
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Info Card
                      _buildInfoCard(),

                      const SizedBox(height: 20),

                      // Emergency Contacts List
                      Consumer<EmergencyContactService>(
                        builder: (context, emergencyService, _) {
                          return _buildEmergencyContactsList(emergencyService);
                        },
                      ),

                      const SizedBox(height: 24),

                      // Add/Update Contact Form
                      _buildContactForm(),

                      const SizedBox(height: 24),

                      // Test SMS Button
                      Consumer<EmergencyContactService>(
                        builder: (context, emergencyService, _) {
                          if (emergencyService.emergencyContacts.isNotEmpty) {
                            return _buildTestSMSButton();
                          }
                          return const SizedBox.shrink();
                        },
                      ),

                      // 🔥 FIX: Add bottom padding to prevent overflow
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }


  Widget _buildInfoCard() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Colors.blue,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Safety Contact',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'This is the emergency contact you provided during registration. They will receive SMS alerts when you start a ride.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.blue.shade700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyContactsList(EmergencyContactService emergencyService) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (emergencyService.emergencyContacts.isEmpty) {
      return _buildNoContactCard();
    }

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: QRideColors.primaryGradient[0].withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emergency_share_rounded,
                    color: QRideColors.primaryGradient[0],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Emergency Contacts (${emergencyService
                            .emergencyContacts.length})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'All contacts will receive SMS safety alerts during your rides',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Contact List
            ...emergencyService.emergencyContacts
                .asMap()
                .entries
                .map((entry) {
              final index = entry.key;
              final contact = entry.value;
              final isPrimary = index == 0;

              return _buildContactTile(contact, isPrimary, colorScheme, theme);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildContactTile(String contact, bool isPrimary,
      ColorScheme colorScheme, ThemeData theme) {
    final formattedContact = EmergencyContactService
        .formatEmergencyContactForDisplay(contact);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPrimary
            ? colorScheme.primaryContainer.withOpacity(0.3)
            : colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: isPrimary
            ? Border.all(color: colorScheme.primary.withOpacity(0.5))
            : null,
      ),
      child: Row(
        children: [
          Icon(
            isPrimary ? Icons.star_rounded : Icons.phone_rounded,
            color: isPrimary ? colorScheme.primary : colorScheme
                .onSurfaceVariant,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      formattedContact,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isPrimary ? colorScheme.primary : null,
                      ),
                    ),
                    if (isPrimary) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'PRIMARY',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (isPrimary)
                  Text(
                    'Main emergency contact synced across all app features',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _handleContactAction(value, contact),
            itemBuilder: (context) =>
            [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 18),
                    SizedBox(width: 8),
                    Text('Edit'),
                  ],
                ),
              ),
              if (!isPrimary)
                const PopupMenuItem(
                  value: 'make_primary',
                  child: Row(
                    children: [
                      Icon(Icons.star, size: 18),
                      SizedBox(width: 8),
                      Text('Make Primary'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContactForm() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_add_rounded,
                      color: colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Add/Update Emergency Contact',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emergencyContactController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  hintText: '09XX XXX XXXX',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  helperText: 'Philippine mobile number (Globe, Smart, TNT, DITO)',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a phone number';
                  }
                  if (!EmergencyConfig.isValidPhilippineNumber(value)) {
                    return 'Please enter a valid Philippine mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _updateEmergencyContact,
                  icon: _isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.save),
                  label: Text(_isLoading ? 'Updating...' : 'Update Contact'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _updateEmergencyContact() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    // Cache services before any async/await block to avoid BuildContext async gaps
    final emergencyService = Provider.of<EmergencyContactService>(
        context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      final success = await emergencyService.updateEmergencyContact(
        newContact: _emergencyContactController.text.trim(),
        authService: authService,
        socialService: socialService, // Add profile sync
      );

      if (!mounted) return; // Check mounted before using context

      if (success) {
        _loadCurrentUser(); // Refresh UI
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Emergency contact updated across all app features!'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      } else {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 12),
                Text('Failed to update emergency contact'),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return; // Check mounted before using context

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _handleContactAction(String action, String contact) async {
    // Cache services before any async/await block to avoid BuildContext async gaps
    final emergencyService = Provider.of<EmergencyContactService>(
        context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    switch (action) {
      case 'edit':
        _emergencyContactController.text = contact;
        break;

      case 'make_primary':
        try {
          setState(() {
            _isLoading = true;
          });

          // 🔥 FIX: Proper primary contact management
          final success = await emergencyService.makePrimaryContact(
            contact: contact,
            authService: authService,
            socialService: socialService,
          );

          if (mounted) {
            if (success) {
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.star, color: Colors.white),
                      const SizedBox(width: 12),
                      Text('${EmergencyContactService
                          .formatEmergencyContactForDisplay(
                          contact)} is now your primary contact'),
                    ],
                  ),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            } else {
              scaffoldMessenger.showSnackBar(
                const SnackBar(
                  content: Text('Failed to set as primary contact'),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        } catch (e) {
          if (mounted) {
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text('Error setting primary contact: $e'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
          }
        }
        break;

      case 'delete':
      // 🔥 FIX: Proper delete confirmation and execution
        final localContext = context;
        final confirmed = await showDialog<bool>(
          context: localContext,
          builder: (dialogContext) =>
              AlertDialog(
                title: const Text('Delete Emergency Contact'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        'Are you sure you want to delete this emergency contact?'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.phone, color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        EmergencyContactService
                            .formatEmergencyContactForDisplay(contact),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '⚠️ This contact will no longer receive emergency alerts.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
        );

        if (confirmed == true && mounted) {
          try {
            setState(() {
              _isLoading = true;
            });

            // 🔥 FIX: Proper contact deletion with sync
            final success = await emergencyService.removeEmergencyContact(
              contact,
              authService: authService,
              socialService: socialService,
            );

            if (mounted) {
              if (success) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.white),
                        SizedBox(width: 12),
                        Text('Emergency contact deleted successfully'),
                      ],
                    ),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                _loadCurrentUser(); // Refresh the UI
              } else {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Failed to delete emergency contact'),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }
          } catch (e) {
            if (mounted) {
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text('Error deleting contact: $e'),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          } finally {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          }
        }
        break;
    }
  }


  void _showAddContactDialog() {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final localContext = context;

    showDialog(
      context: localContext,
      builder: (dialogContext) =>
          AlertDialog(
            title: const Text('Add Emergency Contact'),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: controller,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: '09XX XXX XXXX',
                  prefixIcon: Icon(Icons.phone),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a phone number';
                  }
                  if (!EmergencyConfig.isValidPhilippineNumber(value)) {
                    return 'Please enter a valid Philippine mobile number';
                  }
                  return null;
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    // Store navigator before async operation
                    final navigator = Navigator.of(dialogContext);
                    final emergencyService = Provider.of<
                        EmergencyContactService>(localContext, listen: false);
                    await emergencyService.addEmergencyContact(
                        controller.text.trim());
                    if (mounted) {
                      navigator.pop();
                    }
                  }
                },
                child: const Text('Add'),
              ),
            ],
          ),
    );
  }

  Widget _buildNoContactCard() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colorScheme.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.contact_emergency_rounded,
                size: 40,
                color: colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Emergency Contact',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You didn\'t provide an emergency contact during registration. Please update your profile to add one for safety alerts.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                if (mounted) {
                  final navigator = Navigator.of(context);
                  navigator.pushNamed('/profile');
                }
              },
              icon: const Icon(Icons.person_outline_rounded),
              label: const Text('Update Profile'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.primary,
                side: BorderSide(color: colorScheme.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestSMSButton() {
    final theme = Theme.of(context);

    return SizedBox(
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: QRideColors.primaryGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: QRideColors.primaryGradient[0].withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: _isLoading ? null : _testEmergencyMessage,
          icon: _isLoading
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Icon(Icons.sms_rounded, color: Colors.white),
          label: Text(
            _isLoading ? 'Sending Test...' : 'Send Test Message',
            style: theme.textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }


  Future<void> _testEmergencyMessage() async {
    // Cache context-dependent values before async operations
    final localContext = context;
    final emergencyService = Provider.of<EmergencyContactService>(
        localContext, listen: false);
    final emergencyContacts = emergencyService.getEmergencyContactsForSMS();

    if (emergencyContacts.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final smsService = Provider.of<SMSService>(localContext, listen: false);
      final authService = Provider.of<AuthService>(localContext, listen: false);

      // Use ProfileSyncHelper for consistent passenger name resolution
      final currentUser = authService.currentUser;
      final resolvedPassengerName = currentUser != null
          ? await ProfileSyncHelper.syncAndGetPassengerName(currentUser)
          : 'Test User';

      debugPrint('🔥 Emergency Test: Using name: $resolvedPassengerName');

      final result = await smsService.sendSafetyMessage(
        emergencyContacts: emergencyContacts,
        driverName: 'TEST - Emergency Contact Verification',
        plateNumber: 'TEST-123',
        mtopNumber: 'TEST-PERMIT',
        location: 'This is a test message to verify your emergency contacts are working.',
        rideTime: DateTime.now(),
        passengerName: resolvedPassengerName, // Use enhanced resolution
      );

      if (!mounted) return; // Check mounted after async operation

      if (mounted) {
        await showDialog(
          context: context,
          builder: (context) =>
              AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Row(
                  children: [
                    Icon(
                      result.success ? Icons.info_rounded : Icons.error_rounded,
                      color: result.success ? Colors.blue : Colors.red,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        result.success ? 'Test Message Status' : 'Test Failed',
                        style: TextStyle(
                          color: result.success ? Colors.blue : Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: result.success
                              ? Colors.blue.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          result.message,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: result.success
                                ? Colors.blue.shade800
                                : Colors.red.shade800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          Icon(Icons.group, size: 16, color: Colors.grey),
                          SizedBox(width: 8),
                          Text(
                            'Emergency Contacts Tested:',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...emergencyContacts.map((contact) =>
                          Padding(
                            padding: const EdgeInsets.only(left: 24, bottom: 4),
                            child: Text(
                              '• ${EmergencyContactService
                                  .formatEmergencyContactForDisplay(contact)}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          )),
                    ],
                  ),
                ),
                actions: [
                  Builder(
                    builder: (dialogContext) {
                      final navigator = Navigator.of(dialogContext);
                      return TextButton(
                        onPressed: () {
                          navigator.pop();
                        },
                        child: const Text('OK'),
                      );
                    },
                  ),
                ],
              ),
        );
      }
    } catch (e) {
      if (!mounted) return; // Check mounted after async operation

      if (mounted) {
        await showDialog(
          context: context,
          builder: (context) =>
              AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: const Row(
                  children: [
                    Icon(Icons.error_rounded, color: Colors.red),
                    SizedBox(width: 12),
                    Text('Test Failed', style: TextStyle(color: Colors.red)),
                  ],
                ),
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Failed to send test message:'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        e.toString(),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.red.shade800,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}