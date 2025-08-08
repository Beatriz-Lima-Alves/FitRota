import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/route_data.dart';
import '../models/walk_data.dart';

class StorageService {
  static const String _routeHistoryKey = 'route_history';
  static const String _walkHistoryKey = 'walk_history';

  // ======= MÉTODOS PARA WalkData =======
  
  // Salvar uma nova caminhada no histórico
  static Future<void> saveWalk(WalkData walkData) async {
    final prefs = await SharedPreferences.getInstance();
    final walkHistory = await getWalkHistory();
    
    // Adicionar no início da lista
    walkHistory.insert(0, walkData);
    
    // Converter para JSON e salvar
    final walkHistoryJson = walkHistory.map((walk) => walk.toJson()).toList();
    await prefs.setStringList(_walkHistoryKey, walkHistoryJson);
  }

  // Obter todo o histórico de caminhadas
  static Future<List<WalkData>> getWalkHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final walkHistoryJson = prefs.getStringList(_walkHistoryKey) ?? [];
    
    return walkHistoryJson.map((walkJson) => WalkData.fromJson(walkJson)).toList();
  }

  // Deletar uma caminhada específica pelo ID
  static Future<void> deleteWalk(String walkId) async {
    final prefs = await SharedPreferences.getInstance();
    final walkHistory = await getWalkHistory();
    
    // Remover a caminhada com o ID específico
    walkHistory.removeWhere((walk) => walk.id == walkId);
    
    // Salvar a lista atualizada
    final walkHistoryJson = walkHistory.map((walk) => walk.toJson()).toList();
    await prefs.setStringList(_walkHistoryKey, walkHistoryJson);
  }

  // ======= MÉTODOS PARA RouteData (MANTIDOS PARA COMPATIBILIDADE) =======

  // Salvar uma nova rota no histórico
  static Future<void> saveRoute(RouteData routeData) async {
    final prefs = await SharedPreferences.getInstance();
    final routeHistory = await getRouteHistory();
    
    // Adicionar no início da lista
    routeHistory.insert(0, routeData);
    
    // Converter para JSON e salvar
    final routeHistoryJson = routeHistory.map((route) => route.toJson()).toList();
    await prefs.setStringList(_routeHistoryKey, routeHistoryJson);
  }

  // Obter todo o histórico de rotas
  static Future<List<RouteData>> getRouteHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final routeHistoryJson = prefs.getStringList(_routeHistoryKey) ?? [];
    
    return routeHistoryJson.map((routeJson) => RouteData.fromJson(routeJson)).toList();
  }

  // Deletar uma rota específica pelo ID
  static Future<void> deleteRoute(String routeId) async {
    final prefs = await SharedPreferences.getInstance();
    final routeHistory = await getRouteHistory();
    
    // Remover a rota com o ID específico
    routeHistory.removeWhere((route) => route.id == routeId);
    
    // Salvar a lista atualizada
    final routeHistoryJson = routeHistory.map((route) => route.toJson()).toList();
    await prefs.setStringList(_routeHistoryKey, routeHistoryJson);
  }

  // Limpar todo o histórico de rotas
  static Future<void> clearAllRoutes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_routeHistoryKey);
    await prefs.remove(_walkHistoryKey);
  }

  // Obter rotas de uma data específica
  static Future<List<RouteData>> getRoutesByDate(DateTime date) async {
    final allRoutes = await getRouteHistory();
    
    return allRoutes.where((route) {
      return route.startTime.year == date.year &&
             route.startTime.month == date.month &&
             route.startTime.day == date.day;
    }).toList();
  }

  // Obter estatísticas gerais - COM CORREÇÃO NULL SAFETY
  static Future<Map<String, dynamic>> getGeneralStats() async {
    final allRoutes = await getRouteHistory();
    
    if (allRoutes.isEmpty) {
      return {
        'totalRoutes': 0,
        'totalDistance': 0.0,
        'totalDuration': Duration.zero,
        'totalCalories': 0,
        'walkingRoutes': 0,
        'carRoutes': 0,
      };
    }

    final walkingRoutes = allRoutes.where((r) => r.isWalking ?? true).length;
    final carRoutes = allRoutes.where((r) => !(r.isWalking ?? true)).length;
    
    return {
      'totalRoutes': allRoutes.length,
      'totalDistance': allRoutes.fold<double>(0.0, (sum, route) => sum + (route.distance ?? 0.0)),
      'totalDuration': allRoutes.fold<Duration>(Duration.zero, (sum, route) => sum + (route.duration ?? Duration.zero)),
      'totalCalories': allRoutes.fold<int>(0, (sum, route) => sum + (route.calories ?? 0)),
      'walkingRoutes': walkingRoutes,
      'carRoutes': carRoutes,
    };
  }
}
