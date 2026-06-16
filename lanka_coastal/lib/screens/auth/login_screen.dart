import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onSignInPressed(AppState appState) async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      try {
        await appState.loginAsUser(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/nav');
        }
      } catch (e) {
        if (mounted) {
          String errorMessage = 'Authentication failed: ${e.toString()}';
          final errStr = e.toString().toLowerCase();
          if (errStr.contains('invalid-email')) {
            errorMessage = 'Invalid email address format.';
          } else if (errStr.contains('wrong-password') || errStr.contains('invalid-credential')) {
            errorMessage = 'Incorrect password or credentials. Please try again.';
          } else if (errStr.contains('user-not-found')) {
            errorMessage = 'No user account found with this email.';
          } else if (errStr.contains('network-request-failed') || errStr.contains('unavailable')) {
            errorMessage = 'A network error occurred. Please check your internet connection.';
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
  }

  void _onContinueAsGuestPressed(AppState appState) async {
    setState(() {
      _isLoading = true;
    });
    try {
      await appState.loginAsGuest();
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/nav');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Guest access failed: ${e.toString()}'),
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
          // Background Sunset image
          Image.network(
            'https://lh3.googleusercontent.com/aida-public/AB6AXuBw7B_Jj1F0E9tPgBgAv_6GBLfW8YTCCcM4_2zNmkE-70WGnsSCzK_K70GRtjTKtZ219S106EUN19cN08loIZsthNSmlLPYApLa1NirzpWuz9D9ZO_JddXpKJtI-1WPhZGu7cA-jMmjTDhilx8ZlpAR_7zzGpU7ozR7398ONK49rrxzyei6Dawym7vzKqX2gbZGW0IsfavIAs_LTkbyXRX-pudD3ugWNFsYQe4Ks0zt9NtjRzbvo9IhzUmS4kZqTN5WG_a_22ppqvQ',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(color: AppColors.primary),
          ),
          
          // Dark/orange gradient overlay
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
          
          // Scrollable login card layout
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  // Branding Header
                  Text(
                    'Lanka Coastal',
                    style: AppTypography.display.copyWith(
                      color: Colors.white,
                      fontSize: 38,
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
                    'Your expert companion for the sun-kissed coast.',
                    style: AppTypography.bodyMd.copyWith(
                      color: Colors.white.withOpacity(0.9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  // Diagnostic Warning Banners
                  if (!AppState.isFirebaseInitialized)
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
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
                              'Running in Offline Fallback Mode. Firebase failed to initialize.',
                              style: AppTypography.bodyMd.copyWith(color: Colors.amber[100], fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (appState.databaseError != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Firestore Setup Required',
                                      style: AppTypography.headlineMd.copyWith(
                                        color: Colors.white,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${appState.databaseError}',
                                      style: AppTypography.bodyMd.copyWith(
                                        color: Colors.red[100],
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(color: Colors.white24),
                          const SizedBox(height: 8),
                          Text(
                            'To fix this, please ensure:',
                            style: AppTypography.labelSm.copyWith(color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(color: Colors.white70)),
                              Expanded(
                                child: Text(
                                  'Firestore Database has been created in your Firebase Console (beach-app-b1d7b).',
                                  style: AppTypography.bodyMd.copyWith(color: Colors.white70, fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(color: Colors.white70)),
                              Expanded(
                                child: Text(
                                  'Security rules allow read and write (e.g. set to test mode/public for testing, or authenticated).',
                                  style: AppTypography.bodyMd.copyWith(color: Colors.white70, fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _isLoading ? null : () async {
                              setState(() {
                                _isLoading = true;
                              });
                              try {
                                await appState.retryDatabaseLoad();
                                if (mounted) {
                                  if (appState.databaseError == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Firebase database seeded and loaded successfully!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Failed: ${appState.databaseError}'),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: ${e.toString()}'),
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
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.1),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.white.withOpacity(0.2)),
                              ),
                            ),
                            icon: _isLoading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.refresh, size: 16),
                            label: const Text('Retry Connection & Seeding', style: TextStyle(fontSize: 13)),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 36),
                  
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
                              // Greeting
                              Text(
                                'Welcome Back',
                                style: AppTypography.headlineLgMobile.copyWith(
                                  color: AppColors.primary,
                                  fontSize: 22,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Sign in to continue your journey',
                                style: AppTypography.labelSm.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 24),
                              
                              // Google Sign In
                              _buildSocialButton(
                                label: 'Continue with Google',
                                iconPath: 'google',
                                color: Colors.white,
                                textColor: AppColors.onSurface,
                                hasBorder: true,
                                onPressed: () => _onContinueAsGuestPressed(appState),
                              ),
                              const SizedBox(height: 12),
                              
                              // Apple Sign In
                              _buildSocialButton(
                                label: 'Continue with Apple',
                                iconPath: 'apple',
                                color: Colors.black,
                                textColor: Colors.white,
                                hasBorder: false,
                                onPressed: () => _onContinueAsGuestPressed(appState),
                              ),
                              const SizedBox(height: 20),
                              
                              // Divider
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      height: 1,
                                      color: AppColors.outlineVariant.withOpacity(0.5),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      'OR',
                                      style: AppTypography.labelSm.copyWith(
                                        color: AppColors.outline,
                                        fontSize: 10,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Container(
                                      height: 1,
                                      color: AppColors.outlineVariant.withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              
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
                                  hintText: 'hello@lankacoastal.com',
                                ),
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
                              const SizedBox(height: 16),
                              
                              // Password Field Label & Forgot
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Password',
                                    style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                                  ),
                                  GestureDetector(
                                    onTap: () {},
                                    child: Text(
                                      'Forgot?',
                                      style: AppTypography.labelSm.copyWith(color: AppColors.primary),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              // Password Input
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
                                    return 'Please enter your password';
                                  }
                                  if (value.length < 6) {
                                    return 'Password must be at least 6 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              
                              // Sign In Button
                              ElevatedButton(
                                onPressed: _isLoading ? () {} : () => _onSignInPressed(appState),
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
                                    : const Text('Sign In'),
                              ),
                              const SizedBox(height: 20),
                              
                              // Footer Options
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Don't have an account? ",
                                    style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.pushReplacementNamed(context, '/signup');
                                    },
                                    child: Text(
                                      'Sign Up',
                                      style: AppTypography.labelSm.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              
                              // Guest Login Button
                              OutlinedButton(
                                onPressed: _isLoading ? () {} : () => _onContinueAsGuestPressed(appState),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppColors.secondary, width: 2),
                                ),
                                child: const Text('Continue as Guest'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  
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

  Widget _buildSocialButton({
    required String label,
    required String iconPath,
    required Color color,
    required Color textColor,
    required bool hasBorder,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: hasBorder ? const BorderSide(color: AppColors.outlineVariant) : BorderSide.none,
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Mock social icon
            Icon(
              iconPath == 'google' ? Icons.g_mobiledata : Icons.apple,
              color: textColor,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTypography.labelMd.copyWith(color: textColor, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
