import 'dart:math';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import '../../providers/app_state.dart';
import '../../models/beach.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import '../explore/beach_details_screen.dart';
import '../safety/safety_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedExperience = 'Surfing';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _experiences = [
    'Surfing',
    'Family Friendly',
    'Snorkeling',
    'Diving',
  ];

  // User Location (Defaults to Galle, updated by GPS)
  LatLng _userLocation = const LatLng(6.0535, 80.2210);
  StreamSubscription<Position>? _positionSubscription;

  // Real-time weather and location state
  String _realCity = 'Unawatuna';
  String _realDistrict = 'Galle';
  String _realTemp = '29°C';
  int _realWeatherCode = 1; // 1 = Partly Cloudy
  bool _isFetchingRealData = false;

  @override
  void initState() {
    super.initState();
    _initLocationService();
    // Initial fetch
    _fetchRealLocationAndWeather(_userLocation.latitude, _userLocation.longitude);
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initLocationService() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        return;
      }

      // Fetch current location once immediately
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
        });
        _fetchRealLocationAndWeather(position.latitude, position.longitude);
      }

      // Stream updates
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 50, // Update every 50 meters
        ),
      ).listen((Position position) {
        if (mounted) {
          setState(() {
            _userLocation = LatLng(position.latitude, position.longitude);
          });
          _fetchRealLocationAndWeather(position.latitude, position.longitude);
        }
      });
    } catch (e) {
      debugPrint('Geolocator error in HomeScreen: $e');
    }
  }

  Future<void> _fetchRealLocationAndWeather(double lat, double lng) async {
    if (_isFetchingRealData) return;
    setState(() {
      _isFetchingRealData = true;
    });
    try {
      // 1. Fetch real location name via Nominatim reverse geocoding
      final locationUrl = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=14');
      final locRes = await http.get(locationUrl, headers: {'User-Agent': 'PearlWay/1.0'});
      if (locRes.statusCode == 200) {
        final data = json.decode(locRes.body);
        final addr = data['address'];
        if (addr != null) {
          String city = addr['city'] ?? addr['town'] ?? addr['suburb'] ?? addr['village'] ?? addr['hamlet'] ?? '';
          String district = addr['county'] ?? addr['district'] ?? addr['state'] ?? '';
          if (city.isEmpty) {
            city = addr['neighbourhood'] ?? addr['road'] ?? '';
          }
          city = city.replaceAll(' Municipal Council', '').replaceAll(' Division', '');
          district = district.replaceAll(' District', '').replaceAll(' Province', '');
          if (city.isNotEmpty) {
            _realCity = city;
          }
          if (district.isNotEmpty) {
            _realDistrict = district;
          }
        }
      }

      // 2. Fetch real weather via Open-Meteo
      final weatherUrl = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lng&current_weather=true');
      final weatherRes = await http.get(weatherUrl);
      if (weatherRes.statusCode == 200) {
        final data = json.decode(weatherRes.body);
        final cur = data['current_weather'];
        if (cur != null) {
          final tempVal = (cur['temperature'] as num).toDouble();
          _realTemp = '${tempVal.toStringAsFixed(0)}°C';
          _realWeatherCode = cur['weathercode'] as int;
        }
      }
      
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('Error fetching real weather/location: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingRealData = false;
        });
      }
    }
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // pi / 180
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) *
        (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  Widget _buildWeatherLocationBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left side: Icon + Stacked Address Text
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE), // Light sky blue container
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.location_on_outlined, // Outlined pin icon
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CURRENT\nLOCATION',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.outline.withOpacity(0.8),
                        fontWeight: FontWeight.w700,
                        fontSize: 9,
                        height: 1.1,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _realCity.isNotEmpty ? '$_realCity,\n$_realDistrict' : _realDistrict,
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            
            // Right side: Temp + Conditions + Icon
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _realTemp,
                      style: AppTypography.headlineMd.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getWeatherStatus(_realWeatherCode).replaceAll(' ', '\n'),
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.outline.withOpacity(0.8),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Icon(
                  _getWeatherIcon(_realWeatherCode),
                  color: AppColors.primary,
                  size: 28,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getWeatherStatus(int code) {
    if (code == 0) return 'Clear';
    if (code == 1 || code == 2) return 'Partly Cloudy';
    if (code == 3) return 'Overcast';
    if (code >= 45 && code <= 48) return 'Foggy';
    if (code >= 51 && code <= 55) return 'Drizzle';
    if (code >= 61 && code <= 65) return 'Rainy';
    if (code >= 71 && code <= 75) return 'Snowy';
    if (code >= 80 && code <= 82) return 'Showers';
    if (code >= 95 && code <= 99) return 'Thunderstorm';
    return 'Partly Cloudy';
  }

  IconData _getWeatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_outlined;
    if (code == 1 || code == 2) return Icons.wb_cloudy_outlined;
    if (code == 3) return Icons.cloud_outlined;
    if (code >= 45 && code <= 48) return Icons.filter_drama_outlined;
    if (code >= 51 && code <= 55) return Icons.grain_outlined;
    if (code >= 61 && code <= 65) return Icons.umbrella_outlined;
    if (code >= 80 && code <= 82) return Icons.water_drop_outlined;
    if (code >= 95 && code <= 99) return Icons.thunderstorm_outlined;
    return Icons.wb_cloudy_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    // Find nearest beach for weather location box
    Beach? nearestBeach;
    double nearestDist = double.infinity;
    if (appState.beaches.isNotEmpty) {
      for (var beach in appState.beaches) {
        final dist = _calculateDistance(
          _userLocation.latitude,
          _userLocation.longitude,
          beach.latitude,
          beach.longitude,
        );
        if (dist < nearestDist) {
          nearestDist = dist;
          nearestBeach = beach;
        }
      }
    }
    
    // Filter beaches based on selected experience and search query
    List<Beach> filteredBeaches = appState.beaches.where((beach) {
      final matchesExperience = beach.tags.any(
        (tag) => tag.toLowerCase() == _selectedExperience.toLowerCase()
      );
      final matchesSearch = beach.name.toLowerCase().contains(
        _searchController.text.toLowerCase()
      ) || beach.district.toLowerCase().contains(
        _searchController.text.toLowerCase()
      );
      return matchesExperience && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () {
            Navigator.maybePop(context);
          },
        ),
        title: Text(
          'Pearl Way',
          style: AppTypography.headlineMd.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.primary),
            onPressed: () {
              // Share logic placeholder
            },
          ),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE0F2FE), // Soft sky blue top
              Color(0xFFF7F9FB), // Fading to theme background
              Color(0xFFF7F9FB),
            ],
            stops: [0.0, 0.25, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100), // Padding to prevent nav bar overlap
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8), // Padding below the App Bar
                _buildWeatherLocationBox(),
              
              // Greeting Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                child: Text(
                  (() {
                    final hour = DateTime.now().hour;
                    if (hour >= 5 && hour < 12) return 'Good Morning, Traveler!';
                    if (hour >= 12 && hour < 17) return 'Good Afternoon, Traveler!';
                    return 'Good Evening, Traveler!';
                  })(),
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
              
              // Search Bar
              Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                    hintText: 'Search beaches...',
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

            // Experience Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Experience',
                    style: AppTypography.headlineMd.copyWith(color: AppColors.onSurface),
                  ),
                  TextButton(
                    onPressed: () {
                      // Navigate to Explore Tab
                      appState.activeTabIndex = 1;
                    },
                    child: Text(
                      'See All',
                      style: AppTypography.labelMd.copyWith(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            
            // Experience Chips Horizontal Scroll
            SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _experiences.length,
                itemBuilder: (context, index) {
                  final exp = _experiences[index];
                  final isSelected = _selectedExperience == exp;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Row(
                        children: [
                          Icon(
                            _getIconForExperience(exp),
                            size: 16,
                            color: isSelected ? Colors.white : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(exp),
                        ],
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedExperience = exp;
                          });
                        }
                      },
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Top Coastal Gems Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Top Coastal Gems',
                style: AppTypography.headlineMd.copyWith(color: AppColors.onSurface),
              ),
            ),

            const SizedBox(height: 16),

            // Horizontal Beaches Carousel
            SizedBox(
              height: 380,
              child: filteredBeaches.isEmpty
                  ? Center(
                      child: Text(
                        'No beaches match your selection.',
                        style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
                      ),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredBeaches.length,
                      itemBuilder: (context, index) {
                        final beach = filteredBeaches[index];
                        return _buildBeachCard(beach);
                      },
                    ),
            ),

            const SizedBox(height: 28),

            // Tide Alert Card Hikkaduwa
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.primaryContainer.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.waves,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tide Alert: Hikkaduwa',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Optimal snorkeling visibility expected between 10:00 AM and 2:00 PM today. Wind speeds are low at 5 knots.',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Emergency & Safety Card Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SafetyScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFFEE2E2),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.emergency_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Emergency & Safety',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.red[900],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'View emergency contacts, safety guidelines, and search nearby medical care.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.red[700],
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.error,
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
  ),
);
}

  Widget _buildBeachCard(Beach beach) {
    return Container(
      width: 260,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
          // Image and Rating Overlay
          Expanded(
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
                      child: const Icon(Icons.beach_access, color: AppColors.primary, size: 50),
                    ),
                  ),
                ),
                
                // Rating tag (Top Right)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          beach.rating.toString(),
                          style: AppTypography.labelSm.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Beach Details Info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${beach.district.toUpperCase()} DISTRICT',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.primaryContainer,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  beach.name.replaceAll(' Beach', '').replaceAll(' Bay', '').replaceAll(' Reef', ''),
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.waves,
                          size: 16,
                          color: AppColors.outline,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          beach.surfingSuitability.split(' ')[0], // First word, e.g. "Beginner"
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    
                    // Explore CTA (Coral Button)
                    GestureDetector(
                      onTap: () {
                        // Open Beach Details screen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BeachDetailsScreen(beach: beach),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.coral.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'Explore',
                          style: AppTypography.labelSm.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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

  IconData _getIconForExperience(String exp) {
    switch (exp) {
      case 'Surfing':
        return Icons.surfing;
      case 'Family Friendly':
        return Icons.people;
      case 'Snorkeling':
        return Icons.scuba_diving;
      case 'Diving':
        return Icons.waves;
      default:
        return Icons.explore;
    }
  }
}
