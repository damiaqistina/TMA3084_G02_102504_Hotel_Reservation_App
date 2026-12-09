import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class HotelPin {
  const HotelPin({
    required this.name,
    required this.rate,
    required this.position,
  });

  final String name;
  final int rate;
  final LatLng position;
}

class HotelMapPage extends StatefulWidget {
  const HotelMapPage({super.key, this.enableCloud = true});

  final bool enableCloud;

  @override
  State<HotelMapPage> createState() => _HotelMapPageState();
}

class _HotelMapPageState extends State<HotelMapPage> {
  final MapController _mapController = MapController();

  // FCSIT, UNIMAS coordinates from Lesson 10 slides
  static const LatLng _fcsit = LatLng(1.46829, 110.42905);

  List<HotelPin> _hotels = const [
    HotelPin(
      name: 'Roxy Hotel Aiman',
      rate: 150,
      position: LatLng(1.4648, 110.4285),
    ),
    HotelPin(
      name: 'Samarahan Inn',
      rate: 120,
      position: LatLng(1.4582, 110.4530),
    ),
  ];

  LatLng? _userPosition;
  String _statusMessage =
      'Map centered on FCSIT, UNIMAS. Tap "Locate me" for nearest hotel.';
  bool _isError = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    if (widget.enableCloud && Firebase.apps.isNotEmpty) {
      _loadHotelsFromFirestore();
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadHotelsFromFirestore() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('hotels')
          .get();
      if (snapshot.docs.isEmpty || !mounted) return;

      final loaded = snapshot.docs.map((doc) {
        final data = doc.data();
        return HotelPin(
          name: (data['name'] ?? 'Hotel').toString(),
          rate: (data['rate'] as num?)?.toInt() ?? 150,
          position: LatLng(
            (data['latitude'] as num?)?.toDouble() ?? 1.46829,
            (data['longitude'] as num?)?.toDouble() ?? 110.42905,
          ),
        );
      }).toList();

      setState(() => _hotels = loaded);
    } catch (_) {
      // Fallback to default local pins if offline
    }
  }

  String _nearestHotelSummary(LatLng userPos) {
    if (_hotels.isEmpty) return 'No hotels available.';
    HotelPin nearest = _hotels.first;
    double minMeters = Geolocator.distanceBetween(
      userPos.latitude,
      userPos.longitude,
      nearest.position.latitude,
      nearest.position.longitude,
    );

    for (final hotel in _hotels.skip(1)) {
      final dist = Geolocator.distanceBetween(
        userPos.latitude,
        userPos.longitude,
        hotel.position.latitude,
        hotel.position.longitude,
      );
      if (dist < minMeters) {
        minMeters = dist;
        nearest = hotel;
      }
    }

    final km = (minMeters / 1000).toStringAsFixed(2);
    return 'Nearest hotel: ${nearest.name} ($km km away)';
  }

  Future<void> _locateMe() async {
    setState(() {
      _locating = true;
      _isError = false;
      _statusMessage = 'Requesting location permission...';
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _isError = true;
          _statusMessage = 'Location services are disabled. Please enable GPS.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _isError = true;
          _statusMessage =
              'Location permission is off. Enable location access to use '
              'Locate me and find the nearest hotel.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final current = LatLng(pos.latitude, pos.longitude);
      final nearestMsg = _nearestHotelSummary(current);

      if (!mounted) return;
      setState(() {
        _userPosition = current;
        _locating = false;
        _isError = false;
        _statusMessage = nearestMsg;
      });
      _mapController.move(current, 15.0);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _isError = true;
        _statusMessage = 'Location permission denied or unavailable: $e';
      });
    }
  }

  String _distanceLabel(LatLng hotelPos) {
    if (_userPosition == null) return 'Tap "Locate me" for distance';
    final meters = Geolocator.distanceBetween(
      _userPosition!.latitude,
      _userPosition!.longitude,
      hotelPos.latitude,
      hotelPos.longitude,
    );
    return '${(meters / 1000).toStringAsFixed(2)} km away';
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      // FCSIT UNIMAS center marker
      Marker(
        point: _fcsit,
        width: 130,
        height: 64,
        rotate: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'FCSIT, UNIMAS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Icon(Icons.school, color: Color(0xFF7C3AED), size: 30),
          ],
        ),
      ),
      // Hotel markers from Firestore
      ..._hotels.map(
        (hotel) => Marker(
          point: hotel.position,
          width: 150,
          height: 68,
          rotate: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEC4899),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${hotel.name} (RM ${hotel.rate})',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(
                Icons.location_pin,
                color: Color(0xFFDB2777),
                size: 32,
              ),
            ],
          ),
        ),
      ),
      // User live GPS marker
      if (_userPosition != null)
        Marker(
          point: _userPosition!,
          width: 110,
          height: 64,
          rotate: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0891B2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'You are here',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.my_location, color: Color(0xFF0891B2), size: 28),
            ],
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Hotel Map & GPS')),
      body: Column(
        children: [
          // Status / Nearest Hotel / Permission Denied Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: _isError ? const Color(0xFFFEE2E2) : const Color(0xFFECFEFF),
            child: Row(
              children: [
                Icon(
                  _isError ? Icons.location_off : Icons.gps_fixed,
                  color: _isError
                      ? Colors.red.shade700
                      : const Color(0xFF0891B2),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      color: _isError
                          ? Colors.red.shade800
                          : const Color(0xFF0E7490),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Map + Control Buttons with Tooltips
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: const MapOptions(
                    initialCenter: _fcsit,
                    initialZoom: 15.0,
                    minZoom: 10.0,
                    maxZoom: 20.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.hotel_reservation_app',
                    ),
                    MarkerLayer(rotate: true, markers: markers),
                  ],
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'fcsit_center',
                        tooltip: 'Center on FCSIT, UNIMAS',
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF7C3AED),
                        onPressed: () {
                          _mapController.rotate(0);
                          _mapController.move(_fcsit, 15.0);
                        },
                        child: const Icon(Icons.school),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'zoom_in',
                        tooltip: 'Zoom in',
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFFDB2777),
                        onPressed: () => _mapController.move(
                          _mapController.camera.center,
                          _mapController.camera.zoom + 1.0,
                        ),
                        child: const Icon(Icons.add),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'zoom_out',
                        tooltip: 'Zoom out',
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFFDB2777),
                        onPressed: () => _mapController.move(
                          _mapController.camera.center,
                          _mapController.camera.zoom - 1.0,
                        ),
                        child: const Icon(Icons.remove),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'rotate_map',
                        tooltip: 'Rotate 45° clockwise',
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFFDB2777),
                        onPressed: () => _mapController.rotate(
                          _mapController.camera.rotation + 45.0,
                        ),
                        child: const Icon(Icons.rotate_right),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: FloatingActionButton.extended(
                    heroTag: 'locate_me',
                    tooltip: 'Locate me and find nearest hotel',
                    onPressed: _locating ? null : _locateMe,
                    backgroundColor: const Color(0xFF0891B2),
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.my_location),
                    label: Text(_locating ? 'Locating...' : 'Locate me'),
                  ),
                ),
              ],
            ),
          ),
          // Hotel list cards
          Expanded(
            flex: 2,
            child: Container(
              color: const Color(0xFFFFFBEB),
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: _hotels.length,
                itemBuilder: (context, index) {
                  final hotel = _hotels[index];
                  return Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(
                        color: Color(0xFFF472B6),
                        width: 2,
                      ),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.hotel,
                        color: Color(0xFFEC4899),
                      ),
                      title: Text(
                        hotel.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFDB2777),
                        ),
                      ),
                      subtitle: Text(
                        'RM ${hotel.rate}/night • ${_distanceLabel(hotel.position)}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.center_focus_strong,
                          color: Color(0xFF0891B2),
                        ),
                        tooltip: 'Focus on ${hotel.name}',
                        onPressed: () =>
                            _mapController.move(hotel.position, 15.5),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
