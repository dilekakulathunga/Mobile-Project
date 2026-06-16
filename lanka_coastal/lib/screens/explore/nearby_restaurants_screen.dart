import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../models/restaurant.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

class NearbyRestaurantsScreen extends StatefulWidget {
  const NearbyRestaurantsScreen({super.key});

  @override
  State<NearbyRestaurantsScreen> createState() => _NearbyRestaurantsScreenState();
}

class _NearbyRestaurantsScreenState extends State<NearbyRestaurantsScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    // Filter restaurants based on selection
    List<Restaurant> filteredRestaurants = appState.restaurants.where((rest) {
      if (_selectedFilter == 'Seafood') {
        return rest.cuisine.toLowerCase().contains('seafood');
      } else if (_selectedFilter == 'Vegan Friendly') {
        return rest.cuisine.toLowerCase().contains('healthy') || rest.name.contains('Cafe');
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Lanka Coastal Dining',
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subtitle description
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Text(
              'Discover the finest coastal dining experiences, from fresh seafood platters to authentic Sri Lankan curries.',
              style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Filters Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Row(
                      children: [
                        Icon(Icons.filter_alt_outlined, size: 14),
                        SizedBox(width: 4),
                        Text('All'),
                      ],
                    ),
                    selected: _selectedFilter == 'All',
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedFilter = 'All');
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Seafood'),
                    selected: _selectedFilter == 'Seafood',
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedFilter = 'Seafood');
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Vegan Friendly'),
                    selected: _selectedFilter == 'Vegan Friendly',
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedFilter = 'Vegan Friendly');
                    },
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Restaurants List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: filteredRestaurants.length,
              itemBuilder: (context, index) {
                final rest = filteredRestaurants[index];
                return _buildRestaurantCard(rest);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestaurantCard(Restaurant rest) {
    // Open/Close status colors
    final isCloseSoon = rest.statusText.contains('Closes');
    final statusBg = isCloseSoon ? const Color(0xFFFFEBEE) : const Color(0xFFE0F2F1);
    final statusColor = isCloseSoon ? Colors.red[800] : Colors.teal[800];

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Restaurant Image with Rating Overlay
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  child: Image.network(
                    rest.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[200]),
                  ),
                ),
                // Rating Overlay
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          rest.rating.toString(),
                          style: AppTypography.labelSm.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Restaurant Info Details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        rest.name,
                        style: AppTypography.headlineMd.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    
                    // Status Badge (Open Now / Closes in 30m)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        rest.statusText,
                        style: AppTypography.labelSm.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 4),
                
                Text(
                  rest.cuisine,
                  style: AppTypography.bodyMd.copyWith(color: AppColors.outline),
                ),
                
                const SizedBox(height: 12),
                
                // Details (Distance, Price)
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: AppColors.outline),
                    const SizedBox(width: 4),
                    Text(
                      rest.distance,
                      style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(width: 16),
                    const Icon(Icons.payments_outlined, size: 16, color: AppColors.outline),
                    const SizedBox(width: 4),
                    Text(
                      '${rest.priceRange} • ${rest.priceLevel}',
                      style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
                
                const SizedBox(height: 20),
                
                // Actions Buttons (Book a Table + Directions Navigation)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Simulating action: ${_getButtonLabel(rest.name)} at ${rest.name}...')),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        child: Text(_getButtonLabel(rest.name)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Calculating directions to ${rest.name}...')),
                        );
                      },
                      child: Container(
                        height: 48,
                        width: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.secondary, width: 2),
                        ),
                        child: const Icon(
                          Icons.navigation_outlined,
                          color: AppColors.secondary,
                        ),
                      ),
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

  String _getButtonLabel(String name) {
    if (name.contains('Grill')) return 'Book a Table';
    if (name.contains('Leaf')) return 'View Menu';
    return 'Order Now';
  }
}
