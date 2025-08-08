import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../providers/route_provider.dart';

class RouteScreen extends StatefulWidget {
  const RouteScreen({Key? key}) : super(key: key);

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  final MapController _mapController = MapController();
  bool _mapInitialized = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FitRota - Rastreamento'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Consumer<RouteProvider>(
        builder: (context, routeProvider, child) {
          // Centralizar o mapa na posição atual quando houver pontos
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (routeProvider.currentRoute.isNotEmpty) {
              final currentPoint = routeProvider.currentRoute.last;
              final currentLatLng = LatLng(currentPoint.latitude, currentPoint.longitude);
              
              // Mover o mapa para a posição atual
              _mapController.move(currentLatLng, 16.0);
            }
          });

          return Column(
            children: [
              // Estatísticas em tempo real
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.blue.shade50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatColumn(
                      'Distância',
                      '${routeProvider.totalDistance.toStringAsFixed(2)} km',
                      Icons.straighten,
                    ),
                    _buildStatColumn(
                      'Tempo',
                      _formatDuration(routeProvider.totalDuration),
                      Icons.timer,
                    ),
                    _buildStatColumn(
                      'Velocidade',
                      '${routeProvider.currentSpeed.toStringAsFixed(1)} km/h',
                      Icons.speed,
                    ),
                    _buildStatColumn(
                      'Calorias',
                      '${routeProvider.totalCalories}',
                      Icons.local_fire_department,
                    ),
                    _buildStatColumn(
                      'Pontos GPS',
                      '${routeProvider.currentRoute.length}',
                      Icons.gps_fixed,
                    ),
                    _buildStatColumn(
                      'Status',
                      _getMovementStatus(routeProvider),
                      _getMovementIcon(routeProvider),
                    ),
                  ],
                ),
              ),

              // Mapa
              Expanded(
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    center: routeProvider.currentRoute.isNotEmpty
                        ? LatLng(
                            routeProvider.currentRoute.last.latitude,
                            routeProvider.currentRoute.last.longitude,
                          )
                        : LatLng(-23.5505, -46.6333), // São Paulo como padrão
                    zoom: 16.0,
                    onMapReady: () {
                      _mapInitialized = true;
                      // Se já tem localização, centralizar imediatamente
                      if (routeProvider.currentRoute.isNotEmpty) {
                        final currentPoint = routeProvider.currentRoute.last;
                        _mapController.move(
                          LatLng(currentPoint.latitude, currentPoint.longitude),
                          16.0
                        );
                      }
                    },
                  ),
                  children: [
                    // ⚡ CORREÇÃO CRÍTICA: TileLayer para versão 4.x
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.fitrota.app', // ← OBRIGATÓRIO
                      maxZoom: 19,
                      additionalOptions: const {
                        'attribution': '© OpenStreetMap contributors',
                      },
                    ),
                    
                    // Linha da rota
                    if (routeProvider.currentRoute.length > 1)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: routeProvider.currentRoute
                                .map((point) => LatLng(point.latitude, point.longitude))
                                .toList(),
                            strokeWidth: 4.0,
                            color: Colors.blue,
                          ),
                        ],
                      ),
                    
                    // Marcador da posição atual
                    if (routeProvider.currentRoute.isNotEmpty)
                      MarkerLayer(
                        markers: [
                          Marker(
                            width: 20.0,
                            height: 20.0,
                            point: LatLng(
                              routeProvider.currentRoute.last.latitude,
                              routeProvider.currentRoute.last.longitude,
                            ),
                            builder: (ctx) => Container(
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // Botão para centralizar no usuário
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Botão de centralizar
                    if (routeProvider.currentRoute.isNotEmpty)
                      FloatingActionButton.small(
                        onPressed: () {
                          final currentPoint = routeProvider.currentRoute.last;
                          _mapController.move(
                            LatLng(currentPoint.latitude, currentPoint.longitude),
                            16.0
                          );
                        },
                        backgroundColor: Colors.blue,
                        child: const Icon(Icons.my_location, color: Colors.white),
                        tooltip: 'Centralizar na minha localização',
                      )
                    else
                      const SizedBox(width: 56), // Espaço vazio quando não há localização
                    
                    // Status de rastreamento
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: routeProvider.isTracking 
                            ? (routeProvider.isPaused ? Colors.orange : Colors.green)
                            : Colors.grey,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            routeProvider.isTracking
                                ? (routeProvider.isPaused ? Icons.pause : Icons.gps_fixed)
                                : Icons.gps_off,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            routeProvider.isTracking
                                ? (routeProvider.isPaused ? 'Pausado' : 'Rastreando')
                                : 'Parado',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(width: 56), // Espaço para balancear o layout
                  ],
                ),
              ),

              // Controles principais
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (!routeProvider.isTracking)
                      ElevatedButton.icon(
                        onPressed: () => routeProvider.startTracking(),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Iniciar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                      ),
                    
                    if (routeProvider.isTracking) ...[
                      if (!routeProvider.isPaused)
                        ElevatedButton.icon(
                          onPressed: () => routeProvider.pauseTracking(),
                          icon: const Icon(Icons.pause),
                          label: const Text('Pausar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: () => routeProvider.resumeTracking(),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Retomar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      
                      ElevatedButton.icon(
                        onPressed: () => routeProvider.stopTracking(),
                        icon: const Icon(Icons.stop),
                        label: const Text('Parar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue, size: 24),
        const SizedBox(height: 4),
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

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;
    
    if (hours > 0) {
      return '${hours}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes}:${seconds.toString().padLeft(2, '0')}';
    }
  }

  String _getMovementStatus(RouteProvider routeProvider) {
    if (!routeProvider.isTracking) return 'Parado';
    if (routeProvider.isPaused) return 'Pausado';
    
    if (routeProvider.currentSpeed > 1.0) {
      return 'Movendo';
    } else {
      return 'Parado';
    }
  }

  IconData _getMovementIcon(RouteProvider routeProvider) {
    if (!routeProvider.isTracking) return Icons.stop;
    if (routeProvider.isPaused) return Icons.pause;
    
    if (routeProvider.currentSpeed > 1.0) {
      return Icons.directions_run;
    } else {
      return Icons.accessibility;
    }
  }
}


// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart';
// import '../providers/route_provider.dart';

// class RouteScreen extends StatefulWidget {
//   const RouteScreen({Key? key}) : super(key: key);

//   @override
//   State<RouteScreen> createState() => _RouteScreenState();
// }

// class _RouteScreenState extends State<RouteScreen> {
//   final MapController _mapController = MapController();
//   bool _mapInitialized = false;

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('FitRota - Rastreamento'),
//         backgroundColor: Colors.blue,
//         foregroundColor: Colors.white,
//       ),
//       body: Consumer<RouteProvider>(
//         builder: (context, routeProvider, child) {
//           // Centralizar o mapa na posição atual quando houver pontos
//           WidgetsBinding.instance.addPostFrameCallback((_) {
//             if (routeProvider.currentRoute.isNotEmpty) {
//               final currentPoint = routeProvider.currentRoute.last;
//               final currentLatLng = LatLng(currentPoint.latitude, currentPoint.longitude);
              
//               // Mover o mapa para a posição atual
//               _mapController.move(currentLatLng, 16.0);
//             }
//           });

//           return Column(
//             children: [
//               // Estatísticas em tempo real
//               Container(
//                 padding: const EdgeInsets.all(16),
//                 color: Colors.blue.shade50,
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceAround,
//                   children: [
//                     _buildStatColumn(
//                       'Distância',
//                       '${routeProvider.totalDistance.toStringAsFixed(2)} km',
//                       Icons.straighten,
//                     ),
//                     _buildStatColumn(
//                       'Tempo',
//                       _formatDuration(routeProvider.totalDuration),
//                       Icons.timer,
//                     ),
//                     _buildStatColumn(
//                       'Velocidade',
//                       '${routeProvider.currentSpeed.toStringAsFixed(1)} km/h',
//                       Icons.speed,
//                     ),
//                     _buildStatColumn(
//                       'Calorias',
//                       '${routeProvider.totalCalories}',
//                       Icons.local_fire_department,
//                     ),
//                   ],
//                 ),
//               ),

//               // Mapa
//               Expanded(
//                 child: FlutterMap(
//                   mapController: _mapController,
//                   options: MapOptions(
//                     center: routeProvider.currentRoute.isNotEmpty
//                         ? LatLng(
//                             routeProvider.currentRoute.last.latitude,
//                             routeProvider.currentRoute.last.longitude,
//                           )
//                         : LatLng(-23.5505, -46.6333), // São Paulo como padrão
//                     zoom: 16.0,
//                     onMapReady: () {
//                       _mapInitialized = true;
//                       // Se já tem localização, centralizar imediatamente
//                       if (routeProvider.currentRoute.isNotEmpty) {
//                         final currentPoint = routeProvider.currentRoute.last;
//                         _mapController.move(
//                           LatLng(currentPoint.latitude, currentPoint.longitude),
//                           16.0
//                         );
//                       }
//                     },
//                   ),
//                   children: [
//                     // ⚡ CORREÇÃO CRÍTICA: TileLayer para versão 4.x
//                     TileLayer(
//                       urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                       userAgentPackageName: 'com.fitrota.app', // ← OBRIGATÓRIO
//                       maxZoom: 19,
//                       additionalOptions: const {
//                         'attribution': '© OpenStreetMap contributors',
//                       },
//                     ),
                    
//                     // Linha da rota
//                     if (routeProvider.currentRoute.length > 1)
//                       PolylineLayer(
//                         polylines: [
//                           Polyline(
//                             points: routeProvider.currentRoute
//                                 .map((point) => LatLng(point.latitude, point.longitude))
//                                 .toList(),
//                             strokeWidth: 4.0,
//                             color: Colors.blue,
//                           ),
//                         ],
//                       ),
                    
//                     // Marcador da posição atual
//                     if (routeProvider.currentRoute.isNotEmpty)
//                       MarkerLayer(
//                         markers: [
//                           Marker(
//                             width: 20.0,
//                             height: 20.0,
//                             point: LatLng(
//                               routeProvider.currentRoute.last.latitude,
//                               routeProvider.currentRoute.last.longitude,
//                             ),
//                             builder: (ctx) => Container(
//                               decoration: BoxDecoration(
//                                 color: Colors.blue,
//                                 shape: BoxShape.circle,
//                                 border: Border.all(color: Colors.white, width: 2),
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                   ],
//                 ),
//               ),

//               // Botão para centralizar no usuário
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     // Botão de centralizar
//                     if (routeProvider.currentRoute.isNotEmpty)
//                       FloatingActionButton.small(
//                         onPressed: () {
//                           final currentPoint = routeProvider.currentRoute.last;
//                           _mapController.move(
//                             LatLng(currentPoint.latitude, currentPoint.longitude),
//                             16.0
//                           );
//                         },
//                         backgroundColor: Colors.blue,
//                         child: const Icon(Icons.my_location, color: Colors.white),
//                         tooltip: 'Centralizar na minha localização',
//                       )
//                     else
//                       const SizedBox(width: 56), // Espaço vazio quando não há localização
                    
//                     // Status de rastreamento
//                     Container(
//                       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                       decoration: BoxDecoration(
//                         color: routeProvider.isTracking 
//                             ? (routeProvider.isPaused ? Colors.orange : Colors.green)
//                             : Colors.grey,
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       child: Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Icon(
//                             routeProvider.isTracking
//                                 ? (routeProvider.isPaused ? Icons.pause : Icons.gps_fixed)
//                                 : Icons.gps_off,
//                             color: Colors.white,
//                             size: 16,
//                           ),
//                           const SizedBox(width: 4),
//                           Text(
//                             routeProvider.isTracking
//                                 ? (routeProvider.isPaused ? 'Pausado' : 'Rastreando')
//                                 : 'Parado',
//                             style: const TextStyle(
//                               color: Colors.white,
//                               fontSize: 12,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
                    
//                     const SizedBox(width: 56), // Espaço para balancear o layout
//                   ],
//                 ),
//               ),

//               // Controles principais
//               Container(
//                 padding: const EdgeInsets.all(16),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                   children: [
//                     if (!routeProvider.isTracking)
//                       ElevatedButton.icon(
//                         onPressed: () => routeProvider.startTracking(),
//                         icon: const Icon(Icons.play_arrow),
//                         label: const Text('Iniciar'),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: Colors.green,
//                           foregroundColor: Colors.white,
//                           padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
//                         ),
//                       ),
                    
//                     if (routeProvider.isTracking) ...[
//                       if (!routeProvider.isPaused)
//                         ElevatedButton.icon(
//                           onPressed: () => routeProvider.pauseTracking(),
//                           icon: const Icon(Icons.pause),
//                           label: const Text('Pausar'),
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: Colors.orange,
//                             foregroundColor: Colors.white,
//                           ),
//                         )
//                       else
//                         ElevatedButton.icon(
//                           onPressed: () => routeProvider.resumeTracking(),
//                           icon: const Icon(Icons.play_arrow),
//                           label: const Text('Retomar'),
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: Colors.green,
//                             foregroundColor: Colors.white,
//                           ),
//                         ),
                      
//                       ElevatedButton.icon(
//                         onPressed: () => routeProvider.stopTracking(),
//                         icon: const Icon(Icons.stop),
//                         label: const Text('Parar'),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: Colors.red,
//                           foregroundColor: Colors.white,
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),
//               ),
//             ],
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildStatColumn(String label, String value, IconData icon) {
//     return Column(
//       children: [
//         Icon(icon, color: Colors.blue, size: 24),
//         const SizedBox(height: 4),
//         Text(
//           value,
//           style: const TextStyle(
//             fontSize: 16,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         Text(
//           label,
//           style: const TextStyle(
//             fontSize: 12,
//             color: Colors.grey,
//           ),
//         ),
//       ],
//     );
//   }

//   String _formatDuration(Duration duration) {
//     final hours = duration.inHours;
//     final minutes = duration.inMinutes % 60;
//     final seconds = duration.inSeconds % 60;
    
//     if (hours > 0) {
//       return '${hours}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
//     } else {
//       return '${minutes}:${seconds.toString().padLeft(2, '0')}';
//     }
//   }
// }
