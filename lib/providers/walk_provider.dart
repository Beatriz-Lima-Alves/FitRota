import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/walk_data.dart';
import '../services/storage_service.dart';
import '../services/export_service.dart';

class WalkProvider extends ChangeNotifier {
  bool _isTracking = false;
  bool _isPaused = false;
  
  WalkData? _currentWalk;
  List<WalkPoint> _currentPoints = [];
  StreamSubscription<Position>? _positionSubscription;
  
  DateTime? _startTime;
  Timer? _timer;
  Duration _duration = Duration.zero;
  double _distance = 0.0;
  double _averageSpeed = 0.0;
  int _calories = 0;
  
  List<WalkData> _walkHistory = [];
  
  final StorageService _storageService = StorageService();
  final ExportService _exportService = ExportService();

  // Getters
  bool get isTracking => _isTracking;
  bool get isPaused => _isPaused;
  WalkData? get currentWalk => _currentWalk;
  List<WalkPoint> get currentPoints => _currentPoints;
  Duration get duration => _duration;
  double get distance => _distance;
  double get averageSpeed => _averageSpeed;
  int get calories => _calories;
  List<WalkData> get walkHistory => _walkHistory;

  WalkProvider() {
    _loadWalkHistory();
  }

  Future<void> _loadWalkHistory() async {
    _walkHistory = await StorageService.getWalkHistory();
    notifyListeners();
  }

  Future<void> startTracking() async {
    if (_isTracking) return;

    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }

    _isTracking = true;
    _isPaused = false;
    _startTime = DateTime.now();
    _currentPoints.clear();
    _distance = 0.0;
    _averageSpeed = 0.0;
    _calories = 0;
    _duration = Duration.zero;

    // Configurar timer para atualizar duração
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isPaused && _startTime != null) {
        _duration = DateTime.now().difference(_startTime!);
        _calculateMetrics();
        notifyListeners();
      }
    });

    // Iniciar rastreamento GPS
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // Atualizar a cada 5 metros
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      if (!_isPaused) {
        _addPoint(position);
      }
    });

    notifyListeners();
  }

  void _addPoint(Position position) {
    final point = WalkPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      timestamp: DateTime.now(),
    );

    _currentPoints.add(point);
    
    if (_currentPoints.length > 1) {
      _calculateDistance();
    }
    
    notifyListeners();
  }

  void _calculateDistance() {
    _distance = 0.0;
    
    for (int i = 1; i < _currentPoints.length; i++) {
      final distance = Geolocator.distanceBetween(
        _currentPoints[i - 1].latitude,
        _currentPoints[i - 1].longitude,
        _currentPoints[i].latitude,
        _currentPoints[i].longitude,
      );
      _distance += distance;
    }
    
    _distance = _distance / 1000; // Converter para km
  }

  void _calculateMetrics() {
    if (_duration.inSeconds > 0) {
      // Calcular em km/h usando segundos
      double speedKmH = (_distance / _duration.inSeconds) * 3600; // km/h
      _averageSpeed = speedKmH;
      
      // Estimativa de calorias
      const double met = 3.8;
      const double weight = 70.0;
      _calories = (met * weight * (_duration.inSeconds / 3600)).round();
    } else {
      _averageSpeed = 0.0;
      _calories = 0;
    }
  }

  // void _calculateMetrics() {
  //   if (_duration.inSeconds > 0) {
  //     _averageSpeed = (_distance / _duration.inHours);
      
  //     // Estimativa de calorias (baseada em pessoa de 70kg caminhando)
  //     // Fórmula aproximada: MET * peso * tempo_em_horas
  //     const double met = 3.8; // MET para caminhada moderada
  //     const double weight = 70.0; // Peso padrão em kg
  //     _calories = (met * weight * _duration.inHours).round();
  //   }
  // }

  void pauseTracking() {
    _isPaused = true;
    notifyListeners();
  }

  void resumeTracking() {
    _isPaused = false;
    notifyListeners();
  }

  Future<WalkData> stopTracking() async {
    if (!_isTracking) throw Exception('Nenhuma caminhada em andamento');

    _isTracking = false;
    _isPaused = false;
    
    _timer?.cancel();
    _positionSubscription?.cancel();

    final endTime = DateTime.now();
    
    final walkData = WalkData(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      startTime: _startTime!,
      endTime: endTime,
      points: List.from(_currentPoints),
      distance: _distance,
      averageSpeed: _averageSpeed,
      calories: _calories,
      duration: _duration,
    );

    // Salvar no histórico
    await StorageService.saveWalk(walkData);
    _walkHistory.insert(0, walkData);
    
    _currentWalk = walkData;
    
    // Resetar estado atual
    _currentPoints.clear();
    _startTime = null;
    _duration = Duration.zero;
    _distance = 0.0;
    _averageSpeed = 0.0;
    _calories = 0;

    notifyListeners();
    return walkData;
  }

  Future<void> exportWalk(WalkData walk, String format) async {
    await _exportService.exportWalk(walk, format);
  }

  Future<void> deleteWalk(String walkId) async {
    await StorageService.deleteWalk(walkId);
    _walkHistory.removeWhere((walk) => walk.id == walkId);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }
}