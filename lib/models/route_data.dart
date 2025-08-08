import 'dart:convert';
import 'location_point.dart';

class RouteData {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final List<LocationPoint> points;
  final double distance; // em km
  final Duration duration;
  final int calories;
  final double averageSpeed; // em km/h
  final bool isWalking; // true = caminhando, false = carro

  RouteData({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.points,
    required this.distance,
    required this.duration,
    required this.calories,
    required this.averageSpeed,
    required this.isWalking,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': startTime.millisecondsSinceEpoch,
      'endTime': endTime.millisecondsSinceEpoch,
      'points': points.map((p) => p.toMap()).toList(),
      'distance': distance,
      'duration': duration.inSeconds,
      'calories': calories,
      'averageSpeed': averageSpeed,
      'isWalking': isWalking,
    };
  }

  factory RouteData.fromMap(Map<String, dynamic> map) {
    return RouteData(
      id: map['id'],
      startTime: DateTime.fromMillisecondsSinceEpoch(map['startTime']),
      endTime: DateTime.fromMillisecondsSinceEpoch(map['endTime']),
      points: List<LocationPoint>.from(
        map['points']?.map((p) => LocationPoint.fromMap(p)) ?? [],
      ),
      distance: map['distance']?.toDouble() ?? 0.0,
      duration: Duration(seconds: map['duration'] ?? 0),
      calories: map['calories'] ?? 0,
      averageSpeed: map['averageSpeed']?.toDouble() ?? 0.0,
      isWalking: map['isWalking'] ?? true,
    );
  }

  String toJson() => json.encode(toMap());
  factory RouteData.fromJson(String source) => RouteData.fromMap(json.decode(source));
}