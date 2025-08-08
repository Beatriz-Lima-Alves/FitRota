import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/location_point.dart';

class BackgroundService {
  static const String _currentRouteKey = 'current_background_route';
  static const String _routeStatsKey = 'current_route_stats';

  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    await service.configure(
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'fitrota_tracking',
        initialNotificationTitle: 'FitRota',
        initialNotificationContent: 'Rastreamento em background ativo',
        foregroundServiceNotificationId: 888,
      ),
    );
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (service is AndroidServiceInstance) {
        if (await service.isForegroundService()) {
          await _updateLocation(service);
        }
      } else {
        await _updateLocation(service);
      }
    });

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    service.on('pauseTracking').listen((event) {
      service.invoke('trackingPaused');
    });

    service.on('resumeTracking').listen((event) {
      service.invoke('trackingResumed');
    });
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  static Future<void> _updateLocation(ServiceInstance service) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Filtros de qualidade
      if (position.accuracy > 20.0) return;

      double cleanSpeed = position.speed;
      if (cleanSpeed < 0.3) cleanSpeed = 0.0;

      final point = LocationPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
        speed: cleanSpeed,
      );

      await _saveLocationPoint(point);
      await _updateStats(point);

      // Atualizar notificação
      if (service is AndroidServiceInstance) {
        final stats = await _getCurrentStats();
        await service.setForegroundNotificationInfo(
          title: "FitRota - Rastreando",
          content: "${stats['distance']} km • ${stats['duration']} • ${stats['speed']} km/h",
        );
      }

      // Notificar o app principal
      service.invoke('locationUpdate', {
        'latitude': point.latitude,
        'longitude': point.longitude,
        'speed': cleanSpeed * 3.6, // m/s para km/h
        'timestamp': point.timestamp.millisecondsSinceEpoch,
      });

    } catch (e) {
      print('Erro no background service: $e');
    }
  }

  static Future<void> _saveLocationPoint(LocationPoint point) async {
    final prefs = await SharedPreferences.getInstance();
    final currentRouteJson = prefs.getString(_currentRouteKey) ?? '[]';
    final currentRoute = (json.decode(currentRouteJson) as List)
        .map((p) => LocationPoint.fromMap(p))
        .toList();

    // Verificar se deve adicionar o ponto (filtro de distância)
    if (currentRoute.isNotEmpty) {
      final lastPoint = currentRoute.last;
      final distance = Geolocator.distanceBetween(
        lastPoint.latitude,
        lastPoint.longitude,
        point.latitude,
        point.longitude,
      );

      if (distance < 3.0 && point.speed < 0.5) {
        return; // Muito próximo e velocidade baixa = ruído
      }
    }

    currentRoute.add(point);
    
    // Manter apenas os últimos 10000 pontos para evitar overflow
    if (currentRoute.length > 10000) {
      currentRoute.removeRange(0, currentRoute.length - 10000);
    }

    final routeJson = json.encode(currentRoute.map((p) => p.toMap()).toList());
    await prefs.setString(_currentRouteKey, routeJson);
  }

  static Future<void> _updateStats(LocationPoint newPoint) async {
    final prefs = await SharedPreferences.getInstance();
    final statsJson = prefs.getString(_routeStatsKey) ?? '{}';
    final stats = json.decode(statsJson) as Map<String, dynamic>;

    final currentRouteJson = prefs.getString(_currentRouteKey) ?? '[]';
    final currentRoute = (json.decode(currentRouteJson) as List)
        .map((p) => LocationPoint.fromMap(p))
        .toList();

    // Calcular distância total
    double totalDistance = 0.0;
    for (int i = 1; i < currentRoute.length; i++) {
      final distance = Geolocator.distanceBetween(
        currentRoute[i-1].latitude,
        currentRoute[i-1].longitude,
        currentRoute[i].latitude,
        currentRoute[i].longitude,
      );
      if (distance > 2.0) { // Só contar movimento real
        totalDistance += distance;
      }
    }

    // Calcular duração
    final startTime = stats['startTime'] ?? DateTime.now().millisecondsSinceEpoch;
    final duration = DateTime.now().millisecondsSinceEpoch - startTime;

    // Calcular velocidade atual
    final currentSpeed = newPoint.speed * 3.6; // m/s para km/h

    // Calcular calorias
    final calories = (totalDistance / 1000 * 60).round();

    final updatedStats = {
      'startTime': startTime,
      'distance': (totalDistance / 1000).toStringAsFixed(2), // km
      'duration': _formatDuration(Duration(milliseconds: (int.parse(duration.toString())))),
      'speed': currentSpeed.toStringAsFixed(1),
      'calories': calories,
      'totalDistanceMeters': totalDistance,
      'durationMs': duration,
    };

    await prefs.setString(_routeStatsKey, json.encode(updatedStats));
  }

  static String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;
    
    if (hours > 0) {
      return '${hours}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes}:${seconds.toString().padLeft(2, '0')}';
    }
  }

  static Future<Map<String, dynamic>> _getCurrentStats() async {
    final prefs = await SharedPreferences.getInstance();
    final statsJson = prefs.getString(_routeStatsKey) ?? '{}';
    return json.decode(statsJson) as Map<String, dynamic>;
  }

  static Future<void> startBackgroundTracking() async {
    final service = FlutterBackgroundService();
    
    // Inicializar estatísticas
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_routeStatsKey, json.encode({
      'startTime': DateTime.now().millisecondsSinceEpoch,
      'distance': '0.00',
      'duration': '0:00',
      'speed': '0.0',
      'calories': 0,
      'totalDistanceMeters': 0.0,
      'durationMs': 0,
    }));
    
    // Limpar rota anterior
    await prefs.setString(_currentRouteKey, '[]');
    
    await service.startService();
  }

  static Future<void> stopBackgroundTracking() async {
    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }

  static Future<void> pauseBackgroundTracking() async {
    final service = FlutterBackgroundService();
    service.invoke('pauseTracking');
  }

  static Future<void> resumeBackgroundTracking() async {
    final service = FlutterBackgroundService();
    service.invoke('resumeTracking');
  }

  static Future<List<LocationPoint>> getCurrentRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final currentRouteJson = prefs.getString(_currentRouteKey) ?? '[]';
    return (json.decode(currentRouteJson) as List)
        .map((p) => LocationPoint.fromMap(p))
        .toList();
  }

  static Future<Map<String, dynamic>> getCurrentStats() async {
    return await _getCurrentStats();
  }

  static Future<void> clearCurrentRoute() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentRouteKey);
    await prefs.remove(_routeStatsKey);
  }
}