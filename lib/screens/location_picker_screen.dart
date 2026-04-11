import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  LatLng? selectedLocation;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pick Location")),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(12.9698, 77.7499),
              zoom: 14,
            ),
            onTap: (latLng) {
              setState(() {
                selectedLocation = latLng;
              });
            },
            markers: selectedLocation == null
                ? {}
                : {
              Marker(
                markerId: const MarkerId("selected"),
                position: selectedLocation!,
              )
            },
          ),

          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: ElevatedButton(
              onPressed: selectedLocation == null
                  ? null
                  : () {
                Navigator.pop(context, selectedLocation);
              },
              child: const Text("Confirm Location"),
            ),
          )
        ],
      ),
    );
  }
}