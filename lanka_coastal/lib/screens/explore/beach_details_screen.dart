import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isFav = appState.isFavorite(widget.beach.id);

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
                      // Weather Card
                      Expanded(
                        child: _buildStatCard(
                          icon: Icons.sunny,
                          label: 'Weather',
                          value: widget.beach.weatherTemp,
                          bgColor: const Color(0xFFE3F2FD),
                          iconColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Sunrise Card
                      Expanded(
                        child: _buildStatCard(
                          icon: Icons.wb_sunny_outlined,
                          label: 'Sunrise',
                          value: widget.beach.sunriseTime,
                          bgColor: const Color(0xFFFFF8E1),
                          iconColor: Colors.amber,
                        ),
                      ),
                    ],
                  ),
                  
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
