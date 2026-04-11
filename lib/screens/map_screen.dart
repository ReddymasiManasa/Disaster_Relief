import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/report_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  Set<Circle> heatCircles = {};
  LatLng currentLocation = const LatLng(12.9698, 77.7499);

  @override
  void initState() {
    super.initState();
    initMap();
  }

  Future<void> initMap() async {
    await requestPermission();
    await getUserLocation();
    loadHeatmap();
  }

  Future<void> requestPermission() async {
    LocationPermission permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      print("Location permission denied");
    }
  }

  Future<void> getUserLocation() async {
    try {
      Position pos = await Geolocator.getCurrentPosition();

      currentLocation = LatLng(pos.latitude, pos.longitude);

      setState(() {});

      // 🔥 MOVE CAMERA
      _mapController?.animateCamera(
        CameraUpdate.newLatLng(currentLocation),
      );

    } catch (e) {
      print("Location error: $e");
    }
  }

  Color getColor(int severity) {
    if (severity >= 4) return Colors.red;
    if (severity >= 3) return Colors.orange;
    return Colors.green;
  }

  void loadHeatmap() {
    Set<Circle> circles = {};

    for (var report in ReportService.reports) {
      circles.add(
        Circle(
          circleId: CircleId(report.hashCode.toString()),
          center: LatLng(report.latitude, report.longitude),
          radius: 200,
          fillColor: getColor(report.severity).withOpacity(0.5),
          strokeWidth: 0,
        ),
      );
    }

    setState(() {
      heatCircles = circles;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Danger Heatmap")),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: currentLocation,
          zoom: 14,
        ),
        circles: heatCircles,
        myLocationEnabled: true,
        onMapCreated: (controller) {
          _mapController = controller;
        },
      ),
    );
  }
}