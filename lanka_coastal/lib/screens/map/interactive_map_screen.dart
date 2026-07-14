import 'dart:math';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../providers/app_state.dart';
import '../../models/beach.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import '../explore/beach_details_screen.dart';
import '../explore/nearby_restaurants_screen.dart';

class InteractiveMapScreen extends StatefulWidget {
  const InteractiveMapScreen({super.key});

  @override
  State<InteractiveMapScreen> createState() => _InteractiveMapScreenState();
}

class _InteractiveMapScreenState extends State<InteractiveMapScreen> {
  late final MapController _mapController;
  
  // Selected beach marker state
  String _selectedBeachId = 'beach_mirissa';
  String _activeChip = 'All';
  bool _isDarkMode = false;
  bool _isCardExpanded = true;

  // User Location (Defaults to Galle, Southern Province, Sri Lanka, updated by GPS)
  LatLng _userLocation = const LatLng(6.0535, 80.2210);
  StreamSubscription<Position>? _positionSubscription;

  // Search state
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Route coordinates state for directions
  List<LatLng> _routePoints = [];
  bool _isFetchingRoute = false;

  // Sri Lanka center coordinates for map controller recenter
  final LatLng _sriLankaCenter = const LatLng(7.8731, 80.7718);
  final double _initialZoom = 7.5;

  // Sandy-beige coastal shore highlight polygons for all 12 major beaches
  final Map<String, List<LatLng>> _beachPolygons = {
    'beach_mirissa': [
      LatLng(5.9498, 80.4530),
      LatLng(5.9505, 80.4565),
      LatLng(5.9482, 80.4615),
      LatLng(5.9461, 80.4600),
      LatLng(5.9472, 80.4545),
    ],
    'beach_hiriketiya': [
      LatLng(5.9698, 80.7100),
      LatLng(5.9702, 80.7130),
      LatLng(5.9680, 80.7150),
      LatLng(5.9660, 80.7130),
      LatLng(5.9675, 80.7105),
    ],
    'beach_arugam': [
      LatLng(6.8445, 81.8290),
      LatLng(6.8455, 81.8340),
      LatLng(6.8395, 81.8355),
      LatLng(6.8385, 81.8310),
    ],
    'beach_unawatuna': [
      LatLng(6.0172, 80.2445),
      LatLng(6.0180, 80.2490),
      LatLng(6.0150, 80.2515),
      LatLng(6.0132, 80.2475),
    ],
    'beach_nilaveli': [
      LatLng(8.6940, 81.1920),
      LatLng(8.6950, 81.1970),
      LatLng(8.6840, 81.2000),
      LatLng(8.6830, 81.1950),
    ],
    'beach_hikkaduwa': [
      LatLng(6.1405, 80.0990),
      LatLng(6.1415, 80.1040),
      LatLng(6.1315, 80.1065),
      LatLng(6.1305, 80.1015),
    ],
    'beach_bentota': [
      LatLng(6.4265, 79.9940),
      LatLng(6.4275, 79.9985),
      LatLng(6.4175, 80.0010),
      LatLng(6.4165, 79.9965),
    ],
    'beach_pasikudah': [
      LatLng(7.9265, 81.5610),
      LatLng(7.9275, 81.5655),
      LatLng(7.9175, 81.5675),
      LatLng(7.9165, 81.5630),
    ],
    'beach_tangalle': [
      LatLng(6.0285, 80.7900),
      LatLng(6.0295, 80.7945),
      LatLng(6.0195, 80.7970),
      LatLng(6.0185, 80.7925),
    ],
    'beach_weligama': [
      LatLng(5.9765, 80.4250),
      LatLng(5.9775, 80.4295),
      LatLng(5.9675, 80.4320),
      LatLng(5.9665, 80.4275),
    ],
    'beach_mount_lavinia': [
      LatLng(6.8420, 79.8595),
      LatLng(6.8430, 79.8640),
      LatLng(6.8330, 79.8665),
      LatLng(6.8320, 79.8620),
    ],
    'beach_kalpitiya': [
      LatLng(8.2335, 79.7580),
      LatLng(8.2345, 79.7625),
      LatLng(8.2245, 79.7645),
      LatLng(8.2235, 79.7600),
    ],
    'beach_trincomalee': [
      LatLng(8.5755, 81.2300),
      LatLng(8.5765, 81.2345),
      LatLng(8.5665, 81.2365),
      LatLng(8.5655, 81.2320),
    ],
    'beach_negombo': [
      LatLng(7.2260, 79.8370),
      LatLng(7.2280, 79.8400),
      LatLng(7.2180, 79.8420),
      LatLng(7.2160, 79.8390),
    ],
    'beach_chilaw': [
      LatLng(7.5800, 79.7820),
      LatLng(7.5820, 79.7850),
      LatLng(7.5720, 79.7870),
      LatLng(7.5700, 79.7840),
    ],
    'beach_batticaloa': [
      LatLng(7.7220, 81.7220),
      LatLng(7.7240, 81.7260),
      LatLng(7.7140, 81.7280),
      LatLng(7.7120, 81.7240),
    ],
    'beach_jaffna': [
      LatLng(9.7650, 79.8840),
      LatLng(9.7670, 79.8880),
      LatLng(9.7570, 79.8900),
      LatLng(9.7550, 79.8860),
    ],
  };

  final List<String> _filters = [
    'All',
    'Nearby',
    'Surfing',
    'Family Friendly',
    'Snorkeling',
    'Diving',
    'Whale Watching',
    'Best Weather',
    'Popular',
  ];

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _selectNearestBeachInitial();
    });
    _initLocationService();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _selectNearestBeachInitial() {
    if (!mounted) return;
    final appState = Provider.of<AppState>(context, listen: false);
    if (appState.beaches.isEmpty) return;

    double minDistance = double.infinity;
    String nearestBeachId = appState.beaches.first.id;

    for (final beach in appState.beaches) {
      final dist = _calculateDistance(
        _userLocation.latitude,
        _userLocation.longitude,
        beach.latitude,
        beach.longitude,
      );
      if (dist < minDistance) {
        minDistance = dist;
        nearestBeachId = beach.id;
      }
    }

    setState(() {
      _selectedBeachId = nearestBeachId;
    });
  }

  Future<void> _initLocationService() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _selectNearestBeachInitial();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _selectNearestBeachInitial();
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        _selectNearestBeachInitial();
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
        _selectNearestBeachInitial();
      }

      // Stream updates
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((Position position) {
        if (mounted) {
          setState(() {
            _userLocation = LatLng(position.latitude, position.longitude);
          });
        }
      });
    } catch (e) {
      debugPrint('Geolocator error: $e');
      _selectNearestBeachInitial();
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _routePoints = []; // Clear current route on search
    });

    if (query.isNotEmpty) {
      final beaches = context.read<AppState>().beaches;
      final matches = beaches.where((b) =>
        b.name.toLowerCase().contains(query.toLowerCase()) ||
        b.district.toLowerCase().contains(query.toLowerCase()) ||
        b.province.toLowerCase().contains(query.toLowerCase())
      ).toList();

      if (matches.isNotEmpty) {
        // Automatically select and pan to the first match
        final firstMatch = matches.first;
        setState(() {
          _selectedBeachId = firstMatch.id;
          _isCardExpanded = true; // Auto expand card!
        });
        _mapController.animateTo(
          dest: LatLng(firstMatch.latitude, firstMatch.longitude),
          zoom: max(_mapController.camera.zoom, 11.0),
        );
      }
    }
  }

  Future<List<LatLng>> _getRouteCoordinates(LatLng start, LatLng end) async {
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
      '?overview=full&geometries=geojson'
    );
    try {
      final response = await http.get(url, headers: {
        'User-Agent': 'PearlWay/1.0',
      });
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
          return coordinates.map<LatLng>((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();
        }
      } else {
        debugPrint('OSRM routing response error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching route from OSRM: $e');
    }
    return [];
  }

  Future<void> _showDirections(Beach beach) async {
    setState(() {
      _isFetchingRoute = true;
    });

    final points = await _getRouteCoordinates(
      _userLocation,
      LatLng(beach.latitude, beach.longitude),
    );

    if (mounted) {
      setState(() {
        _routePoints = points;
        _isFetchingRoute = false;
      });

      if (points.isNotEmpty) {
        // Fit camera bounds
        final minLat = min(_userLocation.latitude, beach.latitude);
        final maxLat = max(_userLocation.latitude, beach.latitude);
        final minLng = min(_userLocation.longitude, beach.longitude);
        final maxLng = max(_userLocation.longitude, beach.longitude);
        final bounds = LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng));
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(60.0),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not fetch directions. Please check network connection.')),
        );
      }
    }
  }

  // Spherical law of cosines formula for dynamic distance calculation
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // pi / 180
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) *
        (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  void _zoomIn() {
    _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1);
  }

  void _zoomOut() {
    _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1);
  }

  void _recenterOnSriLanka() {
    _mapController.move(_sriLankaCenter, _initialZoom);
  }

  void _recenterOnUser() {
    _mapController.move(_userLocation, 12.0);
  }

  void _toggleMapTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  Future<void> _launchDirections(Beach beach) async {
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${beach.latitude},${beach.longitude}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch map directions.')),
        );
      }
    }
  }

  IconData _getBeachIcon(Beach beach) {
    final tags = beach.tags.map((t) => t.toLowerCase()).toList();
    if (tags.contains('surfing') || beach.surfingSuitability.toLowerCase().contains('excel')) {
      return Icons.surfing;
    } else if (tags.contains('diving') || tags.contains('snorkeling') || beach.snorkelingSuitability.toLowerCase().contains('excel')) {
      return Icons.waves;
    } else if (tags.contains('family friendly') || tags.contains('kid friendly')) {
      return Icons.family_restroom;
    } else if (beach.id == 'beach_kalpitiya') {
      return Icons.sailing;
    } else {
      return Icons.beach_access;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    // Redirect Handler for Map navigation & directions from other screens
    if (appState.mapSelectedBeachId != null) {
      final targetBeachId = appState.mapSelectedBeachId!;
      final triggerDirections = appState.triggerDirectionsOnMap;
      
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final beach = appState.beaches.firstWhere(
          (b) => b.id == targetBeachId,
          orElse: () => appState.beaches.first,
        );
        
        setState(() {
          _selectedBeachId = targetBeachId;
          _isCardExpanded = true; // Auto expand details card
        });
        
        _mapController.animateTo(
          dest: LatLng(beach.latitude, beach.longitude),
          zoom: 13.0,
        );

        if (triggerDirections) {
          _showDirections(beach);
        }
        
        // Reset the redirect flags in AppState
        appState.mapSelectedBeachId = null;
        appState.triggerDirectionsOnMap = false;
      });
    }
    
    // 1. Filtering Logic
    List<Beach> filteredBeaches = List.from(appState.beaches);
    
    if (_searchQuery.isNotEmpty) {
      filteredBeaches = filteredBeaches.where((b) =>
        b.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        b.district.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        b.province.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }
    
    if (_activeChip == 'Nearby') {
      filteredBeaches.sort((a, b) {
        double distA = _calculateDistance(_userLocation.latitude, _userLocation.longitude, a.latitude, a.longitude);
        double distB = _calculateDistance(_userLocation.latitude, _userLocation.longitude, b.latitude, b.longitude);
        return distA.compareTo(distB);
      });
    } else if (_activeChip == 'Surfing') {
      filteredBeaches = filteredBeaches.where((b) =>
        b.tags.any((t) => t.toLowerCase().contains('surf')) ||
        b.surfingSuitability.toLowerCase().contains('excel') ||
        b.surfingSuitability.toLowerCase().contains('inter')
      ).toList();
    } else if (_activeChip == 'Family Friendly') {
      filteredBeaches = filteredBeaches.where((b) =>
        b.tags.any((t) => t.toLowerCase().contains('family') || t.toLowerCase().contains('kid')) ||
        b.safetySuitability.toLowerCase().contains('safe') ||
        b.safetySuitability.toLowerCase().contains('guard')
      ).toList();
    } else if (_activeChip == 'Snorkeling') {
      filteredBeaches = filteredBeaches.where((b) =>
        b.tags.any((t) => t.toLowerCase().contains('snorkel')) ||
        b.snorkelingSuitability.toLowerCase().contains('excel') ||
        b.snorkelingSuitability.toLowerCase().contains('clear')
      ).toList();
    } else if (_activeChip == 'Diving') {
      filteredBeaches = filteredBeaches.where((b) => b.tags.any((t) => t.toLowerCase().contains('div'))).toList();
    } else if (_activeChip == 'Whale Watching') {
      filteredBeaches = filteredBeaches.where((b) => b.tags.any((t) => t.toLowerCase().contains('whale'))).toList();
    } else if (_activeChip == 'Best Weather') {
      filteredBeaches = filteredBeaches.where((b) =>
        (double.tryParse(b.weatherTemp.replaceAll('°C', '')) ?? 30.0) >= 30.0
      ).toList();
    } else if (_activeChip == 'Popular') {
      filteredBeaches = filteredBeaches.where((b) => b.rating >= 4.8 || b.suitabilityScore >= 92).toList();
    }

    // Nearest beaches sorted by proximity and filtered by active category/search
    final List<Beach> filteredNearestBeaches = List.from(filteredBeaches);
    filteredNearestBeaches.sort((a, b) {
      final distA = _calculateDistance(_userLocation.latitude, _userLocation.longitude, a.latitude, a.longitude);
      final distB = _calculateDistance(_userLocation.latitude, _userLocation.longitude, b.latitude, b.longitude);
      return distA.compareTo(distB);
    });

    final selectedBeach = appState.beaches.firstWhere(
      (b) => b.id == _selectedBeachId,
      orElse: () => appState.beaches.first,
    );
    final isFav = appState.isFavorite(selectedBeach.id);
    final selectedBeachDist = _calculateDistance(
      _userLocation.latitude,
      _userLocation.longitude,
      selectedBeach.latitude,
      selectedBeach.longitude,
    );

    // CartoDB Tile styling templates
    final tileUrl = _isDarkMode
        ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Beach Explorer Map',
          style: AppTypography.headlineMd.copyWith(color: AppColors.primary),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _isDarkMode ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
              color: AppColors.primary,
            ),
            onPressed: _toggleMapTheme,
            tooltip: _isDarkMode ? 'Switch to Light Map' : 'Switch to Dark Map',
          ),
        ],
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                // OpenStreetMap Map Layer
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _sriLankaCenter,
                    initialZoom: _initialZoom,
                    minZoom: 6.0,
                    maxZoom: 18.0,
                    onTap: (_, __) {
                      // Tapping on empty map space does nothing or closes panel
                    },
                  ),
                  children: [
                    // Styled Tile Layer
                    TileLayer(
                      urlTemplate: tileUrl,
                      userAgentPackageName: 'com.pearlway.app',
                    ),
                    
                    // Beach highlight polygons (Sandy beige/golden highlights)
                    PolygonLayer(
                      polygons: _beachPolygons.entries.map<Polygon<Object>>((entry) {
                        final beachId = entry.key;
                        final points = entry.value;
                        final isSelected = beachId == _selectedBeachId;
                        return Polygon(
                          points: points,
                          color: isSelected 
                              ? const Color(0x90FFC107) // Amber highlight
                              : const Color(0x50FFCA28), // Soft golden sand highlight
                          borderColor: isSelected 
                              ? const Color(0xFFFF8F00) 
                              : const Color(0xFFFFB300),
                          borderStrokeWidth: isSelected ? 3.0 : 1.5,
                        );
                      }).toList(),
                    ),
                    // Directions polyline route
                    if (_routePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _routePoints,
                            strokeWidth: 4.5,
                            color: AppColors.primary,
                            borderColor: Colors.white,
                            borderStrokeWidth: 1.5,
                          ),
                        ],
                      ),

                    // Marker Layer (Beaches & User Location)
                    MarkerLayer(
                      markers: [
                        // 1. User Location Animated Marker
                        Marker(
                          point: _userLocation,
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Pulse rings
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.blue.withOpacity(0.25),
                                ),
                              ),
                              // Inner marker dot
                              Container(
                                width: 14,
                                height: 14,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.blue,
                                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // 2. Interactive Beach markers
                        ...filteredBeaches.map((beach) {
                          final isSelected = beach.id == _selectedBeachId;
                          return Marker(
                            point: LatLng(beach.latitude, beach.longitude),
                            width: 120,
                            height: 75,
                            alignment: Alignment.bottomCenter,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedBeachId = beach.id;
                                  _routePoints = []; // Reset directions on selecting another beach
                                  _isCardExpanded = true; // Auto expand card!
                                });
                                // Smoothly pan map center to selected marker
                                _mapController.animateTo(
                                  dest: LatLng(beach.latitude, beach.longitude),
                                  zoom: max(_mapController.camera.zoom, 10.0),
                                );
                              },
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Glassmorphic Beach Title Tag
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppColors.primary : Colors.white.withOpacity(0.9),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: isSelected ? AppColors.primary : Colors.white,
                                        width: 1,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 6,
                                          offset: Offset(0, 2),
                                        )
                                      ],
                                    ),
                                    child: Text(
                                      beach.name.split(' ')[0], // First name e.g. "Mirissa"
                                      style: AppTypography.labelSm.copyWith(
                                        color: isSelected ? Colors.white : AppColors.onSurface,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 10,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  // Map Pin Icon (custom themed)
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppColors.primary : Colors.amber[400],
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                                    ),
                                    child: Icon(
                                      _getBeachIcon(beach),
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),

                // Search Bar Overlay
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: 'Search beach or district...',
                        hintStyle: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 13),
                        prefixIcon: const Icon(Icons.search, color: AppColors.primary, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  _onSearchChanged('');
                                },
                                child: const Icon(Icons.clear, color: AppColors.outline, size: 18),
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      style: AppTypography.labelSm.copyWith(color: AppColors.onSurface, fontSize: 13),
                    ),
                  ),
                ),

                // Filters (Horizontal chips list at top)
                Positioned(
                  top: 72,
                  left: 0,
                  right: 0,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: _filters.map((filter) {
                        final isSelected = _activeChip == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              filter,
                              style: AppTypography.labelSm.copyWith(
                                color: isSelected ? Colors.white : AppColors.onSurface,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primary,
                            backgroundColor: Colors.white.withOpacity(0.95),
                            elevation: 4,
                            pressElevation: 1,
                            shadowColor: Colors.black12,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _activeChip = filter;
                                });
                                if (filter == 'Nearby') {
                                  _recenterOnUser();
                                }
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                // Map Controls (Recenter, toggle mode, zoom)
                Positioned(
                  right: 20,
                  top: 130,
                  child: Column(
                    children: [
                      _buildMapControl(Icons.my_location, _recenterOnUser, 'Center on Me'),
                      const SizedBox(height: 10),
                      _buildMapControl(Icons.map_outlined, _recenterOnSriLanka, 'Whole Island'),
                      const SizedBox(height: 10),
                      _buildMapControl(Icons.add, _zoomIn, 'Zoom In'),
                      const SizedBox(height: 10),
                      _buildMapControl(Icons.remove, _zoomOut, 'Zoom Out'),
                      if (_routePoints.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildMapControl(
                          Icons.close,
                          () {
                            setState(() {
                              _routePoints = [];
                            });
                          },
                          'Clear Directions',
                        ),
                      ],
                    ],
                  ),
                ),

                // Sliding Selected Beach Preview Bottom Card (Positioned at bottom: 12 relative to map Stack)
                Positioned(
                  bottom: 12,
                  left: 16,
                  right: 16,
                  child: _isCardExpanded
                      ? _buildSelectedBeachCard(selectedBeach, isFav, selectedBeachDist, appState)
                      : _buildMinimizedBeachCard(selectedBeach, selectedBeachDist),
                ),
              ],
            ),
          ),
          // Nearest beaches panel below map (respects selected category filter)
          _buildNearestBeachesPanel(filteredNearestBeaches, appState),
        ],
      ),
    );
  }

  Widget _buildMapControl(IconData icon, VoidCallback onTap, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
      ),
    );
  }

  Widget _buildSelectedBeachCard(Beach beach, bool isFav, double dist, AppState appState) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.98),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 25,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Beach Image
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 95,
                  height: 95,
                  child: Image.network(
                    beach.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppColors.primaryFixed.withOpacity(0.4),
                      child: const Icon(Icons.beach_access, color: AppColors.primary, size: 32),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              
              // Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Suitability Match
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.teal.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${beach.suitabilityScore}% Suitability',
                            style: AppTypography.labelSm.copyWith(
                              color: Colors.teal[800],
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Collapse Arrow Button
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _isCardExpanded = false;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Favorite Toggle
                            GestureDetector(
                              onTap: () {
                                appState.toggleFavorite(beach.id);
                              },
                              child: Icon(
                                isFav ? Icons.favorite : Icons.favorite_border,
                                color: isFav ? AppColors.coral : AppColors.outline,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      beach.name,
                      style: AppTypography.headlineMd.copyWith(fontSize: 17, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${beach.district} District, ${beach.province}',
                      style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    
                    // Stats: Distance & Weather
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 13, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          "${dist.toStringAsFixed(1)} km away",
                          style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant, fontSize: 11),
                        ),
                        const SizedBox(width: 14),
                        const Icon(Icons.wb_sunny_outlined, size: 13, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text(
                          beach.weatherTemp,
                          style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 10),
          
          // Recommended activities
          Row(
            children: [
              Text(
                'Activities: ',
                style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.bold, fontSize: 11),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: beach.tags.take(3).map((tag) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tag,
                      style: AppTypography.labelSm.copyWith(color: AppColors.primary, fontSize: 10),
                    ),
                  )).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          
          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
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
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('View Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _isFetchingRoute ? null : () => _showDirections(beach),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  side: const BorderSide(color: AppColors.secondary, width: 1.5),
                  minimumSize: const Size(0, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _isFetchingRoute
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.secondary),
                        ),
                      )
                    : const Icon(Icons.navigation_outlined, size: 16),
                label: Text(
                  _isFetchingRoute ? 'Calculating...' : 'Directions',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => NearbyRestaurantsScreen(initialBeach: beach),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.secondary,
              side: const BorderSide(color: AppColors.secondary, width: 1.5),
              minimumSize: const Size(double.infinity, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.restaurant, size: 16),
            label: const Text(
              'Nearby Restaurants',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMinimizedBeachCard(Beach beach, double dist) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isCardExpanded = true;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.98),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
          border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.beach_access,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      beach.name,
                      style: AppTypography.headlineMd.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${dist.toStringAsFixed(1)} km away • ${beach.weatherTemp}',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.outline,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.keyboard_arrow_up,
                color: AppColors.primary,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNearestBeachesPanel(List<Beach> beaches, AppState appState) {
    return Container(
      padding: EdgeInsets.only(
        top: 14,
        bottom: 88 + MediaQuery.of(context).padding.bottom, // Safe spacing for navigation bar
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.98),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.near_me, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  'Nearest Beaches',
                  style: AppTypography.headlineMd.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          beaches.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                  child: Center(
                    child: Text(
                      'No beaches found for this category.',
                      style: AppTypography.bodyMd.copyWith(color: AppColors.outline, fontSize: 13),
                    ),
                  ),
                )
              : SizedBox(
                  height: 95,
                  child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: min(beaches.length, 5), // Show top 5 nearest beaches
              itemBuilder: (context, index) {
                final beach = beaches[index];
                final dist = _calculateDistance(
                  _userLocation.latitude,
                  _userLocation.longitude,
                  beach.latitude,
                  beach.longitude,
                );
                final isSelected = beach.id == _selectedBeachId;
                
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedBeachId = beach.id;
                      _routePoints = []; // Reset route
                      _isCardExpanded = true; // Auto expand card!
                    });
                    _mapController.animateTo(
                      dest: LatLng(beach.latitude, beach.longitude),
                      zoom: max(_mapController.camera.zoom, 11.0),
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 220,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primaryFixed : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.outlineVariant.withOpacity(0.5),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 65,
                            height: 65,
                            child: Image.network(
                              beach.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: Colors.amber[100],
                                child: const Icon(Icons.beach_access, size: 24, color: Colors.orange),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                beach.name,
                                style: AppTypography.labelSm.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppColors.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 10, color: AppColors.primary),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${dist.toStringAsFixed(1)} km',
                                    style: AppTypography.labelSm.copyWith(
                                      fontSize: 10,
                                      color: AppColors.outline,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${beach.suitabilityScore}% Match',
                                style: AppTypography.labelSm.copyWith(
                                  fontSize: 10,
                                  color: Colors.teal,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Extension on MapController to support smooth animated panning
extension MapControllerAnimatedExtension on MapController {
  void animateTo({required LatLng dest, required double zoom}) {
    // Basic animated transitions utilizing a series of minor step updates
    final startCenter = camera.center;
    final startZoom = camera.zoom;
    
    final latDelta = dest.latitude - startCenter.latitude;
    final lngDelta = dest.longitude - startCenter.longitude;
    final zoomDelta = zoom - startZoom;
    
    const steps = 15;
    int currentStep = 0;
    
    // We can use a simple tick timer to animate
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 16));
      currentStep++;
      final double ratio = currentStep / steps;
      
      final currentLat = startCenter.latitude + latDelta * ratio;
      final currentLng = startCenter.longitude + lngDelta * ratio;
      final currentZoom = startZoom + zoomDelta * ratio;
      
      move(LatLng(currentLat, currentLng), currentZoom);
      return currentStep < steps;
    });
  }
}
