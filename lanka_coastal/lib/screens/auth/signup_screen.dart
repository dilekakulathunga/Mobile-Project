import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onSignUpPressed(AppState appState) async {
    // 1. Unfocus text fields to dismiss keyboard so user can see SnackBars and loading state
    FocusScope.of(context).unfocus();
    debugPrint('[SignUp] Button pressed');

    if (!_formKey.currentState!.validate()) {
      debugPrint('[SignUp] Validation failed');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please correct the validation errors in the form.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    debugPrint('[SignUp] Validation passed. Starting registration process...');
    setState(() {
      _isLoading = true;
    });
    try {
      debugPrint('[SignUp] Calling registerUser for: ${_emailController.text}');
      await appState.registerUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _fullNameController.text.trim(),
      );
      debugPrint('[SignUp] User registered successfully');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created successfully! Welcome to Lanka Coastal.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        // Automatically navigate to main app
        Navigator.pushReplacementNamed(context, '/nav');
      }
    } catch (e) {
      debugPrint('[SignUp] Exception caught: $e');
      if (mounted) {
        String errorMessage = 'Registration failed: ${e.toString()}';
        final errStr = e.toString();
        if (errStr.contains('email-already-in-use')) {
          errorMessage = 'This email is already in use by another account.';
        } else if (errStr.contains('weak-password')) {
          errorMessage = 'The password provided is too weak (must be at least 6 characters).';
        } else if (errStr.contains('invalid-email')) {
          errorMessage = 'The email address is badly formatted.';
        } else if (errStr.contains('network-request-failed') || errStr.contains('unavailable')) {
          errorMessage = 'A network error occurred. Please check your connection.';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppColors.error,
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

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: true);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Sunset image matching Login Screen
          Image.network(
            'https://lh3.googleusercontent.com/aida-public/AB6AXuBw7B_Jj1F0E9tPgBgAv_6GBLfW8YTCCcM4_2zNmkE-70WGnsSCzK_K70GRtjTKtZ219S106EUN19cN08loIZsthNSmlLPYApLa1NirzpWuz9D9ZO_JddXpKJtI-1WPhZGu7cA-jMmjTDhilx8ZlpAR_7zzGpU7ozR7398ONK49rrxzyei6Dawym7vzKqX2gbZGW0IsfavIAs_LTkbyXRX-pudD3ugWNFsYQe4Ks0zt9NtjRzbvo9IhzUmS4kZqTN5WG_a_22ppqvQ',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(color: AppColors.primary),
          ),
          
          // Dark gradient overlay
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33005D90), // 20% Ocean Blue
                  Color(0x99000000), // 60% Black
                ],
              ),
            ),
          ),
          
          // Scrollable layout
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  // Branding Header
                  Text(
                    'Lanka Coastal',
                    style: AppTypography.display.copyWith(
                      color: Colors.white,
                      fontSize: 34,
                      shadows: [
                        const Shadow(
                          offset: Offset(0, 2),
                          blurRadius: 10,
                          color: Colors.black38,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Create your account to start exploring.',
                    style: AppTypography.bodyMd.copyWith(
                      color: Colors.white.withOpacity(0.9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  
                  // Diagnostic Warning Banner if Firebase Offline
                  if (!AppState.isFirebaseInitialized)
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.amber.withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Running in Offline Fallback Mode. Registration will be local-only.',
                              style: AppTypography.bodyMd.copyWith(color: Colors.amber[100], fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  // Auth Card (Glassmorphic)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: Colors.white.withOpacity(0.3)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 30,
                              offset: const Offset(0, 15),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Create Account',
                                style: AppTypography.headlineLgMobile.copyWith(
                                  color: AppColors.primary,
                                  fontSize: 22,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              
                              // Full Name Field
                              Text(
                                'Full Name',
                                style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _fullNameController,
                                decoration: const InputDecoration(
                                  hintText: 'John Doe',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your name';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              
                              // Email Field
                              Text(
                                'Email Address',
                                style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  hintText: 'john@example.com',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your email';
                                  }
                                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                                    return 'Please enter a valid email address';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              
                              // Password Field
                              Text(
                                'Password',
                                style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: !_isPasswordVisible,
                                decoration: InputDecoration(
                                  hintText: '••••••••',
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                                      color: AppColors.outline,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _isPasswordVisible = !_isPasswordVisible;
                                      });
                                    },
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter a password';
                                  }
                                  if (value.length < 6) {
                                    return 'Password must be at least 6 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              
                              // Confirm Password Field
                              Text(
                                'Confirm Password',
                                style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _confirmPasswordController,
                                obscureText: !_isConfirmPasswordVisible,
                                decoration: InputDecoration(
                                  hintText: '••••••••',
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _isConfirmPasswordVisible ? Icons.visibility : Icons.visibility_off,
                                      color: AppColors.outline,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                                      });
                                    },
                                  ),
                                ),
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
                              const SizedBox(height: 24),
                              
                              // Sign Up Button
                              ElevatedButton(
                                onPressed: _isLoading ? null : () => _onSignUpPressed(appState),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.coral,
                                  shadowColor: AppColors.coral.withOpacity(0.4),
                                  elevation: 8,
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : const Text('Sign Up'),
                              ),
                              const SizedBox(height: 20),
                              
                              // Footer Options (Navigate back to login)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Already have an account? ",
                                    style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.pushReplacementNamed(context, '/login');
                                    },
                                    child: Text(
                                      'Sign In',
                                      style: AppTypography.labelSm.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Footer Links
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {},
                        child: Text(
                          'Privacy Policy',
                          style: AppTypography.labelSm.copyWith(color: Colors.white70),
                        ),
                      ),
                      const SizedBox(width: 24),
                      GestureDetector(
                        onTap: () {},
                        child: Text(
                          'Terms of Service',
                          style: AppTypography.labelSm.copyWith(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
