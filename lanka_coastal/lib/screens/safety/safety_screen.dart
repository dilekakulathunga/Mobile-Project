import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/app_state.dart';
import '../../services/google_places_service.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

class SafetyScreen extends StatefulWidget {
  const SafetyScreen({super.key});

  @override
  State<SafetyScreen> createState() => _SafetyScreenState();
}

class _SafetyScreenState extends State<SafetyScreen> {
  final GooglePlacesService _placesService = GooglePlacesService();
  
  double? _userLat;
  double? _userLng;
  String _currentCity = 'Galle';
  bool _isLoadingEmergency = true;
  
  List<Map<String, dynamic>> _nearbyHospitals = [];
  List<Map<String, dynamic>> _nearbyPoliceStations = [];

  // Expandable guidelines state (retaining existing functionality)
  bool _ripCurrentExpanded = false;
  bool _sunHeatExpanded = false;

  @override
  void initState() {
    super.initState();
    _initializeLocationAndServices();
  }

  Future<void> _initializeLocationAndServices() async {
    setState(() {
      _isLoadingEmergency = true;
    });

    try {
      // Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 4),
        );
        _userLat = position.latitude;
        _userLng = position.longitude;
        
        // Reverse geocode to get town name
        await _fetchCityName(_userLat!, _userLng!);
      }
    } catch (e) {
      debugPrint('Location fetching error for emergency: $e');
    }

    // Default coordinate fallbacks if location is disabled
    _userLat ??= 6.0535; // Galle
    _userLng ??= 80.2210;

    await _fetchEmergencyServices();
  }

  Future<void> _fetchCityName(double lat, double lng) async {
    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=14');
      final res = await http.get(url, headers: {'User-Agent': 'PearlWay/1.0'});
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final addr = data['address'];
        if (addr != null) {
          final city = addr['city'] ?? addr['town'] ?? addr['suburb'] ?? addr['village'] ?? '';
          if (city.isNotEmpty) {
            _currentCity = city;
          }
        }
      }
    } catch (e) {
      debugPrint('Reverse geocoding error: $e');
    }
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // pi / 180
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) *
            (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  Future<void> _fetchEmergencyServices() async {
    if (_userLat == null || _userLng == null) return;

    final appState = Provider.of<AppState>(context, listen: false);
    bool isCoastal = false;
    for (var beach in appState.beaches) {
      final dist = _calculateDistance(_userLat!, _userLng!, beach.latitude, beach.longitude);
      if (dist < 15.0) {
        isCoastal = true;
        break;
      }
    }

    try {
      final hospitals = await _placesService.fetchNearbyEmergencyServices(
        latitude: _userLat!,
        longitude: _userLng!,
        type: 'hospital',
        cityHint: _currentCity,
        isCoastal: isCoastal,
      );

      final police = await _placesService.fetchNearbyEmergencyServices(
        latitude: _userLat!,
        longitude: _userLng!,
        type: 'police',
        cityHint: _currentCity,
        isCoastal: isCoastal,
      );

      if (mounted) {
        setState(() {
          _nearbyHospitals = hospitals;
          _nearbyPoliceStations = police;
          _isLoadingEmergency = false;
        });
      }
    } catch (e) {
      debugPrint('Error getting emergency services: $e');
      if (mounted) {
        setState(() {
          _isLoadingEmergency = false;
        });
      }
    }
  }

  Future<void> _makeCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber.replaceAll(' ', ''),
    );
    try {
      final success = await launchUrl(launchUri);
      if (!success) {
        throw 'Could not launch $launchUri';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Calling $phoneNumber (Simulated)')),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.primary),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/logo_brand.png',
              height: 42,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Text(
              'Safety',
              style: AppTypography.headlineMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ],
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 120),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              
              // Urgent Alert Banner (retained from original style)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emergency_share_outlined,
                      color: AppColors.onErrorContainer,
                      size: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Emergency Assistance',
                            style: AppTypography.headlineMd.copyWith(
                              color: AppColors.onErrorContainer,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tap the Call button for immediate support.',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.onErrorContainer.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Emergency Contacts Grid
              Text(
                'Emergency Contacts',
                style: AppTypography.headlineMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              
              GridView.count(
                crossAxisCount: 1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 4.8,
                mainAxisSpacing: 10,
                children: [
                  _buildEmergencyContactCard(
                    icon: Icons.local_police,
                    name: 'Police Emergency',
                    number: '119',
                    iconBg: const Color(0xFFE0F2FE),
                    iconColor: AppColors.primary,
                  ),
                  _buildEmergencyContactCard(
                    icon: Icons.local_fire_department,
                    name: 'Fire & Rescue',
                    number: '110',
                    iconBg: const Color(0xFFFFEBEE),
                    iconColor: Colors.red[800]!,
                  ),
                  _buildEmergencyContactCard(
                    icon: Icons.airport_shuttle,
                    name: 'Suwa Seriya Ambulance',
                    number: '1990',
                    iconBg: const Color(0xFFFFF3E0),
                    iconColor: Colors.orange[800]!,
                  ),
                  _buildEmergencyContactCard(
                    icon: Icons.support_agent,
                    name: 'Tourist Police',
                    number: '1912',
                    iconBg: const Color(0xFFE8F5E9),
                    iconColor: Colors.green[800]!,
                  ),
                  _buildEmergencyContactCard(
                    icon: Icons.sailing,
                    name: 'Sri Lanka Coast Guard',
                    number: '0112212230',
                    iconBg: const Color(0xFFE0F2F1),
                    iconColor: Colors.teal[800]!,
                  ),
                  _buildEmergencyContactCard(
                    icon: Icons.medical_services,
                    name: 'Health Hotline',
                    number: '1999',
                    iconBg: const Color(0xFFF3E5F5),
                    iconColor: Colors.purple[800]!,
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Live Location Status (retained from original design)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CURRENT LOCATION',
                            style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 10),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_currentCity Region',
                            style: AppTypography.headlineMd.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Lifeguards Active (8 AM - 6 PM)',
                                style: AppTypography.labelSm.copyWith(color: AppColors.secondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 48,
                      width: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryFixed,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.my_location, color: AppColors.primary),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Nearby Emergency Services (Hospitals & Police)
              Text(
                'Nearby Emergency Services',
                style: AppTypography.headlineMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              
              if (_isLoadingEmergency)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else ...[
                // Hospitals Subsection
                Text(
                  'Medical Centers & Hospitals',
                  style: AppTypography.headlineMd.copyWith(fontSize: 15, color: AppColors.secondary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (_nearbyHospitals.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('No hospitals found nearby.', style: AppTypography.bodyMd.copyWith(color: AppColors.outline)),
                  )
                else
                  Column(
                    children: _nearbyHospitals.map((hospital) {
                      return _buildEmergencyServiceCard(hospital, Icons.local_hospital, Colors.red[800]!);
                    }).toList(),
                  ),

                const SizedBox(height: 16),

                // Police Subsection
                Text(
                  'Police Stations',
                  style: AppTypography.headlineMd.copyWith(fontSize: 15, color: AppColors.secondary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (_nearbyPoliceStations.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('No police stations found nearby.', style: AppTypography.bodyMd.copyWith(color: AppColors.outline)),
                  )
                else
                  Column(
                    children: _nearbyPoliceStations.map((police) {
                      return _buildEmergencyServiceCard(police, Icons.local_police, AppColors.primary);
                    }).toList(),
                  ),
              ],

              const SizedBox(height: 28),
              
              // Beach Safety Tips Section
              Text(
                'Beach Safety Tips',
                style: AppTypography.headlineMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10),
                  ],
                ),
                child: Column(
                  children: [
                    _buildSafetyTipItem(Icons.pool, 'Swim only in designated areas.'),
                    _buildSafetyTipItem(Icons.support_agent, 'Follow lifeguard instructions.'),
                    _buildSafetyTipItem(Icons.flag, 'Observe warning flags.'),
                    _buildSafetyTipItem(Icons.water_drop, 'Stay hydrated.'),
                    _buildSafetyTipItem(Icons.wb_sunny, 'Wear sunscreen.'),
                    _buildSafetyTipItem(Icons.waves, 'Avoid dangerous sea conditions.'),
                  ],
                ),
              ),

              const SizedBox(height: 28),
              
              // Expandable Guidelines (retaining original instructions)
              Text(
                'Safety Guidelines',
                style: AppTypography.headlineMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _buildRipCurrentGuideline(),
              const SizedBox(height: 16),
              _buildSunGuideline(),
              const SizedBox(height: 16),
              _buildRegulationsGuideline(),
            ],
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: FloatingActionButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sharing your live GPS location with emergency contacts...')),
            );
          },
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          child: const Icon(Icons.share_location, size: 28),
        ),
      ),
    );
  }

  Widget _buildEmergencyContactCard({
    required IconData icon,
    required String name,
    required String number,
    required Color iconBg,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 1),
                Text(
                  number,
                  style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 12),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _makeCall(number),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              minimumSize: const Size(0, 34),
            ),
            child: const Text('Call', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyServiceCard(Map<String, dynamic> service, IconData icon, Color iconColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service['name'],
                  style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.bold, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  service['distance'],
                  style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _launchDirections(service['latitude'], service['longitude']),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(0, 34),
            ),
            icon: const Icon(Icons.navigation_outlined, size: 12),
            label: const Text('Directions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyTipItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: AppColors.primaryFixed,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 16),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                text,
                style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 14, height: 1.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRipCurrentGuideline() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://lh3.googleusercontent.com/aida-public/AB6AXuAJ7HpWi-RJmRm3Geg8mn_qV2QDML7LlDz8fovMdCSw6GeQLyc0n3GgBJ1EBX-8BnJ5ZDY8aaAPwr55HqU3oTAAsuPLlsIjmrb_tcqivBRiyaHLxhw4yeh1wfmydFVG-TejMDEBBbNMNVMJ6LpEdO4vkYoHwHeU_gl6otOp-JMNoCNTu-Hqhrnap_NgLrBVg33VTr1ocKhdM5EpQruLBfezKv5xlIVrlo9whoejM9ucFRAf3KTPGo_9r81ScjM_6G1RdgUF9GrRlFU',
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      color: AppColors.primaryContainer,
                      child: Text(
                        'Essential Tip',
                        style: AppTypography.labelSm.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rip Current Safety',
                  style: AppTypography.headlineMd.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'If caught in a rip, do not swim against it. Swim parallel to the shore until you are out of the current.',
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 14),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    setState(() {
                      _ripCurrentExpanded = !_ripCurrentExpanded;
                    });
                  },
                  child: Row(
                    children: [
                      Text(
                        'View Full Instructions',
                        style: AppTypography.labelMd.copyWith(color: AppColors.primary, fontSize: 13),
                      ),
                      Icon(
                        _ripCurrentExpanded ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                if (_ripCurrentExpanded) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 8),
                  _buildExpandedBullet('Stay Calm: Don\'t fight the current.'),
                  _buildExpandedBullet('Float: Save your energy by treading water.'),
                  _buildExpandedBullet('Signal: Wave your arms for help from lifeguards.'),
                  _buildExpandedBullet('Swim Parallel: Move sideways out of the current channel.'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSunGuideline() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://lh3.googleusercontent.com/aida-public/AB6AXuAJlE488umNNdxY2l-KLRRD6P-aueqonyMA0fAohUKNSY3T_T_qWygDogdBrwJj1GnRCqNB-udTjUTKaili1-oCqx7bxIoiggdt_0C0SFCWV4Eg2VIBN_s-IpdBVtc7bX0TmbXI0ZcVdjiRskLscUNkuIggOhyK679OsJvxmfrrrtLKGnk9MxAWla3e56r_Oj2QSf0cPqp_kXpJlBHpku227denhcC_uj6yeS1volt0MzLqbRGWfdqomKlXgUNjAYxweD9CKzO1pAQ',
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      color: AppColors.secondary,
                      child: Text(
                        'Skin Health',
                        style: AppTypography.labelSm.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sun & Heat Protection',
                  style: AppTypography.headlineMd.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'The tropical sun in Sri Lanka is intense. UV levels often exceed 11+ between 10 AM and 4 PM.',
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 14),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    setState(() {
                      _sunHeatExpanded = !_sunHeatExpanded;
                    });
                  },
                  child: Row(
                    children: [
                      Text(
                        'View Tips',
                        style: AppTypography.labelMd.copyWith(color: AppColors.primary, fontSize: 13),
                      ),
                      Icon(
                        _sunHeatExpanded ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                if (_sunHeatExpanded) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: const Text('SPF 50+ Required'),
                        labelStyle: AppTypography.labelSm.copyWith(fontSize: 11),
                      ),
                      Chip(
                        label: const Text('Stay Hydrated'),
                        labelStyle: AppTypography.labelSm.copyWith(fontSize: 11),
                      ),
                      Chip(
                        label: const Text('Seek Shade'),
                        labelStyle: AppTypography.labelSm.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegulationsGuideline() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.tertiaryFixed,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.gavel, color: AppColors.tertiary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Local Regulations',
                  style: AppTypography.headlineMd.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Respect the coast. Nudity is strictly prohibited, and please avoid touching sea turtles or coral reefs.',
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedBullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMd.copyWith(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
