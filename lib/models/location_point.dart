import 'dart:convert';

class LocationPoint {
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double accuracy; // em metros
  final double speed; // em m/s

  LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.accuracy,
    required this.speed,
  });

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'accuracy': accuracy,
      'speed': speed,
    };
  }

  factory LocationPoint.fromMap(Map<String, dynamic> map) {
    return LocationPoint(
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      accuracy: map['accuracy']?.toDouble() ?? 0.0,
      speed: map['speed']?.toDouble() ?? 0.0,
    );
  }

  String toJson() => json.encode(toMap());
  factory LocationPoint.fromJson(String source) => LocationPoint.fromMap(json.decode(source));
}