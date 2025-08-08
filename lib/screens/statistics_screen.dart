import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/route_provider.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estatísticas'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Consumer<RouteProvider>(
        builder: (context, routeProvider, child) {
          final routeHistory = routeProvider.routeHistory;
          
          if (routeHistory.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Nenhuma rota registrada',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Registre sua primeira rota para ver as estatísticas',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          // Calcular estatísticas gerais
          final walkRoutes = routeHistory.where((r) => r.isWalking).toList();
          final carRoutes = routeHistory.where((r) => !r.isWalking).toList();
          
          final totalDistance = routeHistory.fold<double>(
            0.0, 
            (sum, route) => sum + route.distance,
          );
          
          final totalDuration = routeHistory.fold<Duration>(
            Duration.zero,
            (sum, route) => sum + route.duration,
          );
          
          final totalCalories = routeHistory.fold<int>(
            0,
            (sum, route) => sum + route.calories,
          );
          
          final averageSpeed = routeHistory.isNotEmpty
              ? routeHistory.fold<double>(0.0, (sum, route) => sum + route.averageSpeed) / routeHistory.length
              : 0.0;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Resumo geral
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Resumo Geral',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Total de Rotas',
                                '${routeHistory.length}',
                                Icons.route,
                                Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                'Distância Total',
                                '${totalDistance.toStringAsFixed(2)} km',
                                Icons.straighten,
                                Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Tempo Total',
                                _formatDuration(totalDuration),
                                Icons.schedule,
                                Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                'Calorias Total',
                                '$totalCalories cal',
                                Icons.local_fire_department,
                                Colors.red,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Separação por tipo
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Por Tipo de Movimento',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTypeCard(
                                'A Pé',
                                walkRoutes.length,
                                walkRoutes.fold(0.0, (sum, r) => sum + r.distance),
                                Icons.directions_walk,
                                Colors.green,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildTypeCard(
                                'De Carro',
                                carRoutes.length,
                                carRoutes.fold(0.0, (sum, r) => sum + r.distance),
                                Icons.directions_car,
                                Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Últimas rotas
                const Text(
                  'Últimas Rotas',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: routeHistory.length > 10 ? 10 : routeHistory.length,
                    itemBuilder: (context, index) {
                      final route = routeHistory[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: route.isWalking ? Colors.green : Colors.blue,
                            child: Icon(
                              route.isWalking ? Icons.directions_walk : Icons.directions_car,
                              color: Colors.white,
                            ),
                          ),
                          title: Text('${route.distance.toStringAsFixed(2)} km'),
                          subtitle: Text(
                            '${route.startTime.day}/${route.startTime.month} - ${_formatDuration(route.duration)}',
                          ),
                          trailing: Text('${route.averageSpeed.toStringAsFixed(1)} km/h'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeCard(String title, int count, double distance, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$count rotas',
            style: const TextStyle(color: Colors.grey),
          ),
          Text(
            '${distance.toStringAsFixed(1)} km',
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}min';
    } else {
      return '${minutes}min';
    }
  }
}