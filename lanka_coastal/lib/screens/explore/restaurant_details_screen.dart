import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/restaurant.dart';
import '../../services/google_places_service.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

class RestaurantDetailsScreen extends StatefulWidget {
  final Restaurant restaurant;

  const RestaurantDetailsScreen({
    super.key,
    required this.restaurant,
  });

  @override
  State<RestaurantDetailsScreen> createState() => _RestaurantDetailsScreenState();
}

class _RestaurantDetailsScreenState extends State<RestaurantDetailsScreen> {
  final GooglePlacesService _placesService = GooglePlacesService();
  late Future<Restaurant> _detailsFuture;

  @override
  void initState() {
    super.initState();
    _detailsFuture = _placesService.fetchRestaurantDetails(widget.restaurant);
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

  Future<void> _launchUrl(String urlString) async {
    final url = Uri.parse(urlString);
    try {
      if (urlString.startsWith('tel:')) {
        await launchUrl(url);
      } else {
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      body: FutureBuilder<Restaurant>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load details',
                      style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _detailsFuture = _placesService.fetchRestaurantDetails(widget.restaurant);
                        });
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final rest = snapshot.data!;
          final displayPhotos = rest.galleryPhotos.isNotEmpty ? rest.galleryPhotos : [rest.imageUrl];

          return CustomScrollView(
            slivers: [
              // Slivers AppBar with Cover Gallery
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: AppColors.primary,
                leading: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppColors.primary, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Photo Gallery Carousel / PageView
                      PageView.builder(
                        itemCount: displayPhotos.length,
                        itemBuilder: (context, index) {
                          return Image.network(
                            displayPhotos[index],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: Colors.grey[300],
                              child: const Icon(Icons.restaurant, color: Colors.grey, size: 64),
                            ),
                          );
                        },
                      ),
                      // Bottom Fade Gradient
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.3),
                                Colors.transparent,
                                Colors.black.withOpacity(0.5),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Restaurant Info details list
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name & Status
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rest.name,
                                  style: AppTypography.headlineLg.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  rest.cuisine,
                                  style: AppTypography.bodyLg.copyWith(
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Status Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: rest.isOpen ? const Color(0xFFE0F2F1) : const Color(0xFFFFEBEE),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              rest.isOpen ? 'Open Now' : 'Closed',
                              style: AppTypography.labelMd.copyWith(
                                color: rest.isOpen ? Colors.teal[800] : Colors.red[800],
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Ratings and Price level card row
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.star, color: Colors.amber, size: 20),
                                    const SizedBox(width: 4),
                                    Text(
                                      rest.rating.toString(),
                                      style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${rest.userRatingsTotal} Reviews',
                                  style: AppTypography.labelSm.copyWith(color: AppColors.outline),
                                ),
                              ],
                            ),
                            Container(width: 1, height: 32, color: Colors.grey[200]),
                            Column(
                              children: [
                                Text(
                                  rest.priceRange,
                                  style: AppTypography.headlineMd.copyWith(
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rest.priceLevel,
                                  style: AppTypography.labelSm.copyWith(color: AppColors.outline),
                                ),
                              ],
                            ),
                            Container(width: 1, height: 32, color: Colors.grey[200]),
                            Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.directions_car_outlined, color: AppColors.primary, size: 20),
                                    const SizedBox(width: 4),
                                    Text(
                                      rest.travelTime ?? '10 mins',
                                      style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rest.distance,
                                  style: AppTypography.labelSm.copyWith(color: AppColors.outline),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Location & Contact details card
                      Text(
                        'Location & Contact',
                        style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            // Address
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    rest.address,
                                    style: AppTypography.bodyMd.copyWith(height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            // Phone Number
                            Row(
                              children: [
                                const Icon(Icons.phone_outlined, color: AppColors.primary, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    rest.phoneNumber ?? 'Not Available',
                                    style: AppTypography.bodyMd,
                                  ),
                                ),
                                if (rest.phoneNumber != null)
                                  IconButton(
                                    icon: const Icon(Icons.call, color: Colors.teal),
                                    onPressed: () => _launchUrl('tel:${rest.phoneNumber!.replaceAll(' ', '')}'),
                                  ),
                              ],
                            ),
                            if (rest.website != null) ...[
                              const Divider(height: 24),
                              // Website
                              Row(
                                children: [
                                  const Icon(Icons.language_outlined, color: AppColors.primary, size: 22),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      rest.website!,
                                      style: AppTypography.bodyMd.copyWith(color: AppColors.secondary),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.open_in_new, color: AppColors.secondary),
                                    onPressed: () => _launchUrl(rest.website!),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Opening Hours card
                      Text(
                        'Opening Hours',
                        style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: rest.openingHours.map((hoursLine) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      hoursLine.split(': ').first,
                                      style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Text(
                                    hoursLine.contains(': ') ? hoursLine.split(': ').sublist(1).join(': ') : hoursLine,
                                    style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Navigate Action Button
                      ElevatedButton.icon(
                        onPressed: () => _launchDirections(rest.latitude, rest.longitude),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.navigation),
                        label: const Text(
                          'Navigate with Google Maps',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
