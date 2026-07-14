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

  // Redirect targets for Interactive Map Screen
  String? _mapSelectedBeachId;
  String? get mapSelectedBeachId => _mapSelectedBeachId;
  
  set mapSelectedBeachId(String? id) {
    _mapSelectedBeachId = id;
    notifyListeners();
  }

  bool _triggerDirectionsOnMap = false;
  bool get triggerDirectionsOnMap => _triggerDirectionsOnMap;
  
  set triggerDirectionsOnMap(bool trigger) {
    _triggerDirectionsOnMap = trigger;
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
        _userEmail = user.email ?? (user.isAnonymous ? 'guest@pearlway.com' : '');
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
      _userEmail = 'guest@pearlway.com';
      _isGuest = true;
      notifyListeners();
      return;
    }

    try {
      await _authService.signInAnonymously();
    } catch (e) {
      _userUid = 'mock_guest_uid';
      _userName = 'Guest Traveler';
      _userEmail = 'guest@pearlway.com';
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
      id: 'beach_casuarina',
      name: 'Casuarina Beach',
      district: 'Jaffna',
      province: 'Northern Province',
      description: 'The Shallow Northern Haven',
      longDescription: 'Casuarina Beach (කසුරිනා වෙරළ (Kasurina Verala) / කැසුරිනා වෙරළ) is a beautiful white sand beach located in the Jaffna District, Northern Province. Best visiting season: March to September. Activities: Swimming, Beach Walking, Boat Rides. Nearby attractions: Karainagar Lighthouse, Jaffna Fort. Environment: Moderate (Casuarina trees protection area). Safety Level: Highly Safe (Very Shallow). Data source: OpenStreetMap, Wikipedia, local community records.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'March to September',
      imageUrl: 'https://images.unsplash.com/photo-1509233725247-49e657c54213?auto=format&fit=crop&w=800&q=80',
      latitude: 9.7618,
      longitude: 79.8872,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Highly Safe (Very Shallow)',
      waveHeight: 'Calm (0.2m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Casuarina trees protection area)',
    ),
    Beach(
      id: 'beach_charty',
      name: 'Charty Beach',
      district: 'Jaffna',
      province: 'Northern Province',
      description: 'The Secluded Northern Retreat',
      longDescription: 'Charty Beach (චාටි වෙරළ (Charty Verala) / சாட்டி கடற்கரை) is a beautiful white sand beach located in the Jaffna District, Northern Province. Best visiting season: March to September. Activities: Swimming, Beach picnics, Sunset viewing. Nearby attractions: Mandaitivu village, Jaffna town. Environment: Low. Safety Level: Safe (Calm shallows). Data source: OpenStreetMap, local travel guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'March to September',
      imageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
      latitude: 9.5852,
      longitude: 80.0075,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Calm shallows)',
      waveHeight: 'Calm (0.3m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_kks',
      name: 'Kankesanthurai (KKS) Beach',
      district: 'Jaffna',
      province: 'Northern Province',
      description: 'Clean Waters near KKS Harbor',
      longDescription: 'Kankesanthurai (KKS) Beach (කන්කසන්තුරේ වෙරළ / காங்கேசன்துறை கடற்கரை) is a beautiful white sand beach located in the Jaffna District, Northern Province. Best visiting season: March to September. Activities: Swimming, Family beach recreation. Nearby attractions: KKS Lighthouse, Keerimalai Springs. Environment: Moderate (Near shipping lane). Safety Level: Safe (monitored area). Data source: Jaffna District Secretariat records, OpenStreetMap.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'March to September',
      imageUrl: 'https://images.unsplash.com/photo-1542718610-a1d656d1884c?auto=format&fit=crop&w=800&q=80',
      latitude: 9.8135,
      longitude: 80.0435,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (monitored area)',
      waveHeight: 'Calm (0.3m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Near shipping lane)',
    ),
    Beach(
      id: 'beach_akkarai',
      name: 'Akkarai Beach',
      district: 'Jaffna',
      province: 'Northern Province',
      description: 'A Peaceful Local Sandy Haven',
      longDescription: 'Akkarai Beach (අක්කරෙයි වෙරළ / அக்கரை கடற்கரை) is a beautiful golden sand beach located in the Jaffna District, Northern Province. Best visiting season: March to September. Activities: Beach walks, swimming, relaxation. Nearby attractions: Valvettithurai town, Point Pedro. Environment: Low. Safety Level: Safe. Data source: Local travel reports, OpenStreetMap.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'March to September',
      imageUrl: 'https://images.unsplash.com/photo-1495954484750-af469f2f9be5?auto=format&fit=crop&w=800&q=80',
      latitude: 9.7712,
      longitude: 80.125,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe',
      waveHeight: 'Calm (0.4m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_valaipadu',
      name: 'Valaipadu Beach',
      district: 'Kilinochchi',
      province: 'Northern Province',
      description: 'Tranquil Northern Fishing Beach',
      longDescription: 'Valaipadu Beach (වලයිපාඩු වෙරළ / வளைப்பாடு கடற்கரை) is a beautiful white sand beach located in the Kilinochchi District, Northern Province. Best visiting season: March to September. Activities: Fishery tours, photography, sunset walks. Nearby attractions: Pooneryn Fort, Jaffna Lagoon. Environment: High (Adjacent to marine estuaries). Safety Level: Highly Safe (Very Shallow Bay). Data source: OpenStreetMap, community fishing logs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'March to September',
      imageUrl: 'https://images.unsplash.com/photo-1590523277543-a94d2e4eb00b?auto=format&fit=crop&w=800&q=80',
      latitude: 9.3872,
      longitude: 80.0384,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Highly Safe (Very Shallow Bay)',
      waveHeight: 'Calm (0.1m)',
      tideAlert: 'Environmental Sensitivity: High (Adjacent to marine estuaries)',
    ),
    Beach(
      id: 'beach_chempiyanpattu',
      name: 'Chempiyanpattu Beach',
      district: 'Kilinochchi',
      province: 'Northern Province',
      description: 'Remote Wild Shoreline',
      longDescription: 'Chempiyanpattu Beach (සෙම්පියන්පත්තු වෙරළ / செம்பியன்பற்று கடற்கரை) is a beautiful golden sand beach located in the Kilinochchi District, Northern Province. Best visiting season: March to September. Activities: Beachcombing, wilderness camping, bird watching. Nearby attractions: Vadamarachchi Lagoon, Sand Dunes. Environment: High (Coastal sand dune ecosystem). Safety Level: Moderate (Remote area). Data source: OSM, Department of Coast Conservation.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'March to September',
      imageUrl: 'https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=800&q=80',
      latitude: 9.532,
      longitude: 80.392,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Moderate (Remote area)',
      waveHeight: 'Moderate (0.8m)',
      tideAlert: 'Environmental Sensitivity: High (Coastal sand dune ecosystem)',
    ),
    Beach(
      id: 'beach_mullaitivu',
      name: 'Mullaitivu Beach',
      district: 'Mullaitivu',
      province: 'Northern Province',
      description: 'Expansive Eastern Golden Beach',
      longDescription: 'Mullaitivu Beach (මුලතිව් වෙරළ / முல்லைத்தீவு கடற்கரை) is a beautiful golden sand beach located in the Mullaitivu District, Northern Province. Best visiting season: May to September. Activities: Walking, evening relaxation, local food. Nearby attractions: Farah-3 Shipwreck monument, Mullaitivu Lagoon. Environment: Low. Safety Level: Safe near town (Deep sea further out). Data source: OpenStreetMap, Mullaitivu Urban Council guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1473116763269-25541579ffb7?auto=format&fit=crop&w=800&q=80',
      latitude: 9.2715,
      longitude: 80.8225,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe near town (Deep sea further out)',
      waveHeight: 'Moderate (0.9m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_nayaru',
      name: 'Nayaru Beach',
      district: 'Mullaitivu',
      province: 'Northern Province',
      description: 'Quiet Lagoon Estuary Coast',
      longDescription: 'Nayaru Beach (නායාරු වෙරළ / நாயாறு கடற்கரை) is a beautiful golden sand beach located in the Mullaitivu District, Northern Province. Best visiting season: May to September. Activities: Bird watching, fishing walks, camping. Nearby attractions: Nayaru Bridge, Nayaru Lagoon Sanctuary. Environment: High (Adjacent to wetland sanctuary). Safety Level: Moderate (Lagoon channel currents). Data source: OSM, Department of Wildlife Conservation maps.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1519046904884-53103b34b206?auto=format&fit=crop&w=800&q=80',
      latitude: 9.178,
      longitude: 80.8935,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Moderate (Lagoon channel currents)',
      waveHeight: 'Calm (0.4m)',
      tideAlert: 'Environmental Sensitivity: High (Adjacent to wetland sanctuary)',
    ),
    Beach(
      id: 'beach_alampil',
      name: 'Alampil Beach',
      district: 'Mullaitivu',
      province: 'Northern Province',
      description: 'Undiscovered Eastern Seclusion',
      longDescription: 'Alampil Beach (අලම්පිල් වෙරළ / அலம்பில் கடற்கரை) is a beautiful golden sand beach located in the Mullaitivu District, Northern Province. Best visiting season: May to September. Activities: Swimming, peace walks, shore fishing. Nearby attractions: Alampil Kovil, sea lagoons. Environment: Low. Safety Level: Safe near shore. Data source: Local community knowledge, OSM.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1530866495561-507c9faab2ed?auto=format&fit=crop&w=800&q=80',
      latitude: 9.2085,
      longitude: 80.864,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe near shore',
      waveHeight: 'Moderate (0.7m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_keeri',
      name: 'Keeri Beach',
      district: 'Mannar',
      province: 'Northern Province',
      description: 'Palmyrah-fringed Quiet Beach',
      longDescription: 'Keeri Beach (කීරි වෙරළ / கீரி கடற்கரை) is a beautiful mixed beach located in the Mannar District, Northern Province. Best visiting season: December to April. Activities: Picnics, sunset viewing, relaxing. Nearby attractions: Mannar Baobab Tree, Mannar Fort. Environment: Moderate (Turtle nesting area). Safety Level: Safe (shallow and muddy sand). Data source: Mannar District Tourism Directory, OSM.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1546500840-ae38253aba9b?auto=format&fit=crop&w=800&q=80',
      latitude: 8.972,
      longitude: 79.886,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (shallow and muddy sand)',
      waveHeight: 'Calm (0.2m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Turtle nesting area)',
    ),
    Beach(
      id: 'beach_pesalai',
      name: 'Pesalai Beach',
      district: 'Mannar',
      province: 'Northern Province',
      description: 'Vibrant Fishing Community Shore',
      longDescription: 'Pesalai Beach (පේසාලේ වෙරළ / பேசாலை கடற்கரை) is a beautiful golden sand beach located in the Mannar District, Northern Province. Best visiting season: December to April. Activities: Cultural walks, seafood buying, photography. Nearby attractions: Pesalai Church, dry fish processing yards. Environment: Moderate (Active fishing zone). Safety Level: Safe. Data source: OSM, Mannar local council reports.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1502680390469-be75c86b636f?auto=format&fit=crop&w=800&q=80',
      latitude: 9.083,
      longitude: 79.832,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe',
      waveHeight: 'Calm (0.3m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Active fishing zone)',
    ),
    Beach(
      id: 'beach_talaimannar',
      name: 'Talaimannar Beach',
      district: 'Mannar',
      province: 'Northern Province',
      description: 'Adam\'s Bridge Lighthouse Shore',
      longDescription: 'Talaimannar Beach (තලෙයිමන්නාරම වෙරළ / தலைமன்னார் கடற்கரை) is a beautiful white sand beach located in the Mannar District, Northern Province. Best visiting season: December to April. Activities: Lighthouse tours, sandbank walks, kite surfing. Nearby attractions: Talaimannar Lighthouse, Adam\'s Bridge sandbanks. Environment: High (Adam\'s Bridge National Park marine sanctuary). Safety Level: Safe (Windy and currents in deeper channels). Data source: OSM, Wikivoyage, Sri Lanka Wildlife Department.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1501854140801-50d01698950b?auto=format&fit=crop&w=800&q=80',
      latitude: 9.091,
      longitude: 79.728,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Windy and currents in deeper channels)',
      waveHeight: 'Choppy (0.8m)',
      tideAlert: 'Environmental Sensitivity: High (Adam\'s Bridge National Park marine sanctuary)',
    ),
    Beach(
      id: 'beach_kalpitiya',
      name: 'Kalpitiya Beach',
      district: 'Puttalam',
      province: 'North Western Province',
      description: 'Kitesurfing & Marine Sanctuary',
      longDescription: 'Kalpitiya Beach (කල්පිටිය වෙරළ / கற்பிட்டி கடற்கரை) is a beautiful golden sand beach located in the Puttalam District, North Western Province. Best visiting season: May to Sept / Dec to Feb. Activities: Kitesurfing, Dolphin watching, snorkeling. Nearby attractions: Kalpitiya Dutch Fort, Bar Reef, Dolphin Sanctuary. Environment: High (Bar Reef Marine Sanctuary). Safety Level: Safe (High winds require caution). Data source: OSM, Sri Lanka Tourism Development Authority.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Snorkeling","Diving","Fishing","Camping","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to Sept / Dec to Feb',
      imageUrl: 'https://images.unsplash.com/photo-1530866495561-507c9faab2ed?auto=format&fit=crop&w=800&q=80',
      latitude: 8.2289,
      longitude: 79.7611,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (High winds require caution)',
      waveHeight: 'Choppy (1.4m)',
      tideAlert: 'Environmental Sensitivity: High (Bar Reef Marine Sanctuary)',
    ),
    Beach(
      id: 'beach_chilaw',
      name: 'Chilaw Beach',
      district: 'Puttalam',
      province: 'North Western Province',
      description: 'The Quiet Escapade',
      longDescription: 'Chilaw Beach (හලාවත වෙරළ (Chilaw Verala) / சிலாபம் கடற்கரை) is a beautiful mixed beach located in the Puttalam District, North Western Province. Best visiting season: December to April. Activities: Seafood dining, sunset viewing, coastal walks. Nearby attractions: Munneswaram Kovil, Chilaw Lagoon. Environment: Low. Safety Level: Caution (Strong rip currents). Data source: OpenStreetMap, Puttalam district tourism logs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1501854140801-50d01698950b?auto=format&fit=crop&w=800&q=80',
      latitude: 7.5762,
      longitude: 79.7845,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Caution (Strong rip currents)',
      waveHeight: 'Moderate (1.1m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_alankuda',
      name: 'Alankuda Beach',
      district: 'Puttalam',
      province: 'North Western Province',
      description: 'Serene Dolphin Launch Pad',
      longDescription: 'Alankuda Beach (අලන්කුඩා වෙරළ / ஆலங்குடா கடற்கரை) is a beautiful golden sand beach located in the Puttalam District, North Western Province. Best visiting season: November to April. Activities: Dolphin watching boat rides, kayaking, snorkeling. Nearby attractions: Kalpitiya lagoon, turtle hatching program. Environment: High (Turtle nesting zone). Safety Level: Safe. Data source: OSM, local eco-resort records.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Snorkeling","Fishing","Camping","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1583212292454-1fe6229603b7?auto=format&fit=crop&w=800&q=80',
      latitude: 8.125,
      longitude: 79.728,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe',
      waveHeight: 'Low-Moderate (0.6m)',
      tideAlert: 'Environmental Sensitivity: High (Turtle nesting zone)',
    ),
    Beach(
      id: 'beach_talawila',
      name: 'Talawila St. Anne\'s Beach',
      district: 'Puttalam',
      province: 'North Western Province',
      description: 'Pilgrimage Coastal Haven',
      longDescription: 'Talawila St. Anne\'s Beach (තලවිල වෙරළ / தலவில கடற்கரை) is a beautiful mixed beach located in the Puttalam District, North Western Province. Best visiting season: December to April. Activities: Religious visits, beach walking, sunset viewing. Nearby attractions: St. Anne\'s Shrine Talawila, wind power plants. Environment: Low. Safety Level: Safe (Strong currents during monsoons). Data source: OSM, Church community archives.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1544644181-1484b3fdfc62?auto=format&fit=crop&w=800&q=80',
      latitude: 8.0062,
      longitude: 79.7045,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Strong currents during monsoons)',
      waveHeight: 'Moderate (1.0m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_negombo',
      name: 'Negombo Beach',
      district: 'Gampaha',
      province: 'Western Province',
      description: 'The Golden Sandy Shore',
      longDescription: 'Negombo Beach (මීගමුව වෙරළ (Negombo Verala) / நீர்கொழும்பு கடற்கரை) is a beautiful golden sand beach located in the Gampaha District, Western Province. Best visiting season: December to April. Activities: Kite flying, seafood dining, boat tours, sunset photography. Nearby attractions: Negombo Fish Market, Dutch Canals, Hamilton Canal. Environment: Moderate (Near active lagoon outflow). Safety Level: Safe (Monitored hotel zones). Data source: OSM, Sri Lanka Tourism listings.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1542718610-a1d656d1884c?auto=format&fit=crop&w=800&q=80',
      latitude: 7.2223,
      longitude: 79.8398,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Monitored hotel zones)',
      waveHeight: 'Moderate (0.9m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Near active lagoon outflow)',
    ),
    Beach(
      id: 'beach_browns',
      name: 'Browns Beach',
      district: 'Gampaha',
      province: 'Western Province',
      description: 'Vibrant Nightlife Golden Shore',
      longDescription: 'Browns Beach (බ්‍රවුන්ස් වෙරළ / பிரவுன்ஸ் கடற்கரை) is a beautiful golden sand beach located in the Gampaha District, Western Province. Best visiting season: December to April. Activities: Nightlife dining, swimming, jet-skiing. Nearby attractions: Negombo beach strip hotels, Dutch Fort. Environment: Low. Safety Level: Safe. Data source: OSM, Wikivoyage.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
      latitude: 7.2295,
      longitude: 79.8385,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe',
      waveHeight: 'Moderate (1.0m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_mount_lavinia',
      name: 'Mount Lavinia Beach',
      district: 'Colombo',
      province: 'Western Province',
      description: 'The Golden Mile of Colombo',
      longDescription: 'Mount Lavinia Beach (ගල්කිස්ස වෙරළ (Galkissa Verala) / கல்கிசை கடற்கரை) is a beautiful golden sand beach located in the Colombo District, Western Province. Best visiting season: November to April. Activities: Dining, beach volleyball, sunset viewing, swimming. Nearby attractions: Mount Lavinia Hotel, Colombo City. Environment: Moderate (Urban pollution vulnerability). Safety Level: Moderate (Beware undercurrents near hotel headland). Data source: OSM, Google Maps.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1568849676085-51415703900f?auto=format&fit=crop&w=800&q=80',
      latitude: 6.8375,
      longitude: 79.8631,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Moderate (Beware undercurrents near hotel headland)',
      waveHeight: 'Moderate (1.0m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Urban pollution vulnerability)',
    ),
    Beach(
      id: 'beach_galle_face',
      name: 'Galle Face Green Beach',
      district: 'Colombo',
      province: 'Western Province',
      description: 'Urban Sea Walk & Street Food Plaza',
      longDescription: 'Galle Face Green Beach (ගාලු මුවදොර (Galu Muwadora) / காலி முகத்திடல்) is a beautiful rocky beach located in the Colombo District, Western Province. Best visiting season: Year-round (Best Nov - April). Activities: Kite flying, street food tasting (isso wade), sunset walking. Nearby attractions: Galle Face Hotel, Old Parliament, Colombo Port City. Environment: Low. Safety Level: Swimming Restricted (Heavy currents and drop-offs). Data source: OSM, Wikivoyage.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'Year-round (Best Nov - April)',
      imageUrl: 'https://images.unsplash.com/photo-1495954484750-af469f2f9be5?auto=format&fit=crop&w=800&q=80',
      latitude: 6.9275,
      longitude: 79.8435,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Swimming Restricted (Heavy currents and drop-offs)',
      waveHeight: 'High (1.5m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_calido',
      name: 'Calido Beach',
      district: 'Kalutara',
      province: 'Western Province',
      description: 'Estuary Sandy Spit',
      longDescription: 'Calido Beach (කැලිඩෝ වෙරළ / காலிடோ கடற்கரை) is a beautiful golden sand beach located in the Kalutara District, Western Province. Best visiting season: December to April. Activities: Estuary bird watching, sunset viewing, evening walks. Nearby attractions: Kalutara Bodhiya, Richmond Castle, Kalu Ganga river. Environment: High (Highly erosion-prone spit sandbar). Safety Level: Dangerous Swimming (Estuary currents and erosion). Data source: OSM, Coast Conservation Department reports.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'December to April',
      imageUrl: 'https://images.unsplash.com/photo-1519046904884-53103b34b206?auto=format&fit=crop&w=800&q=80',
      latitude: 6.5865,
      longitude: 79.954,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Dangerous Swimming (Estuary currents and erosion)',
      waveHeight: 'High (1.6m)',
      tideAlert: 'Environmental Sensitivity: High (Highly erosion-prone spit sandbar)',
    ),
    Beach(
      id: 'beach_wadduwa',
      name: 'Wadduwa Beach',
      district: 'Kalutara',
      province: 'Western Province',
      description: 'Palm-lined Resort Coastline',
      longDescription: 'Wadduwa Beach (වාද්දුව වෙරළ / வாதுவை கடற்கரை) is a beautiful golden sand beach located in the Kalutara District, Western Province. Best visiting season: November to April. Activities: Ayurveda visits, beach jogging, relaxation. Nearby attractions: Wadduwa coconut fiber mills, local temples. Environment: Low. Safety Level: Safe (during season, watch for high tides). Data source: OSM, tourism blogs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1590523277543-a94d2e4eb00b?auto=format&fit=crop&w=800&q=80',
      latitude: 6.661,
      longitude: 79.932,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (during season, watch for high tides)',
      waveHeight: 'Moderate (1.1m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_moragalla',
      name: 'Moragalla Beach',
      district: 'Kalutara',
      province: 'Western Province',
      description: 'Shallow Reef-Protected Beach',
      longDescription: 'Moragalla Beach (මොරගොල්ල වෙරළ / மொரகொல்லை கடற்கரை) is a beautiful golden sand beach located in the Kalutara District, Western Province. Best visiting season: November to April. Activities: Windsurfing, shallow swimming, snorkeling. Nearby attractions: Beruwala Light House island, Brief Garden. Environment: Moderate (Moragalla reef ecosystem). Safety Level: Safe (Shallow protected reef lagoon). Data source: OSM, Beruwala local guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Snorkeling","Fishing","Family Friendly","Hidden Gem","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1583212292454-1fe6229603b7?auto=format&fit=crop&w=800&q=80',
      latitude: 6.452,
      longitude: 79.986,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (Shallow protected reef lagoon)',
      waveHeight: 'Low (0.4m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Moragalla reef ecosystem)',
    ),
    Beach(
      id: 'beach_unawatuna',
      name: 'Unawatuna Beach',
      district: 'Galle',
      province: 'Southern Province',
      description: 'Family Beach Haven',
      longDescription: 'Unawatuna Beach (උණවටුන වෙරළ (Unawatuna Verala) / உனவடுன கடற்கரை) is a beautiful golden sand beach located in the Galle District, Southern Province. Best visiting season: November to April. Activities: Swimming, snorkeling, scuba diving, beach dining. Nearby attractions: Yaddehimulla village, Japanese Peace Pagoda, Galle Fort. Environment: Moderate (Protected reef zone). Safety Level: Highly Safe (Protected bay). Data source: OSM, Sri Lanka Tourism.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Snorkeling","Diving","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
      latitude: 6.0152,
      longitude: 80.2486,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Highly Safe (Protected bay)',
      waveHeight: 'Low (0.5m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Protected reef zone)',
    ),
    Beach(
      id: 'beach_hikkaduwa',
      name: 'Hikkaduwa Reef & Beach',
      district: 'Galle',
      province: 'Southern Province',
      description: 'Coral Reef & Turtle Haven',
      longDescription: 'Hikkaduwa Reef & Beach (හික්කඩුව වෙරළ / ஹிக்கடுவை கடற்கரை) is a beautiful golden sand beach located in the Galle District, Southern Province. Best visiting season: November to April. Activities: Snorkeling, viewing green sea turtles, surfing, glass-bottom boat rides. Nearby attractions: Hikkaduwa National Park reef, Tsunami Memorial, Turtle Hatchery. Environment: High (Hikkaduwa Coral Reef National Park protection). Safety Level: Safe (during season). Data source: OSM, Department of Wildlife Conservation.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Surfing","Snorkeling","Diving","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1546500840-ae38253aba9b?auto=format&fit=crop&w=800&q=80',
      latitude: 6.136,
      longitude: 80.1033,
      surfingSuitability: 'Available',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (during season)',
      waveHeight: 'Moderate (1.1m)',
      tideAlert: 'Environmental Sensitivity: High (Hikkaduwa Coral Reef National Park protection)',
    ),
    Beach(
      id: 'beach_bentota',
      name: 'Bentota Beach',
      district: 'Galle',
      province: 'Southern Province',
      description: 'The Golden Beach Resort',
      longDescription: 'Bentota Beach (බෙන්තොට වෙරළ / பெந்தோட்டை கடற்கரை) is a beautiful golden sand beach located in the Galle District, Southern Province. Best visiting season: November to April. Activities: Jet skiing, windsurfing, river safaris, swimming. Nearby attractions: Bentota River estuary, Lunuganga (Geoffrey Bawa), Galapatha Temple. Environment: Moderate (Bentota River estuary). Safety Level: Safe. Data source: OSM, Sri Lanka Tourism.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Snorkeling","Fishing","Family Friendly","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1473116763269-25541579ffb7?auto=format&fit=crop&w=800&q=80',
      latitude: 6.4222,
      longitude: 79.9972,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe',
      waveHeight: 'Low (0.6m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Bentota River estuary)',
    ),
    Beach(
      id: 'beach_jungle',
      name: 'Jungle Beach',
      district: 'Galle',
      province: 'Southern Province',
      description: 'Secluded Jungle Canopy Cove',
      longDescription: 'Jungle Beach (ජංගල් බීච් (Rumassala) / ஜங்கிள் பீச்) is a beautiful mixed beach located in the Galle District, Southern Province. Best visiting season: November to April. Activities: Snorkeling, hiking, swimming. Nearby attractions: Rumassala Sanctuary, Japanese Peace Pagoda, Galle Fort. Environment: High (Rumassala forested marine zone). Safety Level: Safe (very calm). Data source: OSM, local travel blogs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Snorkeling","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=800&q=80',
      latitude: 6.022,
      longitude: 80.237,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (very calm)',
      waveHeight: 'Calm (0.2m)',
      tideAlert: 'Environmental Sensitivity: High (Rumassala forested marine zone)',
    ),
    Beach(
      id: 'beach_ahungalla',
      name: 'Ahungalla Beach',
      district: 'Galle',
      province: 'Southern Province',
      description: 'Wide Golden Secluded Strand',
      longDescription: 'Ahungalla Beach (අහුන්ගල්ල වෙරළ / அஹுங்கல்ல கடற்கரை) is a beautiful golden sand beach located in the Galle District, Southern Province. Best visiting season: November to April. Activities: Resort relaxation, beach walks, swimming. Nearby attractions: Madu Ganga River safari, Kosgoda Turtle Hatchery. Environment: Low. Safety Level: Safe near resorts. Data source: OSM, hotel reviews.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunset View"],
      weatherTemp: '30°C',
      sunriseTime: '06:15 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1542718610-a1d656d1884c?auto=format&fit=crop&w=800&q=80',
      latitude: 6.3115,
      longitude: 80.0245,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe near resorts',
      waveHeight: 'Moderate (0.8m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_mirissa',
      name: 'Mirissa Beach',
      district: 'Matara',
      province: 'Southern Province',
      description: 'The Golden Crescent',
      longDescription: 'Mirissa Beach (මිරිස්ස වෙරළ (Mirissa Verala) / மிரிஸา கடற்கரை) is a beautiful golden sand beach located in the Matara District, Southern Province. Best visiting season: November to April. Activities: Surfing, Whale Watching, Snorkeling, Jet Skiing. Nearby attractions: Coconut Tree Hill, Parrot Rock, Mirissa Harbor. Environment: High (Whale migration and turtle nesting zone). Safety Level: Safe (during season). Data source: OpenStreetMap, Wikivoyage, Sri Lanka Tourism Development Authority.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Surfing","Snorkeling","Diving","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1544644181-1484b3fdfc62?auto=format&fit=crop&w=800&q=80',
      latitude: 5.9483,
      longitude: 80.4578,
      surfingSuitability: 'Available',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (during season)',
      waveHeight: 'Moderate (1.2m)',
      tideAlert: 'Environmental Sensitivity: High (Whale migration and turtle nesting zone)',
    ),
    Beach(
      id: 'beach_weligama',
      name: 'Weligama Beach',
      district: 'Matara',
      province: 'Southern Province',
      description: 'The Sandy Bay Surf Haven',
      longDescription: 'Weligama Beach (වැලිගම වෙරළ / வெலிகம கடற்கரை) is a beautiful golden sand beach located in the Matara District, Southern Province. Best visiting season: November to April. Activities: Surfing lessons, stand-up paddleboarding, stilt fishing. Nearby attractions: Taprobane Island, Weligama Lace weaving, Stilt Fishermen. Environment: Low. Safety Level: Highly Safe (Sandy floor, no rocks). Data source: OSM, Surf federation logs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Surfing","Fishing","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1502680390469-be75c86b636f?auto=format&fit=crop&w=800&q=80',
      latitude: 5.9722,
      longitude: 80.4283,
      surfingSuitability: 'Available',
      snorkelingSuitability: 'None',
      safetySuitability: 'Highly Safe (Sandy floor, no rocks)',
      waveHeight: 'Low-Moderate (0.8m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_hiriketiya',
      name: 'Hiriketiya Bay',
      district: 'Matara',
      province: 'Southern Province',
      description: 'Horseshoe Bay Paradise',
      longDescription: 'Hiriketiya Bay (හිරිකැටිය වෙරළ / ஹிரிகெட்டியා கடற்கரை) is a beautiful golden sand beach located in the Matara District, Southern Province. Best visiting season: December to August. Activities: Longboard surfing, yoga retreats, dining. Nearby attractions: Dickwella Beach, Wewurukannala Vihara (Giant Buddha). Environment: Moderate (High tourist density in small bay). Safety Level: Safe (watch out for beginner surfers in shallow breaks). Data source: OSM, Wikivoyage, surfing community guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Surfing","Snorkeling","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'December to August',
      imageUrl: 'https://images.unsplash.com/photo-1590523277543-a94d2e4eb00b?auto=format&fit=crop&w=800&q=80',
      latitude: 5.968,
      longitude: 80.7125,
      surfingSuitability: 'Available',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (watch out for beginner surfers in shallow breaks)',
      waveHeight: 'Moderate (1.0m)',
      tideAlert: 'Environmental Sensitivity: Moderate (High tourist density in small bay)',
    ),
    Beach(
      id: 'beach_polhena',
      name: 'Polhena Beach',
      district: 'Polhena',
      province: 'Southern Province',
      description: 'Shallow Coral Cove & Sea Turtles',
      longDescription: 'Polhena Beach (පොල්හේන වෙරළ / பொல்ஹேனா கடற்கரை) is a beautiful coral beach located in the Polhena District, Southern Province. Best visiting season: November to April. Activities: Swimming, turtle watching, snorkeling. Nearby attractions: Nilwala River estuary, Dondra Head Lighthouse. Environment: High (Coral reef conservation and sea turtle area). Safety Level: Highly Safe (Protected by outer reef). Data source: OSM, marine conservation logs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Snorkeling","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1542718610-a1d656d1884c?auto=format&fit=crop&w=800&q=80',
      latitude: 5.935,
      longitude: 80.522,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Highly Safe (Protected by outer reef)',
      waveHeight: 'Calm (0.3m)',
      tideAlert: 'Environmental Sensitivity: High (Coral reef conservation and sea turtle area)',
    ),
    Beach(
      id: 'beach_talalla',
      name: 'Talalla Beach',
      district: 'Matara',
      province: 'Southern Province',
      description: 'Untouched Golden Crescent Cove',
      longDescription: 'Talalla Beach (තලල්ල වෙරළ / தலாலா கடற்கரை) is a beautiful golden sand beach located in the Matara District, Southern Province. Best visiting season: November to April. Activities: Yoga, beach combing, swimming. Nearby attractions: Dondra temple, Gandara fishing harbor. Environment: Low. Safety Level: Safe (Mild shore break). Data source: OSM, travel blogs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=800&q=80',
      latitude: 5.965,
      longitude: 80.628,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Mild shore break)',
      waveHeight: 'Low-Moderate (0.6m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_tangalle',
      name: 'Tangalle Beach',
      district: 'Hambantota',
      province: 'Southern Province',
      description: 'Secluded Palm Shoreline',
      longDescription: 'Tangalle Beach (තංගල්ල වෙරළ / தங்காலை கடற்கரை) is a beautiful golden sand beach located in the Hambantota District, Southern Province. Best visiting season: November to April. Activities: Beach walks, lagoon boating, turtle watching. Nearby attractions: Tangalle Lagoon, Mulkirigala Rock Temple, Rekawa Turtle Conservation. Environment: Moderate (Erosion-prone and turtle nesting area). Safety Level: Caution (Strong undertow currents present). Data source: OSM, Sri Lanka Tourism.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1519046904884-53103b34b206?auto=format&fit=crop&w=800&q=80',
      latitude: 6.0242,
      longitude: 80.7936,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Caution (Strong undertow currents present)',
      waveHeight: 'High (1.6m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Erosion-prone and turtle nesting area)',
    ),
    Beach(
      id: 'beach_silent',
      name: 'Silent Beach (Goyambokka)',
      district: 'Hambantota',
      province: 'Southern Province',
      description: 'Postcard-Perfect Secret Cove',
      longDescription: 'Silent Beach (Goyambokka) (ගෝයම්බොක්ක වෙරළ / கோயம்பொக்க கடற்கரை) is a beautiful golden sand beach located in the Hambantota District, Southern Province. Best visiting season: November to April. Activities: Sunbathing, swimming, beach walks. Nearby attractions: Goyambokka village, Tangalle town. Environment: Low. Safety Level: Safe near shore (Watch for waves). Data source: OSM, travel blogs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Snorkeling","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1501854140801-50d01698950b?auto=format&fit=crop&w=800&q=80',
      latitude: 6.0205,
      longitude: 80.776,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe near shore (Watch for waves)',
      waveHeight: 'Moderate-High (1.3m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_hambantota',
      name: 'Hambantota Beach',
      district: 'Hambantota',
      province: 'Southern Province',
      description: 'Windy Port-Side Beach',
      longDescription: 'Hambantota Beach (හම්බන්තොට වෙරළ / அம்பாந்தோட்டை கடற்கரை) is a beautiful golden sand beach located in the Hambantota District, Southern Province. Best visiting season: November to April. Activities: Walking, kite flying, harbor tours. Nearby attractions: Hambantota Port, Ridiyagama Safari, Salt Pans. Environment: Moderate (Near port operations). Safety Level: Dangerous (Steep slopes, heavy rip currents). Data source: OSM, Hambantota municipal records.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1502680390469-be75c86b636f?auto=format&fit=crop&w=800&q=80',
      latitude: 6.1215,
      longitude: 81.121,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Dangerous (Steep slopes, heavy rip currents)',
      waveHeight: 'High (1.7m)',
      tideAlert: 'Environmental Sensitivity: Moderate (Near port operations)',
    ),
    Beach(
      id: 'beach_kirinda',
      name: 'Kirinda Beach',
      district: 'Hambantota',
      province: 'Southern Province',
      description: 'Rugged Rocks & Wild Waves',
      longDescription: 'Kirinda Beach (කිරිඳ වෙරළ / கிரிந்த கடற்கரை) is a beautiful rocky beach located in the Hambantota District, Southern Province. Best visiting season: November to April. Activities: Temple visits, rocky coastline photography, deep reef diving. Nearby attractions: Kirinda Vihara Maha Devi Temple, Great Basses Reef Lighthouse. Environment: High (Bass Reef marine heritage site). Safety Level: Dangerous (Violent currents and sharp underwater rocks). Data source: OSM, Wikivoyage, diving logs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Family Friendly","Hidden Gem","Sunset View","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'November to April',
      imageUrl: 'https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=800&q=80',
      latitude: 6.216,
      longitude: 81.3325,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Dangerous (Violent currents and sharp underwater rocks)',
      waveHeight: 'Very High (2.0m)',
      tideAlert: 'Environmental Sensitivity: High (Bass Reef marine heritage site)',
    ),
    Beach(
      id: 'beach_arugam',
      name: 'Arugam Bay',
      district: 'Ampara',
      province: 'Eastern Province',
      description: 'The Surfer\'s Mecca',
      longDescription: 'Arugam Bay (ආරුගම්බේ වෙරළ (Arugam Verala) / அறுகம்பே கடற்கரை) is a beautiful golden sand beach located in the Ampara District, Eastern Province. Best visiting season: May to September. Activities: Professional surfing, wildlife safaris, lagoon boating, beach parties. Nearby attractions: Kumana National Park, Pottuvil Lagoon, Muhudu Maha Viharaya. Environment: High (Adjoining national park boundaries). Safety Level: Safe (during season, watch surf zones). Data source: OSM, WSL (World Surf League) tournament logs.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Surfing","Fishing","Camping","Family Friendly","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1502680390469-be75c86b636f?auto=format&fit=crop&w=800&q=80',
      latitude: 6.8415,
      longitude: 81.8322,
      surfingSuitability: 'Available',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (during season, watch surf zones)',
      waveHeight: 'High (1.8m)',
      tideAlert: 'Environmental Sensitivity: High (Adjoining national park boundaries)',
    ),
    Beach(
      id: 'beach_peanut_farm',
      name: 'Peanut Farm Beach',
      district: 'Ampara',
      province: 'Eastern Province',
      description: 'Surfing Bay with Wild Elephants',
      longDescription: 'Peanut Farm Beach (පීනට් ෆාම් වෙරළ / பீனட் பாம் கடற்கரை) is a beautiful golden sand beach located in the Ampara District, Eastern Province. Best visiting season: May to September. Activities: Elephant spotting, beginner-intermediate surfing, camping. Nearby attractions: Panama lake, Kudumbigala Monastery. Environment: High (Active elephant corridor). Safety Level: Safe (Watch for wild elephants in evenings). Data source: OSM, local surf guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Surfing","Fishing","Camping","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1519046904884-53103b34b206?auto=format&fit=crop&w=800&q=80',
      latitude: 6.7975,
      longitude: 81.8155,
      surfingSuitability: 'Available',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Watch for wild elephants in evenings)',
      waveHeight: 'Moderate-High (1.4m)',
      tideAlert: 'Environmental Sensitivity: High (Active elephant corridor)',
    ),
    Beach(
      id: 'beach_whiskey_point',
      name: 'Whiskey Point',
      district: 'Ampara',
      province: 'Eastern Province',
      description: 'Beginner Surf Boulder Coast',
      longDescription: 'Whiskey Point (විස්කි පොයින්ට් / விஸ்கி பாயிண்ட்) is a beautiful golden sand beach located in the Ampara District, Eastern Province. Best visiting season: May to September. Activities: Surf lessons, boulder climbing, beach parties. Nearby attractions: Pottuvil point, Urani lagoon. Environment: Low. Safety Level: Safe (Shallow entry near rocks). Data source: OSM, surfing community boards.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Surfing","Fishing","Camping","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1542718610-a1d656d1884c?auto=format&fit=crop&w=800&q=80',
      latitude: 6.892,
      longitude: 81.839,
      surfingSuitability: 'Available',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Shallow entry near rocks)',
      waveHeight: 'Moderate (1.1m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_pasikudah',
      name: 'Pasikudah Bay',
      district: 'Batticaloa',
      province: 'Eastern Province',
      description: 'The Shallow Turquoise Bay',
      longDescription: 'Pasikudah Bay (පාසිකුඩා වෙරළ / பாசிக்குடா கடற்கரை) is a beautiful white sand beach located in the Batticaloa District, Eastern Province. Best visiting season: May to September. Activities: Shallow swimming, jet skiing, outer reef snorkeling, boat tours. Nearby attractions: Kalkudah Bay, Coconut Cultivation Board park, Valachchenai fishery harbor. Environment: High (Sensitive coral reef eco-system). Safety Level: Highly Safe (Walk out 200m in shallow water). Data source: OSM, Sri Lanka Tourism.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Snorkeling","Diving","Fishing","Family Friendly","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=800&q=80',
      latitude: 7.9222,
      longitude: 81.5644,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Highly Safe (Walk out 200m in shallow water)',
      waveHeight: 'Calm (0.2m)',
      tideAlert: 'Environmental Sensitivity: High (Sensitive coral reef eco-system)',
    ),
    Beach(
      id: 'beach_kallady',
      name: 'Kallady Beach',
      district: 'Batticaloa',
      province: 'Eastern Province',
      description: 'The Singing Fish Coast',
      longDescription: 'Kallady Beach (කල්ලඩි වෙරළ / கல்லடி கடற்கரை) is a beautiful golden sand beach located in the Batticaloa District, Eastern Province. Best visiting season: May to September. Activities: Evening strolls, lagoon boat rides, seafood dining. Nearby attractions: Kallady Bridge, Batticaloa Lagoon, Batticaloa Dutch Fort. Environment: Low. Safety Level: Safe (Areas designated for swimming, watch for seasonal currents). Data source: OSM, Batticaloa Municipal Council guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1495954484750-af469f2f9be5?auto=format&fit=crop&w=800&q=80',
      latitude: 7.7185,
      longitude: 81.7248,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Areas designated for swimming, watch for seasonal currents)',
      waveHeight: 'Low (0.5m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_kalkudah',
      name: 'Kalkudah Beach',
      district: 'Batticaloa',
      province: 'Eastern Province',
      description: 'Quiet Wild Palms Strand',
      longDescription: 'Kalkudah Beach (කල්කුඩා වෙරළ / கல்குடா கடற்கரை) is a beautiful golden sand beach located in the Batticaloa District, Eastern Province. Best visiting season: May to September. Activities: Long beach walks, camping, swimming. Nearby attractions: Pasikudah resort strip, local coconut gardens. Environment: Low. Safety Level: Safe (Slightly deeper than Pasikudah). Data source: OSM, travel guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Fishing","Camping","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1583212292454-1fe6229603b7?auto=format&fit=crop&w=800&q=80',
      latitude: 7.915,
      longitude: 81.578,
      surfingSuitability: 'None',
      snorkelingSuitability: 'None',
      safetySuitability: 'Safe (Slightly deeper than Pasikudah)',
      waveHeight: 'Moderate (0.6m)',
      tideAlert: 'Environmental Sensitivity: Low',
    ),
    Beach(
      id: 'beach_nilaveli',
      name: 'Nilaveli Beach',
      district: 'Trincomalee',
      province: 'Eastern Province',
      description: 'Pristine White Sands',
      longDescription: 'Nilaveli Beach (නිලාවේලි වෙරළ (Nilaveli Verala) / நிலாவெளி கடற்கரை) is a beautiful white sand beach located in the Trincomalee District, Eastern Province. Best visiting season: May to September. Activities: Boat rides to Pigeon Island, scuba diving, coral snorkeling, beach camping. Nearby attractions: Pigeon Island National Park, Kanniya Hot Springs, Trincomalee Harbor. Environment: High (Pigeon Island National Park proximity). Safety Level: Safe (during season). Data source: OSM, Department of Wildlife Conservation, Wikivoyage.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Snorkeling","Diving","Camping","Family Friendly","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1583212292454-1fe6229603b7?auto=format&fit=crop&w=800&q=80',
      latitude: 8.6892,
      longitude: 81.1963,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (during season)',
      waveHeight: 'Calm (0.3m)',
      tideAlert: 'Environmental Sensitivity: High (Pigeon Island National Park proximity)',
    ),
    Beach(
      id: 'beach_trincomalee',
      name: 'Uppuveli Beach',
      district: 'Trincomalee',
      province: 'Eastern Province',
      description: 'Active Tourist Beach & Dining',
      longDescription: 'Uppuveli Beach (උප්පුවේලි වෙරළ / உப்புவேலி கடற்கரை) is a beautiful golden sand beach located in the Trincomalee District, Eastern Province. Best visiting season: May to September. Activities: Whale watching boat tours, scuba diving, beach front cafes, swimming. Nearby attractions: Koneswaram Temple, Fort Frederick, Dutch Bay. Environment: Moderate (High marine biodiversity). Safety Level: Highly Safe. Data source: OSM, Wikivoyage.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 88,
      tags: ["Swimming","Snorkeling","Diving","Fishing","Family Friendly","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1542259005-4b0f99e90def?auto=format&fit=crop&w=800&q=80',
      latitude: 8.591,
      longitude: 81.2185,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Highly Safe',
      waveHeight: 'Calm (0.4m)',
      tideAlert: 'Environmental Sensitivity: Moderate (High marine biodiversity)',
    ),
    Beach(
      id: 'beach_marble',
      name: 'Marble Beach',
      district: 'Trincomalee',
      province: 'Eastern Province',
      description: 'Crystal Clear Turquoise Bay',
      longDescription: 'Marble Beach (මහ රත්රන් වෙරළ (Marble Beach) / மார்பிள் கடற்கரை) is a beautiful white sand beach located in the Trincomalee District, Eastern Province. Best visiting season: May to September. Activities: Snorkeling, swimming, photography. Nearby attractions: Marble Beach resort, Trincomalee natural harbor. Environment: High (Pristine clean sea forest sanctuary). Safety Level: Highly Safe. Data source: OSM, Sri Lanka Air Force resort boards.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Snorkeling","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1473116763269-25541579ffb7?auto=format&fit=crop&w=800&q=80',
      latitude: 8.5265,
      longitude: 81.222,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Highly Safe',
      waveHeight: 'Calm (0.1m)',
      tideAlert: 'Environmental Sensitivity: High (Pristine clean sea forest sanctuary)',
    ),
    Beach(
      id: 'beach_arisimalai',
      name: 'Arisimale Beach',
      district: 'Trincomalee',
      province: 'Eastern Province',
      description: 'Pebbled \'Rice Mountain\' Bay',
      longDescription: 'Arisimale Beach (අරිසිමලේ වෙරළ / அரிசிமலை கடற்கரை) is a beautiful mixed beach located in the Trincomalee District, Eastern Province. Best visiting season: May to September. Activities: Pebble collecting, swimming, wild camping. Nearby attractions: Arisimale Buddhist Temple, Pulmudai mineral sand extraction plant. Environment: High (Rich archaeological and geological beach zone). Safety Level: Safe (Cove protection). Data source: OSM, local monastery guides.',
      rating: 4.8,
      distance: '150km away',
      suitabilityScore: 95,
      tags: ["Swimming","Snorkeling","Fishing","Camping","Family Friendly","Hidden Gem","Sunrise View"],
      weatherTemp: '30°C',
      sunriseTime: '06:00 AM',
      bestTime: 'May to September',
      imageUrl: 'https://images.unsplash.com/photo-1590523277543-a94d2e4eb00b?auto=format&fit=crop&w=800&q=80',
      latitude: 8.911,
      longitude: 81.0115,
      surfingSuitability: 'None',
      snorkelingSuitability: 'Available',
      safetySuitability: 'Safe (Cove protection)',
      waveHeight: 'Calm (0.3m)',
      tideAlert: 'Environmental Sensitivity: High (Rich archaeological and geological beach zone)',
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
