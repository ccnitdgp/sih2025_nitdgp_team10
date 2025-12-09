import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class NearbyHospitalsScreen extends StatefulWidget {
  const NearbyHospitalsScreen({super.key});

  @override
  State<NearbyHospitalsScreen> createState() => _NearbyHospitalsScreenState();
}

class _NearbyHospitalsScreenState extends State<NearbyHospitalsScreen> {
  LatLng? _currentLocation;
  List<Map<String, dynamic>> _hospitals = [];
  bool _isLoading = true;
  String? _error;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  /// 1. Get Permission & Current Location
  Future<void> _initializeLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        setState(() {
          _error = "Location services are disabled. Please enable them.";
          _isLoading = false;
        });
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(() {
            _error = "Location permissions are denied.";
            _isLoading = false;
          });
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        setState(() {
          _error = "Location permissions are permanently denied.";
          _isLoading = false;
        });
      }
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
        });
        _fetchHospitals();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = "Error getting location: $e";
          _isLoading = false;
        });
      }
    }
  }

  /// 2. Fetch Hospitals using Overpass API (OSM)
  Future<void> _fetchHospitals() async {
    if (_currentLocation == null) return;

    final lat = _currentLocation!.latitude;
    final lon = _currentLocation!.longitude;
    const radius = 15000; // 15km

    final query =
        """
      [out:json];
      (
        node["amenity"="hospital"](around:$radius,$lat,$lon);
        way["amenity"="hospital"](around:$radius,$lat,$lon);
        relation["amenity"="hospital"](around:$radius,$lat,$lon);
      );
      out center;
    """;

    final url = Uri.parse(
      'https://overpass-api.de/api/interpreter?data=${Uri.encodeComponent(query)}',
    );

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final elements = data['elements'] as List;

        final List<Map<String, dynamic>> parsedHospitals = elements.map((e) {
          final hLat = e['lat'] ?? e['center']['lat'];
          final hLon = e['lon'] ?? e['center']['lon'];
          final name = e['tags']?['name'] ?? 'Unknown Hospital';

          // Calculate distance in meters then convert to km
          final distanceMeters = Geolocator.distanceBetween(
            lat,
            lon,
            hLat,
            hLon,
          );

          return {
            'name': name,
            'lat': hLat,
            'lon': hLon,
            'distance': distanceMeters / 1000, // Store as KM
          };
        }).toList();

        // Sort by nearest
        parsedHospitals.sort((a, b) => a['distance'].compareTo(b['distance']));

        if (mounted) {
          setState(() {
            _hospitals = parsedHospitals;
            _isLoading = false;
          });

          // Optional: Move map to center once loaded
          // _mapController.move(_currentLocation!, 13.0);
        }
      } else {
        throw Exception('Failed to load hospitals from OSM');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = "Error fetching hospitals: $e";
          _isLoading = false;
        });
      }
    }
  }

  /// 3. Launch Google Maps for Directions
  Future<void> _launchMaps(double lat, double lon) async {
    final googleMapsUrl = Uri.parse(
      "https://www.google.com/maps/dir/?api=1&destination=$lat,$lon",
    );
    if (!await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Could not launch maps")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Loading State
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text("Nearby Hospitals")),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text("Locating nearby hospitals..."),
            ],
          ),
        ),
      );
    }

    // 2. Error State
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Nearby Hospitals"),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _initializeLocation();
              },
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.location_off, size: 48, color: Colors.grey),
                const SizedBox(height: 16),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _error = null;
                    });
                    _initializeLocation();
                  },
                  child: const Text("Retry"),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // 3. Main Split View
    return Scaffold(
      appBar: AppBar(
        title: const Text("Nearby Hospitals"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
                _error = null;
                _hospitals = [];
              });
              _initializeLocation();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // --- Top Half: Map ---
          Expanded(
            flex: 1, // Takes 50% space (or adjust flex ratio)
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation!,
                initialZoom: 13.0,
                // Keep markers readable
                minZoom: 5.0,
                maxZoom: 18.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.jeevanrakshak.app',
                ),
                MarkerLayer(
                  markers: [
                    // User Location (Blue)
                    Marker(
                      point: _currentLocation!,
                      width: 60,
                      height: 60,
                      child: const Column(
                        children: [
                          Icon(Icons.my_location, color: Colors.blue, size: 30),
                          Text(
                            "Me",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Hospitals (Red Pin)
                    ..._hospitals.map(
                      (h) => Marker(
                        point: LatLng(h['lat'], h['lon']),
                        width: 50,
                        height: 50,
                        child: GestureDetector(
                          onTap: () => _launchMaps(h['lat'], h['lon']),
                          child: const Icon(
                            Icons.location_on, // Beautiful Pin Icon
                            color: Colors.red,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // --- Bottom Half: Hospital List ---
          Expanded(
            flex: 1,
            child: Container(
              color: Colors.grey[50],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      "${_hospitals.length} Hospitals Nearby",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _hospitals.length,
                      itemBuilder: (context, index) {
                        final h = _hospitals[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.local_hospital,
                                color: Colors.red,
                              ),
                            ),
                            title: Text(
                              h['name'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              "${h['distance'].toStringAsFixed(1)} km away",
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            trailing: ElevatedButton.icon(
                              onPressed: () => _launchMaps(h['lat'], h['lon']),
                              icon: const Icon(Icons.directions, size: 16),
                              label: const Text("Go"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
