import 'dart:convert';

class WalkPoint {
  final double latitude;
  final double longitude;
  final DateTime timestamp;

  WalkPoint({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  static WalkPoint fromMap(Map<String, dynamic> map) {
    return WalkPoint(
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
    );
  }

  String toJson() => json.encode(toMap());
  static WalkPoint fromJson(String source) => fromMap(json.decode(source));
}

class WalkData {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final List<WalkPoint> points;
  final double distance; // em km
  final double averageSpeed; // em km/h
  final int calories; // estimativa
  final Duration duration;

  WalkData({
    required this.id,
    required this.startTime,
    this.endTime,
    required this.points,
    required this.distance,
    required this.averageSpeed,
    required this.calories,
    required this.duration,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': startTime.millisecondsSinceEpoch,
      'endTime': endTime?.millisecondsSinceEpoch,
      'points': points.map((x) => x.toMap()).toList(),
      'distance': distance,
      'averageSpeed': averageSpeed,
      'calories': calories,
      'duration': duration.inMilliseconds,
    };
  }

  static WalkData fromMap(Map<String, dynamic> map) {
    return WalkData(
      id: map['id'] ?? '',
      startTime: DateTime.fromMillisecondsSinceEpoch(map['startTime']),
      endTime: map['endTime'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['endTime']) 
          : null,
      points: List<WalkPoint>.from(
        map['points']?.map((x) => WalkPoint.fromMap(x)) ?? [],
      ),
      distance: map['distance']?.toDouble() ?? 0.0,
      averageSpeed: map['averageSpeed']?.toDouble() ?? 0.0,
      calories: map['calories']?.toInt() ?? 0,
      duration: Duration(milliseconds: map['duration']),
    );
  }

  String toJson() => json.encode(toMap());
  static WalkData fromJson(String source) => fromMap(json.decode(source));
}