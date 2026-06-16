import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../providers/app_state.dart';
import '../theme/colors.dart';
import '../theme/typography.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  double _progressValue = 0.0;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    // Set up fade-in animations for typography and logo
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    
    _fadeController.forward();

    // Animate progress bar over 3 seconds
    _animateProgress();
  }

  void _animateProgress() async {
    const int steps = 30;
    const Duration stepDuration = Duration(milliseconds: 100);
    for (int i = 0; i <= steps; i++) {
      if (!mounted) return;
      setState(() {
        _progressValue = i / steps;
      });
      await Future.delayed(stepDuration);
    }
    
    // After progress completes, redirect logged-in users away from authentication
    if (mounted) {
      if (AppState.isFirebaseInitialized) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          Navigator.pushReplacementNamed(context, '/nav');
          return;
        }
      }
      Navigator.pushReplacementNamed(context, '/onboarding');
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Illustration image
          Image.network(
            'https://lh3.googleusercontent.com/aida-public/AB6AXuALh0lYFlu1VAc5f51M_crhlycfIqyolm_Sa4x1Bi_9-qo-O9mcQTFqEthw97GcJPoOxI1BnugQ6mSeNcC4pF037tX9GuFP-20kg14ILQ9RWa2fzNdGyob6Da5ZIsgb-SyXPCLzL8fK6OCBI-AsGHJk5YIDFfhFl7gy6qFLwSYvu5dDg7B3dTOGL9HL1j372DoBKWpvU2Mmzpp59ztSlhcTsrgnoO6Ku_DCZ7HlqTbVP2Xq0IPeEB9zO_SrzUq3a-KsE4vixHWyNDc',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(color: AppColors.primary); // Fallback color
            },
          ),
          
          // Sunrise gradient overlay
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.sunriseGradient,
            ),
          ),
          
          // Foreground content
          FadeTransition(
            opacity: _fadeAnimation,
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),
                  
                  // Ambient shadow container around the logo
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryContainer.withOpacity(0.3),
                          blurRadius: 40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.network(
                        'https://lh3.googleusercontent.com/aida-public/AB6AXuAsuhca1ddra1paZzmTY5K-PjZ4GlRdN9iuGdCwk4XyqPqxKWoMTzEBXUqewhAvwwQVbeltQcUhzTU3t3vnQvc8MZzWtkLMaqUKJYPtUikAYbUWrwMUqUDw4Bohxgwc75KoSlDcW2Qi9Y6MMA50EWqNfMwl-Dw48CYrBc29EiidCeiYe3DR4jS3H1QTtXR_x9KgSLmRAZD0CPzC56H-ITnUKOnggxw_C9yzxSyLblDYcQa2TJi3WMXxhDVa61iYEJ34QRr_gTjG6es',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.waves, size: 80, color: Colors.white),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Typography section
                  Text(
                    'Smart Beach',
                    style: AppTypography.display.copyWith(
                      color: Colors.white,
                      fontSize: 36,
                      shadows: [
                        const Shadow(
                          offset: Offset(0, 2),
                          blurRadius: 10,
                          color: Colors.black26,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Tourist Companion',
                    style: AppTypography.display.copyWith(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w500,
                      shadows: [
                        const Shadow(
                          offset: Offset(0, 2),
                          blurRadius: 10,
                          color: Colors.black26,
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  Text(
                    'Discover Sri Lanka\'s Beaches Smarter',
                    style: AppTypography.bodyLg.copyWith(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                  
                  const Spacer(flex: 2),
                  
                  // Progress indicator
                  Container(
                    width: 200,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        width: 200 * _progressValue,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.secondaryContainer,
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Location Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'SRI LANKA',
                          style: AppTypography.labelMd.copyWith(
                            color: Colors.white,
                            fontSize: 12,
                            letterSpacing: 2.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
