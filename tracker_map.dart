import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import 'package:firebase_database/firebase_database.dart';
import 'dart:async';

// FirebaseDatabase database = FirebaseDatabase.instance;
//
// DatabaseReference ref = FirebaseDatabase.instance.ref("currentLocation");
//
// // Get the Stream
// Stream<DatabaseEvent> stream = ref.onValue;
//
// // Subscribe to the stream!
// stream.listen((DatabaseEvent event) {
//   print('Event Type: ${event.type}'); // DatabaseEventType.value;
//   print('Snapshot: ${event.snapshot}'); // DataSnapshot
// });

class TrackerMapScreen extends StatefulWidget {
  const TrackerMapScreen({super.key});

  @override
  State<TrackerMapScreen> createState() => _TrackerMapScreenState();
}

class _TrackerMapScreenState extends State<TrackerMapScreen> {
  LatLng? _userLocation;
  final LatLng _defaultCenter =
  const LatLng(14.6091, 121.0223); // Example: Manila

  BitmapDescriptor? _petIcon;

  // get from database here
  List<Map<String, dynamic>> _petLocations = [
    {
      'name': 'Buddy',
      'breed': 'Golden Retriever',
      'sex': 'Male',
      'location': LatLng(14.6251, 121.0523),
    },
    {
      'name': 'Luna',
      'breed': 'Siberian Husky',
      'sex': 'Female',
      'location': LatLng(14.6135, 121.0359),
    },
    {
      'name': 'Max',
      'breed': 'Beagle',
      'sex': 'Male',
      'location': LatLng(14.6018, 121.0172),
    },
  ];

  GoogleMapController? _mapController;

  Timer? _reloadTimer; // 1. Add a variable to hold the timer

  // @override
  // void initState() {
  //   super.initState();
  //   _loadPetIcon();
  //   _determinePosition();
  //   _testFirebaseConnection();
  // }

  @override
  void initState() {
    super.initState();
    _loadPetIcon();
    _reloadData(); // 2. Run it once at the start

    // 3. Start a timer to run _reloadData every 10 seconds
    _reloadTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      print('--- Timer reloading data ---');
      _reloadData();
    });
  }

  // 4. IMPORTANT: Cancel the timer when the screen is closed!
  @override
  void dispose() {
    _reloadTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPetIcon() async {
    final icon = await BitmapDescriptor.fromAssetImage(
      const ImageConfiguration(size: Size(32, 32)),
      'assets/images/pin-point.png',
    );
    setState(() {
      _petIcon = icon;
    });
  }

  Future<void> _determinePosition() async {
    try {
      LocationPermission permission = await Geolocator.requestPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _userLocation = _defaultCenter;
        });
        print('Location permission denied');
        return;
      }
      Position position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _userLocation = LatLng(position.latitude, position.longitude);
      });
      print('User location: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _userLocation = _defaultCenter;
      });
      print('Error getting location: $e');
    }
  }

  // ADDED: New method for testing
  // 1. Change the function signature to return a Future and be 'async'
  Future<void> _testFirebaseConnection() async {
    // 2. Get references as before
    DatabaseReference testRef1 = FirebaseDatabase.instance.ref("gps/tracker1/");
    DatabaseReference testRef2 = FirebaseDatabase.instance.ref("gps/tracker2/");

    print('--- Testing Firebase Connection ---');

    // 3. Use a try/catch block to handle errors
    try {
      // 4. Use Future.wait to run both requests concurrently and wait for them
      final List<DataSnapshot> snapshots = await Future.wait([
        testRef1.get(),
        testRef2.get(),
      ]);

      // 5. Extract the data from the results
      final DataSnapshot snapshot1 = snapshots[0]; // Result from testRef1
      final DataSnapshot snapshot2 = snapshots[1]; // Result from testRef2

      // --- Process Tracker 1 ---
      if (!snapshot1.exists || snapshot1.value == null) {
        print('Firebase Test FAILED: No data found at tracker1');
        return; // Exit the function
      }
      final data1 = Map<String, dynamic>.from(snapshot1.value as Map);
      final double lat1 = (data1['latitude'] as num).toDouble();
      final double long1 = (data1['longitude'] as num).toDouble();
      print('Tracker 1 Data: $lat1, $long1');

      // --- Process Tracker 2 ---
      if (!snapshot2.exists || snapshot2.value == null) {
        print('Firebase Test FAILED: No data found at tracker2');
        return; // Exit the function
      }
      final data2 = Map<String, dynamic>.from(snapshot2.value as Map);
      final double lat2 = (data2['latitude'] as num).toDouble();
      final double long2 = (data2['longitude'] as num).toDouble();
      print('Tracker 2 Data: $lat2, $long2');


      // 6. NOW you can safely build your list.
      // IMPORTANT: This is the critical fix!
      setState(() {
        _petLocations = [
          {
            'name': 'Cat', // This will now be 'Cat' from Firebase
            'breed': 'Golden Retriever',
            'sex': 'Male',
            'location': LatLng(lat1, long1),
          },
          {
            'name': 'Aspin', // This will now be 'Aspin' from Firebase
            'breed': 'Siberian Husky',
            'sex': 'Female',
            'location': LatLng(lat2, long2),
          },
        ];
      });

      print('--- Firebase Test SUCCESS: _petLocations updated ---');

    } catch (error) {
      // This one block will catch errors from EITHER request
      print('Firebase Test ERROR: $error');
    }
  }


  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    // Auto-fit all pet markers
    if (_userLocation != null) {
      final allLatLngs = [
        _userLocation!,
      ];
      double minLat = allLatLngs.first.latitude;
      double maxLat = allLatLngs.first.latitude;
      double minLng = allLatLngs.first.longitude;
      double maxLng = allLatLngs.first.longitude;
      for (final latLng in allLatLngs) {
        if (latLng.latitude < minLat) minLat = latLng.latitude;
        if (latLng.latitude > maxLat) maxLat = latLng.latitude;
        if (latLng.longitude < minLng) minLng = latLng.longitude;
        if (latLng.longitude > maxLng) maxLng = latLng.longitude;
      }
      final bounds = LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      );
      Future.delayed(const Duration(milliseconds: 300), () {
        _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
      });
    }
  }

  Future<void> _reloadData() async {
    print('--- Reloading all data ---');

    // You can optionally show a loading indicator here

    try {
      // Wait for both functions to complete
      await Future.wait([
        _determinePosition(),
        _testFirebaseConnection(),
      ]);
      print('--- Data reload complete ---');
    } catch (e) {
      print('Error reloading data: $e');
    }

    // Hide loading indicator here
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left side - Map and Filters
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Stylish header
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.map, color: Colors.blue, size: 28),
                      const SizedBox(width: 8),
                      const Text(
                        'Pet Tracker Map',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const Spacer(), // Pushes the button to the end
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.blue),
                        tooltip: 'Refresh Data',
                        onPressed: _reloadData, // <-- Calls your new function
                      ),
                    ],
                  ),
                ),
                // Stylish filter bar
                Container(
                  padding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border:
                    Border.all(color: Colors.blueAccent.withOpacity(0.2)),
                  ),
                  child: _buildFilters(),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: _userLocation == null
                          ? const Center(child: CircularProgressIndicator())
                          : Builder(
                        builder: (context) {
                          final Set<Marker> userMarker = {
                            Marker(
                              markerId: const MarkerId('user_location'),
                              position: _userLocation!,
                              infoWindow: const InfoWindow(title: 'Admin'),
                              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
                              // icon: _petIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
                            ),
                            ..._petLocations.map(
                                  (pet) => Marker(
                                markerId: MarkerId(pet['name']),
                                position: pet['location'],
                                icon: _petIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
                                infoWindow: InfoWindow(
                                  title: pet['name'],
                                  snippet: 'Breed: ${pet['breed']} | Sex: ${pet['sex']}',
                                ),
                              ),
                            ),
                          };
                          return Stack(
                            children: [
                              GoogleMap(
                                onMapCreated: _onMapCreated,
                                initialCameraPosition: CameraPosition(
                                  target: _userLocation!,
                                  zoom: 12,
                                ),
                                markers: userMarker,
                              ),
                              Positioned(
                                top: 16,
                                right: 16,
                                child: FloatingActionButton(
                                  mini: true,
                                  backgroundColor: Colors.white,
                                  onPressed: () {
                                    if (!mounted) return;
                                    setState(() {});
                                    if (_mapController != null) {
                                      _mapController?.animateCamera(
                                        CameraUpdate.newLatLng(
                                            _userLocation!),
                                      );
                                    }
                                  },
                                  tooltip: 'Show My Location',
                                  child: const Icon(Icons.my_location,
                                      color: Colors.blue),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          // Right side - Tracked Pets List
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tracked Pets',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _buildTrackedPetsList(),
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

  Widget _buildFilters() {
    return Row(
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment<String>(
              value: 'All',
              label: Text('All'),
            ),
            ButtonSegment<String>(
              value: 'Active',
              label: Text('Active'),
            ),
            ButtonSegment<String>(
              value: 'Inactive',
              label: Text('Inactive'),
            ),
          ],
          selected: const {'All'}, // You can implement filter logic if needed
          onSelectionChanged: (Set<String> newSelection) {
            // Implement filter logic if needed
          },
        ),
        const SizedBox(width: 16),
        FilterChip(
          label: const Text('Show Offline'),
          selected: true,
          onSelected: (bool selected) {
            // Implement show/hide offline pets logic if needed
          },
        ),
      ],
    );
  }

  Widget _buildTrackedPetsList() {
    return const Text('No pets to display');
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'inactive':
        return Colors.grey;
      case 'lost':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getBatteryColor(int level) {
    if (level > 60) return Colors.green;
    if (level > 20) return Colors.orange;
    return Colors.red;
  }
}