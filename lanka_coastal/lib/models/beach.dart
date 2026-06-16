class Beach {
  final String id;
  final String name;
  final String district;
  final String province;
  final String description;
  final String longDescription;
  final double rating;
  final String distance;
  final int suitabilityScore;
  final List<String> tags;
  final String weatherTemp;
  final String sunriseTime;
  final String bestTime;
  final String imageUrl;
  final double latitude;
  final double longitude;
  
  // Suitability details
  final String surfingSuitability;
  final String snorkelingSuitability;
  final String safetySuitability;
  final String waveHeight;
  
  // Tide alert details (optional per beach)
  final String? tideAlert;

  Beach({
    required this.id,
    required this.name,
    required this.district,
    required this.province,
    required this.description,
    required this.longDescription,
    required this.rating,
    required this.distance,
    required this.suitabilityScore,
    required this.tags,
    required this.weatherTemp,
    required this.sunriseTime,
    required this.bestTime,
    required this.imageUrl,
    required this.latitude,
    required this.longitude,
    required this.surfingSuitability,
    required this.snorkelingSuitability,
    required this.safetySuitability,
    required this.waveHeight,
    this.tideAlert,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'district': district,
      'province': province,
      'description': description,
      'longDescription': longDescription,
      'rating': rating,
      'distance': distance,
      'suitabilityScore': suitabilityScore,
      'tags': tags,
      'weatherTemp': weatherTemp,
      'sunriseTime': sunriseTime,
      'bestTime': bestTime,
      'imageUrl': imageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'surfingSuitability': surfingSuitability,
      'snorkelingSuitability': snorkelingSuitability,
      'safetySuitability': safetySuitability,
      'waveHeight': waveHeight,
      'tideAlert': tideAlert,
    };
  }

  factory Beach.fromMap(Map<String, dynamic> map, String documentId) {
    return Beach(
      id: documentId,
      name: map['name'] ?? '',
      district: map['district'] ?? '',
      province: map['province'] ?? '',
      description: map['description'] ?? '',
      longDescription: map['longDescription'] ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      distance: map['distance'] ?? '',
      suitabilityScore: (map['suitabilityScore'] as num?)?.toInt() ?? 0,
      tags: List<String>.from(map['tags'] ?? []),
      weatherTemp: map['weatherTemp'] ?? '',
      sunriseTime: map['sunriseTime'] ?? '',
      bestTime: map['bestTime'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      surfingSuitability: map['surfingSuitability'] ?? '',
      snorkelingSuitability: map['snorkelingSuitability'] ?? '',
      safetySuitability: map['safetySuitability'] ?? '',
      waveHeight: map['waveHeight'] ?? '',
      tideAlert: map['tideAlert'],
    );
  }
}
