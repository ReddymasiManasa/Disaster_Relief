class UserReport {
  final double latitude;
  final double longitude;
  final int severity;
  final String description;
  final DateTime time;
  final String? imagePath;

  UserReport({
    required this.latitude,
    required this.longitude,
    required this.severity,
    required this.description,
    required this.time,
    this.imagePath,
  });
}