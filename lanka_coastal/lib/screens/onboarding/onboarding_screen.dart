import 'package:flutter/material.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNextPressed() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  void _onSkipPressed() {
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background soft radial gradients / waves (simulated via decoration)
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-1.0, -1.0),
                radius: 1.2,
                colors: [
                  Color(0x0D00B4D8), // 5% Turquoise
                  Color(0x00FFFFFF),
                ],
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(1.0, -1.0),
                radius: 1.2,
                colors: [
                  Color(0x4DF4E1C1), // 30% Sandy Beige
                  Color(0x00FFFFFF),
                ],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                // Top Header Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Brand Logo/Name
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.waves,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Lanka Coastal',
                            style: AppTypography.headlineMd.copyWith(
                              color: AppColors.primary,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      
                      // Skip Button
                      TextButton(
                        onPressed: _onSkipPressed,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.secondary,
                        ),
                        child: Text(
                          'Skip',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // PageView Content
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (int page) {
                      setState(() {
                        _currentPage = page;
                      });
                    },
                    children: [
                      _buildPage1(),
                      _buildPage2(),
                      _buildPage3(),
                    ],
                  ),
                ),
                
                // Footer Navigation
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                  child: Column(
                    children: [
                      // Pagination Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (index) => _buildDot(index)),
                      ),
                      const SizedBox(height: 24),
                      
                      // Main Action Button
                      ElevatedButton(
                        onPressed: _onNextPressed,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _currentPage == 2 ? 'Get Started' : 'Next',
                              style: AppTypography.headlineMd.copyWith(
                                color: Colors.white,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    bool isActive = _currentPage == index;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: isActive ? 24 : 8,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : AppColors.outlineVariant,
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  // Page 1: Discover Beautiful Beaches
  Widget _buildPage1() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withOpacity(0.5)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.06),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Image container
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  child: AspectRatio(
                    aspectRatio: 4 / 4.2,
                    child: Image.network(
                      'https://lh3.googleusercontent.com/aida-public/AB6AXuBKlXJAxhCwK_N3Vmg6PrSGZHXv437L7a765C_F9mCGtg_T42WGH4XWHBfy1u49i7IE1aIOauT8fJrc0lc0peByeGm8KTf9sVGcvirqkFgpk4XhQ_mdfRBKYgra3zP0X23o6dSvCmmgRxxiKG4kVoG42YECTgSwGwNdHxQONnXqS73892bXe3YOBXk2w1HbUL9z50qV97bE3oa5LejMdEeWP36RHkOgLH006Hbi9d0-2971DHMWDCFJ-UVAUIBqtb5GlZH_vBe3Pd8',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.beach_access, size: 80, color: AppColors.primary),
                      ),
                    ),
                  ),
                ),
                // Text Content
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Discover Beautiful Beaches',
                        style: AppTypography.headlineLgMobile.copyWith(
                          color: AppColors.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Explore Sri Lanka\'s most stunning beaches with curated guides and expert local insights.',
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Page 2: Plan Your Perfect Beach Day
  Widget _buildPage2() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withOpacity(0.5)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.06),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Image with weather overlays
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  child: AspectRatio(
                    aspectRatio: 4 / 4.2,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuAr1M5md2Epfh1yVDxT_fGnbIAfWQUq7bPup2sgkb0EJ1KiI4UKJH0jkkncGEn83nJxfR8Cy4-le3s9R3UzJ_PcpEge7YpFaxEuhrnJWkA4fcebIvusyclGfGwhJJHjfJqkj5sAkPezQS6ey3LsGvguJO3nfEpRIEyzSSXqBx-80jRjqlofMGFTDR7ABlr3ZlW1Y1QbTfcYsxaRBC1eb6XOCVTLftSRSt28oEEmCdc8X61uETUEO9UnS6xp883kXmrD-vjLy34Pkso',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey[200],
                            child: const Icon(Icons.sunny, size: 80, color: AppColors.primary),
                          ),
                        ),
                        
                        // Dark overlay gradient
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppColors.primary.withOpacity(0.5),
                              ],
                            ),
                          ),
                        ),
                        
                        // Floating weather tag (Top Left)
                        Positioned(
                          top: 16,
                          left: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white.withOpacity(0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.thermostat, size: 14, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  '29°C',
                                  style: AppTypography.labelSm.copyWith(color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ),
                        
                        // Floating high tide indicator tag (Top Right)
                        Positioned(
                          top: 16,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white.withOpacity(0.5)),
                            ),
                            child: const Icon(Icons.wb_sunny_rounded, size: 16, color: Colors.amber),
                          ),
                        ),
                        
                        // Ideal visiting overlay (Bottom)
                        Positioned(
                          bottom: 20,
                          left: 20,
                          right: 20,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ideal visiting',
                                    style: AppTypography.labelSm.copyWith(color: Colors.white.withOpacity(0.8)),
                                  ),
                                  Text(
                                    '16:30 — 18:45',
                                    style: AppTypography.headlineMd.copyWith(color: Colors.white),
                                  ),
                                ],
                              ),
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.25),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                                ),
                                child: const Icon(Icons.wb_twilight, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Text Content
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Plan Your Perfect Beach Day',
                        style: AppTypography.headlineLgMobile.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Check weather, sunrise, sunset, and ideal visiting times to ensure the most serene coastal experience.',
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Page 3: Find Nearby Places
  Widget _buildPage3() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withOpacity(0.5)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.06),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Map Illustration Container
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  child: AspectRatio(
                    aspectRatio: 4 / 4.2,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Map Background image
                        Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuCgbqZ-978b0kpr3HLpJPw3O6RqZvDSdHLM2GZZu0pFymwD37Dy39dL0ZsjAqU3Aplc_a9c5HvliYn9O_EDMKVqZ1zE2e8a6N34SchPrPBvMqfOD2lPCiuFljyhG7YVOmOA6aSmwSwEGabIjIUX5Qncd_bejmBpyJy23qrydt1l5gUZtMqT9m7l7UbPTnGgH5xifR74Hc9eG1K5Mf3dUYwuYxHxihzjJvRWlHFxmbY5O2h5cM58xTfbw0MvnmmzwlbxVArOyCwh-So',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey[200],
                            child: const Icon(Icons.map, size: 80, color: AppColors.primary),
                          ),
                        ),
                        
                        // Map items overlay pins (absolute positioning from HTML mockup)
                        
                        // Pin 1: Beach Bistro
                        Positioned(
                          top: 50,
                          left: 30,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
                              border: Border.all(color: AppColors.primaryFixed.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.restaurant, color: AppColors.primary, size: 16),
                                const SizedBox(width: 4),
                                Text('Beach Bistro', style: AppTypography.labelSm),
                              ],
                            ),
                          ),
                        ),
                        
                        // Pin 2: Surfing Point
                        Positioned(
                          bottom: 120,
                          right: 40,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
                              border: Border.all(color: AppColors.primaryFixed.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.waves, color: AppColors.secondary, size: 16),
                                const SizedBox(width: 4),
                                Text('Surfing Point', style: AppTypography.labelSm),
                              ],
                            ),
                          ),
                        ),
                        
                        // Pin 3: Palm Cafe (Coral Pin)
                        Positioned(
                          top: 130,
                          right: 60,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.coral,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.local_cafe, color: Colors.white, size: 16),
                                const SizedBox(width: 4),
                                Text('Palm Cafe', style: AppTypography.labelSm.copyWith(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                        
                        // Search Bar Overlay
                        Positioned(
                          bottom: 16,
                          left: 24,
                          right: 24,
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white.withOpacity(0.8)),
                              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                children: [
                                  const Icon(Icons.search, color: AppColors.outline, size: 18),
                                  const SizedBox(width: 12),
                                  Container(
                                    width: 96,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceContainer,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Text Content
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Find Nearby Places',
                        style: AppTypography.headlineLgMobile.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Discover restaurants, cafes, and facilities near you.',
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
