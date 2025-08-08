import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/walk_provider.dart';
import '../utils/format_utils.dart';

class StatsWidget extends StatelessWidget {
  const StatsWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<WalkProvider>(
      builder: (context, walkProvider, child) {
        final walkHistory = walkProvider.walkHistory;
        
        if (walkHistory.isEmpty) {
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
                  'Nenhuma caminhada registrada ainda',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Faça sua primeira caminhada para ver as estatísticas!',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        // Calcular estatísticas totais
        final totalDistance = walkHistory.fold<double>(
          0.0, 
          (sum, walk) => sum + walk.distance,
        );
        
        final totalDuration = walkHistory.fold<Duration>(
          Duration.zero,
          (sum, walk) => sum + walk.duration,
        );
        
        final totalCalories = walkHistory.fold<int>(
          0,
          (sum, walk) => sum + walk.calories,
        );
        
        final averageSpeed = walkHistory.isNotEmpty 
            ? walkHistory.fold<double>(0.0, (sum, walk) => sum + walk.averageSpeed) / walkHistory.length
            : 0.0;

        final longestWalk = walkHistory.reduce(
          (curr, next) => curr.distance > next.distance ? curr : next,
        );

        final fastestWalk = walkHistory.reduce(
          (curr, next) => curr.averageSpeed > next.averageSpeed ? curr : next,
        );

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estatísticas Gerais',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              // Cards de estatísticas gerais
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  _buildStatCard(
                    context,
                    'Total de Caminhadas',
                    walkHistory.length.toString(),
                    Icons.directions_walk,
                    Colors.blue,
                  ),
                  _buildStatCard(
                    context,
                    'Distância Total',
                    '${totalDistance.toStringAsFixed(1)} km',
                    Icons.straighten,
                    Colors.green,
                  ),
                  _buildStatCard(
                    context,
                    'Tempo Total',
                    FormatUtils.formatDuration(totalDuration),
                    Icons.timer,
                    Colors.orange,
                  ),
                  _buildStatCard(
                    context,
                    'Calorias Totais',
                    '$totalCalories kcal',
                    Icons.local_fire_department,
                    Colors.red,
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // Médias e recordes
              Text(
                'Médias e Recordes',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              _buildRecordCard(
                context,
                'Velocidade Média Geral',
                '${averageSpeed.toStringAsFixed(1)} km/h',
                Icons.speed,
              ),
              
              const SizedBox(height: 12),
              
              _buildRecordCard(
                context,
                'Maior Distância',
                '${longestWalk.distance.toStringAsFixed(2)} km - ${FormatUtils.formatDate(longestWalk.startTime)}',
                Icons.emoji_events,
              ),
              
              const SizedBox(height: 12),
              
              _buildRecordCard(
                context,
                'Maior Velocidade',
                '${fastestWalk.averageSpeed.toStringAsFixed(1)} km/h - ${FormatUtils.formatDate(fastestWalk.startTime)}',
                Icons.flash_on,
              ),
              
              const SizedBox(height: 24),
              
              // Caminhada atual (se houver)
              if (walkProvider.isTracking) ...[
                Text(
                  'Caminhada Atual',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              walkProvider.isPaused ? Icons.pause : Icons.directions_walk,
                              color: walkProvider.isPaused ? Colors.orange : Colors.green,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              walkProvider.isPaused ? 'Pausado' : 'Em andamento',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildCurrentStat(
                              context,
                              'Tempo',
                              FormatUtils.formatDuration(walkProvider.duration),
                            ),
                            _buildCurrentStat(
                              context,
                              'Distância',
                              '${walkProvider.distance.toStringAsFixed(2)} km',
                            ),
                            _buildCurrentStat(
                              context,
                              'Velocidade',
                              '${walkProvider.averageSpeed.toStringAsFixed(1)} km/h',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Colors.amber),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }

  Widget _buildCurrentStat(
    BuildContext context,
    String title,
    String value,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}