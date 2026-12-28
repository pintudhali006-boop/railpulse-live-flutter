import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../data/indian_rail_data.dart';
import '../models/railway_models.dart';

/// Abstraction layer so the app runs smoothly in Simulated Live Demo mode
/// AND can connect to a real RailRadar-compatible REST API when configured.
class RailApiService {
  RailApiService() : _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));

  final Dio _dio;

  /// Test connectivity against a configured custom API endpoint.
  Future<({bool ok, String message})> testConnection(ApiSettings settings) async {
    if (!settings.useLiveApi) {
      return (ok: true, message: 'Running in Built-in Live Simulation Mode.');
    }
    if (settings.baseUrl.trim().isEmpty) {
      return (ok: false, message: 'Please enter a valid API base URL.');
    }
    try {
      final response = await _dio.get<dynamic>(
        '${settings.baseUrl.replaceAll(RegExp(r'/$'), '')}/v1/trains/12301/live',
        options: Options(
          headers: {
            if (settings.apiKey.trim().isNotEmpty)
              'Authorization': 'Bearer ${settings.apiKey.trim()}',
            'Accept': 'application/json',
          },
        ),
      );
      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        return (ok: true, message: 'Connected successfully (HTTP ${response.statusCode}).');
      }
      return (ok: false, message: 'Server returned HTTP ${response.statusCode}.');
    } on DioException catch (e) {
      return (
        ok: false,
        message: 'Could not reach API (${e.response?.statusCode ?? e.type.name}). Using simulation fallback.',
      );
    }
  }

  /// Generates live interpolated train snapshots for a given tick offset (in seconds).
  List<LiveTrain> computeLiveTrains({
    required int elapsedSeconds,
    String? crowdsourcedTrainNumber,
  }) {
    final now = DateTime.now();
    final rng = math.Random(42);
    return IndianRailData.trains.map((template) {
      // Smooth continuous movement across India (1 full trip takes ~20 minutes in demo speed).
      final speedFactor = template.baseSpeedKmh / 100.0;
      final cycleProgress = (template.initialProgress + (elapsedSeconds * 0.0008 * speedFactor)) % 1.0;

      final segment = _interpolateRoute(template.stops, cycleProgress);
      final jitter = math.sin(elapsedSeconds * 0.25 + template.number.hashCode) * 4.0;
      final speed = (template.baseSpeedKmh + jitter).clamp(45.0, 138.0);
      final basePings = 2 + rng.nextInt(14);
      final extraPing = crowdsourcedTrainNumber == template.number ? 1 : 0;

      return LiveTrain(
        template: template,
        position: segment.position,
        bearingDegrees: segment.bearingDegrees,
        speedKmh: speed,
        delayMinutes: template.baseDelayMinutes,
        progress: cycleProgress,
        lastPassedIndex: segment.lastPassedIndex,
        nextStopIndex: segment.nextStopIndex,
        distanceCoveredKm: (template.totalDistanceKm * cycleProgress).round(),
        passengersSharingGps: basePings + extraPing,
        lastUpdated: now,
      );
    }).toList();
  }

  ({LatLng position, double bearingDegrees, int lastPassedIndex, int nextStopIndex}) _interpolateRoute(
    List<RouteStop> stops,
    double progress,
  ) {
    final clamped = progress.clamp(0.0, 0.9999);
    final totalSegments = stops.length - 1;
    final scaled = clamped * totalSegments;
    final segIndex = scaled.floor().clamp(0, totalSegments - 1);
    final localT = scaled - segIndex;

    final start = stops[segIndex].location;
    final end = stops[segIndex + 1].location;

    final lat = start.latitude + (end.latitude - start.latitude) * localT;
    final lng = start.longitude + (end.longitude - start.longitude) * localT;

    final bearing = _bearingDegrees(start, end);

    return (
      position: LatLng(lat, lng),
      bearingDegrees: bearing,
      lastPassedIndex: segIndex,
      nextStopIndex: segIndex + 1,
    );
  }

  double _bearingDegrees(LatLng from, LatLng to) {
    final lat1 = from.latitude * math.pi / 180.0;
    final lat2 = to.latitude * math.pi / 180.0;
    final dLng = (to.longitude - from.longitude) * math.pi / 180.0;

    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final theta = math.atan2(y, x);
    return (theta * 180.0 / math.pi + 360.0) % 360.0;
  }

  /// Finds all live trains stopping at (or optionally passing) a given station code.
  List<StationBoardEntry> getStationBoard({
    required List<LiveTrain> trains,
    required String stationCode,
    required int windowHours,
    required bool includePassing,
  }) {
    final entries = <StationBoardEntry>[];
    for (final train in trains) {
      final idx = train.template.stops.indexWhere((s) => s.stationCode == stationCode);
      if (idx == -1) continue;
      final stop = train.template.stops[idx];
      if (!includePassing && stop.isPassing) continue;

      final stopProgress = idx / (train.template.stops.length - 1);
      var deltaProgress = stopProgress - train.progress;
      if (deltaProgress < 0) deltaProgress += 1.0;

      // Map demo progress to a realistic minutes-away window for the board
      final estimatedMinutes = (deltaProgress * 480).round();
      if (estimatedMinutes <= windowHours * 60) {
        entries.add(
          StationBoardEntry(
            train: train,
            stop: stop,
            minutesAway: estimatedMinutes,
            isArrival: idx > 0,
          ),
        );
      }
    }
    entries.sort((a, b) => a.minutesAway.compareTo(b.minutesAway));
    return entries;
  }

  /// Finds trains running between two station codes in order.
  List<LiveTrain> findTrainsBetween({
    required List<LiveTrain> trains,
    required String fromCode,
    required String toCode,
  }) {
    if (fromCode == toCode) return [];
    return trains.where((t) {
      final fromIdx = t.template.stops.indexWhere((s) => s.stationCode == fromCode);
      final toIdx = t.template.stops.indexWhere((s) => s.stationCode == toCode);
      return fromIdx != -1 && toIdx != -1 && fromIdx < toIdx;
    }).toList();
  }
}
