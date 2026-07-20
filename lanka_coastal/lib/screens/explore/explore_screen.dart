import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/app_state.dart';
import '../../models/beach.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import 'beach_details_screen.dart';
import 'nearby_restaurants_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _selectedFilter = '';
  final TextEditingController _searchController = TextEditingController();
  LatLng? _userLocation;

  final List<String> _filters = ['Nearby', 'Best Weather', 'Surfing'];

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 4),
        );
        if (mounted) {
          setState(() {
            _userLocation = LatLng(position.latitude, position.longitude);
          });
        }
      }
    } catch (e) {
      debugPrint('Error getting location in ExploreScreen: $e');
    }
  }

  double _calculateDistance(double startLat, double startLng, double endLat, double endLng) {
    const double r = 6371.0; // Earth radius in km
    final double dLat = _degToRad(endLat - startLat);
    final double dLng = _degToRad(endLng - startLng);
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(startLat)) * cos(_degToRad(endLat)) * sin(dLng / 2) * sin(dLng / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  double _degToRad(double deg) {
    return deg * (pi / 180.0);
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    // Filter beaches based on search query
    List<Beach> filteredBeaches = appState.beaches.where((beach) {
      final matchesSearch = beach.name.toLowerCase().contains(
        _searchController.text.toLowerCase()
      ) || beach.district.toLowerCase().contains(
        _searchController.text.toLowerCase()
      ) || beach.province.toLowerCase().contains(
        _searchController.text.toLowerCase()
      );
      
      if (_selectedFilter == 'Surfing') {
        return matchesSearch && beach.tags.contains('Surfing');
      }
      return matchesSearch;
    }).toList();

    // Sort based on filter
    if (_selectedFilter == 'Nearby') {
      if (_userLocation != null) {
        filteredBeaches.sort((a, b) {
          final distA = _calculateDistance(_userLocation!.latitude, _userLocation!.longitude, a.latitude, a.longitude);
          final distB = _calculateDistance(_userLocation!.latitude, _userLocation!.longitude, b.latitude, b.longitude);
          return distA.compareTo(distB);
        });
      } else {
        // Sort by static distance (parse "12km away" -> 12.0)
        filteredBeaches.sort((a, b) {
          final distA = double.tryParse(a.distance.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 999.0;
          final distB = double.tryParse(b.distance.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 999.0;
          return distA.compareTo(distB);
        });
      }
    } else if (_selectedFilter == 'Best Weather') {
      // Sort by temperature desc
      filteredBeaches.sort((a, b) {
        final tempA = int.tryParse(a.weatherTemp.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        final tempB = int.tryParse(b.weatherTemp.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        return tempB.compareTo(tempA); // Higher temperature first
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Image.asset(
          'assets/images/logo_brand.png',
          height: 48,
          fit: BoxFit.contain,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.primary),
            onPressed: () {},
          ),
        ],
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subtitle / Intro text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            child: Text(
              'Explore coastal treasures and coves across the teardrop isle.',
              style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
            ),
          ),
          
          // Search & Restaurant Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search beaches or towns...',
                        prefixIcon: const Icon(Icons.search, color: AppColors.outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                
                // Restaurant button icon
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NearbyRestaurantsScreen(),
                      ),
                    );
                  },
                  child: Container(
                    height: 52,
                    width: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Filters Row
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedFilter = selected ? filter : '';
                      });
                    },
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Vertical List of Beaches
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              itemCount: filteredBeaches.length,
              itemBuilder: (context, index) {
                final beach = filteredBeaches[index];
                final isFav = appState.isFavorite(beach.id);
                return _buildBeachExploreCard(beach, isFav, appState);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBeachExploreCard(Beach beach, bool isFav, AppState appState) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.outlineVariant.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image Area
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  child: Image.network(
                    beach.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[200],
                      alignment: Alignment.center,
                      child: const Text('img', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                ),
                
                // Favorite Heart Button (Top Right)
                Positioned(
                  top: 16,
                  right: 16,
                  child: GestureDetector(
                    onTap: () {
                      appState.toggleFavorite(beach.id);
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? AppColors.coral : AppColors.outline,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                
                // Rating (Bottom Left Overlay)
                Positioned(
                  bottom: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${beach.rating} ★',
                          style: AppTypography.labelSm.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Content Area
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  beach.name,
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppColors.outline),
                    const SizedBox(width: 4),
                    Text(
                      () {
                        String distanceStr = beach.distance;
                        if (_userLocation != null) {
                          final double distanceKm = _calculateDistance(
                            _userLocation!.latitude,
                            _userLocation!.longitude,
                            beach.latitude,
                            beach.longitude,
                          );
                          distanceStr = "${distanceKm.toStringAsFixed(1)}km away";
                        }
                        return '${beach.province} • $distanceStr';
                      }(),
                      style: AppTypography.labelSm.copyWith(color: AppColors.outline),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Details summary (icons)
                Row(
                  children: [
                    _buildActivityIcon(Icons.surfing, 'SURF'),
                    const SizedBox(width: 16),
                    _buildActivityIcon(Icons.restaurant, 'DINING'),
                    const SizedBox(width: 16),
                    _buildActivityIcon(Icons.pool, 'SWIM'),
                  ],
                ),
                
                const SizedBox(height: 20),
                
                // View Details Button (Coral)
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BeachDetailsScreen(beach: beach),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('View Details'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityIcon(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.labelSm.copyWith(
            color: AppColors.outline,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
