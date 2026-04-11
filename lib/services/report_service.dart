import '../models/report.dart';

class ReportService {
  static List<Report> reports = [
    Report(latitude: 12.9698, longitude: 77.7499, severity: 5),
    Report(latitude: 12.9699, longitude: 77.7500, severity: 5),
    Report(latitude: 12.9700, longitude: 77.7501, severity: 4),
    Report(latitude: 12.9600, longitude: 77.7000, severity: 3),
  ];

  // 🔥 Add new report dynamically (used by SOS)
  static void addReport(double lat, double lng, int severity) {
    reports.add(
      Report(
        latitude: lat,
        longitude: lng,
        severity: severity,
      ),
    );
  }
}