import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../services/report_service.dart';
import 'map_screen.dart';
import 'report_screen.dart';

const platform = MethodChannel('sms_channel');

// ── Palette ────────────────────────────────────────────────────────────────
const _bg         = Color(0xFFFFFFFF);
const _surface    = Color(0xFFF3F4F6);
const _border     = Color(0xFFE5E7EB);
const _red        = Color(0xFFE53E3E);
const _redDark    = Color(0xFFC53030);
const _redDeep    = Color(0xFF991B1B);
const _redMuted   = Color(0xFF1C0E0E);
const _green      = Color(0xFF34D399);
const _greenMuted = Color(0xFF0B1F1C);
const _amber      = Color(0xFFF59E0B);
const _amberMuted = Color(0xFF1C160A);
const _blue       = Color(0xFF60A5FA);
const _blueMuted  = Color(0xFF0D1526);
const _teal       = Color(0xFF2DD4BF);
const _tealMuted  = Color(0xFF0B1F1C);
const _textPrimary   = Color(0xFF111827);
const _textSecondary = Color(0xFF374151);
const _textMuted     = Color(0xFF9CA3AF);

// ── Safe place model ───────────────────────────────────────────────────────
class SafePlace {
  final String name;
  final String phone;
  final double lat;
  final double lng;
  SafePlace(this.name, this.phone, this.lat, this.lng);
}

// ── Offline database ───────────────────────────────────────────────────────
List<SafePlace> policeStations = [
  SafePlace("Whitefield Police Station", "9036579302", 12.9698, 77.7499),
  SafePlace("Marathahalli Police Station", "9036579302", 12.9591, 77.6974),
  SafePlace("Indiranagar Police Station", "9036579302", 12.9784, 77.6408),
];

// ── Find nearest ───────────────────────────────────────────────────────────
SafePlace findNearest(Position pos) {
  double minDist = double.infinity;
  SafePlace nearest = policeStations[0];
  for (var p in policeStations) {
    double d = Geolocator.distanceBetween(
      pos.latitude, pos.longitude, p.lat, p.lng,
    );
    if (d < minDist) { minDist = d; nearest = p; }
  }
  return nearest;
}

class SafetyScreen extends StatefulWidget {
  const SafetyScreen({super.key});

  @override
  State<SafetyScreen> createState() => _SafetyScreenState();
}

class _SafetyScreenState extends State<SafetyScreen>
    with TickerProviderStateMixin {

  Timer? _timer;
  bool _isActive = false;

  // ── Pulse animation ───────────────────────────────────────────────────────
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // ── Send SMS ──────────────────────────────────────────────────────────────
  Future<void> sendSMS(String phone, String message) async {
    try {
      await platform.invokeMethod('sendSMS', {'phone': phone, 'message': message});
    } catch (e) {
      debugPrint("SMS ERROR: $e");
    }
  }

  // ── Send location to web dashboard ────────────────────────────────────────
  Future<void> sendLocationToDashboard(Position pos) async {
    try {
      await http.post(
        Uri.parse("http://10.42.18.106:5000/sos"), // ← DHANYASHRE's laptop IP
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "lat": pos.latitude,
          "lng": pos.longitude,
          "sosActive": _isActive,
        }),
      );
    } catch (e) {
      debugPrint("Dashboard sync error: $e");
    }
  }

  // ── Start SOS ─────────────────────────────────────────────────────────────
  void startSOS() async {
    if (_isActive) return;
    await Geolocator.requestPermission();
    _isActive = true;
    _pulseController.repeat(reverse: true);
    setState(() {});
    await sendAlert();
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (!_isActive) { timer.cancel(); return; }
      sendAlert();
    });
  }

  // ── Stop SOS ──────────────────────────────────────────────────────────────
  void stopSOS() async {
    _timer?.cancel();
    _isActive = false;
    _pulseController.stop();
    _pulseController.reset();
    setState(() {});
    Position pos = await Geolocator.getCurrentPosition();
    SafePlace nearest = findNearest(pos);
    await sendSMS(nearest.phone, "SAFE NOW");
    if (!mounted) return;
    _showSnack("Safety mode stopped ✅");
  }

  // ── Send alert ────────────────────────────────────────────────────────────
  Future<void> sendAlert() async {
    try {
      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      SafePlace nearest = findNearest(pos);

      await sendLocationToDashboard(pos); // ← syncs GPS to dashboard

      String message = "🚨 EMERGENCY!\nLat:${pos.latitude}, Lng:${pos.longitude}";
      await sendSMS(nearest.phone, message);
      ReportService.addReport(pos.latitude, pos.longitude, 5);

      if (mounted) _showSnack("Alert sent to ${nearest.name}");
    } catch (e) {
      debugPrint("ERROR: $e");
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontFamily: 'Sora')),
        backgroundColor: _surface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: _border),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    Geolocator.requestPermission();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(),
              const SizedBox(height: 20),
              _buildStatusCard(),
              const SizedBox(height: 28),
              _buildSOSButton(),
              const SizedBox(height: 28),
              _sectionLabel("Quick actions"),
              const SizedBox(height: 12),
              Expanded(child: _buildGrid()),
            ],
          ),
        ),
      ),
    );
  }

  // ── Top bar ───────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: _textPrimary,
              letterSpacing: -0.3,
            ),
            children: [
              TextSpan(text: "Safe"),
              TextSpan(text: "Her", style: TextStyle(color: _red)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
          ),
          child: const Text(
            "Bengaluru",
            style: TextStyle(
              fontFamily: 'DM Mono',
              fontSize: 11,
              color: _textMuted,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  // ── Status card ───────────────────────────────────────────────────────────
  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border, width: 0.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "STATUS",
                style: TextStyle(
                  fontFamily: 'DM Mono',
                  fontSize: 11,
                  color: _textMuted,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isActive ? "SOS ACTIVE" : "YOU ARE SAFE",
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: _isActive ? _red : _green,
                ),
              ),
            ],
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _isActive ? _redMuted : _greenMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: (_isActive ? _red : _green).withOpacity(0.4),
                width: 0.5,
              ),
            ),
            child: Icon(
              _isActive ? Icons.warning_rounded : Icons.verified_user_rounded,
              color: _isActive ? _red : _green,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // ── SOS / Help button ─────────────────────────────────────────────────────
  Widget _buildSOSButton() {
    return Column(
      children: [
        Center(
          child: AnimatedBuilder(
            animation: _pulseAnim,
            builder: (context, child) {
              return Transform.scale(
                scale: _isActive ? _pulseAnim.value : 1.0,
                child: child,
              );
            },
            child: _SOSRings(isActive: _isActive, onTap: startSOS),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: stopSOS,
            style: TextButton.styleFrom(
              foregroundColor: _textMuted,
              overlayColor: Colors.white10,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
            child: const Text(
              "SAFE / STOP",
              style: TextStyle(
                fontFamily: 'DM Mono',
                fontSize: 12,
                letterSpacing: 1.2,
                color: _textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Quick-action grid ─────────────────────────────────────────────────────
  Widget _buildGrid() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.1,
      children: [
        _ActionCard(
          icon: Icons.security_rounded,
          iconColor: _red,
          iconBg: _redMuted,
          label: "Check Safety",
          onTap: () => _showSnack(_isActive ? "SOS Active!" : "You are safe ✅"),
        ),
        _ActionCard(
          icon: Icons.navigation_rounded,
          iconColor: _teal,
          iconBg: _tealMuted,
          label: "Danger Map",
          onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const MapScreen()),
          ),
        ),
        _ActionCard(
          icon: Icons.warning_amber_rounded,
          iconColor: _amber,
          iconBg: _amberMuted,
          label: "Report",
          onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ReportScreen()),
          ),
        ),
        _ActionCard(
          icon: Icons.show_chart_rounded,
          iconColor: _blue,
          iconBg: _blueMuted,
          label: "Insights",
          onTap: () {},
        ),
      ],
    );
  }

  // ── Section label ─────────────────────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontFamily: 'DM Mono',
        fontSize: 11,
        color: _textMuted,
        letterSpacing: 0.8,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  SOS Rings widget
// ══════════════════════════════════════════════════════════════════════════════
class _SOSRings extends StatelessWidget {
  final bool isActive;
  final VoidCallback onTap;

  const _SOSRings({required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 148,
        height: 148,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: _red.withOpacity(isActive ? 0.55 : 0.25),
            width: 1.5,
          ),
        ),
        child: Center(
          child: Container(
            width: 124,
            height: 124,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _red.withOpacity(isActive ? 0.75 : 0.45),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isActive
                        ? [const Color(0xFF7F1D1D), _redDeep]
                        : [_redDark, _red],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isActive ? "ACTIVE" : "Help",
                      style: const TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isActive ? "SENDING" : "TAP",
                      style: TextStyle(
                        fontFamily: 'DM Mono',
                        fontSize: 9,
                        color: Colors.white.withOpacity(0.5),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  Action card widget
// ══════════════════════════════════════════════════════════════════════════════
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border, width: 0.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: iconColor.withOpacity(0.25),
                  width: 0.5,
                ),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Sora',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}