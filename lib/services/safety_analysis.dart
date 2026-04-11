import 'package:geolocator/geolocator.dart';
import 'report_service.dart';

class SafetyAnalysis {

  static int calculateHeatRisk(Position position) {
    double totalRisk = 0;

    for (var report in ReportService.reports) {
      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        report.latitude,
        report.longitude,
      );

      if (distance < 1000) {
        double weight = (1000 - distance) / 1000;
        totalRisk += report.severity * weight;
      }
    }

    return totalRisk.toInt();
  }

  static String analyzeSafety(Position position) {
    int risk = 0;

    int hour = DateTime.now().hour;
    if (hour >= 20 || hour <= 5) {
      risk += 20;
    }

    int heatRisk = calculateHeatRisk(position);
    risk += heatRisk * 2;

    if (risk > 50) return "HIGH RISK 🚨";
    if (risk > 25) return "MEDIUM RISK ⚠️";
    return "SAFE ✅";
  }
}