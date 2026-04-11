import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import '../services/report_service.dart';
import 'location_picker_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int severity = 3;
  String description = "";
  File? image;
  TimeOfDay selectedTime = TimeOfDay.now();

  LatLng? selectedLocation;
  String locationText = "No location selected";

  // 📷 Pick Image
  Future<void> pickImage() async {
    final picked =
    await ImagePicker().pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        image = File(picked.path);
      });
    }
  }

  // 📍 Current location
  Future<void> useCurrentLocation() async {
    Position pos = await Geolocator.getCurrentPosition();

    setState(() {
      selectedLocation = LatLng(pos.latitude, pos.longitude);
      locationText = "Lat: ${pos.latitude}, Lng: ${pos.longitude}";
    });
  }

  // 🚨 Submit
  Future<void> submitReport() async {
    if (selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select location")),
      );
      return;
    }

    ReportService.addReport(
      selectedLocation!.latitude,
      selectedLocation!.longitude,
      severity,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Report Submitted 🚨")),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F3FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        title: const Text(
          "Report Unsafe Area",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // 📍 LOCATION
          const Text("📍 Select Location", style: TextStyle(fontSize: 16)),

          const SizedBox(height: 10),

          _buildButton("Pick from Map 🗺️", () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const LocationPickerScreen(),
              ),
            );

            if (result != null) {
              setState(() {
                selectedLocation = result;
                locationText =
                "Lat: ${result.latitude}, Lng: ${result.longitude}";
              });
            }
          }),

          const SizedBox(height: 10),

          _buildButton("Use Current Location 📍", useCurrentLocation),

          const SizedBox(height: 10),

          Text(locationText, style: const TextStyle(color: Colors.grey)),

          const SizedBox(height: 20),

          // ⚠️ SLIDER
          const Text("⚠️ Danger Level", style: TextStyle(fontSize: 16)),

          Slider(
            value: severity.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            activeColor: Colors.deepPurple,
            onChanged: (val) {
              setState(() => severity = val.toInt());
            },
          ),

          const SizedBox(height: 20),

          // 📝 DESCRIPTION
          const Text("📝 Description", style: TextStyle(fontSize: 16)),

          TextField(
            onChanged: (val) => description = val,
            decoration: InputDecoration(
              hintText: "Describe what felt unsafe...",
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // 🕒 TIME
          const Text("🕒 Time", style: TextStyle(fontSize: 16)),

          const SizedBox(height: 10),

          _buildButton(selectedTime.format(context), () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: selectedTime,
            );
            if (picked != null) {
              setState(() => selectedTime = picked);
            }
          }),

          const SizedBox(height: 20),

          // 📷 IMAGE
          const Text("📷 Photo (Optional)", style: TextStyle(fontSize: 16)),

          const SizedBox(height: 10),

          _buildButton("Upload Photo", pickImage),

          if (image != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.file(image!, height: 150),
              ),
            ),

          const SizedBox(height: 30),

          // 🚨 SUBMIT BUTTON
          SizedBox(
            height: 55,
            child: ElevatedButton(
              onPressed: submitReport,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                "Submit Report 🚨",
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔥 COMMON BUTTON UI
  Widget _buildButton(String text, VoidCallback onTap) {
    return SizedBox(
      height: 50,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.deepPurple,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: Text(text),
      ),
    );
  }
}