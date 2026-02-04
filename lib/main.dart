import 'dart:async'; // Required for Timer
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:telephony/telephony.dart';

void main() {
  runApp(const MyApp());
}

class NGO {
  final String name;
  final String phoneNumber;
  final double latitude;
  final double longitude;

  NGO({required this.name, required this.phoneNumber, required this.latitude, required this.longitude});
}

// Map disaster types to specific NGO datasets
Map<String, List<NGO>> disasterNGOs = {
  'Tsunami': [
    NGO(
      name: 'Coastal Rescue Team',
      phoneNumber: '+917483439345',
      latitude: 13.0827,
      longitude: 80.2707,
    ),
    NGO(
      name: 'Tsunami Emergency Services',
      phoneNumber: '+918121297649',
      latitude: 13.0845,
      longitude: 80.2708,
    ),
  ],
  'Earthquake': [
    NGO(
      name: 'Urban Search and Rescue',
      phoneNumber: '+918904684152',
      latitude: 13.0827,
      longitude: 80.2707,
    ),
    NGO(
      name: 'Structural Assessment Team',
      phoneNumber: '+919352722341',
      latitude: 13.0812,
      longitude: 80.2707,
    ),
  ],
  'WildFire': [
    NGO(
      name: 'Fire Department',
      phoneNumber: '+918121297649',
      latitude: 13.0827,
      longitude: 80.2707,
    ),
    NGO(
      name: 'Forest Service',
      phoneNumber: '+917204910411',
      latitude: 13.0827,
      longitude: 80.2707,
    ),
  ],
  // Hospital/Medical Emergency Contacts
  'Medical': [
    NGO(
      name: 'City General Hospital (Main)',
      phoneNumber: '+91629768405',
      latitude: 12.9352,
      longitude: 77.6245,
    ),
    NGO(
      name: 'Suburban Trauma Center',
      phoneNumber: '+917483439345',
      latitude: 12.9716,
      longitude: 77.5946,
    ),
  ],
  // General Contacts
  'Other': [
    NGO(
      name: 'General Emergency Services',
      phoneNumber: '+918121297649',
      latitude: 13.0827,
      longitude: 80.2707,
    ),
  ],
};

NGO findNearestNGO(Position userLocation, List<NGO> ngoList) {
  double minDistance = double.infinity;
  late NGO nearestNGO;

  for (var ngo in ngoList) {
    double distance = Geolocator.distanceBetween(
      userLocation.latitude,
      userLocation.longitude,
      ngo.latitude,
      ngo.longitude,
    );
    if (distance < minDistance) {
      minDistance = distance;
      nearestNGO = ngo;
    }
  }
  return nearestNGO;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: EmergencyScreen(),
    );
  }
}

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  String? _selectedDisasterType;
  final List<String> _disasterTypes = [
    'Tsunami',
    'Earthquake',
    'WildFire',
    'Medical', // NEW Disaster Type
    'Other'
  ];

  Timer? _timer;
  bool _isSending = false;

  void _startSendingAlerts() {
    if (_isSending) return;
    _isSending = true;

    // Send the first alert immediately
    _sendAlert();

    // Set up a timer to send alerts every minute
    _timer = Timer.periodic(const Duration(minutes: 1), (Timer t) {
      _sendAlert();
    });
  }

  void _stopSendingAlerts() {
    if (_timer != null) {
      _timer!.cancel();
      _isSending = false;
      _sendSafetyAlert();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active emergency alert to stop.')),
      );
    }
  }

  Future<void> _sendSafetyAlert() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot send safety message: Location permission denied.')),
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      List<NGO> targetNGOs;
      if (_selectedDisasterType != null && disasterNGOs.containsKey(_selectedDisasterType)) {
        targetNGOs = disasterNGOs[_selectedDisasterType]!;
      } else {
        targetNGOs = disasterNGOs['Other']!;
      }

      NGO nearestNGO = findNearestNGO(position, targetNGOs);

      String message = 'The Emergency Alert has been CANCELLED. I am SAFE.';

      Telephony.instance.sendSms(
        to: nearestNGO.phoneNumber,
        message: message,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency alerts stopped and "I am safe" message sent.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('An error occurred while sending safety alert: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending safety alert: $e')),
      );
    }
  }

  Future<void> _sendAlert() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('Location permissions are denied');
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      print('User\'s Latitude: ${position.latitude}, Longitude: ${position.longitude}');

      List<NGO> targetNGOs;
      if (_selectedDisasterType != null && disasterNGOs.containsKey(_selectedDisasterType)) {
        targetNGOs = disasterNGOs[_selectedDisasterType]!;
      } else {
        targetNGOs = disasterNGOs['Other']!;
      }

      NGO nearestNGO = findNearestNGO(position, targetNGOs);
      print('Found nearest NGO: ${nearestNGO.name} at Lat: ${nearestNGO.latitude}, Lng: ${nearestNGO.longitude}');

      // --------------------------------------------------------------------------------
      // MODIFIED: Custom message logic for 'Medical'
      String baseMessage;
      if (_selectedDisasterType == 'Medical') {
        baseMessage = 'Emergency! Urgent Medical assistance is needed. ';
      } else if (_selectedDisasterType != null) {
        baseMessage = 'Emergency! Disaster Type: $_selectedDisasterType. I need help. ';
      } else {
        baseMessage = 'Emergency! I need help. ';
      }

      String locationMessage = 'My current location is: ' +
          'Latitude: ${position.latitude}, Longitude: ${position.longitude}.';

      String finalMessage = baseMessage + locationMessage;
      // --------------------------------------------------------------------------------

      Telephony.instance.sendSms(
        to: nearestNGO.phoneNumber,
        message: finalMessage,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Emergency alert sent!')),
      );

    } catch (e) {
      print('An error occurred: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending alert: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency SMS App'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DropdownButton<String>(
                hint: const Text('Select disaster type (optional)'),
                value: _selectedDisasterType,
                items: _disasterTypes.map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedDisasterType = newValue;
                  });
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _startSendingAlerts,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
                  textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                child: Text(_isSending ? 'Alert Active...' : 'Start Emergency Alert'),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _stopSendingAlerts,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
                  textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                child: const Text('Stop Alert'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}