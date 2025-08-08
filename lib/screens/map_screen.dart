import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../providers/walk_provider.dart';
import '../models/walk_data.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa da Rota'),
        backgroundColor: Colors.green[100],
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _centerOnRoute,
          ),
          PopupMenuButton<String>(
            onSelected: _changeMapStyle,
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'osm', child: Text('OpenStreetMap')),
              const PopupMenuItem(value: 'satellite', child: Text('Satélite')),
              const PopupMenuItem(value: 'terrain', child: Text('Terreno')),
              const PopupMenuItem(value: 'cycle', child: Text('Ciclismo')),
            ],
          ),
        ],
      ),
      body: Consumer<WalkProvider>(
        builder: (context, walkProvider, child) {
          final points = walkProvider.currentPoints;
          
          if (points.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Nenhuma rota para exibir',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    'Inicie uma caminhada para ver a rota no mapa',
                    style: TextStyle(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  center: LatLng(
                    points.first.latitude,
                    points.first.longitude,
                  ),
                  zoom: 16.0,
                  maxZoom: 19.0,
                  minZoom: 3.0,
                ),
                children: [
                  // Camada de tiles do mapa
                  TileLayer(
                    urlTemplate: _currentTileUrl,
                    userAgentPackageName: 'com.example.fitrota',
                    maxZoom: 19,
                  ),
                  
                  // Camada da polilinha (rota)
                  PolylineLayer(
                    polylines: [
                      if (points.length > 1)
                        Polyline(
                          points: points
                              .map((point) => LatLng(point.latitude, point.longitude))
                              .toList(),
                          strokeWidth: 4.0,
                          color: Colors.blue,
                        ),
                    ],
                  ),
                  
                  // Camada de marcadores
                  MarkerLayer(
                    markers: _buildMarkers(points),
                  ),
                ],
              ),
              
              // Informações da rota
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMapInfo(
                          'Distância',
                          '${walkProvider.distance.toStringAsFixed(2)} km',
                          Icons.straighten,
                        ),
                        _buildMapInfo(
                          'Pontos',
                          points.length.toString(),
                          Icons.location_on,
                        ),
                        _buildMapInfo(
                          'Status',
                          walkProvider.isTracking 
                              ? (walkProvider.isPaused ? 'Pausado' : 'Ativo')
                              : 'Finalizado',
                          walkProvider.isTracking 
                              ? (walkProvider.isPaused ? Icons.pause : Icons.play_arrow)
                              : Icons.stop,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              // Controles de zoom
              Positioned(
                right: 16,
                bottom: 100,
                child: Column(
                  children: [
                    FloatingActionButton.small(
                      heroTag: "zoom_in",
                      onPressed: () {
                        _mapController.move(
                          _mapController.center, 
                          _mapController.zoom + 1,
                        );
                      },
                      backgroundColor: Colors.white,
                      child: const Icon(Icons.zoom_in, color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: "zoom_out",
                      onPressed: () {
                        _mapController.move(
                          _mapController.center, 
                          _mapController.zoom - 1,
                        );
                      },
                      backgroundColor: Colors.white,
                      child: const Icon(Icons.zoom_out, color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _currentTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  void _changeMapStyle(String style) {
    setState(() {
      switch (style) {
        case 'osm':
          _currentTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
          break;
        case 'satellite':
          _currentTileUrl = 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
          break;
        case 'terrain':
          _currentTileUrl = 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png';
          break;
        case 'cycle':
          _currentTileUrl = 'https://{s}.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png';
          break;
      }
    });
  }

  List<Marker> _buildMarkers(List<WalkPoint> points) {
    List<Marker> markers = [];
    
    if (points.isNotEmpty) {
      // Marcador de início (verde)
      markers.add(
        Marker(
          point: LatLng(points.first.latitude, points.first.longitude),
          width: 40,
          height: 40,
          builder: (context) => Container(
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
      );

      // Marcador de posição atual (azul) - apenas se houver mais de um ponto
      if (points.length > 1) {
        markers.add(
          Marker(
            point: LatLng(points.last.latitude, points.last.longitude),
            width: 40,
            height: 40,
            builder: (context) => Container(
              decoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.my_location,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        );
      }
    }
    
    return markers;
  }

  Widget _buildMapInfo(String title, String value, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.green, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  void _centerOnRoute() {
    final walkProvider = Provider.of<WalkProvider>(context, listen: false);
    final points = walkProvider.currentPoints;
    
    if (points.isEmpty) return;

    if (points.length == 1) {
      // Se há apenas um ponto, centralizar nele
      _mapController.move(
        LatLng(points.first.latitude, points.first.longitude),
        16.0,
      );
    } else {
      // Se há múltiplos pontos, calcular bounds para mostrar toda a rota
      double minLat = points.first.latitude;
      double maxLat = points.first.latitude;
      double minLng = points.first.longitude;
      double maxLng = points.first.longitude;

      for (final point in points) {
        minLat = minLat < point.latitude ? minLat : point.latitude;
        maxLat = maxLat > point.latitude ? maxLat : point.latitude;
        minLng = minLng < point.longitude ? minLng : point.longitude;
        maxLng = maxLng > point.longitude ? maxLng : point.longitude;
      }

      // Calcular centro e zoom apropriado
      final centerLat = (minLat + maxLat) / 2;
      final centerLng = (minLng + maxLng) / 2;
      
      // Calcular zoom baseado na distância
      final distance = const Distance().as(
        LengthUnit.Kilometer,
        LatLng(minLat, minLng),
        LatLng(maxLat, maxLng),
      );
      
      double zoom = 16.0;
      if (distance > 10) zoom = 12.0;
      else if (distance > 5) zoom = 13.0;
      else if (distance > 2) zoom = 14.0;
      else if (distance > 1) zoom = 15.0;

      _mapController.move(
        LatLng(centerLat, centerLng),
        zoom,
      );
    }
  }

  @override
  void dispose() {
    super.dispose();
  }
}