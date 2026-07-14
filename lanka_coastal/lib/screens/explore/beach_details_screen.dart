import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/app_state.dart';
import '../../models/beach.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import 'nearby_restaurants_screen.dart';
import '../safety/safety_screen.dart';

class BeachDetailsScreen extends StatefulWidget {
  final Beach beach;
  const BeachDetailsScreen({super.key, required this.beach});

  @override
  State<BeachDetailsScreen> createState() => _BeachDetailsScreenState();
}

class _BeachDetailsScreenState extends State<BeachDetailsScreen> {
  final List<String> _aiMessages = [];
  int _currentMessageIndex = 0;
  bool _isLoadingAi = true;
  Timer? _messageTimer;

  String _realTimeTemp = "";
  String _weatherDescription = "";

  @override
  void initState() {
    super.initState();
    _generateAiMessages();
    _fetchRealTimeWeather();
  }

  @override
  void dispose() {
    _messageTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchRealTimeWeather() async {
    try {
      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=${widget.beach.latitude}&longitude=${widget.beach.longitude}&current=temperature_2m,weather_code'
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final temp = data['current']['temperature_2m'];
        final weatherCode = data['current']['weather_code'];
        
        if (mounted) {
          setState(() {
            _realTimeTemp = '${temp.round()}°C';
            _weatherDescription = _getWeatherDescriptionFromCode(weatherCode);
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching real-time weather: $e');
    }
  }

  String _getWeatherDescriptionFromCode(int code) {
    if (code == 0) return 'Sunny';
    if (code >= 1 && code <= 3) return 'Partly Cloudy';
    if (code >= 45 && code <= 48) return 'Foggy';
    if (code >= 51 && code <= 55) return 'Drizzle';
    if (code >= 61 && code <= 65) return 'Rainy';
    if (code >= 80 && code <= 82) return 'Rain Showers';
    if (code >= 95 && code <= 99) return 'Thunderstorm';
    return 'Clear';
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

  Future<void> _generateAiMessages() async {
    if (!mounted) return;
    setState(() {
      _isLoadingAi = true;
      _aiMessages.clear();
      _currentMessageIndex = 0;
    });
    
    try {
      // 1. Get current time & construct time message
      final now = DateTime.now();
      final currentHour = now.hour;
      final currentMinute = now.minute;
      final isNightTime = (currentHour > 18 || (currentHour == 18 && currentMinute >= 30)) || (currentHour < 6);
      
      String timeMessage = "";
      if (isNightTime) {
        timeMessage = "Harmful waves are active from 6:30 PM till morning...";
      } else {
        timeMessage = "This time is very suitable to visit ${widget.beach.name}!";
      }

      // 2. Weather & Safety Message
      final String weatherTemp = widget.beach.weatherTemp;
      final String safetySuitability = widget.beach.safetySuitability;
      final String? tideAlert = widget.beach.tideAlert;
      final bool hasBadWeather = safetySuitability.toLowerCase().contains('rough') || 
                                 safetySuitability.toLowerCase().contains('danger') ||
                                 (tideAlert != null && tideAlert.toLowerCase().contains('high'));
      
      String weatherSafetyMessage = "";
      if (hasBadWeather) {
        weatherSafetyMessage = "Caution: Active rough conditions ($weatherTemp) detected at ${widget.beach.name}. Swimming and marine activities are not recommended.";
      } else {
        weatherSafetyMessage = "The weather is very pleasant ($weatherTemp). Ideal for swimming and coastal fun!";
      }

      // 3. User coordinates, Distance & Travel time
      double? userLat;
      double? userLng;
      try {
        final permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
          final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 3),
          );
          userLat = position.latitude;
          userLng = position.longitude;
        }
      } catch (e) {
        debugPrint('Geolocator error in AI: $e');
      }

      String distanceMessage = "";
      if (userLat != null && userLng != null) {
        final double beachLat = widget.beach.latitude;
        final double beachLng = widget.beach.longitude;
        final double distanceKm = _calculateDistance(userLat, userLng, beachLat, beachLng);
        
        final double travelHours = distanceKm / 45.0; // Coastal travel speed
        if (travelHours < 0.1) {
          distanceMessage = "You are extremely close to this beach (under 5 minutes away).";
        } else if (travelHours < 1.0) {
          final minutes = (travelHours * 60).round();
          distanceMessage = "You will get about $minutes minutes to travel to this beach (${distanceKm.toStringAsFixed(1)} km away).";
        } else {
          final hours = travelHours.floor();
          final minutes = ((travelHours - hours) * 60).round();
          distanceMessage = "You will get about $hours hours and $minutes minutes to travel to this beach (${distanceKm.toStringAsFixed(1)} km away).";
        }
      }

      // Populate array of dynamic messages
      _aiMessages.add(timeMessage);
      _aiMessages.add(weatherSafetyMessage);
      if (distanceMessage.isNotEmpty) {
        _aiMessages.add(distanceMessage);
      }

      if (mounted) {
        setState(() {
          _isLoadingAi = false;
        });
        _startRotationTimer();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiMessages.clear();
          _aiMessages.addAll(["Unable to analyze beach conditions.", "Please check local weather guides."]);
          _isLoadingAi = false;
        });
        _startRotationTimer();
      }
    }
  }

  void _startRotationTimer() {
    _messageTimer?.cancel();
    if (_aiMessages.length > 1) {
      _messageTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
        if (mounted) {
          setState(() {
            _currentMessageIndex = (_currentMessageIndex + 1) % _aiMessages.length;
          });
        }
      });
    }
  }

  void _nextMessage() {
    if (_aiMessages.isNotEmpty) {
      setState(() {
        _currentMessageIndex = (_currentMessageIndex + 1) % _aiMessages.length;
      });
      // Reset the rotation timer on manual click to give user reading time
      _startRotationTimer();
    }
  }

  Widget _buildAiAssistantOverlay() {
    final String currentText = _isLoadingAi 
        ? "Analyzing beach conditions..." 
        : (_aiMessages.isNotEmpty ? _aiMessages[_currentMessageIndex] : "Welcome to ${widget.beach.name}!");

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Speech Bubble (Tappable to manually skip)
          Expanded(
            child: GestureDetector(
              onTap: _nextMessage,
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1), // Greyish speech bubble
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(4), // Point toward the avatar
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.0, 0.15),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: _isLoadingAi
                      ? const Row(
                          key: ValueKey('loading'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Analyzing...',
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          currentText,
                          key: ValueKey(currentText),
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                ),
              ),
            ),
          ),
          
          // Cute Assistant Face Avatar (Tappable to manually skip)
          GestureDetector(
            onTap: _nextMessage,
            child: Container(
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: CuteBotPainter(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isFav = appState.isFavorite(widget.beach.id);

    final String provinceLower = widget.beach.province.toLowerCase();
    final String districtLower = widget.beach.district.toLowerCase();
    final bool isSunriseIdeal = provinceLower.contains('east') || 
                                districtLower.contains('trincomalee') || 
                                districtLower.contains('ampara') || 
                                districtLower.contains('batticaloa');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.beach.name,
          style: AppTypography.headlineMd.copyWith(color: AppColors.primary),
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
        child: Column(
          children: [
            // Beach Main Image Header
            Stack(
              clipBehavior: Clip.none,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.network(
                    widget.beach.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[200]),
                  ),
                ),
                
                // AI Assistant overlay
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: _buildAiAssistantOverlay(),
                ),
                
                // Bottom content card overlap
                Positioned(
                  bottom: -32,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.2),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                widget.beach.province,
                                style: AppTypography.labelSm.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.beach.name.split(' ')[0], // Mirissa, Hiriketiya, etc.
                              style: AppTypography.headlineLg.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        
                        // Favorite Toggle
                        GestureDetector(
                          onTap: () {
                            appState.toggleFavorite(widget.beach.id);
                          },
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav ? AppColors.coral : AppColors.outline,
                              size: 26,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 52), // Space for overlapping card

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // About description card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.beach.description,
                          style: AppTypography.headlineMd.copyWith(
                            color: AppColors.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.beach.longDescription,
                          style: AppTypography.bodyMd.copyWith(
                            color: AppColors.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Weather & Stats row
                  Row(
                    children: [
                      // Weather Card (Actual real-time temperature)
                      Expanded(
                        child: _buildStatCard(
                          icon: _weatherDescription.contains('Cloudy') 
                              ? Icons.cloud_outlined 
                              : (_weatherDescription.contains('Rain') || _weatherDescription.contains('Thunder') 
                                  ? Icons.water_drop_outlined 
                                  : Icons.sunny),
                          label: _weatherDescription.isNotEmpty ? _weatherDescription : 'Weather',
                          value: _realTimeTemp.isNotEmpty ? _realTimeTemp : widget.beach.weatherTemp,
                          bgColor: const Color(0xFFE3F2FD),
                          iconColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Sunrise/Sunset Suitability Card
                      Expanded(
                        child: _buildStatCard(
                          icon: isSunriseIdeal ? Icons.wb_twilight : Icons.wb_sunny,
                          label: isSunriseIdeal ? 'Best View: Sunrise' : 'Best View: Sunset',
                          value: 'Recommended',
                          bgColor: isSunriseIdeal ? const Color(0xFFFFF3E0) : const Color(0xFFFBE9E7),
                          iconColor: isSunriseIdeal ? Colors.orange : Colors.deepOrange,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Day & Night Sunset/Sunrise Custom Timeline Animation Widget
                  _buildDayNightTimeline(),
                  
                  const SizedBox(height: 12),
                  
                  // Best Time to visit card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F7FA), // Light turquoise
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_month, color: AppColors.secondary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Best Time: ',
                          style: AppTypography.labelSm.copyWith(color: AppColors.secondary, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          widget.beach.bestTime,
                          style: AppTypography.labelSm.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Suitability Card
                  _buildSuitabilitySection(),
                  
                  const SizedBox(height: 24),
                  
                  // Map Card & Navigation Actions
                  _buildMapAndNavigationSection(),
                  
                  const SizedBox(height: 24),
                  
                  // Trip Planner Prompt Card
                  _buildTripPlannerCard(appState),
                  
                  const SizedBox(height: 20),
                  
                  // Concierge Tip
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.outlineVariant.withOpacity(0.5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Concierge Tip',
                                style: AppTypography.labelSm.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Visit \'Coconut Tree Hill\' just a 15-minute walk away for the best sunset views in the province.',
                                style: AppTypography.bodyMd.copyWith(fontSize: 13, color: AppColors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _parseTimeToMinutes(String timeStr, int defaultMinutes) {
    try {
      final parts = timeStr.trim().split(' ');
      if (parts.length != 2) return defaultMinutes;
      final isPm = parts[1].toUpperCase() == 'PM';
      final hms = parts[0].split(':');
      int hour = int.parse(hms[0]);
      int minute = int.parse(hms[1]);
      if (isPm && hour != 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      return hour * 60 + minute;
    } catch (e) {
      return defaultMinutes;
    }
  }

  Widget _buildDayNightTimeline() {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;

    final String sunriseStr = widget.beach.sunriseTime; // e.g. "06:15 AM"
    final String sunsetStr = "06:31 PM"; // standard Sri Lankan sunset

    final int sunriseMins = _parseTimeToMinutes(sunriseStr, 360);
    final int sunsetMins = _parseTimeToMinutes(sunsetStr, 1111);

    final bool isNightTime = (currentMinutes >= sunsetMins) || (currentMinutes < sunriseMins);

    double percentage = 0.0;
    if (!isNightTime) {
      // Daytime: from Sunrise to Sunset
      final totalDayMins = sunsetMins - sunriseMins;
      final elapsedMins = currentMinutes - sunriseMins;
      percentage = (elapsedMins / totalDayMins).clamp(0.0, 1.0);
    } else {
      // Nighttime: from Sunset to Sunrise next day
      final totalNightMins = (24 * 60 - sunsetMins) + sunriseMins;
      int elapsedMins = 0;
      if (currentMinutes >= sunsetMins) {
        elapsedMins = currentMinutes - sunsetMins;
      } else {
        elapsedMins = (24 * 60 - sunsetMins) + currentMinutes;
      }
      percentage = (elapsedMins / totalNightMins).clamp(0.0, 1.0);
    }

    final String leftLabel = isNightTime ? 'Sunset' : 'Sunrise';
    final String leftTime = isNightTime ? sunsetStr : sunriseStr;
    final IconData leftIcon = isNightTime ? Icons.wb_twilight_outlined : Icons.wb_sunny_outlined;
    final Color leftColor = isNightTime ? Colors.orangeAccent : Colors.amberAccent;
    final IconData leftArrow = isNightTime ? Icons.arrow_downward : Icons.arrow_upward;
    final Color leftArrowColor = isNightTime ? Colors.redAccent : Colors.greenAccent;

    final String rightLabel = isNightTime ? 'Sunrise' : 'Sunset';
    final String rightTime = isNightTime ? sunriseStr : sunsetStr;
    final IconData rightIcon = isNightTime ? Icons.wb_sunny_outlined : Icons.wb_twilight_outlined;
    final Color rightColor = isNightTime ? Colors.amberAccent : Colors.orangeAccent;
    final IconData rightArrow = isNightTime ? Icons.arrow_upward : Icons.arrow_downward;
    final Color rightArrowColor = isNightTime ? Colors.greenAccent : Colors.redAccent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Sunset Info (Left)
              Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(leftIcon, color: leftColor, size: 24),
                      const SizedBox(width: 4),
                      Icon(leftArrow, color: leftArrowColor, size: 14),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    leftLabel,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    leftTime,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              
              // Sunrise Info (Right)
              Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(rightIcon, color: rightColor, size: 24),
                      const SizedBox(width: 4),
                      Icon(rightArrow, color: rightArrowColor, size: 14),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rightLabel,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rightTime,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Track Slider
          LayoutBuilder(
            builder: (context, constraints) {
              final double trackWidth = constraints.maxWidth - 36;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Horizontal track line
                  Padding(
                    padding: const EdgeInsets.only(top: 14, left: 18, right: 18),
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Moving sun or moon icon
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOutBack,
                    left: 18 + (percentage * trackWidth) - 18, // Center the icon
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isNightTime ? Colors.indigo[900] : Colors.amber[100],
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (isNightTime ? Colors.indigo : Colors.amber).withOpacity(0.5),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        isNightTime ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                        color: isNightTime ? Colors.amberAccent : Colors.orange,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color bgColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(height: 12),
          Text(
            label,
            style: AppTypography.labelSm.copyWith(color: AppColors.outline),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.headlineMd.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildSuitabilitySection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            'Beach Suitability',
            style: AppTypography.labelMd.copyWith(color: AppColors.onSurface, fontSize: 16),
          ),
          const SizedBox(height: 20),
          
          // Circular Progress Score
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: CircularProgressIndicator(
                  value: widget.beach.suitabilityScore / 100,
                  strokeWidth: 8,
                  backgroundColor: AppColors.surfaceContainer,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.beach.suitabilityScore.toString(),
                    style: AppTypography.headlineLg.copyWith(fontSize: 24, color: AppColors.primary),
                  ),
                  Text(
                    'Score',
                    style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // 4 factors
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            children: [
              _buildSuitabilityItem(Icons.surfing, 'Surfing', widget.beach.surfingSuitability),
              _buildSuitabilityItem(Icons.scuba_diving, 'Snorkeling', widget.beach.snorkelingSuitability),
              _buildSuitabilityItem(Icons.shield_outlined, 'Safety', widget.beach.safetySuitability),
              _buildSuitabilityItem(Icons.waves, 'Wave Height', widget.beach.waveHeight),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuitabilityItem(IconData icon, String title, String val) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: Color(0xFFE0F2F1), // Light teal
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: AppColors.secondary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: AppTypography.labelSm.copyWith(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                val,
                style: AppTypography.labelSm.copyWith(color: AppColors.outline, fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMapAndNavigationSection() {
    return Column(
      children: [
        // Mock Map Card
        Container(
          height: 160,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Mock map image
                Image.network(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuCgbqZ-978b0kpr3HLpJPw3O6RqZvDSdHLM2GZZu0pFymwD37Dy39dL0ZsjAqU3Aplc_a9c5HvliYn9O_EDMKVqZ1zE2e8a6N34SchPrPBvMqfOD2lPCiuFljyhG7YVOmOA6aSmwSwEGabIjIUX5Qncd_bejmBpyJy23qrydt1l5gUZtMqT9m7l7UbPTnGgH5xifR74Hc9eG1K5Mf3dUYwuYxHxihzjJvRWlHFxmbY5O2h5cM58xTfbw0MvnmmzwlbxVArOyCwh-So',
                  fit: BoxFit.cover,
                ),
                // Location Pin Overlay in the center
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
                    ),
                    child: const Icon(Icons.location_on, color: Colors.white, size: 24),
                  ),
                ),
              ],
            ),
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Directions Button
        ElevatedButton.icon(
          onPressed: () {
            final appState = Provider.of<AppState>(context, listen: false);
            appState.mapSelectedBeachId = widget.beach.id;
            appState.triggerDirectionsOnMap = true;
            appState.activeTabIndex = 2; // Switch to Map tab
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF29B6F6), // Light blue
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.navigation, color: Colors.white),
          label: const Text('Get Directions'),
        ),
        
        const SizedBox(height: 12),
        
        // Nearby Restaurants Button
        OutlinedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NearbyRestaurantsScreen(initialBeach: widget.beach),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
            side: const BorderSide(color: AppColors.secondaryContainer, width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.restaurant, color: AppColors.secondary),
          label: const Text('Nearby Restaurants'),
        ),
        
        const SizedBox(height: 12),
        
        // Emergency & Safety Button
        OutlinedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SafetyScreen(),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
            side: const BorderSide(color: AppColors.errorContainer, width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.emergency_outlined, color: AppColors.error),
          label: const Text(
            'Emergency & Safety',
            style: TextStyle(color: AppColors.error),
          ),
        ),
      ],
    );
  }

  Widget _buildTripPlannerCard(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Planning Your Trip?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add ${widget.beach.name.split(' ')[0]} to your curated itinerary to get real-time tide updates and reservation alerts.',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              // Add to trip planner (we add a mock trip or append destination to existing trip)
              appState.addTrip({
                'id': 'trip_${widget.beach.id}',
                'title': '${widget.beach.name.split(' ')[0]} Escape',
                'startDate': 'Nov 12',
                'endDate': 'Nov 15',
                'status': 'Planned',
                'travelersCount': 2,
                'imageUrl': widget.beach.imageUrl,
                'destinations': [widget.beach.id],
              });
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Added ${widget.beach.name} to Trip Planner!'),
                  action: SnackBarAction(
                    label: 'View',
                    onPressed: () {
                      appState.activeTabIndex = 4; // Open Profile (from which they can see Planner)
                      Navigator.pop(context); // Go back to tabs shell
                    },
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.playlist_add_check, color: Colors.white),
            label: const Text('SAVE TO TRIP PLANNER'),
          ),
        ],
      ),
    );
  }
}

class CuteBotPainter extends CustomPainter {
  final Color primaryGreen;
  final Color strokeColor;

  CuteBotPainter({
    this.primaryGreen = const Color(0xFF84CC16), // Pistachio/Lime Green from mockup
    this.strokeColor = const Color(0xFF1E293B),  // Dark outline stroke
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Paints
    final fillGreen = Paint()
      ..color = primaryGreen
      ..style = PaintingStyle.fill;

    final fillWhite = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final fillBlack = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;

    final greenStrokePaint = Paint()
      ..color = primaryGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.04
      ..strokeCap = StrokeCap.round;

    // 1. Draw Ears
    // Left ear
    final leftEarRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.03, h * 0.44, w * 0.16, h * 0.70),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(leftEarRect, fillGreen);
    canvas.drawRRect(leftEarRect, strokePaint);

    // Right ear
    final rightEarRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.84, h * 0.44, w * 0.97, h * 0.70),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(rightEarRect, fillGreen);
    canvas.drawRRect(rightEarRect, strokePaint);

    // 2. Draw Antenna
    // Antenna stick
    canvas.drawLine(Offset(w * 0.5, h * 0.28), Offset(w * 0.5, h * 0.16), strokePaint);
    // Antenna light (circle)
    canvas.drawCircle(Offset(w * 0.5, h * 0.12), w * 0.08, fillGreen);
    canvas.drawCircle(Offset(w * 0.5, h * 0.12), w * 0.08, strokePaint);

    // 3. Draw Outer Head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.14, h * 0.26, w * 0.86, h * 0.88),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(headRect, fillWhite);
    canvas.drawRRect(headRect, strokePaint);

    // 4. Draw Green Gloss highlight on top right of the white head
    final glossPath = Path()
      ..addArc(
        Rect.fromLTRB(w * 0.25, h * 0.32, w * 0.80, h * 0.75),
        -0.7, // start angle
        0.8,  // sweep angle
      );
    canvas.drawPath(glossPath, greenStrokePaint);

    // 5. Draw Visor (Black rounded container)
    final visorRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.24, h * 0.44, w * 0.76, h * 0.74),
      Radius.circular(w * 0.15),
    );
    canvas.drawRRect(visorRect, fillBlack);

    // 6. Draw Eyes (inside Visor)
    canvas.drawCircle(Offset(w * 0.39, h * 0.58), w * 0.045, fillGreen);
    canvas.drawCircle(Offset(w * 0.61, h * 0.58), w * 0.045, fillGreen);

    // 7. Draw Smiling mouth
    final mouthPath = Path()
      ..addArc(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.58),
          width: w * 0.11,
          height: h * 0.10,
        ),
        0.1, // start angle
        2.9, // sweep angle (downwards curve)
      );
    canvas.drawPath(mouthPath, greenStrokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
