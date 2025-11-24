import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class MapBottomSheet extends StatefulWidget {
  final Function(String, String, double, double) onCinemaSelected;

  const MapBottomSheet({super.key, required this.onCinemaSelected});

  @override
  State<MapBottomSheet> createState() => _MapBottomSheetState();
}

class _MapBottomSheetState extends State<MapBottomSheet> {
  LatLng? userLocation;
  List<Map<String, dynamic>> cinemas = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _initLocationAndFetchCinemas();
  }

  Future<void> _initLocationAndFetchCinemas() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => loading = false);
        return;
      }

      LocationPermission permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() => loading = false);
        return;
      }

      Position pos = await Geolocator.getCurrentPosition();
      userLocation = LatLng(pos.latitude, pos.longitude);

      await _fetchNearbyCinemas(userLocation!);
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> _fetchNearbyCinemas(LatLng location) async {
  
    final query =
        '[out:json];(node["amenity"="cinema"](around:10000,${location.latitude},${location.longitude});way["amenity"="cinema"](around:10000,${location.latitude},${location.longitude});relation["amenity"="cinema"](around:10000,${location.latitude},${location.longitude}););out center;';

    final url = Uri.parse('https://overpass-api.de/api/interpreter?data=$query');

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final elements = data["elements"] as List? ?? [];

        
        final parsed = <Map<String, dynamic>>[];
        for (final e in elements) {
          double? lat;
          double? lng;

          if (e.containsKey('lat') && e.containsKey('lon')) {
            lat = (e['lat'] as num).toDouble();
            lng = (e['lon'] as num).toDouble();
          } else if (e.containsKey('center')) {
            final center = e['center'];
            if (center != null && center['lat'] != null && center['lon'] != null) {
              lat = (center['lat'] as num).toDouble();
              lng = (center['lon'] as num).toDouble();
            }
          }

          if (lat == null || lng == null) continue; 

          parsed.add({
            'name': e['tags']?['name'] ?? 'Cinema (Unnamed)',
            'lat': lat,
            'lng': lng,
            'addr': e['tags']?['addr:street'] ?? e['tags']?['addr:housename'] ?? 'Alamat tidak diketahui',
          });
        }

       
        parsed.sort((a, b) {
          final d1 = Distance().as(LengthUnit.Meter, location, LatLng(a['lat'], a['lng']));
          final d2 = Distance().as(LengthUnit.Meter, location, LatLng(b['lat'], b['lng']));
          return d1.compareTo(d2);
        });

        cinemas = parsed.take(3).toList();
      } else {
      }
    } catch (e) {
    }

    if (!mounted) return;
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (userLocation == null) {
      return Container(
        color: const Color(0xFF1C1A29),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              "Lokasi tidak diizinkan. Aktifkan izin lokasi untuk melihat bioskop terdekat.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
      );
    }

    return Container(
      color: const Color(0xFF1C1A29),
      child: Column(
        children: [
         
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
        
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: userLocation!,
                initialZoom: 13.5,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: userLocation!,
                      width: 44,
                      height: 44,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    ...cinemas.map(
                      (c) => Marker(
                        point: LatLng(c["lat"], c["lng"]),
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.local_movies_rounded,
                          color: Color(0xFFA35C7A),
                          size: 28,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Bottom content
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            decoration: const BoxDecoration(
              color: Color(0xFF1C1A29),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Bioskop Terdekat",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                if (cinemas.isEmpty)
                  const Text(
                    "Tidak ditemukan bioskop di sekitar Anda.",
                    style: TextStyle(color: Colors.white70),
                  ),
                ...cinemas.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        widget.onCinemaSelected(c["name"], c["addr"], c["lat"], c["lng"]);
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C2939),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_movies,
                              color: Color(0xFFA35C7A),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c["name"],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    c["addr"],
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Color(0xFFA35C7A),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                "Pilih",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
