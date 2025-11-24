import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

class Cinema {
  final String name;
  final String address;
  final double lat;
  final double lng;
  final double distanceMeters;

  Cinema({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    required this.distanceMeters,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'lat': lat,
      'lng': lng,
    };
  }
}


double haversineDistance(double lat1, double lon1, double lat2, double lon2) {
  const R = 6371000; 
  final dLat = _deg2rad(lat2 - lat1);
  final dLon = _deg2rad(lon2 - lon1);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_deg2rad(lat1)) *
          cos(_deg2rad(lat2)) *
          sin(dLon / 2) *
          sin(dLon / 2);
  final c = 2 * atan2(sqrt(a), sqrt(1 - a));
  return R * c;
}

double _deg2rad(double deg) => deg * (pi / 180);

class CinemaService {
  
  static Future<Position> getCurrentPosition() async {
    return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
  }

  
  static Future<List<Cinema>> fetchNearbyCinemas({
    required double centerLat,
    required double centerLng,
    int radius = 50000, 
    int limit = 4,
  }) async {
   
    final query = '''
[out:json][timeout:25];
(
  node["amenity"="cinema"](around:$radius,$centerLat,$centerLng);
  way["amenity"="cinema"](around:$radius,$centerLat,$centerLng);
  relation["amenity"="cinema"](around:$radius,$centerLat,$centerLng);
);
out center;
''';

    final url = Uri.parse('https://overpass-api.de/api/interpreter');
    final resp = await http.post(url, body: {'data': query});

    if (resp.statusCode != 200) {
      throw Exception('Overpass request failed: ${resp.statusCode}');
    }

    final jsonBody = json.decode(resp.body) as Map<String, dynamic>;
    final elements = (jsonBody['elements'] as List<dynamic>? ) ?? [];

    final List<Cinema> cinemas = [];

    

    for (final el in elements) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(el);
      final tags = (map['tags'] ?? {}) as Map<String, dynamic>;
      final name = (tags['name'] ?? 'Unknown Cinema') as String;
      
      

      double? lat;
      double? lon;

      if (map['type'] == 'node' && map['lat'] != null && map['lon'] != null) {
        lat = (map['lat'] as num).toDouble();
        lon = (map['lon'] as num).toDouble();
      } else if (map['center'] != null) {
        final center = map['center'] as Map<String, dynamic>;
        lat = (center['lat'] as num).toDouble();
        lon = (center['lon'] as num).toDouble();
      } else {
        continue; 
      }

      final distance = haversineDistance(centerLat, centerLng, lat, lon);

      final addressParts = <String>[];
      if (tags['addr:street'] != null) addressParts.add(tags['addr:street']);
      if (tags['addr:housenumber'] != null) addressParts.add(tags['addr:housenumber']);
      if (tags['addr:city'] != null) addressParts.add(tags['addr:city']);
      final address = addressParts.join(', ').isNotEmpty ? addressParts.join(', ') : (tags['addr:full'] ?? tags['operator'] ?? '');

      

      cinemas.add(Cinema(
        name: name,
        address: address.toString(),
        lat: lat,
        lng: lon,
        distanceMeters: distance,
      ));
    }

    cinemas.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    

    return cinemas.take(limit).toList();
  }
}
