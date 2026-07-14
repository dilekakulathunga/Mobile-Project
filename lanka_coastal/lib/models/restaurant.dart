class Restaurant {
  final String id;
  final String name;
  final String cuisine;
  final double rating;
  final String distance;
  final String priceRange;
  final String priceLevel;
  final bool isOpen;
  final String statusText;
  final String imageUrl;
  final double latitude;
  final double longitude;

  // New Fields for Google Places Integration
  final int userRatingsTotal;
  final String address;
  final String? phoneNumber;
  final String? website;
  final List<String> openingHours;
  final List<String> galleryPhotos;
  final String? travelTime;

  Restaurant({
    required this.id,
    required this.name,
    required this.cuisine,
    required this.rating,
    required this.distance,
    required this.priceRange,
    required this.priceLevel,
    required this.isOpen,
    required this.statusText,
    required this.imageUrl,
    required this.latitude,
    required this.longitude,
    this.userRatingsTotal = 0,
    this.address = '',
    this.phoneNumber,
    this.website,
    this.openingHours = const [],
    this.galleryPhotos = const [],
    this.travelTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'cuisine': cuisine,
      'rating': rating,
      'distance': distance,
      'priceRange': priceRange,
      'priceLevel': priceLevel,
      'isOpen': isOpen,
      'statusText': statusText,
      'imageUrl': imageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'userRatingsTotal': userRatingsTotal,
      'address': address,
      'phoneNumber': phoneNumber,
      'website': website,
      'openingHours': openingHours,
      'galleryPhotos': galleryPhotos,
      'travelTime': travelTime,
    };
  }

  factory Restaurant.fromMap(Map<String, dynamic> map, String documentId) {
    return Restaurant(
      id: documentId,
      name: map['name'] ?? '',
      cuisine: map['cuisine'] ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      distance: map['distance'] ?? '',
      priceRange: map['priceRange'] ?? '',
      priceLevel: map['priceLevel'] ?? '',
      isOpen: map['isOpen'] ?? false,
      statusText: map['statusText'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      userRatingsTotal: map['userRatingsTotal'] as int? ?? 0,
      address: map['address'] ?? '',
      phoneNumber: map['phoneNumber'],
      website: map['website'],
      openingHours: List<String>.from(map['openingHours'] ?? []),
      galleryPhotos: List<String>.from(map['galleryPhotos'] ?? []),
      travelTime: map['travelTime'],
    );
  }
}
