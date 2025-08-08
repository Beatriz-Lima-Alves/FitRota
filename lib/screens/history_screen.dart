import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import '../providers/route_provider.dart';
import '../models/route_data.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico de Rotas'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: _selectDate,
          ),
        ],
      ),
      body: Consumer<RouteProvider>(
        builder: (context, routeProvider, child) {
          final routesForDate = routeProvider.getRoutesByDate(_selectedDate);
          
          return Column(
            children: [
              // Filtro de data
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.blue.shade50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Data: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${routesForDate.length} rota(s)',
                      style: const TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              // Lista de rotas
              Expanded(
                child: routesForDate.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.route_outlined,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Nenhuma rota em ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: routesForDate.length,
                        itemBuilder: (context, index) {
                          final route = routesForDate[index];
                          return Card(
                            margin: const EdgeInsets.all(8),
                            child: ExpansionTile(
                              leading: CircleAvatar(
                                backgroundColor: route.isWalking ? Colors.green : Colors.blue,
                                child: Icon(
                                  route.isWalking ? Icons.directions_walk : Icons.directions_car,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                '${route.distance.toStringAsFixed(2)} km - ${_formatDuration(route.duration)}',
                              ),
                              subtitle: Text(
                                '${DateFormat('HH:mm').format(route.startTime)} - ${DateFormat('HH:mm').format(route.endTime)} • ${route.averageSpeed.toStringAsFixed(1)} km/h',
                              ),
                              children: [
                                _buildRouteDetails(route),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRouteDetails(RouteData route) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Mapa da rota
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                center: route.points.isNotEmpty
                    ? LatLng(route.points.first.latitude, route.points.first.longitude)
                    : LatLng(-23.5505, -46.6333),
                zoom: 14.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.fitrota',
                ),
                
                // Linha da rota
                if (route.points.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: route.points
                            .map((point) => LatLng(point.latitude, point.longitude))
                            .toList(),
                        strokeWidth: 3.0,
                        color: route.isWalking ? Colors.green : Colors.blue,
                      ),
                    ],
                  ),
                
                // Marcadores início e fim
                if (route.points.isNotEmpty)
                  MarkerLayer(
                    markers: [
                      // Início
                      Marker(
                        width: 30.0,
                        height: 30.0,
                        point: LatLng(
                          route.points.first.latitude,
                          route.points.first.longitude,
                        ),
                        builder: (ctx) => Container(
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      // Fim
                      Marker(
                        width: 30.0,
                        height: 30.0,
                        point: LatLng(
                          route.points.last.latitude,
                          route.points.last.longitude,
                        ),
                        builder: (ctx) => Container(
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.stop,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          
          // Estatísticas detalhadas
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildDetailStat('Distância', '${route.distance.toStringAsFixed(2)} km'),
              _buildDetailStat('Tempo', _formatDuration(route.duration)),
              _buildDetailStat('Vel. Média', '${route.averageSpeed.toStringAsFixed(1)} km/h'),
              _buildDetailStat('Calorias', '${route.calories}'),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Botões de ação
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: () => _exportRoute(route),
                icon: const Icon(Icons.download),
                label: const Text('Exportar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _deleteRoute(route.id),
                icon: const Icon(Icons.delete),
                label: const Text('Excluir'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  void _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    
    if (date != null) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  void _exportRoute(RouteData route) {
    // Implementar exportação CSV/JSON
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Funcionalidade de exportação em desenvolvimento')),
    );
  }

  void _deleteRoute(String routeId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Rota'),
        content: const Text('Tem certeza que deseja excluir esta rota?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Provider.of<RouteProvider>(context, listen: false).deleteRoute(routeId);
              Navigator.pop(context);
            },
            child: const Text('Excluir'),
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