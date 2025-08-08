import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import '../models/walk_data.dart';

class ExportService {
  Future<void> exportWalk(WalkData walk, String format) async {
    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'fitrota_${walk.id}.$format';
    final file = File('${directory.path}/$fileName');

    if (format == 'csv') {
      await _exportToCsv(walk, file);
    } else if (format == 'json') {
      await _exportToJson(walk, file);
    }

    // Copiar caminho para clipboard
    await Clipboard.setData(ClipboardData(text: file.path));
  }

  Future<void> _exportToCsv(WalkData walk, File file) async {
    final headers = [
      'Data/Hora',
      'Latitude',
      'Longitude',
      'Distância Total (km)',
      'Velocidade Média (km/h)',
      'Calorias',
      'Duração (minutos)'
    ];

    final rows = <List<String>>[];
    rows.add(headers);

    // Adicionar linha de resumo
    rows.add([
      walk.startTime.toIso8601String(),
      walk.points.isNotEmpty ? walk.points.first.latitude.toString() : '',
      walk.points.isNotEmpty ? walk.points.first.longitude.toString() : '',
      walk.distance.toStringAsFixed(2),
      walk.averageSpeed.toStringAsFixed(2),
      walk.calories.toString(),
      walk.duration.inMinutes.toString(),
    ]);

    // Adicionar pontos GPS
    for (final point in walk.points) {
      rows.add([
        point.timestamp.toIso8601String(),
        point.latitude.toString(),
        point.longitude.toString(),
        '', '', '', ''
      ]);
    }

    final csvData = const ListToCsvConverter().convert(rows);
    await file.writeAsString(csvData);
  }

  Future<void> _exportToJson(WalkData walk, File file) async {
    final data = {
      'walkInfo': {
        'id': walk.id,
        'startTime': walk.startTime.toIso8601String(),
        'endTime': walk.endTime?.toIso8601String(),
        'duration': walk.duration.inMinutes,
        'distance': walk.distance,
        'averageSpeed': walk.averageSpeed,
        'calories': walk.calories,
      },
      'gpsPoints': walk.points.map((point) => {
        'timestamp': point.timestamp.toIso8601String(),
        'latitude': point.latitude,
        'longitude': point.longitude,
      }).toList(),
    };

    await file.writeAsString(jsonEncode(data));
  }
}