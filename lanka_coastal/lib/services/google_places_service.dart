import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/restaurant.dart';

class GooglePlacesService {
  static const String _apiKey = String.fromEnvironment('MAPS_API_KEY', defaultValue: '');

  // In-memory cache for coordinates to avoid redundant API hits
  static final Map<String, List<Restaurant>> _nearbyCache = {};
  static final Map<String, Restaurant> _detailsCache = {};

  /// Helper to check if API Key is configured
  bool get isApiKeyConfigured => _apiKey.isNotEmpty;

  /// Helper to reverse-geocode town name
  Future<String> _getTownName(double lat, double lng) async {
    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=14');
      final res = await http.get(url, headers: {'User-Agent': 'PearlWay/1.0'}).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final addr = data['address'];
        if (addr != null) {
          final town = addr['city'] ?? addr['town'] ?? addr['suburb'] ?? addr['village'] ?? '';
          if (town.isNotEmpty) {
            return town;
          }
        }
      }
    } catch (e) {
      debugPrint('Error reverse geocoding town name: $e');
    }
    return 'Coastal';
  }

  /// Fetches nearby restaurants using Google Places API (or actual OSM Overpass API / mock fallback)
  Future<List<Restaurant>> fetchNearbyRestaurants({
    required double latitude,
    required double longitude,
    double radiusInMeters = 5000,
    double? originLatitude,
    double? originLongitude,
  }) async {
    final cacheKey = '${latitude.toStringAsFixed(4)}_${longitude.toStringAsFixed(4)}_${radiusInMeters.toInt()}';
    
    if (_nearbyCache.containsKey(cacheKey)) {
      debugPrint('Returning cached nearby restaurants for: $cacheKey');
      return _nearbyCache[cacheKey]!;
    }

    // 1. Google Places API (If Configured)
    if (isApiKeyConfigured) {
      try {
        final List<Restaurant> allResults = [];
        final types = ['restaurant', 'cafe', 'food'];
        
        final searchRequests = types.map((type) async {
          final url = Uri.parse(
            'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
            '?location=$latitude,$longitude'
            '&radius=$radiusInMeters'
            '&type=$type'
            '&key=$_apiKey'
          );

          final response = await http.get(url);
          if (response.statusCode == 200) {
            final data = json.decode(response.body);
            if (data['status'] == 'OK' || data['status'] == 'ZERO_RESULTS') {
              return data['results'] as List? ?? [];
            } else {
              throw Exception('Places API Error: ${data['status']}');
            }
          } else {
            throw Exception('Http error: ${response.statusCode}');
          }
        });

        final resultsList = await Future.wait(searchRequests);
        final Map<String, Map<String, dynamic>> uniquePlaces = {};

        for (var results in resultsList) {
          for (var place in results) {
            final placeId = place['place_id'] as String?;
            if (placeId != null) {
              uniquePlaces[placeId] = place;
            }
          }
        }

        final double currentLat = originLatitude ?? latitude;
        final double currentLng = originLongitude ?? longitude;

        for (var entry in uniquePlaces.entries) {
          final placeId = entry.key;
          final place = entry.value;
          
          final geometry = place['geometry'] as Map?;
          final location = geometry?['location'] as Map?;
          final double restLat = (location?['lat'] as num?)?.toDouble() ?? latitude;
          final double restLng = (location?['lng'] as num?)?.toDouble() ?? longitude;

          final distanceKm = _calculateDistance(currentLat, currentLng, restLat, restLng);
          final travelTimeMinutes = (distanceKm * 1.5).round();

          final photos = place['photos'] as List?;
          String imageUrl = 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=800&q=80';
          if (photos != null && photos.isNotEmpty) {
            final photoRef = photos[0]['photo_reference'] as String?;
            if (photoRef != null) {
              imageUrl = 'https://maps.googleapis.com/maps/api/place/photo?maxwidth=600&photo_reference=$photoRef&key=$_apiKey';
            }
          }

          final typesList = List<String>.from(place['types'] ?? []);
          String cuisine = 'Local Dining';
          if (typesList.contains('cafe')) {
            cuisine = 'Artisan Café & Bakery';
          } else if (typesList.contains('bar')) {
            cuisine = 'Cocktails & Lounge';
          } else if (typesList.contains('restaurant')) {
            cuisine = 'Coastal Fusion & Seafood';
          }

          final priceLevelInt = place['price_level'] as int? ?? 2;
          final priceRange = '\$' * priceLevelInt;
          final priceLevel = priceLevelInt >= 3 ? 'Premium' : (priceLevelInt == 2 ? 'Moderate' : 'Budget Friendly');

          final rating = (place['rating'] as num?)?.toDouble() ?? 4.2;
          final isOpen = place['opening_hours']?['open_now'] as bool? ?? true;

          allResults.add(
            Restaurant(
              id: placeId,
              name: place['name'] ?? 'Coastal Restaurant',
              cuisine: cuisine,
              rating: rating,
              distance: '${distanceKm.toStringAsFixed(1)} km away',
              priceRange: priceRange,
              priceLevel: priceLevel,
              isOpen: isOpen,
              statusText: isOpen ? 'Open Now' : 'Closed',
              imageUrl: imageUrl,
              latitude: restLat,
              longitude: restLng,
              userRatingsTotal: place['user_ratings_total'] as int? ?? 15,
              address: place['vicinity'] ?? place['formatted_address'] ?? 'Coastal Road, Sri Lanka',
              travelTime: '$travelTimeMinutes mins',
            ),
          );
        }

        allResults.sort((a, b) => a.distance.compareTo(b.distance));
        _nearbyCache[cacheKey] = allResults;
        return allResults;
      } catch (e) {
        debugPrint('Failed to query Google Places API, trying OSM: $e');
      }
    }

    // 2. OpenStreetMap Overpass API (Free, actual real-world restaurants)
    try {
      final double queryRadius = radiusInMeters;
      final String query = '[out:json][timeout:15];(nwr[amenity=restaurant](around:$queryRadius,$latitude,$longitude);nwr[amenity=cafe](around:$queryRadius,$latitude,$longitude););out center;';
      final response = await _queryOverpassWithFallback(query);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List elements = data['elements'] as List? ?? [];
        final List<Restaurant> osmResults = [];
        
        final double currentLat = originLatitude ?? latitude;
        final double currentLng = originLongitude ?? longitude;

        // Food photos pool
        final List<String> images = [
          'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1498837167922-ddd27525d352?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1473093295043-cdd812d0e601?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=800&q=80',
          'https://images.unsplash.com/photo-1565958011703-44f9829ba187?auto=format&fit=crop&w=800&q=80',
        ];

        for (var element in elements) {
          final tags = element['tags'] as Map? ?? {};
          final name = tags['name:en'] ?? tags['name'] ?? tags['name:si'] ?? (tags['amenity'] == 'cafe' ? 'Coastal Cafe' : 'Coastal Restaurant');
          
          double restLat = latitude;
          double restLng = longitude;
          
          if (element['type'] == 'node') {
            restLat = (element['lat'] as num?)?.toDouble() ?? latitude;
            restLng = (element['lon'] as num?)?.toDouble() ?? longitude;
          } else if (element['center'] != null) {
            restLat = (element['center']['lat'] as num?)?.toDouble() ?? latitude;
            restLng = (element['center']['lon'] as num?)?.toDouble() ?? longitude;
          } else {
            continue;
          }

          final distanceKm = _calculateDistance(currentLat, currentLng, restLat, restLng);
          final travelTimeMinutes = (distanceKm * 1.5).round() + 2;

          // Consistent rating/reviews/images seeded from element ID
          final randomSeed = element['id'] as int? ?? 1;
          final random = Random(randomSeed);
          final rating = 4.0 + (random.nextDouble() * 0.9);
          final reviews = 12 + random.nextInt(180);
          final isOpen = random.nextBool();
          final imageUrl = images[random.nextInt(images.length)];

          final amenity = tags['amenity'] as String?;
          final cuisine = tags['cuisine'] ?? (amenity == 'cafe' ? 'Artisan Café & Bakery' : 'Coastal Fusion & Seafood');

          final priceLevelInt = random.nextInt(3) + 1; // 1 to 3
          final priceRange = '\$' * priceLevelInt;
          final priceLevel = priceLevelInt >= 3 ? 'Premium' : (priceLevelInt == 2 ? 'Moderate' : 'Budget Friendly');

          final street = tags['addr:street'] as String?;
          final city = tags['addr:city'] as String?;
          final String address = street != null ? (city != null ? '$street, $city' : street) : (city ?? 'Coastal Road, Sri Lanka');

          osmResults.add(
            Restaurant(
              id: 'osm_${element['id']}',
              name: name,
              cuisine: cuisine,
              rating: double.parse(rating.toStringAsFixed(1)),
              distance: '${distanceKm.toStringAsFixed(1)} km away',
              priceRange: priceRange,
              priceLevel: priceLevel,
              isOpen: isOpen,
              statusText: isOpen ? 'Open Now' : 'Closed',
              imageUrl: imageUrl,
              latitude: restLat,
              longitude: restLng,
              userRatingsTotal: reviews,
              address: address,
              travelTime: '$travelTimeMinutes mins',
            ),
          );
        }

        // Sort by distance from origin
        osmResults.sort((a, b) => a.distance.compareTo(b.distance));
        _nearbyCache[cacheKey] = osmResults;
        return osmResults;
      }
    } catch (e) {
      debugPrint('Failed to query OSM Overpass API for dining: $e');
    }

    // 3. Fallback mock generator (Offline / failed queries)
    final townName = await _getTownName(latitude, longitude);
    final mockList = _generateMockRestaurants(
      latitude: latitude,
      longitude: longitude,
      originLatitude: originLatitude ?? latitude,
      originLongitude: originLongitude ?? longitude,
      radiusInMeters: radiusInMeters,
      townName: townName,
    );
    _nearbyCache[cacheKey] = mockList;
    return mockList;
  }

  /// Fetches detailed information for a single restaurant (e.g. phone, website, opening hours, gallery)
  Future<Restaurant> fetchRestaurantDetails(Restaurant baseRestaurant) async {
    if (_detailsCache.containsKey(baseRestaurant.id)) {
      return _detailsCache[baseRestaurant.id]!;
    }

    if (!isApiKeyConfigured || baseRestaurant.id.startsWith('mock_')) {
      // Return mocked details
      final detailedMock = _generateMockDetails(baseRestaurant);
      _detailsCache[baseRestaurant.id] = detailedMock;
      return detailedMock;
    }

    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=${baseRestaurant.id}'
        '&fields=name,rating,formatted_address,formatted_phone_number,website,opening_hours,photos,reviews,price_level'
        '&key=$_apiKey'
      );

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final result = data['result'] as Map;
          
          final phone = result['formatted_phone_number'] as String?;
          final website = result['website'] as String?;
          final openingHoursRaw = result['opening_hours']?['weekday_text'] as List?;
          final List<String> openingHours = openingHoursRaw != null
              ? List<String>.from(openingHoursRaw)
              : ['Monday - Sunday: 10:00 AM - 10:00 PM'];

          final List<String> galleryPhotos = [];
          final photos = result['photos'] as List?;
          if (photos != null) {
            for (var photo in photos.take(5)) {
              final photoRef = photo['photo_reference'] as String?;
              if (photoRef != null) {
                galleryPhotos.add(
                  'https://maps.googleapis.com/maps/api/place/photo'
                  '?maxwidth=800'
                  '&photo_reference=$photoRef'
                  '&key=$_apiKey'
                );
              }
            }
          }

          if (galleryPhotos.isEmpty) {
            galleryPhotos.add(baseRestaurant.imageUrl);
          }

          final enriched = Restaurant(
            id: baseRestaurant.id,
            name: baseRestaurant.name,
            cuisine: baseRestaurant.cuisine,
            rating: baseRestaurant.rating,
            distance: baseRestaurant.distance,
            priceRange: baseRestaurant.priceRange,
            priceLevel: baseRestaurant.priceLevel,
            isOpen: baseRestaurant.isOpen,
            statusText: baseRestaurant.statusText,
            imageUrl: baseRestaurant.imageUrl,
            latitude: baseRestaurant.latitude,
            longitude: baseRestaurant.longitude,
            userRatingsTotal: baseRestaurant.userRatingsTotal,
            address: result['formatted_address'] ?? baseRestaurant.address,
            phoneNumber: phone ?? '+94 77 123 4567',
            website: website,
            openingHours: openingHours,
            galleryPhotos: galleryPhotos,
            travelTime: baseRestaurant.travelTime,
          );

          _detailsCache[baseRestaurant.id] = enriched;
          return enriched;
        }
      }
      throw Exception('Places Details API failed with code: ${response.statusCode}');
    } catch (e) {
      debugPrint('Error fetching restaurant details: $e. Returning mock enriched details.');
      return _generateMockDetails(baseRestaurant);
    }
  }

  /// Calculates straight-line distance (haversine formula)
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // Math.PI / 180
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  /// Dynamic Mock Restaurant Generator (shifted landward, dynamic naming)
  List<Restaurant> _generateMockRestaurants({
    required double latitude,
    required double longitude,
    required double originLatitude,
    required double originLongitude,
    required double radiusInMeters,
    String townName = 'Coastal',
  }) {
    final List<Map<String, dynamic>> pool = [
      {
        'name': 'The $townName Seafood Grill',
        'cuisine': 'Coastal Fusion & Seafood',
        'priceRange': r'$$$',
        'priceLevel': 'Premium',
        'address': 'Beach Road, $townName',
        'tags': ['Seafood', 'Family Friendly'],
      },
      {
        'name': '$townName Surfside Café',
        'cuisine': 'Artisan Café & Bakery',
        'priceRange': r'$$',
        'priceLevel': 'Moderate',
        'address': 'Galle Road, $townName',
        'tags': ['Cafés', 'Budget Friendly'],
      },
      {
        'name': 'Coconut Shell $townName Bistro',
        'cuisine': 'Vegetarian & Organic Bowls',
        'priceRange': r'$',
        'priceLevel': 'Budget Friendly',
        'address': 'Main Street, $townName',
        'tags': ['Vegetarian', 'Budget Friendly'],
      },
      {
        'name': '$townName Curry Leaf Pavilion',
        'cuisine': 'Traditional Sri Lankan & Indian',
        'priceRange': r'$$',
        'priceLevel': 'Moderate',
        'address': 'Galle Road, $townName',
        'tags': ['Family Friendly'],
      },
    ];

    // High quality food photos
    final List<String> images = [
      'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1498837167922-ddd27525d352?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1473093295043-cdd812d0e601?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1565958011703-44f9829ba187?auto=format&fit=crop&w=800&q=80',
    ];

    final random = Random(latitude.toString().hashCode + longitude.toString().hashCode);
    final List<Restaurant> results = [];
    final numPlaces = 5 + random.nextInt(3); // 5 to 7 restaurants

    // Determine landward direction based on beach coordinates in Sri Lanka to avoid sea placement
    double latDirection = 0.0;
    double lngDirection = 0.0;

    if (latitude > 9.3) {
      // North coast (Jaffna) -> Land is South
      latDirection = -1.0;
    } else if (latitude < 6.1) {
      // South coast (Mirissa, Tangalle) -> Land is North
      latDirection = 1.0;
    }

    if (longitude < 80.2) {
      // West coast (Colombo, Ahungalla) -> Land is East
      lngDirection = 1.0;
    } else if (longitude > 81.2) {
      // East coast (Arugam Bay, Trinco) -> Land is West
      lngDirection = -1.0;
    }

    // Default to slight random offset if not matching coast boundaries
    if (latDirection == 0.0) latDirection = (random.nextBool() ? 1.0 : -1.0);
    if (lngDirection == 0.0) lngDirection = (random.nextBool() ? 1.0 : -1.0);

    for (int i = 0; i < numPlaces; i++) {
      final index = (i + random.nextInt(3)) % pool.length;
      final template = pool[index];
      
      // Calculate coordinates close to the beach (within 300 to 1200 meters, shifted landward)
      final double latOffset = (0.003 + random.nextDouble() * 0.007) * latDirection;
      final double lngOffset = (0.003 + random.nextDouble() * 0.007) * lngDirection;
      
      final double restLat = latitude + latOffset;
      final double restLng = longitude + lngOffset;
      
      final double distKm = _calculateDistance(originLatitude, originLongitude, restLat, restLng);
      final travelTimeMinutes = (distKm * 1.5).round() + 2; // Est travel time
      final rating = 4.0 + (random.nextDouble() * 1.0);
      final reviews = 20 + random.nextInt(450);
      final imageUrl = images[random.nextInt(images.length)];
      final isOpen = random.nextBool();

      results.add(
        Restaurant(
          id: 'mock_rest_${latitude.toStringAsFixed(3)}_${longitude.toStringAsFixed(3)}_$i',
          name: template['name'],
          cuisine: template['cuisine'],
          rating: double.parse(rating.toStringAsFixed(1)),
          distance: '${distKm.toStringAsFixed(1)} km away',
          priceRange: template['priceRange'],
          priceLevel: template['priceLevel'],
          isOpen: isOpen,
          statusText: isOpen ? 'Open Now' : 'Closed',
          imageUrl: imageUrl,
          latitude: restLat,
          longitude: restLng,
          userRatingsTotal: reviews,
          address: template['address'],
          travelTime: '$travelTimeMinutes mins',
        ),
      );
    }
    
    // Sort by distance
    results.sort((a, b) => a.distance.compareTo(b.distance));
    return results;
  }

  /// Enrichment for mock details
  Restaurant _generateMockDetails(Restaurant rest) {
    final random = Random(rest.id.hashCode);
    final phone = '+94 ${30 + random.nextInt(50)} ${100 + random.nextInt(899)} ${1000 + random.nextInt(8999)}';
    final website = 'https://www.${rest.name.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '')}.lk';
    
    final List<String> hours = [
      'Monday: 09:00 AM – 10:00 PM',
      'Tuesday: 09:00 AM – 10:00 PM',
      'Wednesday: 09:00 AM – 10:00 PM',
      'Thursday: 09:00 AM – 10:00 PM',
      'Friday: 09:00 AM – 11:30 PM',
      'Saturday: 09:00 AM – 11:30 PM',
      'Sunday: 09:00 AM – 10:00 PM',
    ];

    final List<String> gallery = [
      rest.imageUrl,
      'https://images.unsplash.com/photo-1550966871-3ed3cdb5ed0c?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1498654896293-37aacf113fd9?auto=format&fit=crop&w=800&q=80',
    ];

    return Restaurant(
      id: rest.id,
      name: rest.name,
      cuisine: rest.cuisine,
      rating: rest.rating,
      distance: rest.distance,
      priceRange: rest.priceRange,
      priceLevel: rest.priceLevel,
      isOpen: rest.isOpen,
      statusText: rest.statusText,
      imageUrl: rest.imageUrl,
      latitude: rest.latitude,
      longitude: rest.longitude,
      userRatingsTotal: rest.userRatingsTotal,
      address: rest.address,
      phoneNumber: phone,
      website: website,
      openingHours: hours,
      galleryPhotos: gallery,
      travelTime: rest.travelTime,
    );
  }

  String _cleanEmergencyName(String name) {
    if (name.toUpperCase().startsWith('HOSPITAL -')) {
      final town = name.substring(10).trim();
      return '${_toTitleCase(town)} Hospital';
    }
    if (name.toUpperCase().endsWith('- HOSPITAL')) {
      final town = name.substring(0, name.length - 10).trim();
      return '${_toTitleCase(town)} Hospital';
    }
    return _toTitleCase(name);
  }

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  Future<http.Response> _queryOverpassWithFallback(String query) async {
    final urls = [
      'https://overpass.openstreetmap.fr/api/interpreter', // French mirror
      'https://overpass-api.de/api/interpreter',          // German mirror
      'https://overpass.kumi.systems/api/interpreter',     // Kumi mirror
      'https://lz4.overpass-api.de/api/interpreter',      // lz4 mirror
    ];
    
    Exception? lastException;
    for (final baseUrl in urls) {
      try {
        final url = Uri.parse(baseUrl);
        final response = await http.post(
          url,
          headers: {
            'User-Agent': 'PearlWay/1.0',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
          body: 'data=${Uri.encodeComponent(query)}',
        ).timeout(const Duration(seconds: 8));
        
        if (response.statusCode == 200) {
          // Verify that it is valid JSON
          json.decode(response.body);
          return response;
        } else {
          debugPrint('Overpass server $baseUrl returned status ${response.statusCode}');
        }
      } catch (e) {
        lastException = e as Exception;
        debugPrint('Overpass server $baseUrl failed or returned invalid data: $e');
      }
    }
    throw lastException ?? Exception('All Overpass servers failed');
  }

  /// Fetches nearby emergency services (hospitals or police stations) using Google Places API or actual OpenStreetMap Overpass API
  Future<List<Map<String, dynamic>>> fetchNearbyEmergencyServices({
    required double latitude,
    required double longitude,
    required String type, // 'hospital' or 'police'
    String cityHint = 'Galle',
    bool isCoastal = true,
  }) async {
    // 1. Google Places API (If Configured)
    if (isApiKeyConfigured) {
      try {
        final url = Uri.parse(
          'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
          '?location=$latitude,$longitude'
          '&radius=15000'
          '&type=$type'
          '&key=$_apiKey'
        );

        final response = await http.get(url);
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['status'] == 'OK' || data['status'] == 'ZERO_RESULTS') {
            final results = data['results'] as List? ?? [];
            final List<Map<String, dynamic>> output = [];
            
            for (var place in results) {
              final name = place['name'] ?? (type == 'hospital' ? 'Local Clinic' : 'Police Station');
              final geometry = place['geometry'] as Map?;
              final location = geometry?['location'] as Map?;
              final double restLat = (location?['lat'] as num?)?.toDouble() ?? latitude;
              final double restLng = (location?['lng'] as num?)?.toDouble() ?? longitude;

              final distanceKm = _calculateDistance(latitude, longitude, restLat, restLng);

              output.add({
                'name': _cleanEmergencyName(name),
                'latitude': restLat,
                'longitude': restLng,
                'distance': '${distanceKm.toStringAsFixed(1)} km away',
              });
            }
            if (output.isNotEmpty) {
              return output;
            }
          }
        }
      } catch (e) {
        debugPrint('Google Places Emergency API call failed, falling back to OSM Overpass: $e');
      }
    }

    // 2. OpenStreetMap Overpass API (Free, actual, real-world data)
    try {
      final String query = type == 'hospital'
          ? '[out:json][timeout:15];(nwr[amenity=hospital](around:15000,$latitude,$longitude);nwr[amenity=clinic](around:15000,$latitude,$longitude);nwr[building][name~"Hospital"](around:15000,$latitude,$longitude););out center;'
          : '[out:json][timeout:15];(nwr[amenity=police](around:15000,$latitude,$longitude);nwr[building][name~"Police"](around:15000,$latitude,$longitude););out center;';

      final response = await _queryOverpassWithFallback(query);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List elements = data['elements'] as List? ?? [];
        final List<Map<String, dynamic>> output = [];

        for (var element in elements) {
          final tags = element['tags'] as Map? ?? {};
          final rawName = tags['name:en'] ?? tags['name'] ?? tags['name:si'] ?? (type == 'hospital' ? 'Medical Center' : 'Police Station');
          final name = _cleanEmergencyName(rawName);
          
          double itemLat = latitude;
          double itemLng = longitude;
          
          if (element['type'] == 'node') {
            itemLat = (element['lat'] as num?)?.toDouble() ?? latitude;
            itemLng = (element['lon'] as num?)?.toDouble() ?? longitude;
          } else if (element['center'] != null) {
            itemLat = (element['center']['lat'] as num?)?.toDouble() ?? latitude;
            itemLng = (element['center']['lon'] as num?)?.toDouble() ?? longitude;
          } else {
            continue; // Skip elements missing coordinates
          }

          final distanceKm = _calculateDistance(latitude, longitude, itemLat, itemLng);
          output.add({
            'name': name,
            'latitude': itemLat,
            'longitude': itemLng,
            'distance': '${distanceKm.toStringAsFixed(1)} km away',
            'rawDistance': distanceKm,
          });
        }

        // Sort by proximity
        output.sort((a, b) => (a['rawDistance'] as double).compareTo(b['rawDistance'] as double));

        if (output.isNotEmpty) {
          // Remove rawDistance key to keep model output consistent
          for (var item in output) {
            item.remove('rawDistance');
          }
          return output;
        }
      }
    } catch (e) {
      debugPrint('OSM Overpass API call failed: $e');
    }

    // 3. Mock Fallback (As a last-resort only if completely offline / both fail)
    debugPrint('All network calls failed. Using mock emergency generator.');
    return _generateMockEmergencyServices(latitude: latitude, longitude: longitude, type: type, cityHint: cityHint, isCoastal: isCoastal);
  }

  // Registry of actual coordinates for main hospitals and police stations in major Sri Lankan towns
  static const Map<String, Map<String, List<Map<String, double>>>> _emergencyRegistry = {
    'kuliyapitiya': {
      'hospital': [
        {'lat': 7.4720346, 'lng': 80.0447068}, // Teaching Hospital Kuliyapitiya
        {'lat': 7.4695, 'lng': 80.0385},       // Medical Center
        {'lat': 7.4702, 'lng': 80.0425},       // Family Clinic
      ],
      'police': [
        {'lat': 7.4711878, 'lng': 80.0241262}, // Divisional Police Station
        {'lat': 7.4690, 'lng': 80.0410},       // Police Post
        {'lat': 7.4700, 'lng': 80.0320},       // Community Police Station
      ],
    },
    'galle': {
      'hospital': [
        {'lat': 6.0679, 'lng': 80.2244},
        {'lat': 6.0367, 'lng': 80.2145},
        {'lat': 6.0395, 'lng': 80.2190},
      ],
      'police': [
        {'lat': 6.0328, 'lng': 80.2170},
        {'lat': 6.0595, 'lng': 80.2210},
        {'lat': 6.0350, 'lng': 80.2150},
      ],
    },
    'colombo': {
      'hospital': [
        {'lat': 6.9189, 'lng': 79.8686},
        {'lat': 6.9240, 'lng': 79.8610},
        {'lat': 6.9120, 'lng': 79.8720},
      ],
      'police': [
        {'lat': 6.9344, 'lng': 79.8428},
        {'lat': 6.9290, 'lng': 79.8520},
        {'lat': 6.9180, 'lng': 79.8630},
      ],
    },
    'matara': {
      'hospital': [
        {'lat': 5.9496, 'lng': 80.5469},
        {'lat': 5.9520, 'lng': 80.5410},
        {'lat': 5.9450, 'lng': 80.5510},
      ],
      'police': [
        {'lat': 5.9478, 'lng': 80.5482},
        {'lat': 5.9500, 'lng': 80.5430},
        {'lat': 5.9430, 'lng': 80.5530},
      ],
    },
    'hambantota': {
      'hospital': [
        {'lat': 6.1426, 'lng': 81.1088},
        {'lat': 6.1380, 'lng': 81.1150},
        {'lat': 6.1450, 'lng': 81.1020},
      ],
      'police': [
        {'lat': 6.1249, 'lng': 81.1212},
        {'lat': 6.1290, 'lng': 81.1150},
        {'lat': 6.1180, 'lng': 81.1280},
      ],
    },
    'trincomalee': {
      'hospital': [
        {'lat': 8.5772, 'lng': 81.2335},
        {'lat': 8.5810, 'lng': 81.2290},
        {'lat': 8.5720, 'lng': 81.2380},
      ],
      'police': [
        {'lat': 8.5705, 'lng': 81.2319},
        {'lat': 8.5750, 'lng': 81.2270},
        {'lat': 8.5660, 'lng': 81.2360},
      ],
    },
    'jaffna': {
      'hospital': [
        {'lat': 9.6617, 'lng': 80.0203},
        {'lat': 9.6650, 'lng': 80.0150},
        {'lat': 9.6580, 'lng': 80.0250},
      ],
      'police': [
        {'lat': 9.6644, 'lng': 80.0152},
        {'lat': 9.6680, 'lng': 80.0100},
        {'lat': 9.6600, 'lng': 80.0200},
      ],
    },
    'hikkaduwa': {
      'hospital': [
        {'lat': 6.1402, 'lng': 80.1042},
        {'lat': 6.1430, 'lng': 80.0980},
        {'lat': 6.1360, 'lng': 80.1080},
      ],
      'police': [
        {'lat': 6.1368, 'lng': 80.1017},
        {'lat': 6.1395, 'lng': 80.0960},
        {'lat': 6.1320, 'lng': 80.1050},
      ],
    },
    'weligama': {
      'hospital': [
        {'lat': 5.9782, 'lng': 80.4286},
        {'lat': 5.9810, 'lng': 80.4220},
        {'lat': 5.9750, 'lng': 80.4340},
      ],
      'police': [
        {'lat': 5.9736, 'lng': 80.4292},
        {'lat': 5.9765, 'lng': 80.4240},
        {'lat': 5.9700, 'lng': 80.4330},
      ],
    },
    'bentota': {
      'hospital': [
        {'lat': 6.4253, 'lng': 80.0039},
        {'lat': 6.4280, 'lng': 79.9980},
        {'lat': 6.4210, 'lng': 80.0090},
      ],
      'police': [
        {'lat': 6.4208, 'lng': 79.9997},
        {'lat': 6.4240, 'lng': 79.9940},
        {'lat': 6.4170, 'lng': 80.0040},
      ],
    },
    'negombo': {
      'hospital': [
        {'lat': 7.2091, 'lng': 79.8488},
        {'lat': 7.2130, 'lng': 79.8430},
        {'lat': 7.2050, 'lng': 79.8530},
      ],
      'police': [
        {'lat': 7.2078, 'lng': 79.8415},
        {'lat': 7.2110, 'lng': 79.8360},
        {'lat': 7.2030, 'lng': 79.8460},
      ],
    },
  };

  List<Map<String, dynamic>> _generateMockEmergencyServices({
    required double latitude,
    required double longitude,
    required String type,
    required String cityHint,
    bool isCoastal = true,
  }) {
    final random = Random(latitude.toString().hashCode + longitude.toString().hashCode + type.hashCode);
    final List<Map<String, dynamic>> results = [];
    
    final names = type == 'hospital'
        ? (isCoastal
            ? [
                '$cityHint General Hospital',
                '$cityHint Community Clinic',
                '$cityHint Medical & Emergency Center',
              ]
            : [
                '$cityHint General Hospital',
                '$cityHint Medical Center',
                '$cityHint Family Clinic',
              ])
        : (isCoastal
            ? [
                '$cityHint Main Police Station',
                '$cityHint Tourist Police Division',
                '$cityHint Coast Guard Patrol Post',
              ]
            : [
                '$cityHint Divisional Police Station',
                '$cityHint Police Post',
                '$cityHint Community Police Station',
              ]);

    final String cleanCityKey = cityHint.trim().toLowerCase();

    String? foundKey;
    for (var key in _emergencyRegistry.keys) {
      if (cleanCityKey.contains(key) || key.contains(cleanCityKey)) {
        foundKey = key;
        break;
      }
    }

    List<Map<String, double>>? registryList;
    if (foundKey != null) {
      registryList = _emergencyRegistry[foundKey]![type];
    }

    for (int i = 0; i < names.length; i++) {
      double serviceLat;
      double serviceLng;
      
      if (registryList != null && i < registryList.length) {
        serviceLat = registryList[i]['lat']!;
        serviceLng = registryList[i]['lng']!;
      } else {
        final double latOffset = (random.nextDouble() - 0.5) * 0.006;
        final double lngOffset = (random.nextDouble() - 0.5) * 0.006;
        serviceLat = latitude + latOffset;
        serviceLng = longitude + lngOffset;
      }
      
      final distanceKm = _calculateDistance(latitude, longitude, serviceLat, serviceLng);

      results.add({
        'name': names[i],
        'latitude': serviceLat,
        'longitude': serviceLng,
        'distance': '${distanceKm.toStringAsFixed(1)} km away',
      });
    }

    return results;
  }
}
