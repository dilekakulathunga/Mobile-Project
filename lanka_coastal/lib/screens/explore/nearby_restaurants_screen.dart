import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../models/beach.dart';
import '../../models/restaurant.dart';
import '../../services/google_places_service.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import 'restaurant_details_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class NearbyRestaurantsScreen extends StatefulWidget {
  final Beach? initialBeach;

  const NearbyRestaurantsScreen({
    super.key,
    this.initialBeach,
  });

  @override
  State<NearbyRestaurantsScreen> createState() => _NearbyRestaurantsScreenState();
}

class _NearbyRestaurantsScreenState extends State<NearbyRestaurantsScreen> with SingleTickerProviderStateMixin {
  final GooglePlacesService _placesService = GooglePlacesService();
  final MapController _mapController = MapController();
  final ScrollController _scrollController = ScrollController();
  
  Beach? _selectedBeach;
  double? _userLat;
  double? _userLng;
  
  List<Restaurant> _restaurants = [];
  bool _isLoading = true;
  String? _errorMessage;
  double _searchRadius = 5000; // default 5 km
  
  // Search & Filtering States
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All'; // All, Nearest, Highest Rated, Open Now, Budget Friendly, Family Friendly, Cafés, Seafood, Vegetarian
  String _sortBy = 'Distance'; // Distance, Rating, Popularity
  String? _highlightedRestaurantId;

  // Animation controller for loading state transitions
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeIn);
    
    // Initialize GPS coordinates and fetch restaurants
    _initializeLocationAndFetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initializeLocationAndFetch() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final appState = Provider.of<AppState>(context, listen: false);
    
    // Determine target beach
    if (widget.initialBeach != null) {
      _selectedBeach = widget.initialBeach;
    } else if (appState.beaches.isNotEmpty) {
      _selectedBeach = appState.beaches.first;
    }

    // Attempt to retrieve user GPS position
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 4),
        );
        _userLat = position.latitude;
        _userLng = position.longitude;
      }
    } catch (e) {
      debugPrint('Error getting GPS location for restaurants: $e');
    }

    // Default mock origin if GPS is unavailable
    _userLat ??= 5.9483; // Mirissa
    _userLng ??= 80.4578;

    await _fetchRestaurants();
  }

  Future<void> _fetchRestaurants() async {
    if (_selectedBeach == null) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _placesService.fetchNearbyRestaurants(
        latitude: _selectedBeach!.latitude,
        longitude: _selectedBeach!.longitude,
        radiusInMeters: _searchRadius,
        originLatitude: _selectedBeach!.latitude,
        originLongitude: _selectedBeach!.longitude,
      );

      setState(() {
        _restaurants = list;
        _isLoading = false;
      });
      
      _animationController.forward(from: 0.0);

      // Pan map to the selected beach
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(
          LatLng(_selectedBeach!.latitude, _selectedBeach!.longitude),
          13.5,
        );
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load nearby restaurants. Please check your connection and retry.';
      });
    }
  }

  Future<void> _launchDirections(double lat, double lng) async {
    final googleMapsUrl = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(googleMapsUrl)) {
      await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch navigation map.')),
        );
      }
    }
  }

  // Filter & Sort Logic
  List<Restaurant> _getProcessedRestaurants() {
    List<Restaurant> list = List.from(_restaurants);

    // Apply Search Query
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      list = list.where((r) => r.name.toLowerCase().contains(query) || r.cuisine.toLowerCase().contains(query)).toList();
    }

    // Apply Category Filters
    if (_selectedFilter != 'All') {
      list = list.where((r) {
        switch (_selectedFilter) {
          case 'Nearest':
            final distVal = double.tryParse(r.distance.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 999.0;
            return distVal <= 1.5; // within 1.5 km
          case 'Highest Rated':
            return r.rating >= 4.5;
          case 'Open Now':
            return r.isOpen;
          case 'Budget Friendly':
            return r.priceLevel == 'Budget Friendly';
          case 'Family Friendly':
            return r.cuisine.toLowerCase().contains('traditional') || r.cuisine.toLowerCase().contains('fusion') || r.name.contains('Pavilion') || r.name.contains('Garden');
          case 'Cafés':
            return r.cuisine.toLowerCase().contains('café') || r.cuisine.toLowerCase().contains('cafe');
          case 'Seafood':
            return r.cuisine.toLowerCase().contains('seafood');
          case 'Vegetarian':
            return r.cuisine.toLowerCase().contains('vegetarian') || r.cuisine.toLowerCase().contains('organic');
          default:
            return true;
        }
      }).toList();
    }

    // Apply Sorting
    list.sort((a, b) {
      if (_sortBy == 'Rating') {
        return b.rating.compareTo(a.rating);
      } else if (_sortBy == 'Popularity') {
        return b.userRatingsTotal.compareTo(a.userRatingsTotal);
      } else {
        // Distance
        final distA = double.tryParse(a.distance.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
        final distB = double.tryParse(b.distance.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
        return distA.compareTo(distB);
      }
    });

    return list;
  }

  void _scrollToRestaurant(String id, int index) {
    setState(() {
      _highlightedRestaurantId = id;
    });
    
    // Estimate card height is roughly 340 pixels
    _scrollController.animateTo(
      index * 340.0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final processedRestaurants = _getProcessedRestaurants();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: AppTypography.bodyLg.copyWith(color: AppColors.primary),
                decoration: const InputDecoration(
                  hintText: 'Search restaurants or cuisines...',
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
              )
            : Text(
                'Nearby Restaurants',
                style: AppTypography.headlineMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search, color: AppColors.primary),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchQuery = '';
                  _searchController.clear();
                }
                _isSearching = !_isSearching;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune, color: AppColors.primary),
            onPressed: () => _showSortBottomSheet(),
          ),
        ],
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Beach Selector Bar
          _buildBeachSelector(appState.beaches),

          // Main Content
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _errorMessage != null
                    ? _buildErrorState()
                    : _buildDataState(processedRestaurants),
          ),
        ],
      ),
    );
  }

  Widget _buildBeachSelector(List<Beach> beaches) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.beach_access, color: AppColors.secondary, size: 20),
          const SizedBox(width: 10),
          Text(
            'Dining Near: ',
            style: AppTypography.labelMd.copyWith(color: AppColors.outline),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Beach>(
                value: _selectedBeach,
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                items: beaches.map((beach) {
                  return DropdownMenuItem<Beach>(
                    value: beach,
                    child: Text(beach.name),
                  );
                }).toList(),
                onChanged: (beach) {
                  if (beach != null && beach != _selectedBeach) {
                    setState(() {
                      _selectedBeach = beach;
                      _searchRadius = 5000; // Reset radius
                    });
                    _fetchRestaurants();
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: [
        // Skeleton Map
        Container(
          height: 180,
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
        // Skeleton List items
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: 3,
            itemBuilder: (context, index) => _buildSkeletonCard(),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      height: 310,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 20, width: 200, color: Colors.grey[100]),
                const SizedBox(height: 8),
                Container(height: 15, width: 120, color: Colors.grey[100]),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(height: 36, width: 120, color: Colors.grey[100]),
                    Container(height: 36, width: 120, color: Colors.grey[100]),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_outlined, size: 64, color: AppColors.outline),
            const SizedBox(height: 16),
            Text(
              'Connection Error',
              style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Failed to load nearby dining locations.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _initializeLocationAndFetch,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataState(List<Restaurant> filteredList) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          // Filter Chips Row
          _buildFiltersRow(),
          
          // Map + List View
          Expanded(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // Small Interactive Map
                SliverToBoxAdapter(
                  child: Container(
                    height: 180,
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: LatLng(
                            _selectedBeach?.latitude ?? 5.9483,
                            _selectedBeach?.longitude ?? 80.4578,
                          ),
                          initialZoom: 13.5,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.pearlway.app',
                          ),
                          MarkerLayer(
                            markers: _buildMapMarkers(filteredList),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Restaurant Cards List
                if (filteredList.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final rest = filteredList[index];
                        final isHighlighted = rest.id == _highlightedRestaurantId;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          child: _buildRestaurantCard(rest, isHighlighted, index),
                        );
                      },
                      childCount: filteredList.length,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersRow() {
    final filters = [
      'All',
      'Nearest',
      'Highest Rated',
      'Open Now',
      'Budget Friendly',
      'Family Friendly',
      'Cafés',
      'Seafood',
      'Vegetarian'
    ];

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = filter == _selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              selectedColor: AppColors.primary,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppColors.primary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: isSelected ? AppColors.primary : Colors.grey[200]!),
              ),
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedFilter = filter;
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }

  List<Marker> _buildMapMarkers(List<Restaurant> filteredList) {
    final List<Marker> markers = [];

    // Selected Beach Marker
    if (_selectedBeach != null) {
      markers.add(
        Marker(
          point: LatLng(_selectedBeach!.latitude, _selectedBeach!.longitude),
          width: 45,
          height: 45,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
            ),
            child: const Icon(Icons.beach_access, color: Colors.orange, size: 24),
          ),
        ),
      );
    }

    // User Location Marker
    if (_userLat != null && _userLng != null) {
      markers.add(
        Marker(
          point: LatLng(_userLat!, _userLng!),
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Restaurant Markers
    for (int i = 0; i < filteredList.length; i++) {
      final rest = filteredList[i];
      final isHighlighted = rest.id == _highlightedRestaurantId;
      markers.add(
        Marker(
          point: LatLng(rest.latitude, rest.longitude),
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => _scrollToRestaurant(rest.id, i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: isHighlighted ? AppColors.coral : AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
              child: const Icon(Icons.restaurant, color: Colors.white, size: 16),
            ),
          ),
        ),
      );
    }

    return markers;
  }

  Widget _buildRestaurantCard(Restaurant rest, bool isHighlighted, int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isHighlighted ? AppColors.coral : AppColors.outlineVariant.withOpacity(0.3),
          width: isHighlighted ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isHighlighted ? AppColors.coral.withOpacity(0.08) : Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Aspect Ratio Image
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                  child: Image.network(
                    rest.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[200]),
                  ),
                ),
                // Open status badge
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: rest.isOpen ? const Color(0xFFE0F2F1) : const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      rest.isOpen ? 'Open Now' : 'Closed',
                      style: AppTypography.labelSm.copyWith(
                        color: rest.isOpen ? Colors.teal[800] : Colors.red[800],
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
                // Rating badge
                Positioned(
                  top: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          rest.rating.toString(),
                          style: AppTypography.labelSm.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Info Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        rest.name,
                        style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${rest.priceRange} • ${rest.priceLevel}',
                      style: AppTypography.labelSm.copyWith(color: AppColors.secondary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      rest.cuisine,
                      style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
                    ),
                    Text(
                      '${rest.userRatingsTotal} Reviews',
                      style: AppTypography.labelSm.copyWith(color: AppColors.outline),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  rest.address,
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                // Travel Stats
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      rest.distance,
                      style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant, fontSize: 11),
                    ),
                    const SizedBox(width: 14),
                    const Icon(Icons.access_time, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      rest.travelTime ?? '10 mins',
                      style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Card Actions
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RestaurantDetailsScreen(restaurant: rest),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 40),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('View Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => _launchDirections(rest.latitude, rest.longitude),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.coral,
                        side: const BorderSide(color: AppColors.coral, width: 1.5),
                        minimumSize: const Size(120, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.navigation_outlined, size: 14),
                      label: const Text('Directions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.restaurant_menu, size: 64, color: AppColors.outline),
          const SizedBox(height: 16),
          Text(
            'No Restaurants Found',
            style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'No restaurants were found within ${_searchRadius ~/ 1000} km of this beach. Try expanding your search area.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
          ),
          const SizedBox(height: 24),
          if (_searchRadius < 15000)
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _searchRadius = 15000; // Search larger area (15 km)
                });
                _fetchRestaurants();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.coral,
                minimumSize: const Size(200, 46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Search Larger Area', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  void _showSortBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sort Restaurants By',
                    style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  _buildSortOption(context, 'Distance', Icons.social_distance_outlined, setModalState),
                  _buildSortOption(context, 'Rating', Icons.star_outline, setModalState),
                  _buildSortOption(context, 'Popularity', Icons.trending_up, setModalState),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSortOption(BuildContext context, String value, IconData icon, StateSetter setModalState) {
    final isSelected = _sortBy == value;
    return ListTile(
      leading: Icon(icon, color: isSelected ? AppColors.coral : AppColors.outline),
      title: Text(
        value,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppColors.coral : AppColors.primary,
        ),
      ),
      trailing: isSelected ? const Icon(Icons.check, color: AppColors.coral) : null,
      onTap: () {
        setState(() {
          _sortBy = value;
        });
        setModalState(() {});
        Navigator.pop(context);
      },
    );
  }
}
