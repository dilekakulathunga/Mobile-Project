import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/colors.dart';
import '../theme/typography.dart';
import 'home/home_screen.dart';
import 'explore/explore_screen.dart';
import 'map/interactive_map_screen.dart';
import 'safety/safety_screen.dart';
import 'profile/profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  // Screens corresponding to each tab
  final List<Widget> _screens = [
    const HomeScreen(),
    const ExploreScreen(),
    const InteractiveMapScreen(),
    const SafetyScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final currentIndex = appState.activeTabIndex;

    return Scaffold(
      extendBody: true, // Allows the glassmorphic nav bar to float over screen content
      body: IndexedStack(
        index: currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: _buildGlassmorphicNavBar(appState, currentIndex),
    );
  }

  Widget _buildGlassmorphicNavBar(AppState appState, int currentIndex) {
    return Container(
      margin: const EdgeInsets.only(bottom: 0), // Anchored to bottom
      height: 80 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        border: const Border(
          top: BorderSide(
            color: Color(0x1A0077B6), // Subtle Ocean Blue divider
            width: 1,
          ),
        ),
      ),
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).padding.bottom,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  label: 'Home',
                  currentIndex: currentIndex,
                  appState: appState,
                ),
                _buildNavItem(
                  index: 1,
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore,
                  label: 'Explore',
                  currentIndex: currentIndex,
                  appState: appState,
                ),
                _buildNavItem(
                  index: 2,
                  icon: Icons.map_outlined,
                  activeIcon: Icons.map,
                  label: 'Map',
                  currentIndex: currentIndex,
                  appState: appState,
                ),
                _buildNavItem(
                  index: 3,
                  icon: Icons.shield_outlined,
                  activeIcon: Icons.shield_moon_sharp, // Wait, shield with heart or shield_outlined
                  label: 'Safety',
                  currentIndex: currentIndex,
                  appState: appState,
                ),
                _buildNavItem(
                  index: 4,
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'Profile',
                  currentIndex: currentIndex,
                  appState: appState,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int currentIndex,
    required AppState appState,
  }) {
    final bool isActive = currentIndex == index;

    return InkWell(
      onTap: () {
        appState.activeTabIndex = index;
      },
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: isActive
              ? const Border(
                  top: BorderSide(
                    color: AppColors.primary,
                    width: 3,
                  ),
                )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppColors.primary : AppColors.outline,
              size: 26,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTypography.labelSm.copyWith(
                fontSize: 10,
                color: isActive ? AppColors.primary : AppColors.outline,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
