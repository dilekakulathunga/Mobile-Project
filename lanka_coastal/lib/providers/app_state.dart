import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/beach.dart';
import '../models/restaurant.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AppState extends ChangeNotifier {
  // Current active bottom navigation tab
  int _activeTabIndex = 0;
  int get activeTabIndex => _activeTabIndex;
  
  set activeTabIndex(int index) {
    _activeTabIndex = index;
    notifyListeners();
  }

  // Firebase instances & Services
  static bool isFirebaseInitialized = false;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  bool get _isFirebaseInitialized => AppState.isFirebaseInitialized;

  String? _databaseError;
  String? get databaseError => _databaseError;

  // User details
  String _userUid = '';
  String _userName = 'Julian Wickramasinghe';
  String _userEmail = 'julian.travels@coastal.lk';
  String _userAvatarUrl = 'https://lh3.googleusercontent.com/aida-public/AB6AXuBw7B_Jj1F0E9tPgBgAv_6GBLfW8YTCCcM4_2zNmkE-70WGnsSCzK_K70GRtjTKtZ219S106EUN19cN08loIZsthNSmlLPYApLa1NirzpWuz9D9ZO_JddXpKJtI-1WPhZGu7cA-jMmjTDhilx8ZlpAR_7zzGpU7ozR7398ONK49rrxzyei6Dawym7vzKqX2gbZGW0IsfavIAs_LTkbyXRX-pudD3ugWNFsYQe4Ks0zt9NtjRzbvo9IhzUmS4kZqTN5WG_a_22ppqvQ';
  bool _isGuest = false;
  UserModel? _currentUser;

  String get userUid => _userUid;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get userAvatarUrl => _userAvatarUrl;
  bool get isGuest => _isGuest;
  UserModel? get currentUser => _currentUser;

  AppState() {
    _initFirebase();
  }

  void _initFirebase() {
    if (!_isFirebaseInitialized) {
      _loadDatabases();
      return;
    }
    _authService.authStateChanges.listen((User? user) async {
      if (user != null) {
        _isGuest = user.isAnonymous;
        _userUid = user.uid;
        _userEmail = user.email ?? (user.isAnonymous ? 'guest@lankacoastal.com' : '');
        _userName = user.displayName ?? (user.isAnonymous ? 'Guest Traveler' : _userEmail.split('@')[0]);
        await _loadUserData();
        _loadDatabases();
      } else {
        _userName = '';
        _userEmail = '';
        _userUid = '';
        _currentUser = null;
        _isGuest = false;
        _favoriteBeachIds.clear();
        _plannedTrips.clear();
      }
      notifyListeners();
    });

    _loadDatabases();
  }

  Future<void> loginAsUser({required String email, required String password}) async {
    if (!_isFirebaseInitialized) {
      _userUid = 'mock_uid_123';
      _userName = email.split('@')[0];
      _userEmail = email;
      _isGuest = false;
      _currentUser = UserModel(uid: _userUid, fullName: _userName, email: _userEmail);
      notifyListeners();
      return;
    }

    await _authService.signIn(email: email, password: password);
  }

  Future<void> registerUser({
    required String email,
    required String password,
    required String fullName,
  }) async {
    if (!_isFirebaseInitialized) {
      _userUid = 'mock_uid_${DateTime.now().millisecondsSinceEpoch}';
      _userName = fullName;
      _userEmail = email;
      _isGuest = false;
      _currentUser = UserModel(
        uid: _userUid,
        fullName: fullName,
        email: email,
        createdAt: DateTime.now(),
        role: 'user',
      );
      notifyListeners();
      return;
    }

    final userCredential = await _authService.signUp(email: email, password: password);
    final firebaseUser = userCredential.user;
    if (firebaseUser != null) {
      await firebaseUser.updateDisplayName(fullName);
      
      final newUser = UserModel(
        uid: firebaseUser.uid,
        fullName: fullName,
        email: email,
        createdAt: DateTime.now(),
        role: 'user',
      );
      await _firestoreService.saveUser(newUser);
    }
  }

  Future<void> loginAsGuest() async {
    if (!_isFirebaseInitialized) {
      _userUid = 'mock_guest_uid';
      _userName = 'Guest Traveler';
      _userEmail = 'guest@lankacoastal.com';
      _isGuest = true;
      notifyListeners();
      return;
    }

    try {
      await _authService.signInAnonymously();
    } catch (e) {
      _userUid = 'mock_guest_uid';
      _userName = 'Guest Traveler';
      _userEmail = 'guest@lankacoastal.com';
      _isGuest = true;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    if (!_isFirebaseInitialized) {
      _userName = '';
      _userEmail = '';
      _userUid = '';
      _currentUser = null;
      _isGuest = false;
      _favoriteBeachIds.clear();
      _plannedTrips.clear();
      notifyListeners();
      return;
    }

    try {
      await _authService.signOut();
    } catch (e) {
      debugPrint('Logout error: $e');
    }
  }

  // Favorites state
  final Set<String> _favoriteBeachIds = {'beach_mirissa', 'beach_unawatuna', 'beach_nilaveli'};
  Set<String> get favoriteBeachIds => _favoriteBeachIds;

  bool isFavorite(String beachId) => _favoriteBeachIds.contains(beachId);

  Future<void> toggleFavorite(String beachId) async {
    if (_favoriteBeachIds.contains(beachId)) {
      _favoriteBeachIds.remove(beachId);
    } else {
      _favoriteBeachIds.add(beachId);
    }
    notifyListeners();

    if (!_isFirebaseInitialized || _userUid.isEmpty) return;

    try {
      await _firestore.collection('users').doc(_userUid).set({
        'favoriteBeachIds': _favoriteBeachIds.toList(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving favorites to Firestore: $e');
    }
  }

  // Planned Trips state
  final List<Map<String, dynamic>> _plannedTrips = [
    {
      'id': 'trip_mirissa_surf',
      'title': 'Mirissa Surf Week',
      'startDate': 'Oct 12',
      'endDate': 'Oct 18',
      'status': 'Active',
      'travelersCount': 4,
      'imageUrl': 'https://lh3.googleusercontent.com/aida-public/AB6AXuAr1M5md2Epfh1yVDxT_fGnbIAfWQUq7bPup2sgkb0EJ1KiI4UKJH0jkkncGEn83nJxfR8Cy4-le3s9R3UzJ_PcpEge7YpFaxEuhrnJWkA4fcebIvusyclGfGwhJJHjfJqkj5sAkPezQS6ey3LsGvguJO3nfEpRIEyzSSXqBx-80jRjqlofMGFTDR7ABlr3ZlW1Y1QbTfcYsxaRBC1eb6XOCVTLftSRSt28oEEmCdc8X61uETUEO9UnS6xp883kXmrD-vjLy34Pkso',
      'destinations': ['beach_hiriketiya', 'beach_tangalle', 'beach_bentota', 'beach_nilaveli'],
    }
  ];
  List<Map<String, dynamic>> get plannedTrips => _plannedTrips;

  Future<void> addTrip(Map<String, dynamic> trip) async {
    _plannedTrips.add(trip);
    notifyListeners();

    if (!_isFirebaseInitialized || _userUid.isEmpty) return;

    try {
      final tripId = trip['id'] ?? _firestore.collection('users').doc(_userUid).collection('trips').doc().id;
      final tripData = Map<String, dynamic>.from(trip);
      tripData.remove('id');
      await _firestore.collection('users').doc(_userUid).collection('trips').doc(tripId).set(tripData);
    } catch (e) {
      debugPrint('Error adding trip to Firestore: $e');
    }
  }

  Future<void> removeTrip(String tripId) async {
    _plannedTrips.removeWhere((trip) => trip['id'] == tripId);
    notifyListeners();

    if (!_isFirebaseInitialized || _userUid.isEmpty) return;

    try {
      await _firestore.collection('users').doc(_userUid).collection('trips').doc(tripId).delete();
    } catch (e) {
      debugPrint('Error removing trip from Firestore: $e');
    }
  }

  Future<void> _loadUserData() async {
    if (!_isFirebaseInitialized || _userUid.isEmpty) return;

    try {
      if (!_isGuest) {
        final userModel = await _firestoreService.getUser(_userUid);
        if (userModel != null) {
          _userName = userModel.fullName;
          _userEmail = userModel.email;
          _currentUser = userModel;
        }
      }

      final userDoc = await _firestore.collection('users').doc(_userUid).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        if (data != null && data['favoriteBeachIds'] != null) {
          _favoriteBeachIds.clear();
          _favoriteBeachIds.addAll(List<String>.from(data['favoriteBeachIds']));
        }
      }

      final tripsSnap = await _firestore.collection('users').doc(_userUid).collection('trips').get();
      _plannedTrips.clear();
      for (var doc in tripsSnap.docs) {
        var tripData = doc.data();
        tripData['id'] = doc.id;
        _plannedTrips.add(tripData);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user data from Firestore: $e');
    }
  }

  Future<void> _loadDatabases() async {
    if (!_isFirebaseInitialized) return;
    try {
      final beachesSnap = await _firestore.collection('beaches').get();
      if (beachesSnap.docs.isEmpty) {
        await _seedDatabase();
      } else {
        _beaches = beachesSnap.docs.map((doc) => Beach.fromMap(doc.data(), doc.id)).toList();
        
        // Auto-seed any newly added default beaches or update images/details that have changed
        List<Beach> beachesToUpdate = [];
        for (var defaultBeach in _defaultBeaches) {
          final existingIndex = _beaches.indexWhere((b) => b.id == defaultBeach.id);
          if (existingIndex == -1) {
            beachesToUpdate.add(defaultBeach);
          } else {
            final existing = _beaches[existingIndex];
            if (existing.imageUrl.contains('aida-public') || existing.imageUrl != defaultBeach.imageUrl) {
              beachesToUpdate.add(defaultBeach);
            }
          }
        }
        if (beachesToUpdate.isNotEmpty) {
          WriteBatch batch = _firestore.batch();
          for (var beach in beachesToUpdate) {
            batch.set(_firestore.collection('beaches').doc(beach.id), beach.toMap());
          }
          await batch.commit();
          final updatedBeachesSnap = await _firestore.collection('beaches').get();
          _beaches = updatedBeachesSnap.docs.map((doc) => Beach.fromMap(doc.data(), doc.id)).toList();
        }
      }

      final restaurantsSnap = await _firestore.collection('restaurants').get();
      if (restaurantsSnap.docs.isEmpty) {
        await _seedDatabase();
      } else {
        _restaurants = restaurantsSnap.docs.map((doc) => Restaurant.fromMap(doc.data(), doc.id)).toList();
      }
      _databaseError = null; // Clear error on success
      notifyListeners();
    } catch (e) {
      _databaseError = e.toString();
      notifyListeners();
      debugPrint('Error loading databases from Firestore: $e');
    }
  }

  Future<void> _seedDatabase() async {
    try {
      WriteBatch batch = _firestore.batch();
      for (var beach in _defaultBeaches) {
        var docRef = _firestore.collection('beaches').doc(beach.id);
        batch.set(docRef, beach.toMap());
      }
      for (var rest in _defaultRestaurants) {
        var docRef = _firestore.collection('restaurants').doc(rest.id);
        batch.set(docRef, rest.toMap());
      }
      await batch.commit();
      _beaches = List.from(_defaultBeaches);
      _restaurants = List.from(_defaultRestaurants);
      _databaseError = null; // Clear error on success
      notifyListeners();
      debugPrint('Firestore database seeded successfully!');
    } catch (e) {
      _databaseError = 'Seeding failed: ${e.toString()}';
      notifyListeners();
      debugPrint('Error seeding database: $e');
    }
  }

  Future<void> retryDatabaseLoad() async {
    _databaseError = null;
    notifyListeners();
    await _loadDatabases();
  }

  // Static/Mock Database of Beaches
  final List<Beach> _defaultBeaches = [
    Beach(
      id: 'beach_mirissa',
      name: 'Mirissa Beach',
      district: 'Matara',
      province: 'Southern Province',
      description: 'The Golden Crescent',
      longDescription: 'Mirissa is a jewel on the southern coast of Sri Lanka, famous for its crescent-shaped beach and laid-back atmosphere. It remains one of the premier destinations for whale watching and surfing, offering a blend of adventure and serene relaxation. The clear waters and vibrant marine life make it a paradise for snorkeling enthusiasts.',
      rating: 4.9,
      distance: '12km away',
      suitabilityScore: 90,
      tags: ['Surfing', 'Whale Watching', 'Swimming', 'Perfect Swell'],
      weatherTemp: '29°C',
      sunriseTime: '06:12 AM',
      bestTime: 'Nov - April',
      imageUrl: 'https://images.unsplash.com/photo-1544644181-1484b3fdfc62?auto=format&fit=crop&w=800&q=80',
      latitude: 5.9483,
      longitude: 80.4578,
      surfingSuitability: 'Beginner Friendly',
      snorkelingSuitability: 'Clear Visibility',
      safetySuitability: 'Lifeguard Present',
      waveHeight: 'Moderate (1.2m)',
      tideAlert: 'Optimal snorkeling visibility expected between 10:00 AM and 2:00 PM today. Wind speeds are low at 5 knots.',
    ),
    Beach(
      id: 'beach_hiriketiya',
      name: 'Hiriketiya Bay',
      district: 'Matara',
      province: 'Southern Province',
      description: 'Horseshoe Bay Paradise',
      longDescription: 'Hiriketiya Bay (also known as Horseshoe Bay) is a spectacular jungle beach situated on the southern coast. This hidden gem has become a surfing hotspot due to its unique shape, which filters waves to create perfect breaks all year round. Flanked by coconut trees and trendy cafes, it offers a magical tropical escape.',
      rating: 4.9,
      distance: '28km away',
      suitabilityScore: 95,
      tags: ['Surfing', 'Eco', 'Cafe', 'Beginner Friendly'],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'Dec - August',
      imageUrl: 'https://images.unsplash.com/photo-1590523277543-a94d2e4eb00b?auto=format&fit=crop&w=800&q=80',
      latitude: 5.9680,
      longitude: 80.7125,
      surfingSuitability: 'Excellent (All Levels)',
      snorkelingSuitability: 'Moderate',
      safetySuitability: 'Lifeguards Active',
      waveHeight: 'Moderate (1.0m)',
      tideAlert: 'High tide peak expected at 09:15 AM. Wave quality will be optimal for longboarders right after.',
    ),
    Beach(
      id: 'beach_arugam',
      name: 'Arugam Bay',
      district: 'Ampara',
      province: 'Eastern Province',
      description: 'The Surfer\'s Mecca',
      longDescription: 'Arugam Bay on the East Coast of Sri Lanka is world-renowned as a surfer\'s paradise, hosting international competitions annually. The bay consists of multiple points, including Main Point and Baby Point, catering to both professional and novice surfers. The laid-back town boasts a vibrant nightlife and closeness to wildlife sanctuaries.',
      rating: 4.7,
      distance: '210km away',
      suitabilityScore: 88,
      tags: ['Pro Surf', 'Nightlife', 'Boating'],
      weatherTemp: '32°C',
      sunriseTime: '05:50 AM',
      bestTime: 'May - September',
      imageUrl: 'https://images.unsplash.com/photo-1534067783-85717b90044b?auto=format&fit=crop&w=800&q=80',
      latitude: 6.8415,
      longitude: 81.8322,
      surfingSuitability: 'Professional/Advanced',
      snorkelingSuitability: 'Low Visibility',
      safetySuitability: 'Lifeguards Present',
      waveHeight: 'High (1.8m)',
    ),
    Beach(
      id: 'beach_unawatuna',
      name: 'Unawatuna Beach',
      district: 'Galle',
      province: 'Southern Province',
      description: 'Family Beach Haven',
      longDescription: 'Unawatuna Beach is a major tourist destination in Sri Lanka, famous for its calm turquoise waters and beautiful semi-circular bay. The coral reef off the coast protects the bay, making it one of the safest beaches for swimming and snorkeling on the island all year round. Active beachfront restaurants and bars make it exceptionally fun.',
      rating: 4.7,
      distance: '5km away',
      suitabilityScore: 92,
      tags: ['Swimming', 'Coral Reef', 'Family Friendly', 'Kid Friendly'],
      weatherTemp: '28°C',
      sunriseTime: '06:10 AM',
      bestTime: 'Nov - April',
      imageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
      latitude: 6.0152,
      longitude: 80.2486,
      surfingSuitability: 'None (Calm)',
      snorkelingSuitability: 'Excellent (Reef)',
      safetySuitability: 'Lifeguard Active (8 AM - 6 PM)',
      waveHeight: 'Low (0.5m)',
    ),
    Beach(
      id: 'beach_nilaveli',
      name: 'Nilaveli Beach',
      district: 'Trincomalee',
      province: 'Eastern Province',
      description: 'Pristine White Sands',
      longDescription: 'Nilaveli Beach is a tranquil, untouched beach on the northeast coast of Sri Lanka. Known for its wide stretches of white sand and calm, clear sea, it provides the ultimate beach getaway. A short boat ride away lies Pigeon Island National Park, which contains some of the best coral reefs and marine life in Sri Lanka for diving.',
      rating: 5.0,
      distance: '260km away',
      suitabilityScore: 96,
      tags: ['Diving', 'Pigeon Island', 'Snorkeling', 'Clarity'],
      weatherTemp: '31°C',
      sunriseTime: '05:45 AM',
      bestTime: 'May - September',
      imageUrl: 'https://images.unsplash.com/photo-1583212292454-1fe6229603b7?auto=format&fit=crop&w=800&q=80',
      latitude: 8.6892,
      longitude: 81.1963,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Outstanding (Pigeon Island)',
      safetySuitability: 'Lifeguards Present',
      waveHeight: 'Calm (0.3m)',
    ),
    Beach(
      id: 'beach_hikkaduwa',
      name: 'Hikkaduwa Reef',
      district: 'Galle',
      province: 'Southern Province',
      description: 'Coral Reef & Turtle Haven',
      longDescription: 'Hikkaduwa Reef is a marine sanctuary located along the coastal highway. It is a famous spot for viewing giant green sea turtles that swim up to the shore, as well as snorkeling in the coral gardens. Hikkaduwa also features excellent surf breaks further down the beach, making it a highly diverse coastal hub.',
      rating: 4.8,
      distance: '20km away',
      suitabilityScore: 89,
      tags: ['Snorkeling', 'Turtles', 'Coral Reef', 'Surfing'],
      weatherTemp: '29°C',
      sunriseTime: '06:08 AM',
      bestTime: 'Nov - April',
      imageUrl: 'https://images.unsplash.com/photo-1546500840-ae38253aba9b?auto=format&fit=crop&w=800&q=80',
      latitude: 6.1360,
      longitude: 80.1033,
      surfingSuitability: 'Intermediate',
      snorkelingSuitability: 'Excellent (Coral Garden)',
      safetySuitability: 'Lifeguard Present',
      waveHeight: 'Moderate (1.1m)',
    ),
    Beach(
      id: 'beach_bentota',
      name: 'Bentota Beach',
      district: 'Galle',
      province: 'Southern Province',
      description: 'The Golden Beach Resort',
      longDescription: 'Bentota Beach is a famous tourist resort on the southwest coast, known for its pristine golden sands and calm waters. It offers excellent water sports, including windsurfing, water skiing, and jet skiing, and is surrounded by premium resorts and ayurvedic spas.',
      rating: 4.8,
      distance: '62km away',
      suitabilityScore: 91,
      tags: ['Swimming', 'Water Sports', 'Family Friendly'],
      weatherTemp: '30°C',
      sunriseTime: '06:05 AM',
      bestTime: 'Nov - April',
      imageUrl: 'https://images.unsplash.com/photo-1473116763269-25541579ffb7?auto=format&fit=crop&w=800&q=80',
      latitude: 6.4222,
      longitude: 79.9972,
      surfingSuitability: 'Low (Beginner)',
      snorkelingSuitability: 'Moderate',
      safetySuitability: 'Lifeguard Present',
      waveHeight: 'Low (0.6m)',
    ),
    Beach(
      id: 'beach_pasikudah',
      name: 'Pasikudah Bay',
      district: 'Batticaloa',
      province: 'Eastern Province',
      description: 'The Shallow Turquoise Bay',
      longDescription: 'Pasikudah is famous for its flat, shallow bay where visitors can walk out hundreds of meters into the warm sea. Flanked by luxury resorts, it is a serene and safe harbor for swimming, family beach days, and peaceful relaxation.',
      rating: 4.9,
      distance: '290km away',
      suitabilityScore: 94,
      tags: ['Swimming', 'Family Friendly', 'Calm Water'],
      weatherTemp: '32°C',
      sunriseTime: '05:48 AM',
      bestTime: 'May - September',
      imageUrl: 'https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=800&q=80',
      latitude: 7.9222,
      longitude: 81.5644,
      surfingSuitability: 'None (Calm)',
      snorkelingSuitability: 'Excellent (Outer Reef)',
      safetySuitability: 'Highly Safe',
      waveHeight: 'Calm (0.2m)',
    ),
    Beach(
      id: 'beach_tangalle',
      name: 'Tangalle Beach',
      district: 'Hambantota',
      province: 'Southern Province',
      description: 'Secluded Palm Paradise',
      longDescription: 'Tangalle Beach offers a quieter, more exclusive alternative to other southern beaches. With miles of soft sand, tall palm trees, and rugged rocks, it is a picture-perfect destination for romantic getaways and peaceful coastal walks.',
      rating: 4.6,
      distance: '45km away',
      suitabilityScore: 85,
      tags: ['Swimming', 'Secluded', 'Family Friendly'],
      weatherTemp: '29°C',
      sunriseTime: '06:14 AM',
      bestTime: 'Nov - April',
      imageUrl: 'https://images.unsplash.com/photo-1519046904884-53103b34b206?auto=format&fit=crop&w=800&q=80',
      latitude: 6.0242,
      longitude: 80.7936,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Low',
      safetySuitability: 'Strong Currents (Be Careful)',
      waveHeight: 'High (1.6m)',
    ),
    Beach(
      id: 'beach_weligama',
      name: 'Weligama Beach',
      district: 'Matara',
      province: 'Southern Province',
      description: 'The Sandy Bay Surf Haven',
      longDescription: 'Weligama is a picturesque sandy bay renowned as the best beach in Sri Lanka for learning how to surf. The sandy bottom and consistent breaks offer a safe and fun environment for longboarders and surf schools.',
      rating: 4.8,
      distance: '8km away',
      suitabilityScore: 93,
      tags: ['Surfing', 'Beginner Friendly', 'Swimming'],
      weatherTemp: '30°C',
      sunriseTime: '06:11 AM',
      bestTime: 'Nov - April',
      imageUrl: 'https://images.unsplash.com/photo-1502680390469-be75c86b636f?auto=format&fit=crop&w=800&q=80',
      latitude: 5.9722,
      longitude: 80.4283,
      surfingSuitability: 'Excellent (Beginners)',
      snorkelingSuitability: 'Low',
      safetySuitability: 'Safe Sandy Bottom',
      waveHeight: 'Low-Moderate (0.8m)',
    ),
    Beach(
      id: 'beach_mount_lavinia',
      name: 'Mount Lavinia Beach',
      district: 'Colombo',
      province: 'Western Province',
      description: 'The Golden Mile of Colombo',
      longDescription: 'Located just south of Colombo city, Mount Lavinia Beach is Colombo\'s main playground. Famous for its golden sands, historic Mount Lavinia Hotel, and a vibrant strip of seafood restaurants, it is a perfect spot to watch the sunset.',
      rating: 4.5,
      distance: '120km away',
      suitabilityScore: 82,
      tags: ['Dining', 'Family Friendly', 'Swimming'],
      weatherTemp: '30°C',
      sunriseTime: '06:03 AM',
      bestTime: 'Nov - April',
      imageUrl: 'https://images.unsplash.com/photo-1568849676085-51415703900f?auto=format&fit=crop&w=800&q=80',
      latitude: 6.8375,
      longitude: 79.8631,
      surfingSuitability: 'Low',
      snorkelingSuitability: 'Low',
      safetySuitability: 'Lifeguard Present (Weekends)',
      waveHeight: 'Moderate (1.0m)',
    ),
    Beach(
      id: 'beach_kalpitiya',
      name: 'Kalpitiya Beach',
      district: 'Puttalam',
      province: 'North Western Province',
      description: 'Kitesurfing & Marine Sanctuary',
      longDescription: 'Kalpitiya consists of beautiful sandy beaches and lagoons. It is world-famous as one of the best kitesurfing destinations due to its strong, reliable winds. It is also an excellent spot for dolphin and whale watching in the Indian Ocean.',
      rating: 4.7,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ['Diving', 'Kitesurfing', 'Whale Watching'],
      weatherTemp: '31°C',
      sunriseTime: '06:01 AM',
      bestTime: 'May - Sept / Dec - Feb',
      imageUrl: 'https://images.unsplash.com/photo-1530866495561-507c9faab2ed?auto=format&fit=crop&w=800&q=80',
      latitude: 8.2289,
      longitude: 79.7611,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Excellent (Bar Reef)',
      safetySuitability: 'Strong Winds',
      waveHeight: 'Choppy (1.4m)',
    ),
    Beach(
      id: 'beach_trincomalee',
      name: 'Trincomalee Beach',
      district: 'Trincomalee',
      province: 'Eastern Province',
      description: 'Deep Water Natural Harbor',
      longDescription: 'Trincomalee features a series of beautiful white sand bays (including Uppuveli and Dutch Bay) surrounded by calm deep waters. It is an amazing spot for whale watching, snorkeling around Pigeon Island, and exploring historical coastal forts.',
      rating: 4.9,
      distance: '250km away',
      suitabilityScore: 95,
      tags: ['Diving', 'Snorkeling', 'Whale Watching'],
      weatherTemp: '31°C',
      sunriseTime: '05:46 AM',
      bestTime: 'May - September',
      imageUrl: 'https://images.unsplash.com/photo-1542259005-4b0f99e90def?auto=format&fit=crop&w=800&q=80',
      latitude: 8.5711,
      longitude: 81.2335,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Excellent',
      safetySuitability: 'Highly Safe Beaches',
      waveHeight: 'Calm (0.4m)',
    ),
    Beach(
      id: 'beach_negombo',
      name: 'Negombo Beach',
      district: 'Gampaha',
      province: 'Western Province',
      description: 'The Golden Sandy Shore',
      longDescription: 'Negombo Beach is a popular coastal destination close to the international airport. Known for its wide sandy shores, vibrant fish market, and historical Dutch canals, it offers a relaxing stopover for travelers with excellent seafood dining and water activities.',
      rating: 4.6,
      distance: '100km away',
      suitabilityScore: 85,
      tags: ['Swimming', 'Dining', 'Family Friendly', 'Sunset'],
      weatherTemp: '30°C',
      sunriseTime: '06:02 AM',
      bestTime: 'Dec - April',
      imageUrl: 'https://images.unsplash.com/photo-1542718610-a1d656d1884c?auto=format&fit=crop&w=800&q=80',
      latitude: 7.2223,
      longitude: 79.8398,
      surfingSuitability: 'Low',
      snorkelingSuitability: 'Low',
      safetySuitability: 'Lifeguards Active',
      waveHeight: 'Moderate (0.9m)',
    ),
    Beach(
      id: 'beach_chilaw',
      name: 'Chilaw Beach',
      district: 'Puttalam',
      province: 'North Western Province',
      description: 'The Quiet Escapade',
      longDescription: 'Chilaw Beach is a peaceful, less-crowded beach situated on the northwest coast of Sri Lanka. Flanked by coconut groves and coastal lagoons, it is highly suitable for peaceful walks, beautiful sunsets, and exploring the local fisheries.',
      rating: 4.4,
      distance: '135km away',
      suitabilityScore: 80,
      tags: ['Secluded', 'Family Friendly', 'Sunset'],
      weatherTemp: '29°C',
      sunriseTime: '06:03 AM',
      bestTime: 'Dec - April',
      imageUrl: 'https://images.unsplash.com/photo-1501854140801-50d01698950b?auto=format&fit=crop&w=800&q=80',
      latitude: 7.5762,
      longitude: 79.7845,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Low',
      safetySuitability: 'Be Careful (Currents)',
      waveHeight: 'Moderate (1.1m)',
    ),
    Beach(
      id: 'beach_batticaloa',
      name: 'Kallady Beach',
      district: 'Batticaloa',
      province: 'Eastern Province',
      description: 'The Singing Fish Coast',
      longDescription: 'Kallady Beach is a beautiful, expansive coastal strip in Batticaloa, famous for the legend of the "singing fish" in the nearby lagoon. Its long, tree-lined shores offer a picturesque setting for swimming, relaxation, and evening strolls.',
      rating: 4.7,
      distance: '280km away',
      suitabilityScore: 88,
      tags: ['Swimming', 'Family Friendly', 'Scenic'],
      weatherTemp: '31°C',
      sunriseTime: '05:49 AM',
      bestTime: 'May - September',
      imageUrl: 'https://images.unsplash.com/photo-1495954484750-af469f2f9be5?auto=format&fit=crop&w=800&q=80',
      latitude: 7.7185,
      longitude: 81.7248,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Low',
      safetySuitability: 'Safe Swimming Areas',
      waveHeight: 'Low (0.5m)',
    ),
    Beach(
      id: 'beach_jaffna',
      name: 'Casuarina Beach',
      district: 'Jaffna',
      province: 'Northern Province',
      description: 'The Shallow Northern Haven',
      longDescription: 'Casuarina Beach, located on Karaitivu Island in Jaffna, is famous for its signature casuarina trees and extremely shallow, calm white-sandy waters. Visitors can walk far out into the sea safely, making it the premier family beach destination in the north.',
      rating: 4.8,
      distance: '380km away',
      suitabilityScore: 92,
      tags: ['Swimming', 'Family Friendly', 'Calm Water'],
      weatherTemp: '32°C',
      sunriseTime: '05:52 AM',
      bestTime: 'March - September',
      imageUrl: 'https://images.unsplash.com/photo-1509233725247-49e657c54213?auto=format&fit=crop&w=800&q=80',
      latitude: 9.7618,
      longitude: 79.8872,
      surfingSuitability: 'None (Calm)',
      snorkelingSuitability: 'Low',
      safetySuitability: 'Highly Safe (Very Shallow)',
      waveHeight: 'Calm (0.2m)',
    ),
  ];

  // Static/Mock Database of Restaurants
  final List<Restaurant> _defaultRestaurants = [
    Restaurant(
      id: 'rest_blue_water',
      name: 'Blue Water Grill',
      cuisine: 'Contemporary Seafood & Fusion',
      rating: 4.8,
      distance: '350m away',
      priceRange: '\$\$\$',
      priceLevel: 'Premium',
      isOpen: true,
      statusText: 'Open Now',
      imageUrl: 'https://lh3.googleusercontent.com/aida-public/AB6AXuBw7B_Jj1F0E9tPgBgAv_6GBLfW8YTCCcM4_2zNmkE-70WGnsSCzK_K70GRtjTKtZ219S106EUN19cN08loIZsthNSmlLPYApLa1NirzpWuz9D9ZO_JddXpKJtI-1WPhZGu7cA-jMmjTDhilx8ZlpAR_7zzGpU7ozR7398ONK49rrxzyei6Dawym7vzKqX2gbZGW0IsfavIAs_LTkbyXRX-pudD3ugWNFsYQe4Ks0zt9NtjRzbvo9IhzUmS4kZqTN5WG_a_22ppqvQ',
      latitude: 5.9490,
      longitude: 80.4585,
    ),
    Restaurant(
      id: 'rest_curry_leaf',
      name: 'The Curry Leaf',
      cuisine: 'Authentic Sri Lankan Heritage',
      rating: 4.5,
      distance: '1.2km away',
      priceRange: '\$\$',
      priceLevel: 'Moderate',
      isOpen: true,
      statusText: 'Closes in 30m',
      imageUrl: 'https://lh3.googleusercontent.com/aida-public/AB6AXuAr1M5md2Epfh1yVDxT_fGnbIAfWQUq7bPup2sgkb0EJ1KiI4UKJH0jkkncGEn83nJxfR8Cy4-le3s9R3UzJ_PcpEge7YpFaxEuhrnJWkA4fcebIvusyclGfGwhJJHjfJqkj5sAkPezQS6ey3LsGvguJO3nfEpRIEyzSSXqBx-80jRjqlofMGFTDR7ABlr3ZlW1Y1QbTfcYsxaRBC1eb6XOCVTLftSRSt28oEEmCdc8X61uETUEO9UnS6xp883kXmrD-vjLy34Pkso',
      latitude: 5.9520,
      longitude: 80.4520,
    ),
    Restaurant(
      id: 'rest_surf_soul',
      name: 'Surf & Soul Cafe',
      cuisine: 'Healthy Bowls & Artisan Coffee',
      rating: 4.9,
      distance: '800m away',
      priceRange: '\$',
      priceLevel: 'Casual',
      isOpen: true,
      statusText: 'Open Now',
      imageUrl: 'https://lh3.googleusercontent.com/aida-public/AB6AXuAJ7HpWi-RJmRm3Geg8mn_qV2QDML7LlDz8fovMdCSw6GeQLyc0n3GgBJ1EBX-8BnJ5ZDY8aaAPwr55HqU3oTAAsuPLlsIjmrb_tcqivBRiyaHLxhw4yeh1wfmydFVG-TejMDEBBbNMNVMJ6LpEdO4vkYoHwHeU_gl6otOp-JMNoCNTu-Hqhrnap_NgLrBVg33VTr1ocKhdM5EpQruLBfezKv5xlIVrlo9whoejM9ucFRAf3KTPGo_9r81ScjM_6G1RdgUF9GrRlFU',
      latitude: 5.9450,
      longitude: 80.4620,
    ),
  ];

  List<Beach> _beaches = [];
  List<Beach> get beaches => _beaches.isEmpty ? _defaultBeaches : _beaches;

  List<Restaurant> _restaurants = [];
  List<Restaurant> get restaurants => _restaurants.isEmpty ? _defaultRestaurants : _restaurants;

  // Get active favorites list
  List<Beach> get favoriteBeaches {
    return beaches.where((beach) => _favoriteBeachIds.contains(beach.id)).toList();
  }

  // Get beach by id
  Beach getBeachById(String id) {
    return beaches.firstWhere((beach) => beach.id == id, orElse: () => beaches.first);
  }
}
