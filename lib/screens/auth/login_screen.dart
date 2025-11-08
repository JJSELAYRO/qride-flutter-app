import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api/auth_service.dart';
import '../../api/network_service.dart';
import '../../utils/size_config.dart';
import '../../widgets/common/qride_logo.dart';
import '../home/dashboard_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final result = await authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (result.success) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const DashboardScreen(),
              ),
            );
          }
        });
      } else {
        _showError(result.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showError('Login failed. Please try again.');
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SizeConfig.init(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: SizeConfig.wp(5),
                vertical: SizeConfig.hp(1),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - SizeConfig.hp(2),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: SizeConfig.hp(2)),

                      // QRide Logo - Official Widget
                      Center(
                        child: QRideLogo(
                          size: SizeConfig.wp(28),
                          showShadow: true,
                        ),
                      ),

                      SizedBox(height: SizeConfig.hp(3)),

                      // Title
                      Text(
                        'Welcome Back!',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: SizeConfig.sp(26),
                          color: Colors.grey.shade800,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      SizedBox(height: SizeConfig.hp(0.5)),

                      Text(
                        'Sign in to continue your safe journey',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: SizeConfig.sp(14),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      SizedBox(height: SizeConfig.hp(4)),

                      // Email field
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        style: TextStyle(
                          fontSize: SizeConfig.sp(16),
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Email Address',
                          labelStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: SizeConfig.sp(14),
                            fontWeight: FontWeight.w500,
                          ),
                          hintText: 'Enter your email',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: SizeConfig.sp(14),
                          ),
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            size: SizeConfig.wp(5),
                            color: Colors.blue.shade400,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.grey.shade300, width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.grey.shade300, width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.blue.shade400, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.red.shade400, width: 1.5),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.red.shade400, width: 2),
                          ),
                          errorStyle: TextStyle(
                            color: Colors.red.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: SizeConfig.wp(4),
                            vertical: SizeConfig.hp(1.8),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          final emailRegex = RegExp(
                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                          if (!emailRegex.hasMatch(value)) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),

                      SizedBox(height: SizeConfig.hp(2)),

                      // Password field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _login(),
                        style: TextStyle(
                          fontSize: SizeConfig.sp(16),
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          labelStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: SizeConfig.sp(14),
                            fontWeight: FontWeight.w500,
                          ),
                          hintText: 'Enter your password',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: SizeConfig.sp(14),
                          ),
                          prefixIcon: Icon(
                            Icons.lock_outlined,
                            size: SizeConfig.wp(5),
                            color: Colors.blue.shade400,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: SizeConfig.wp(5),
                              color: Colors.grey.shade500,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.grey.shade300, width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.grey.shade300, width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.blue.shade400, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.red.shade400, width: 1.5),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                SizeConfig.wp(3)),
                            borderSide: BorderSide(
                                color: Colors.red.shade400, width: 2),
                          ),
                          errorStyle: TextStyle(
                            color: Colors.red.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: SizeConfig.wp(4),
                            vertical: SizeConfig.hp(1.8),
                          ),
                        ),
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

                      SizedBox(height: SizeConfig.hp(3)),

                      // Login button - blue and properly sized
                      SizedBox(
                        height: SizeConfig.hp(6.5),
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade500,
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shadowColor: Colors.blue.shade200,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  SizeConfig.wp(3)),
                            ),
                            disabledBackgroundColor: Colors.grey.shade300,
                          ),
                          child: _isLoading
                              ? SizedBox(
                            width: SizeConfig.wp(5),
                            height: SizeConfig.wp(5),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                              : Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: SizeConfig.sp(16),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: SizeConfig.hp(2.5)),

                      // Network status
                      Consumer<NetworkService>(
                        builder: (context, networkService, child) {
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: SizeConfig.wp(3),
                              vertical: SizeConfig.hp(1),
                            ),
                            decoration: BoxDecoration(
                              color: networkService.isConnected
                                  ? Colors.green.shade50
                                  : Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(
                                  SizeConfig.wp(2)),
                              border: Border.all(
                                color: networkService.isConnected
                                    ? Colors.green.shade200
                                    : Colors.orange.shade200,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  networkService.isConnected
                                      ? Icons.wifi_rounded
                                      : Icons.wifi_off_rounded,
                                  size: SizeConfig.wp(4),
                                  color: networkService.isConnected
                                      ? Colors.green.shade600
                                      : Colors.orange.shade600,
                                ),
                                SizedBox(width: SizeConfig.wp(2)),
                                Text(
                                  networkService.isConnected
                                      ? 'Online - Ready to sync'
                                      : 'Offline - Local mode',
                                  style: TextStyle(
                                    fontSize: SizeConfig.sp(12),
                                    fontWeight: FontWeight.w600,
                                    color: networkService.isConnected
                                        ? Colors.green.shade700
                                        : Colors.orange.shade700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      SizedBox(height: SizeConfig.hp(2.5)),

                      // Register link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'New to QRide? ',
                            style: TextStyle(
                              fontSize: SizeConfig.sp(14),
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextButton(
                            onPressed: _navigateToRegister,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: SizeConfig.wp(2),
                                vertical: SizeConfig.hp(0.5),
                              ),
                            ),
                            child: Text(
                              'Create Account',
                              style: TextStyle(
                                color: Colors.blue.shade600,
                                fontWeight: FontWeight.w700,
                                fontSize: SizeConfig.sp(14),
                                decoration: TextDecoration.underline,
                                decorationColor: Colors.blue.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: SizeConfig.hp(1.5)),

                      // Version
                      Center(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: SizeConfig.wp(3),
                            vertical: SizeConfig.hp(0.5),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.grey.shade200,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Version 1.0.0',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: SizeConfig.sp(10),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: SizeConfig.hp(1)),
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
}