import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../models/route_data.dart';
import '../models/location_point.dart';
import '../models/walk_data.dart';
import '../services/storage_service.dart';

class RouteProvider extends ChangeNotifier {
  bool _isTracking = false;
  bool _isPaused = false;
  StreamSubscription<Position>? _positionStream;
  
  List<LocationPoint> _currentRoute = [];
  DateTime? _routeStartTime;
  DateTime? _lastStopTime;
  Position? _lastPosition;
  
  // Estatísticas em tempo real
  double _totalDistance = 0.0;
  double _currentSpeed = 0.0;
  int _totalCalories = 0;
  Duration _totalDuration = Duration.zero;
  Timer? _durationTimer;
  
  // Histórico de rotas
  List<RouteData> _routeHistory = [];
  
  // Getters
  bool get isTracking => _isTracking;
  bool get isPaused => _isPaused;
  List<LocationPoint> get currentRoute => _currentRoute;
  DateTime? get routeStartTime => _routeStartTime;
  double get totalDistance => _totalDistance;
  double get currentSpeed => _currentSpeed;
  int get totalCalories => _totalCalories;
  Duration get totalDuration => _totalDuration;
  List<RouteData> get routeHistory => _routeHistory;
  
  double get averageSpeed {
    if (_totalDuration.inSeconds == 0) return 0.0;
    return (_totalDistance * 3600) / _totalDuration.inSeconds; // km/h
  }

  RouteProvider() {
    _loadRouteHistory();
  }

  Future<void> _loadRouteHistory() async {
    try {
      // Carregar WalkData e converter para RouteData
      final walkHistory = await StorageService.getWalkHistory();
      
      _routeHistory = walkHistory.map((walk) => RouteData(
        id: walk.id,
        startTime: walk.startTime,
        endTime: walk.endTime ?? walk.startTime.add(walk.duration ?? Duration.zero),
        points: _convertWalkPointsToLocationPoints(walk.points ?? []),
        distance: walk.distance ?? 0.0,
        duration: walk.duration ?? Duration.zero,
        calories: walk.calories ?? 0,
        averageSpeed: walk.averageSpeed ?? 0.0,
        isWalking: true, // WalkData sempre é caminhada
      )).toList();
      
      notifyListeners();
    } catch (e) {
      print('Erro ao carregar histórico: $e');
      _routeHistory = [];
      notifyListeners();
    }
  }

  Future<void> startTracking() async {
    try {
      if (!await _hasLocationPermission()) {
        print('Permissão de localização negada');
        return;
      }
      
      _isTracking = true;
      _isPaused = false;
      _routeStartTime = DateTime.now();
      _currentRoute.clear();
      _totalDistance = 0.0;
      _totalCalories = 0;
      _totalDuration = Duration.zero;
      _lastPosition = null;
      
      print('Iniciando rastreamento...');
      
      // Timer para duração
      _durationTimer = Timer.periodic(Duration(seconds: 1), (timer) {
        if (!_isPaused && _isTracking) {
          _totalDuration = Duration(seconds: _totalDuration.inSeconds + 1);
          notifyListeners();
        }
      });
      
      // Configurações de localização otimizadas
      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 3, // Atualizar após mover 3 metros
        timeLimit: Duration(minutes: 5), // Aumentar timeout para 5 minutos
      );
      
      _positionStream = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) {
          if (!_isPaused && _isTracking) {
            print('Nova posição: ${position.latitude}, ${position.longitude}');
            _addLocationPoint(position);
          }
        },
        onError: (error) {
          print('❌ Erro no stream de GPS: $error');
          if (error.toString().contains('TimeoutException')) {
            print('🔄 Tentando reconectar GPS em 3 segundos...');
            Future.delayed(Duration(seconds: 3), () {
              if (_isTracking && !_isPaused) {
                print('🔄 Reconectando stream GPS...');
                startTracking(); // Reiniciar stream
              }
            });
          }
        },
      );
      
      notifyListeners();
    } catch (e) {
      print('Erro ao iniciar rastreamento: $e');
      _isTracking = false;
      notifyListeners();
    }
  }

  void pauseTracking() {
    _isPaused = true;
    _lastStopTime = DateTime.now();
    print('Rastreamento pausado');
    notifyListeners();
  }

  void resumeTracking() {
    _isPaused = false;
    _lastStopTime = null;
    print('Rastreamento retomado');
    notifyListeners();
  }

  Future<void> stopTracking() async {
    try {
      _isTracking = false;
      _isPaused = false;
      
      _positionStream?.cancel();
      _durationTimer?.cancel();
      
      print('Parando rastreamento. Pontos coletados: ${_currentRoute.length}');
      
      if (_currentRoute.isNotEmpty && _routeStartTime != null) {
        // Criar dados da rota
        final routeData = RouteData(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          startTime: _routeStartTime!,
          endTime: DateTime.now(),
          points: List.from(_currentRoute),
          distance: _totalDistance,
          duration: _totalDuration,
          calories: _totalCalories,
          averageSpeed: averageSpeed,
          isWalking: _detectIsWalking(),
        );
        
        // Converter RouteData para WalkData e salvar
        final walkData = WalkData(
          id: routeData.id,
          startTime: routeData.startTime,
          endTime: routeData.endTime,
          points: _convertLocationPointsToWalkPoints(routeData.points),
          distance: routeData.distance,
          duration: routeData.duration,
          calories: routeData.calories,
          averageSpeed: routeData.averageSpeed,
        );
        
        // Salvar usando o método correto
        await StorageService.saveWalk(walkData);
        _routeHistory.insert(0, routeData);
        
        print('Rota salva com sucesso. ID: ${routeData.id}');
        print('Distância: ${routeData.distance}km, Duração: ${routeData.duration}');
      }
      
      // Reset
      _currentRoute.clear();
      _routeStartTime = null;
      _totalDistance = 0.0;
      _totalCalories = 0;
      _totalDuration = Duration.zero;
      _currentSpeed = 0.0;
      
      notifyListeners();
    } catch (e) {
      print('Erro ao parar rastreamento: $e');
    }
  }

  void _addLocationPoint(Position position) {
    try {
      print('\n🔍 === ANÁLISE DE MOVIMENTO ===');
      print('📍 Nova posição GPS: ${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}');
      print('📏 Precisão GPS: ${position.accuracy.toStringAsFixed(1)}m');
      print('⚡ Velocidade bruta: ${(position.speed * 3.6).toStringAsFixed(1)} km/h');
      print('\n🔍 === ANÁLISE DE MOVIMENTO ===');
      print('📍 Nova posição GPS: ${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}');
      print('📏 Precisão GPS: ${position.accuracy.toStringAsFixed(1)}m');
      print('⚡ Velocidade bruta: ${(position.speed * 3.6).toStringAsFixed(1)} km/h');
      
      // Filtrar pontos com baixa precisão
      if (position.accuracy > 30.0) {
        print('❌ DESCARTADO - Precisão muito baixa (${position.accuracy.toStringAsFixed(1)}m > 30m)');
        return;
      }
      
      // Calcular velocidade "limpa"
      double cleanSpeed = position.speed;
      if (cleanSpeed < 0.3) { // Menos de 0.3 m/s = praticamente parado
        print('🛑 Velocidade muito baixa detectada - considerando parado');
        cleanSpeed = 0.0;
      }
      print('⚡ Velocidade limpa: ${(cleanSpeed * 3.6).toStringAsFixed(1)} km/h');
      
      final point = LocationPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
        speed: cleanSpeed,
      );
      
      // Verificar se deve adicionar o ponto
      bool shouldAddPoint = true;
      if (_currentRoute.isNotEmpty) {
        final lastPoint = _currentRoute.last;
        final distance = Geolocator.distanceBetween(
          lastPoint.latitude,
          lastPoint.longitude,
          position.latitude,
          position.longitude,
        );
        
        print('📐 Distância do último ponto: ${distance.toStringAsFixed(1)}m');
        print('⏱️ Última posição: ${DateTime.now().difference(lastPoint.timestamp).inSeconds}s atrás');
        
        // Se moveu menos de 2 metros e velocidade é baixa
        if (distance < 2.0 && cleanSpeed < 0.5) {
          shouldAddPoint = false;
        }
      }
      
      if (shouldAddPoint) {
        _currentRoute.add(point);
        print('✅ PONTO ACEITO - Movimento válido detectado!');
        print('📊 Total de pontos: ${_currentRoute.length}');
        
        // Se é o primeiro ponto válido após filtros
        if (_currentRoute.length == 1) {
          print('🎯 PRIMEIRO PONTO - Iniciando registro de movimento');
        }
      }
      
      // Atualizar velocidade atual
      _currentSpeed = cleanSpeed * 3.6; // m/s para km/h
      
      // Calcular distância se não é o primeiro ponto
      if (_lastPosition != null && shouldAddPoint) {
        final distance = Geolocator.distanceBetween(
          _lastPosition!.latitude,
          _lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );
        
        print('📏 Distância calculada: ${distance.toStringAsFixed(1)}m');
        
        // Só adicionar distância se realmente se moveu
        if (distance > 1.0) {
          final distanceKm = distance / 1000;
          _totalDistance += distanceKm;
          print('✅ DISTÂNCIA ADICIONADA: +${distanceKm.toStringAsFixed(3)}km');
          print('📊 Distância total: ${_totalDistance.toStringAsFixed(3)}km');
        } else {
          print('⚠️ Distância muito pequena - não contabilizada');
        }
        
        // Calcular calorias aproximadas
        _totalCalories = (_totalDistance * 60).round(); // ~60 cal/km
      }
      
      if (shouldAddPoint) {
        _lastPosition = position;
        print('🔄 ESTADO: EM MOVIMENTO - Registrando pontos');
      } else {
        print('⏸️ ESTADO: PARADO/RUÍDO - Ignorando pontos');
      }
      
      print('=== FIM DA ANÁLISE ===\n');
      
      notifyListeners();
    } catch (e) {
      print('❌ Erro ao adicionar ponto de localização: $e');
    }
  }

  bool _detectIsWalking() {
    if (_currentRoute.isEmpty) return true;
    
    // Pegar apenas os últimos 20 pontos para análise
    final recentPoints = _currentRoute.length > 20 
        ? _currentRoute.sublist(_currentRoute.length - 20)
        : _currentRoute;
    
    // Calcular velocidades em km/h
    final speeds = recentPoints.map((p) => p.speed * 3.6).toList();
    
    // Filtrar velocidades muito baixas
    final validSpeeds = speeds.where((speed) => speed > 1.0).toList();
    
    if (validSpeeds.isEmpty) return true;
    
    final avgSpeed = validSpeeds.reduce((a, b) => a + b) / validSpeeds.length;
    final maxSpeed = validSpeeds.reduce((a, b) => a > b ? a : b);
    
    // Lógica: caminhando se velocidade média < 8 km/h E máxima < 15 km/h
    return avgSpeed < 8.0 && maxSpeed < 15.0;
  }

  Future<bool> _hasLocationPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.deniedForever) {
        return false;
      }
      
      bool hasPermission = permission == LocationPermission.always || 
                          permission == LocationPermission.whileInUse;
      
      print('Permissão de localização: $hasPermission');
      return hasPermission;
    } catch (e) {
      print('Erro ao verificar permissão: $e');
      return false;
    }
  }

  Future<void> deleteRoute(String routeId) async {
    try {
      await StorageService.deleteWalk(routeId);
      _routeHistory.removeWhere((route) => route.id == routeId);
      print('Rota deletada: $routeId');
      notifyListeners();
    } catch (e) {
      print('Erro ao deletar rota: $e');
    }
  }

  List<RouteData> getRoutesByDate(DateTime date) {
    return _routeHistory.where((route) {
      return route.startTime.year == date.year &&
             route.startTime.month == date.month &&
             route.startTime.day == date.day;
    }).toList();
  }

  // Conversões com proteção null
  List<LocationPoint> _convertWalkPointsToLocationPoints(List<WalkPoint> walkPoints) {
    return walkPoints.map((walkPoint) => LocationPoint(
      latitude: walkPoint.latitude ?? 0.0,
      longitude: walkPoint.longitude ?? 0.0,
      timestamp: walkPoint.timestamp ?? DateTime.now(),
      accuracy: 0.0, // WalkPoint não tem accuracy
      speed: 0.0, // WalkPoint não tem speed
    )).toList();
  }

  List<WalkPoint> _convertLocationPointsToWalkPoints(List<LocationPoint> locationPoints) {
    return locationPoints.map((locationPoint) => WalkPoint(
      latitude: locationPoint.latitude,
      longitude: locationPoint.longitude,
      timestamp: locationPoint.timestamp,
    )).toList();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _durationTimer?.cancel();
    super.dispose();
  }
}
