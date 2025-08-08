import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/walk_provider.dart';
import '../utils/format_utils.dart';

class TrackingWidget extends StatelessWidget {
  const TrackingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<WalkProvider>(
      builder: (context, walkProvider, child) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Status da caminhada
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    walkProvider.isTracking 
                        ? (walkProvider.isPaused ? Icons.pause : Icons.directions_walk)
                        : Icons.location_off,
                    size: 48,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    walkProvider.isTracking 
                        ? (walkProvider.isPaused ? 'Pausado' : 'Caminhando...')
                        : 'Pronto para começar',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Métricas da caminhada atual
            if (walkProvider.isTracking || walkProvider.duration.inSeconds > 0)
              _buildMetricsGrid(context, walkProvider),
            
            const SizedBox(height: 32),
            
            // Botões de controle
            _buildControlButtons(context, walkProvider),
          ],
        );
      },
    );
  }

  Widget _buildMetricsGrid(BuildContext context, WalkProvider walkProvider) {
    return GridView.count(
      shrinkWrap: true,
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildMetricCard(
          context,
          'Tempo',
          FormatUtils.formatDuration(walkProvider.duration),
          Icons.timer,
        ),
        _buildMetricCard(
          context,
          'Distância',
          '${walkProvider.distance.toStringAsFixed(2)} km',
          Icons.straighten,
        ),
        _buildMetricCard(
          context,
          'Velocidade',
          '${walkProvider.averageSpeed.toStringAsFixed(1)} km/h',
          Icons.speed,
        ),
        _buildMetricCard(
          context,
          'Calorias',
          '${walkProvider.calories} kcal',
          Icons.local_fire_department,
        ),
      ],
    );
  }

  Widget _buildMetricCard(BuildContext context, String title, String value, IconData icon) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButtons(BuildContext context, WalkProvider walkProvider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        if (walkProvider.isTracking) ...[
          // Botão pausar/retomar
          FloatingActionButton(
            onPressed: walkProvider.isPaused 
                ? walkProvider.resumeTracking 
                : walkProvider.pauseTracking,
            backgroundColor: Colors.orange,
            child: Icon(walkProvider.isPaused ? Icons.play_arrow : Icons.pause),
          ),
          // Botão parar
          FloatingActionButton(
            onPressed: () => _showStopDialog(context, walkProvider),
            backgroundColor: Colors.red,
            child: const Icon(Icons.stop),
          ),
        ] else
          // Botão iniciar
          FloatingActionButton.extended(
            onPressed: walkProvider.startTracking,
            backgroundColor: Theme.of(context).colorScheme.primary,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Iniciar Caminhada'),
          ),
      ],
    );
  }

  void _showStopDialog(BuildContext context, WalkProvider walkProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalizar Caminhada'),
        content: const Text('Deseja finalizar a caminhada atual?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                final walkData = await walkProvider.stopTracking();
                if (context.mounted) {
                  _showWalkSummary(context, walkData);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erro: $e')),
                  );
                }
              }
            },
            child: const Text('Finalizar'),
          ),
        ],
      ),
    );
  }

  void _showWalkSummary(BuildContext context, walkData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Caminhada Finalizada!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Duração: ${FormatUtils.formatDuration(walkData.duration)}'),
            Text('Distância: ${walkData.distance.toStringAsFixed(2)} km'),
            Text('Velocidade média: ${walkData.averageSpeed.toStringAsFixed(1)} km/h'),
            Text('Calorias queimadas: ${walkData.calories} kcal'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}