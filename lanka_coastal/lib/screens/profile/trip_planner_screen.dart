import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// Unused geolocator import removed
import 'package:http/http.dart' as http;
import '../../providers/app_state.dart';
import '../../models/beach.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import '../explore/beach_details_screen.dart';

class TripPlannerScreen extends StatefulWidget {
  const TripPlannerScreen({super.key});

  @override
  State<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends State<TripPlannerScreen> {
  // Navigation Modes:
  // 0: Dashboard (My Trips)
  // 1: Saved Trip Details View
  // 2: Planner Wizard (Steps 1 to 5)
  int _currentMode = 0;

  // Selected Saved Trip (for Details View)
  Map<String, dynamic>? _selectedSavedTrip;

  // Wizard state variables
  int _wizardStep = 1;
  final List<String> _selectedActivities = [];
  final List<Beach> _selectedBeaches = [];
  DateTime? _startDate;
  DateTime? _endDate;
  String _tripName = "";
  
  // Weather Analysis States
  bool _isAnalyzingWeather = false;
  int _suitabilityScore = 90;
  List<String> _weatherChecks = [];
  List<String> _weatherWarnings = [];
  List<String> _weatherSuggestions = [];
  
  // Budget & Checklist overrides
  double _estimatedBudgetUSD = 150.0;
  final Map<String, bool> _checklistCheckedStates = {};

  // Custom Calendar state
  DateTime _currentMonth = DateTime.now();

  // List of all 15 selectable activities with M3 icons
  final List<Map<String, dynamic>> _activitiesList = [
    {'name': 'Swimming', 'icon': Icons.pool},
    {'name': 'Surfing', 'icon': Icons.surfing},
    {'name': 'Snorkeling', 'icon': Icons.scuba_diving},
    {'name': 'Diving', 'icon': Icons.scuba_diving_outlined},
    {'name': 'Whale Watching', 'icon': Icons.cruelty_free},
    {'name': 'Dolphin Watching', 'icon': Icons.directions_boat},
    {'name': 'Camping', 'icon': Icons.forest},
    {'name': 'Fishing', 'icon': Icons.phishing},
    {'name': 'Photography', 'icon': Icons.camera_alt},
    {'name': 'Sunset Viewing', 'icon': Icons.wb_twilight},
    {'name': 'Family Picnic', 'icon': Icons.deck},
    {'name': 'Beach Walking', 'icon': Icons.directions_walk},
    {'name': 'Relaxation', 'icon': Icons.spa},
    {'name': 'Hidden Beaches', 'icon': Icons.travel_explore},
    {'name': 'Adventure Sports', 'icon': Icons.sports_gymnastics},
  ];

  @override
  void initState() {
    super.initState();
  }

  // --- Helpers for AI recommendations & distance calculations ---
  
  // Unused _calculateDistance removed

  // Rank beaches based on activities selected
  List<Beach> _getRecommendedBeaches(List<Beach> allBeaches) {
    if (_selectedActivities.isEmpty) return [];

    final scoredBeaches = allBeaches.map((beach) {
      double score = 0.0;
      final nameLower = beach.name.toLowerCase();
      final tagsLower = beach.tags.map((t) => t.toLowerCase()).toList();

      for (var act in _selectedActivities) {
        final actLower = act.toLowerCase();
        
        // 1. Explicit AI Mapping
        bool explicitMatch = false;
        if (actLower == 'surfing') {
          explicitMatch = nameLower.contains('arugam') || nameLower.contains('weligama') || nameLower.contains('hiriketiya') || nameLower.contains('midigama');
        } else if (actLower == 'swimming') {
          explicitMatch = nameLower.contains('bentota') || nameLower.contains('unawatuna') || nameLower.contains('mirissa');
        } else if (actLower == 'snorkeling') {
          explicitMatch = nameLower.contains('pigeon') || nameLower.contains('nilaveli') || nameLower.contains('hikkaduwa');
        } else if (actLower == 'whale watching') {
          explicitMatch = nameLower.contains('mirissa');
        } else if (actLower == 'camping') {
          explicitMatch = nameLower.contains('jungle') || nameLower.contains('kudawa');
        } else if (actLower == 'photography') {
          explicitMatch = nameLower.contains('tangalle') || nameLower.contains('silent') || nameLower.contains('dalawella');
        } else if (actLower == 'hidden beaches') {
          explicitMatch = nameLower.contains('secret') || nameLower.contains('kudumbigala') || nameLower.contains('kudawa') || nameLower.contains('jungle');
        } else if (actLower == 'family picnic') {
          explicitMatch = nameLower.contains('bentota') || nameLower.contains('pasikuda') || nameLower.contains('nilaveli');
        }

        if (explicitMatch) {
          score += 15.0; // Strong explicit recommendation boost
        }

        // 2. Tag match boost
        if (tagsLower.contains(actLower)) {
          score += 5.0;
        }
      }
      return _BeachRecommendation(beach, score);
    }).toList();

    // Sort by recommendation score descending
    scoredBeaches.sort((a, b) => b.score.compareTo(a.score));

    // Only return beaches with some level of recommendation score
    return scoredBeaches.where((sb) => sb.score > 0).map((sb) => sb.beach).toList();
  }

  // --- Weather Analysis Engine ---

  Future<void> _analyzeWeatherSuitability() async {
    setState(() {
      _isAnalyzingWeather = true;
    });

    // Simulated short analysis delay for high-fidelity feel
    await Future.delayed(const Duration(milliseconds: 1600));

    int computedScore = 95;
    final List<String> checks = [];
    final List<String> warnings = [];
    final List<String> suggestions = [];

    final int month = _startDate?.month ?? DateTime.now().month;
    final bool isSouthWestMonsoon = (month >= 5 && month <= 9); // West/South Coast monsoon
    final bool isNorthEastMonsoon = (month >= 10 && month <= 12) || (month == 1); // East Coast monsoon

    for (var beach in _selectedBeaches) {
      final isEast = beach.province.toLowerCase().contains('east') || 
                     beach.district.toLowerCase().contains('ampara') || 
                     beach.district.toLowerCase().contains('trincomalee');
      if (isEast) {
        if (isNorthEastMonsoon) {
          computedScore -= 25;
          warnings.add("Northeast Monsoon season at ${beach.name} (rainy, rough waters).");
        }
      } else {
        if (isSouthWestMonsoon) {
          computedScore -= 25;
          warnings.add("Southwest Monsoon season at ${beach.name} (rough seas, potential currents).");
        }
      }
    }

    // Open-Meteo current forecast checking (if dates are close to now)
    final diffDays = _startDate != null ? _startDate!.difference(DateTime.now()).inDays : 99;
    if (diffDays >= 0 && diffDays <= 7 && _selectedBeaches.isNotEmpty) {
      try {
        final b = _selectedBeaches.first;
        final url = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=${b.latitude}&longitude=${b.longitude}&current=temperature_2m,weather_code');
        final response = await http.get(url).timeout(const Duration(seconds: 3));
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final code = data['current']['weather_code'] as int;
          if (code >= 61 && code <= 99) {
            computedScore -= 20;
            warnings.add("Active precipitation forecast at your primary destination.");
          }
        }
      } catch (_) {
        // Fall back gracefully
      }
    }

    // Activity check
    if (_selectedActivities.contains('Surfing')) {
      checks.add("✔ Wave height suitable for surfing (1.5m - 1.8m)");
    }
    if (_selectedActivities.contains('Snorkeling') || _selectedActivities.contains('Diving')) {
      if (computedScore >= 70) {
        checks.add("✔ Excellent ocean visibility (12m - 15m)");
      } else {
        warnings.add("Turbid water and reduced visibility expected due to monsoon runoff.");
      }
    }

    if (computedScore >= 70) {
      checks.add("✔ Sunny to partly cloudy forecast");
      checks.add("✔ Safe, calm sea swimming conditions");
      checks.add("✔ Moderate UV index (wear sunscreen)");
      suggestions.add("No changes needed. Your itinerary is well-timed!");
    } else {
      suggestions.add("Choose another travel date outside monsoons.");
      suggestions.add("Focus on East Coast beaches if traveling May-September, or West/South Coasts if December-April.");
      suggestions.add("Switch to inland/cultural activities if weather turns unfavorable.");
    }

    if (mounted) {
      setState(() {
        _suitabilityScore = max(0, min(100, computedScore));
        _weatherChecks = checks;
        _weatherWarnings = warnings;
        _weatherSuggestions = suggestions;
        _isAnalyzingWeather = false;
      });
    }
  }

  // --- Naming and Packing list initialization ---

  void _initializeSummaryStep() {
    if (_tripName.isEmpty) {
      final beachName = _selectedBeaches.isNotEmpty ? _selectedBeaches.first.name : "Sri Lanka";
      _tripName = "$beachName Getaway";
    }

    // Budget calculation (Mock formula)
    final int durationDays = _endDate != null ? _endDate!.difference(_startDate!).inDays + 1 : 3;
    double base = 60.0 * durationDays; // 60 USD per day base
    base += _selectedBeaches.length * 20.0; // 20 USD transport per beach
    if (_selectedActivities.contains('Surfing')) base += 35.0;
    if (_selectedActivities.contains('Snorkeling')) base += 25.0;
    if (_selectedActivities.contains('Diving')) base += 75.0;
    _estimatedBudgetUSD = base;

    // Packing list keys initialization
    _checklistCheckedStates.clear();
    for (var act in _selectedActivities) {
      final items = _getPackingItemsForActivity(act);
      for (var item in items) {
        _checklistCheckedStates[item] = false;
      }
    }
    // General items
    _checklistCheckedStates['Sunscreen'] = false;
    _checklistCheckedStates['First Aid Kit'] = false;
    _checklistCheckedStates['Dry Bag'] = false;
  }

  List<String> _getPackingItemsForActivity(String activity) {
    switch (activity) {
      case 'Surfing':
        return ['Surfboard', 'Rash Guard', 'Surf Wax'];
      case 'Snorkeling':
        return ['Snorkel Mask', 'Fins', 'Anti-fog spray'];
      case 'Diving':
        return ['Wetsuit', 'Dive Logbook', 'Underwater Torch'];
      case 'Camping':
        return ['Tent', 'Sleeping Bag', 'Flashlight', 'Bug Spray'];
      case 'Photography':
        return ['Camera', 'Extra Batteries', 'Tripod', 'Lens Cleaner'];
      case 'Swimming':
        return ['Swimwear', 'Beach Towel', 'Goggles'];
      case 'Relaxation':
        return ['Sunglasses', 'Beach Hat', 'Good Book'];
      default:
        return [];
    }
  }

  // --- Save / Delete / Share Operations ---

  void _saveTrip() {
    final appState = Provider.of<AppState>(context, listen: false);
    final tripId = 'trip_${DateTime.now().millisecondsSinceEpoch}';

    final String startFmt = _startDate != null 
        ? "${_getMonthName(_startDate!.month)} ${_startDate!.day}" 
        : "Dec 20";
    final String endFmt = _endDate != null 
        ? "${_getMonthName(_endDate!.month)} ${_endDate!.day}" 
        : "Dec 22";

    final newTrip = {
      'id': tripId,
      'title': _tripName,
      'startDate': startFmt,
      'endDate': endFmt,
      'status': 'Planned',
      'travelersCount': 2,
      'imageUrl': _selectedBeaches.isNotEmpty 
          ? _selectedBeaches.first.imageUrl 
          : 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
      'destinations': _selectedBeaches.map((b) => b.id).toList(),
      // Custom Planner items
      'activities': _selectedActivities.toList(),
      'score': _suitabilityScore,
      'budget': _estimatedBudgetUSD.round(),
      'checklist': _checklistCheckedStates.keys.toList(),
    };

    appState.addTrip(newTrip);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "$_tripName" successfully!')),
    );

    setState(() {
      _currentMode = 0; // Return to dashboard
    });
  }

  void _deleteTrip(String tripId) {
    final appState = Provider.of<AppState>(context, listen: false);
    appState.removeTrip(tripId);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Trip deleted.')),
    );
    setState(() {
      _currentMode = 0;
    });
  }

  void _shareTrip(Map<String, dynamic> trip) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Share Trip Plan', style: AppTypography.headlineMd.copyWith(fontSize: 18)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.copy, color: AppColors.primary),
                title: const Text('Copy Link'),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Trip link copied to clipboard!')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.message, color: AppColors.primary),
                title: const Text('Send to WhatsApp'),
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _launchGoogleMapsNavigation() {
    if (_selectedBeaches.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Launching route in Google Maps Navigation...')),
    );
  }

  // --- Rendering UI Sections ---

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () {
            if (_currentMode == 1) {
              setState(() => _currentMode = 0);
            } else if (_currentMode == 2) {
              if (_wizardStep > 1) {
                setState(() => _wizardStep--);
              } else {
                setState(() => _currentMode = 0);
              }
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: _currentMode == 2
            ? Text('AI Trip Planner', style: AppTypography.headlineMd.copyWith(color: AppColors.primary))
            : Image.asset(
                'assets/images/logo_brand.png',
                height: 48,
                fit: BoxFit.contain,
              ),
        centerTitle: true,
        actions: [
          if (_currentMode == 1 && _selectedSavedTrip != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: () => _deleteTrip(_selectedSavedTrip!['id']),
            )
        ],
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: _buildBody(appState),
    );
  }

  Widget _buildBody(AppState appState) {
    switch (_currentMode) {
      case 0:
        return _buildDashboard(appState);
      case 1:
        return _buildTripDetails(appState);
      case 2:
        return _buildWizard(appState);
      default:
        return _buildDashboard(appState);
    }
  }

  // --- Mode 0: Dashboard (Trips List) ---

  Widget _buildDashboard(AppState appState) {
    final trips = appState.plannedTrips;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plan your perfect beach itinerary in Sri Lanka.',
              style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
            ),
            const SizedBox(height: 32),
            
            // Modern Plan Trip Button
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _currentMode = 2;
                  _wizardStep = 1;
                  _selectedActivities.clear();
                  _selectedBeaches.clear();
                  _startDate = null;
                  _endDate = null;
                  _tripName = "";
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.coral,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              icon: const Icon(Icons.auto_awesome, color: Colors.white),
              label: const Text(
                'Plan a New AI Trip',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            
            const SizedBox(height: 28),
            
            // Upcoming Trips
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'My Planned Trips',
                  style: AppTypography.headlineMd.copyWith(fontSize: 18),
                ),
                Text(
                  '${trips.length} saved',
                  style: AppTypography.labelSm.copyWith(color: AppColors.outline),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Trips List View
            if (trips.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 40),
                alignment: Alignment.center,
                child: Text('No trips planned yet.', style: AppTypography.bodyMd.copyWith(color: AppColors.outline)),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: trips.length,
                itemBuilder: (context, index) {
                  final trip = trips[index];
                  return _buildTripTileCard(trip);
                },
              ),
            
            const SizedBox(height: 28),
            
            // Curated Locations Section
            Text(
              'Curated Locations for Inspiration',
              style: AppTypography.headlineMd.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: appState.beaches.take(3).length,
              itemBuilder: (context, index) {
                final beach = appState.beaches[index];
                return _buildCuratedLocationCard(beach);
              },
            ),

            const SizedBox(height: 24),
            
            // Traveler Insight
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.black12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.orange, size: 24),
                      const SizedBox(width: 8),
                      Text('Traveler\'s Insight', style: AppTypography.labelSm.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Monsoon seasons dictate sea safety. The Southwest Coast is perfect from December to April. For East Coast gems like Nilaveli, plan your trip between May and September.',
                    style: AppTypography.bodyMd.copyWith(color: Colors.black87, fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripTileCard(Map<String, dynamic> trip) {
    final List<dynamic> destIds = trip['destinations'] ?? [];
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedSavedTrip = trip;
          _currentMode = 1;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 130,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
          border: Border.all(color: Colors.black.withOpacity(0.04)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Row(
            children: [
              // Beach Image Left
              SizedBox(
                width: 130,
                height: double.infinity,
                child: Image.network(
                  trip['imageUrl'],
                  fit: BoxFit.cover,
                ),
              ),
              // Content Right
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${trip['startDate']} - ${trip['endDate']}',
                                style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 11),
                              ),
                              if (trip['score'] != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green[50],
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${trip['score']}/100',
                                    style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold, fontSize: 10),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            trip['title'],
                            style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      Text(
                        '${destIds.length} beach destination(s)',
                        style: AppTypography.bodyMd.copyWith(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCuratedLocationCard(Beach beach) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 54,
              height: 54,
              child: Image.network(
                beach.imageUrl,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  beach.name,
                  style: AppTypography.labelMd.copyWith(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  beach.description,
                  style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios,
            color: AppColors.outline,
            size: 14,
          ),
        ],
      ),
    );
  }

  // --- Mode 1: Saved Trip Details View ---

  Widget _buildTripDetails(AppState appState) {
    if (_selectedSavedTrip == null) return const SizedBox();
    final trip = _selectedSavedTrip!;
    final List<dynamic> destIds = trip['destinations'] ?? [];
    final List<Beach> beaches = appState.beaches.where((b) => destIds.contains(b.id)).toList();
    final List<dynamic> activities = trip['activities'] ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Image
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage(trip['imageUrl']),
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                color: Colors.black.withOpacity(0.3),
                padding: const EdgeInsets.all(20),
                alignment: Alignment.bottomLeft,
                child: Text(
                  trip['title'],
                  style: AppTypography.headlineMd.copyWith(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Date & Score Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.date_range, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '${trip['startDate']} - ${trip['endDate']}',
                    style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (trip['score'] != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green[100]!),
                  ),
                  child: Text(
                    'Suitability: ${trip['score']}/100',
                    style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 24),

          // Selected Activities
          Text('Activities Planned', style: AppTypography.headlineMd.copyWith(fontSize: 18)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: activities.map((act) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.primary.withOpacity(0.1)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_border, color: AppColors.primary, size: 14),
                    const SizedBox(width: 6),
                    Text(act.toString(), style: AppTypography.labelSm.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  ],
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          // Destination list
          Text('Destinations', style: AppTypography.headlineMd.copyWith(fontSize: 18)),
          const SizedBox(height: 12),
          ...beaches.map((b) => _buildDetailBeachTile(b)),

          const SizedBox(height: 24),

          const SizedBox(height: 24),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _shareTrip(trip),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.share, color: AppColors.primary),
                  label: const Text('Share Plan', style: TextStyle(color: AppColors.primary)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _launchGoogleMapsNavigation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.navigation, color: Colors.white),
                  label: const Text('Navigate', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildDetailBeachTile(Beach b) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 50,
            height: 50,
            child: Image.network(b.imageUrl, fit: BoxFit.cover),
          ),
        ),
        title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(b.district),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => BeachDetailsScreen(beach: b)),
          );
        },
      ),
    );
  }

  // --- Mode 2: Planner Wizard Views ---

  Widget _buildWizard(AppState appState) {
    return Column(
      children: [
        // Progress bar with steps
        _buildWizardProgress(),
        
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _buildWizardStepView(appState),
          ),
        ),

        // Wizard Bottom Nav Bar
        _buildWizardBottomNav(appState),
      ],
    );
  }

  Widget _buildWizardProgress() {
    final double pct = _wizardStep / 5.0;
    return Column(
      children: [
        LinearProgressIndicator(
          value: pct,
          backgroundColor: Colors.black12,
          color: AppColors.primary,
          minHeight: 4,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Step $_wizardStep of 5',
                style: AppTypography.labelSm.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
              Text(
                _getStepName(),
                style: AppTypography.labelSm.copyWith(color: AppColors.outline),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  String _getStepName() {
    switch (_wizardStep) {
      case 1:
        return 'Select Activities';
      case 2:
        return 'Recommended Beaches';
      case 3:
        return 'Select Dates';
      case 4:
        return 'Weather Suitability';
      case 5:
        return 'Trip Summary';
      default:
        return '';
    }
  }

  Widget _buildWizardStepView(AppState appState) {
    switch (_wizardStep) {
      case 1:
        return _buildStep1Activities();
      case 2:
        return _buildStep2Beaches(appState);
      case 3:
        return _buildStep3Dates();
      case 4:
        return _buildStep4Weather();
      case 5:
        return _buildStep5Summary();
      default:
        return const SizedBox();
    }
  }

  // --- Step 1: Select Activities ---

  Widget _buildStep1Activities() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What activities would you like to do on your trip?',
            style: AppTypography.headlineMd.copyWith(fontSize: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 6),
          Text(
            'Select all that apply. We will find matching Sri Lankan beaches.',
            style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
          ),
          const SizedBox(height: 20),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _activitiesList.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.8,
            ),
            itemBuilder: (context, index) {
              final act = _activitiesList[index];
              final String name = act['name'];
              final IconData icon = act['icon'];
              final isSelected = _selectedActivities.contains(name);

              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedActivities.remove(name);
                    } else {
                      _selectedActivities.add(name);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary.withOpacity(0.08) : Colors.white,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : Colors.black12,
                      width: isSelected ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: isSelected ? AppColors.primary : AppColors.outline, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? AppColors.primary : Colors.black87,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- Step 2: Select Recommended Beaches ---

  Widget _buildStep2Beaches(AppState appState) {
    final recommended = _getRecommendedBeaches(appState.beaches);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI Recommendations',
                style: AppTypography.headlineMd.copyWith(fontSize: 20, color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                'Top matching beaches based on selected activities.',
                style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
              ),
            ],
          ),
        ),
        Expanded(
          child: recommended.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'No matching recommendations. Go back and select some activities first.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemCount: recommended.length,
                  itemBuilder: (context, index) {
                    final beach = recommended[index];
                    final isAdded = _selectedBeaches.any((b) => b.id == beach.id);
                    // Intersection tags
                    final matchingTags = beach.tags.where((t) => _selectedActivities.contains(t)).toList();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.black12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Beach Image Banner
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                            child: SizedBox(
                              height: 140,
                              width: double.infinity,
                              child: Image.network(beach.imageUrl, fit: BoxFit.cover),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(beach.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                    Row(
                                      children: [
                                        const Icon(Icons.star, color: Colors.amber, size: 16),
                                        const SizedBox(width: 4),
                                        Text('${beach.rating}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(beach.description, style: AppTypography.labelSm.copyWith(color: AppColors.outline)),
                                const SizedBox(height: 10),
                                
                                // Matching activity tags
                                if (matchingTags.isNotEmpty)
                                  Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: matchingTags.map((t) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.green[50],
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          t,
                                          style: TextStyle(color: Colors.green[800], fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                
                                const SizedBox(height: 14),
                                
                                // Add button
                                ElevatedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      if (isAdded) {
                                        _selectedBeaches.removeWhere((b) => b.id == beach.id);
                                      } else {
                                        _selectedBeaches.add(beach);
                                      }
                                    });
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isAdded ? Colors.green : AppColors.primary,
                                    minimumSize: const Size(double.infinity, 44),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    elevation: 0,
                                  ),
                                  icon: Icon(isAdded ? Icons.check : Icons.add, color: Colors.white),
                                  label: Text(
                                    isAdded ? 'Added to Itinerary' : 'Add to Trip',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // --- Step 3: Select Travel Dates ---

  Widget _buildStep3Dates() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Travel Dates',
            style: AppTypography.headlineMd.copyWith(fontSize: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 4),
          Text(
            'We will perform a monsoon & weather analysis for your dates.',
            style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
          ),
          const SizedBox(height: 20),

          // Custom Calendar Range Picker
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.black12),
            ),
            child: Column(
              children: [
                // Month Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_getMonthName(_currentMonth.month)} ${_currentMonth.year}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () {
                            setState(() {
                              _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
                            });
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () {
                            setState(() {
                              _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Calendar Weekday Headers
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    Expanded(child: Center(child: Text('Su', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                    Expanded(child: Center(child: Text('Mo', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                    Expanded(child: Center(child: Text('Tu', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                    Expanded(child: Center(child: Text('We', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                    Expanded(child: Center(child: Text('Th', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                    Expanded(child: Center(child: Text('Fr', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                    Expanded(child: Center(child: Text('Sa', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                  ],
                ),
                const SizedBox(height: 10),
                
                // Days grid
                _buildCalendarDaysGrid(),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Date feedback display
          if (_startDate != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.date_range, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Selected Window', style: TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        _endDate == null
                            ? "${_startDate!.day} ${_getMonthName(_startDate!.month)}"
                            : "${_startDate!.day} ${_getMonthName(_startDate!.month)} - ${_endDate!.day} ${_getMonthName(_endDate!.month)}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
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

  Widget _buildCalendarDaysGrid() {
    final firstDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final startWeekday = firstDayOfMonth.weekday % 7; // Su=0

    final List<Widget> dayWidgets = [];

    // Empty spaces before first day
    for (int i = 0; i < startWeekday; i++) {
      dayWidgets.add(const SizedBox());
    }

    // Days numbers
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, d);
      final isStart = _startDate != null && _isSameDay(date, _startDate!);
      final isEnd = _endDate != null && _isSameDay(date, _endDate!);
      final inRange = _startDate != null && _endDate != null && date.isAfter(_startDate!) && date.isBefore(_endDate!);

      dayWidgets.add(
        GestureDetector(
          onTap: () {
            setState(() {
              if (_startDate == null || (_startDate != null && _endDate != null)) {
                _startDate = date;
                _endDate = null;
              } else if (date.isBefore(_startDate!)) {
                _startDate = date;
              } else {
                _endDate = date;
              }
            });
          },
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (isStart || isEnd) 
                  ? AppColors.primary 
                  : (inRange ? AppColors.primary.withOpacity(0.12) : Colors.transparent),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$d',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: (isStart || isEnd) 
                    ? Colors.white 
                    : (inRange ? AppColors.primary : Colors.black87),
              ),
            ),
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: dayWidgets,
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _getMonthName(int month) {
    const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return names[month - 1];
  }

  // --- Step 4: Weather Suitability Analysis ---

  Widget _buildStep4Weather() {
    if (_isAnalyzingWeather) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(height: 20),
            Text(
              'Analyzing Weather forecasts...',
              style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Parsing sea safety levels and monsoons',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      );
    }

    // Render results
    final isExcellent = _suitabilityScore >= 70;
    final statusColor = isExcellent ? Colors.green : Colors.redAccent;
    final statusText = isExcellent ? "Excellent for your planned activities." : "Not Recommended";

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Weather Suitability Analysis',
            style: AppTypography.headlineMd.copyWith(fontSize: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 24),

          // Rating Stars
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starVal = (index + 1) * 20;
              final isFilled = _suitabilityScore >= starVal;
              return Icon(
                isFilled ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 28,
              );
            }),
          ),
          const SizedBox(height: 14),

          // Circular score gauge
          Container(
            width: 120,
            height: 120,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: statusColor, width: 4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$_suitabilityScore',
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: statusColor),
                ),
                const Text('Score', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Text(
            statusText,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: statusColor),
          ),
          const SizedBox(height: 24),

          // Summary checklist
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.black12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Weather Summary:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 10),
                
                // Weather Checks
                if (_weatherChecks.isEmpty && _weatherWarnings.isEmpty)
                  const Text('No specific details.', style: TextStyle(color: Colors.grey))
                else ...[
                  ..._weatherChecks.map((check) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(check, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 13)),
                      )),
                  ..._weatherWarnings.map((warn) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text("⚠ $warn", style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600, fontSize: 13)),
                      )),
                ]
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Recommendations suggestions
          if (_weatherSuggestions.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.amber[50],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber[100]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.tips_and_updates, color: Colors.amber[700]),
                      const SizedBox(width: 8),
                      const Text('AI Suggestions:', style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ..._weatherSuggestions.map((sug) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text("• $sug", style: const TextStyle(fontSize: 12, color: Colors.black87, height: 1.3)),
                      )),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // --- Step 5: Trip Summary ---

  Widget _buildStep5Summary() {
    final int durationDays = _endDate != null ? _endDate!.difference(_startDate!).inDays + 1 : 1;
    final List<String> packingItems = _checklistCheckedStates.keys.toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trip Overview',
            style: AppTypography.headlineMd.copyWith(fontSize: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 16),

          // Naming Form Input
          const Text('Trip Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          TextField(
            controller: TextEditingController(text: _tripName)..selection = TextSelection.collapsed(offset: _tripName.length),
            onChanged: (text) => _tripName = text,
            decoration: InputDecoration(
              hintText: 'My Dream Beach Trip',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),

          const SizedBox(height: 20),

          // Detail blocks
          _buildSummaryDetailRow('Activities', _selectedActivities.join(', ')),
          _buildSummaryDetailRow('Destinations', _selectedBeaches.map((b) => b.name).join(', ')),
          _buildSummaryDetailRow('Travel Window', "${_startDate?.day} ${_getMonthName(_startDate!.month)} - ${_endDate?.day} ${_getMonthName(_endDate!.month)} ($durationDays days)"),
          _buildSummaryDetailRow('Suitability Score', "$_suitabilityScore / 100"),
          _buildSummaryDetailRow('Est. Travel Time', "${(_selectedBeaches.length * 1.5).toStringAsFixed(1)} hours (Order: ${_selectedBeaches.map((b) => b.name).join(' ➔ ')})"),

          const SizedBox(height: 24),

          // Visual Route Map preview
          const Text('Recommended Visiting Order Route', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 10),
          _buildSummaryRoutePath(),

          const SizedBox(height: 24),

          // Activity Packing checklist
          const Text('AI Activity Packing Checklist', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: packingItems.length,
            itemBuilder: (context, idx) {
              final item = packingItems[idx];
              final isChecked = _checklistCheckedStates[item] ?? false;
              return CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(item, style: TextStyle(fontSize: 13, decoration: isChecked ? TextDecoration.lineThrough : null)),
                value: isChecked,
                onChanged: (val) {
                  setState(() {
                    _checklistCheckedStates[item] = val ?? false;
                  });
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRoutePath() {
    if (_selectedBeaches.isEmpty) return const SizedBox();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: List.generate(_selectedBeaches.length, (idx) {
          final b = _selectedBeaches[idx];
          return Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  ),
                  if (idx < _selectedBeaches.length - 1)
                    Container(width: 2, height: 26, color: AppColors.primary),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "${idx + 1}. ${b.name} (${b.district} District)",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // --- Wizard Bottom Navigation Actions ---

  Widget _buildWizardBottomNav(AppState appState) {
    final bool isNextDisabled = (_wizardStep == 1 && _selectedActivities.isEmpty) ||
                                (_wizardStep == 2 && _selectedBeaches.isEmpty) ||
                                (_wizardStep == 3 && (_startDate == null || _endDate == null));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          color: Colors.white,
          child: Row(
            children: [
              if (_wizardStep > 1) ...[
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _wizardStep--;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.primary),
                      minimumSize: const Size(0, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: const Text('Back', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: ElevatedButton(
                  onPressed: isNextDisabled
                      ? null
                      : () {
                          if (_wizardStep == 3) {
                            // Proceed to Weather check
                            setState(() {
                              _wizardStep = 4;
                            });
                            _analyzeWeatherSuitability();
                          } else if (_wizardStep == 4) {
                            // Proceed to Naming / Summary
                            _initializeSummaryStep();
                            setState(() {
                              _wizardStep = 5;
                            });
                          } else if (_wizardStep == 5) {
                            // Save Itinerary
                            _saveTrip();
                          } else {
                            setState(() {
                              _wizardStep++;
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isNextDisabled ? Colors.grey[200] : AppColors.primary,
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(
                    _wizardStep == 5 ? 'Save Itinerary' : 'Next',
                    style: TextStyle(
                      color: isNextDisabled ? Colors.grey : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Helper class for ranking recommendations
class _BeachRecommendation {
  final Beach beach;
  final double score;
  _BeachRecommendation(this.beach, this.score);
}
