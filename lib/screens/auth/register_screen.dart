import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api/auth_service.dart';
import '../../api/network_service.dart';
import '../../theme/color_schemes.dart';
import '../../widgets/common/qride_logo.dart';
import '../home/dashboard_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with SingleTickerProviderStateMixin {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // Text editing controllers for form fields
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emergencyContactController = TextEditingController();

  // State variables
  bool _isLoading = false; // Loading state during registration
  bool _obscurePassword = true; // Password visibility toggle
  bool _obscureConfirmPassword = true; // Confirm password visibility toggle

  // Animation controllers
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize animation controllers
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeInOut,
      ),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _logoController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        _logoController.forward();
      }
    });

    _logoAnimation = CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    );

    // Start animations
    _logoController.forward();
  }

  @override
  void dispose() {
    // Clean up all controllers to prevent memory leaks
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _displayNameController.dispose();
    _phoneController.dispose();
    _emergencyContactController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  /// Handles user registration process
  Future<void> _register() async {
    // Validate all form fields before proceeding
    if (!_formKey.currentState!.validate()) return;

    // Set loading state to true to show progress indicator
    setState(() {
      _isLoading = true;
    });

    // Get auth service from provider
    final authService = Provider.of<AuthService>(context, listen: false);

    // Attempt registration with form data
    final result = await authService.register(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      displayName: _displayNameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      emergencyContact: _emergencyContactController.text.trim(),
    );

    // Reset loading state after registration attempt
    setState(() {
      _isLoading = false;
    });

    // Navigate to dashboard on success, show error on failure
    if (result.success && mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const DashboardScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            const curve = Curves.easeInOutCubic;

            var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            var offsetAnimation = animation.drive(tween);

            return SlideTransition(
              position: offsetAnimation,
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    } else if (mounted) {
      _showErrorSnackBar(result.message);
    }
  }

  /// Displays error message in a snackbar using error colors from theme
  void _showErrorSnackBar(String message) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: colorScheme.onError, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: colorScheme.onError,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(), // iOS-like scroll physics
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Animated Logo and Header Section
                _buildAnimatedHeaderSection(colorScheme, textTheme),
                const SizedBox(height: 40),

                // Form fields section
                _buildFormFields(colorScheme, textTheme),

                const SizedBox(height: 32),
                // Register button
                _buildRegisterButton(colorScheme, textTheme),

                const SizedBox(height: 24),
                // Network status indicator
                _buildNetworkStatus(colorScheme, textTheme),

                const SizedBox(height: 24),
                // Terms and conditions
                _buildTermsInfo(colorScheme, textTheme),
              ],
            ),
          ),
        ),
      ),
    );
  }


  /// Builds animated header section with official QRide logo
  Widget _buildAnimatedHeaderSection(ColorScheme colorScheme, TextTheme textTheme) {
    return Center(
      child: Column(
        children: [
          // Official QRide Logo with animation (no borders)
          AnimatedBuilder(
            animation: _logoController,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: const QRideLogo.large(
                  showShadow: true,
                ),
              );
            },
          ),
          const SizedBox(height: 32),
          // Welcome text with modern typography
          FadeTransition(
            opacity: _logoAnimation,
            child: Column(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: QRideColors.primaryGradient,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ).createShader(bounds),
                  child: Text(
                    'Join QRide',
                    style: textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 32,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Create your account to start your safe journey',
                  style: textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    letterSpacing: 0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  /// Builds all form fields in a column using theme colors
  Widget _buildFormFields(ColorScheme colorScheme, TextTheme textTheme) {
    return Column(
      children: [
        // Display Name field
        _buildTextField(
          controller: _displayNameController,
          label: 'Full Name',
          hintText: 'Enter your full name (required for LGU safety records)',
          icon: Icons.person_2_outlined,
          colorScheme: colorScheme,
          textTheme: textTheme,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Full name is required for LGU registration';
            }
            if (value
                .trim()
                .length < 2) {
              return 'Please enter your complete name';
            }
            return null;
          },
        ),

        const SizedBox(height: 20),

        // Email field
        _buildTextField(
          controller: _emailController,
          label: 'Email Address',
          hintText: 'Enter your email',
          icon: Icons.alternate_email_rounded,
          keyboardType: TextInputType.emailAddress,
          colorScheme: colorScheme,
          textTheme: textTheme,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your email';
            }
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
              return 'Please enter a valid email address';
            }
            return null;
          },
        ),

        const SizedBox(height: 20),

        // Phone Number field
        _buildTextField(
          controller: _phoneController,
          label: 'Phone Number',
          hintText: 'Enter your phone number (required for emergency alerts)',
          icon: Icons.phone_iphone_rounded,
          keyboardType: TextInputType.phone,
          colorScheme: colorScheme,
          textTheme: textTheme,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Phone number is required for LGU safety system';
            }
            if (value
                .trim()
                .length < 10) {
              return 'Please enter a valid phone number';
            }
            return null;
          },
        ),

        const SizedBox(height: 20),

        // Emergency Contact field
        _buildTextField(
          controller: _emergencyContactController,
          label: 'Emergency Contact',
          hintText: 'Enter emergency contact number (required for safety)',
          icon: Icons.emergency_share_outlined,
          keyboardType: TextInputType.phone,
          helperText: 'This number will receive safety alerts and is required by LGU',
          colorScheme: colorScheme,
          textTheme: textTheme,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Emergency contact is required by LGU safety regulations';
            }
            if (value
                .trim()
                .length < 10) {
              return 'Please enter a valid emergency contact number';
            }
            return null;
          },
        ),

        const SizedBox(height: 20),

        // Password field
        _buildPasswordField(
          controller: _passwordController,
          label: 'Password',
          hintText: 'Create your password',
          obscureText: _obscurePassword,
          onToggleVisibility: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
          colorScheme: colorScheme,
          textTheme: textTheme,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your password';
            }
            if (value.length < 6) {
              return 'Password must be at least 6 characters';
            }
            return null;
          },
        ),

        const SizedBox(height: 20),

        // Confirm Password field
        _buildPasswordField(
          controller: _confirmPasswordController,
          label: 'Confirm Password',
          hintText: 'Confirm your password',
          obscureText: _obscureConfirmPassword,
          onToggleVisibility: () {
            setState(() {
              _obscureConfirmPassword = !_obscureConfirmPassword;
            });
          },
          colorScheme: colorScheme,
          textTheme: textTheme,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password';
            }
            if (value != _passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
        ),
      ],
    );
  }

  /// Builds the main registration button using theme colors
  Widget _buildRegisterButton(ColorScheme colorScheme, TextTheme textTheme) {
    return SizedBox(
      height: 56,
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
        child: ElevatedButton(
          onPressed: _isLoading ? null : _register,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: _isLoading
              ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.app_registration_rounded, size: 20),
              const SizedBox(width: 12),
              Text(
                'Create Account',
                style: textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds network connectivity status indicator using theme colors
  Widget _buildNetworkStatus(ColorScheme colorScheme, TextTheme textTheme) {
    return Consumer<NetworkService>(
      builder: (context, networkService, child) {
        final isConnected = networkService.isConnected;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isConnected
                ? colorScheme.primaryContainer.withOpacity(0.2)
                : colorScheme.errorContainer.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isConnected ? colorScheme.primaryContainer : colorScheme.errorContainer,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isConnected ? QRideColors.successLight : QRideColors.warningLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isConnected
                      ? Icons.wifi_2_bar_rounded
                      : Icons.wifi_off_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isConnected
                      ? 'Account will sync online'
                      : 'Account will be created offline',
                  style: textTheme.bodyMedium?.copyWith(
                    color: isConnected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Builds terms and conditions information box using theme colors
  Widget _buildTermsInfo(ColorScheme colorScheme, TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.security_rounded, size: 16, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'LGU Safety Compliance',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'All fields marked with (*) are REQUIRED for LGU safety compliance and database registration.\n\nBy creating an account, you agree to provide accurate information and keep your emergency contact details current for community safety purposes. Your information will be used to create a unique safety profile in the LGU database.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Reusable method for building standard text form fields using theme colors
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required IconData icon,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    String? helperText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Field label
        Row(
          children: [
            Text(
              '$label *',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onBackground,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Text form field
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: TextInputAction.next,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onBackground,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            prefixIcon: Container(
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: colorScheme.outlineVariant,
                    width: 1,
                  ),
                ),
              ),
              child: Icon(icon, color: colorScheme.primary, size: 20),
            ),
            filled: true,
            fillColor: colorScheme.surfaceContainerHighest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colorScheme.outlineVariant,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colorScheme.primary,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colorScheme.error,
                width: 1,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            helperText: helperText,
            helperStyle: textTheme.bodySmall?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  /// Reusable method for building password fields with visibility toggle using theme colors
  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label *',
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onBackground,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _register(),
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onBackground,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            prefixIcon: Container(
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: colorScheme.outlineVariant,
                    width: 1,
                  ),
                ),
              ),
              child: Icon(Icons.lock_outline_rounded, color: colorScheme.primary, size: 20),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: colorScheme.onSurfaceVariant,
                size: 20,
              ),
              onPressed: onToggleVisibility,
            ),
            filled: true,
            fillColor: colorScheme.surfaceContainerHighest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colorScheme.outlineVariant,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colorScheme.primary,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colorScheme.error,
                width: 1,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }
}

