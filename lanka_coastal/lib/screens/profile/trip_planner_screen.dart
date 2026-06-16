import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../models/beach.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
class TripPlannerScreen extends StatefulWidget {
  const TripPlannerScreen({super.key});

  @override
  State<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends State<TripPlannerScreen> {
  // Calendar state mockup
  final String _selectedMonthName = 'October 2023';
  final List<int> _activeTripDates = [12, 13, 14, 15, 16, 17, 18];

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final trips = appState.plannedTrips;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Lanka Coastal Planner',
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
              const SizedBox(height: 16),
              
              // Add New Trip Button (Coral)
              ElevatedButton.icon(
                onPressed: () {
                  // Prompt to add a mock trip
                  appState.addTrip({
                    'id': 'trip_custom_${DateTime.now().millisecondsSinceEpoch}',
                    'title': 'Galle Weekend Trip',
                    'startDate': 'Dec 20',
                    'endDate': 'Dec 22',
                    'status': 'Planned',
                    'travelersCount': 2,
                    'imageUrl': 'https://lh3.googleusercontent.com/aida-public/AB6AXuCgbqZ-978b0kpr3HLpJPw3O6RqZvDSdHLM2GZZu0pFymwD37Dy39dL0ZsjAqU3Aplc_a9c5HvliYn9O_EDMKVqZ1zE2e8a6N34SchPrPBvMqfOD2lPCiuFljyhG7YVOmOA6aSmwSwEGabIjIUX5Qncd_bejmBpyJy23qrydt1l5gUZtMqT9m7l7UbPTnGgH5xifR74Hc9eG1K5Mf3dUYwuYxHxihzjJvRWlHFxmbY5O2h5cM58xTfbw0MvnmmzwlbxVArOyCwh-So',
                    'destinations': ['beach_hikkaduwa', 'beach_unawatuna'],
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added new custom trip!')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Add New Trip'),
              ),
              
              const SizedBox(height: 24),
              
              // Upcoming Trips carousel header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Upcoming Trips',
                    style: AppTypography.headlineMd.copyWith(fontSize: 18),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: Text('View All', style: AppTypography.labelSm.copyWith(color: AppColors.primary)),
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              
              // Horizontal trips list
              SizedBox(
                height: 180,
                child: trips.isEmpty
                    ? Center(
                        child: Text(
                          'No trips planned yet.',
                          style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
                        ),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: trips.length,
                        itemBuilder: (context, index) {
                          final trip = trips[index];
                          return _buildTripCarouselCard(trip);
                        },
                      ),
              ),
              
              const SizedBox(height: 28),
              
              // Calendar Card Layout
              _buildCalendarWidget(),
              
              const SizedBox(height: 28),
              
              // Saved Locations header
              Text(
                'Curated Locations',
                style: AppTypography.headlineMd.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 12),
              
              // Destinations list
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: appState.beaches.take(4).length,
                itemBuilder: (context, index) {
                  final beach = appState.beaches[index];
                  return _buildCuratedLocationCard(beach);
                },
              ),
              
              const SizedBox(height: 28),
              
              // Traveler Insight Box
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1), // Light teal
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.primaryContainer.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.lightbulb, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Traveler\'s Insight',
                          style: AppTypography.headlineMd.copyWith(fontSize: 16, color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Monsoon seasons vary by coast. The South & West are best from December to April, while the East Coast shines from May to September. Plan your trip accordingly for the best surf and safety conditions.',
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTripCarouselCard(Map<String, dynamic> trip) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 16, bottom: 8, top: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              trip['imageUrl'],
              fit: BoxFit.cover,
            ),
            
            // Dark gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black26,
                    Colors.black.withOpacity(0.75),
                  ],
                ),
              ),
            ),
            
            // Text Details
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      trip['status'],
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    trip['title'],
                    style: AppTypography.headlineMd.copyWith(color: Colors.white, fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.date_range, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '${trip['startDate']} - ${trip['endDate']}',
                            style: AppTypography.labelSm.copyWith(color: Colors.white70),
                          ),
                        ],
                      ),
                      
                      Row(
                        children: [
                          const Icon(Icons.people_outline, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '+${trip['travelersCount']} Travelers',
                            style: AppTypography.labelSm.copyWith(color: Colors.white70),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarWidget() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: Column(
        children: [
          // Month header with navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedMonthName,
                style: AppTypography.headlineMd.copyWith(fontSize: 16, color: AppColors.onSurface),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: AppColors.outline),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, color: AppColors.outline),
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Calendar Grid days header
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('S', style: TextStyle(color: AppColors.outline, fontWeight: FontWeight.bold)),
              Text('M', style: TextStyle(color: AppColors.outline, fontWeight: FontWeight.bold)),
              Text('T', style: TextStyle(color: AppColors.outline, fontWeight: FontWeight.bold)),
              Text('W', style: TextStyle(color: AppColors.outline, fontWeight: FontWeight.bold)),
              Text('T', style: TextStyle(color: AppColors.outline, fontWeight: FontWeight.bold)),
              Text('F', style: TextStyle(color: AppColors.outline, fontWeight: FontWeight.bold)),
              Text('S', style: TextStyle(color: AppColors.outline, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          
          // Days numbers
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [28, 29, 30, 1, 2, 3, 4].map((day) {
              return Container(
                width: 30,
                alignment: Alignment.center,
                child: Text(
                  day.toString(),
                  style: TextStyle(
                    color: day < 5 ? AppColors.onSurface : AppColors.outline,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 12),
          
          // Highlighted active trip dates
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [12, 13, 14, 15, 16, 17, 18].map((day) {
              final isTripDay = _activeTripDates.contains(day);
              return Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isTripDay ? AppColors.primaryFixed : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  day.toString(),
                  style: TextStyle(
                    color: isTripDay ? AppColors.primary : AppColors.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Upcoming: Mirissa Surf Week',
                style: AppTypography.labelSm.copyWith(color: AppColors.primaryContainer, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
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
                errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[200]),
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
            Icons.favorite,
            color: AppColors.primaryContainer,
            size: 20,
          ),
        ],
      ),
    );
  }
}
