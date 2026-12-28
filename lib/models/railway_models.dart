import 'package:latlong2/latlong.dart';

enum TrainCategory {
  vandeBharat('Vande Bharat', 'VB'),
  rajdhani('Rajdhani', 'RAJ'),
  shatabdi('Shatabdi', 'SHT'),
  duronto('Duronto', 'DUR'),
  express('Superfast / Express', 'EXP'),
  mail('Mail / Express', 'MAIL'),
  suburban('Suburban / Local', 'LOCAL');

  const TrainCategory(this.label, this.shortCode);
  final String label;
  final String shortCode;
}

enum MapLayerStyle {
  darkRadar('Dark Radar'),
  lightStreet('Light Map'),
  offlineGrid('Offline Grid');

  const MapLayerStyle(this.label);
  final String label;
}

class Station {
  const Station({
    required this.code,
    required this.name,
    required this.city,
    required this.state,
    required this.location,
    required this.platforms,
  });

  final String code;
  final String name;
  final String city;
  final String state;
  final LatLng location;
  final int platforms;
}

class RouteStop {
  const RouteStop({
    required this.stationCode,
    required this.stationName,
    required this.location,
    required this.arrivalMinutesFromStart,
    required this.haltMinutes,
    required this.distanceKm,
    required this.platform,
    this.isPassing = false,
  });

  final String stationCode;
  final String stationName;
  final LatLng location;
  final int arrivalMinutesFromStart;
  final int haltMinutes;
  final int distanceKm;
  final String platform;
  final bool isPassing;
}

class Coach {
  const Coach({required this.code, required this.type});

  final String code;
  final String type; // LOCO, EXEC, 1A, 2A, 3A, CC, SL, GN, EOG
}

class TrainTemplate {
  const TrainTemplate({
    required this.number,
    required this.name,
    required this.category,
    required this.stops,
    required this.coaches,
    required this.baseSpeedKmh,
    required this.baseDelayMinutes,
    required this.startOffsetMinutes,
    required this.runningDays,
    required this.initialProgress,
  });

  final String number;
  final String name;
  final TrainCategory category;
  final List<RouteStop> stops;
  final List<Coach> coaches;
  final double baseSpeedKmh;
  final int baseDelayMinutes;
  final int startOffsetMinutes;
  final String runningDays;
  final double initialProgress; // 0.0 to 1.0

  String get originCode => stops.first.stationCode;
  String get originName => stops.first.stationName;
  String get destinationCode => stops.last.stationCode;
  String get destinationName => stops.last.stationName;
  int get totalDistanceKm => stops.last.distanceKm;
  int get totalDurationMinutes => stops.last.arrivalMinutesFromStart;
}

class LiveTrain {
  const LiveTrain({
    required this.template,
    required this.position,
    required this.bearingDegrees,
    required this.speedKmh,
    required this.delayMinutes,
    required this.progress,
    required this.lastPassedIndex,
    required this.nextStopIndex,
    required this.distanceCoveredKm,
    required this.passengersSharingGps,
    required this.lastUpdated,
  });

  final TrainTemplate template;
  final LatLng position;
  final double bearingDegrees;
  final double speedKmh;
  final int delayMinutes;
  final double progress;
  final int lastPassedIndex;
  final int nextStopIndex;
  final int distanceCoveredKm;
  final int passengersSharingGps;
  final DateTime lastUpdated;

  RouteStop get nextStop => template.stops[nextStopIndex];
  RouteStop get previousStop => template.stops[lastPassedIndex];

  bool get isOnTime => delayMinutes <= 5;
  bool get isMinorDelay => delayMinutes > 5 && delayMinutes <= 20;
  bool get isDelayed => delayMinutes > 20;

  String get delayLabel {
    if (delayMinutes <= 0) return 'On Time';
    if (delayMinutes < 60) return '+${delayMinutes}m late';
    final h = delayMinutes ~/ 60;
    final m = delayMinutes % 60;
    return '+${h}h ${m}m late';
  }
}

class StationBoardEntry {
  const StationBoardEntry({
    required this.train,
    required this.stop,
    required this.minutesAway,
    required this.isArrival,
  });

  final LiveTrain train;
  final RouteStop stop;
  final int minutesAway;
  final bool isArrival;
}

class ApiSettings {
  const ApiSettings({
    this.useLiveApi = false,
    this.baseUrl = 'https://api.railradar.in',
    this.apiKey = '',
  });

  final bool useLiveApi;
  final String baseUrl;
  final String apiKey;

  ApiSettings copyWith({
    bool? useLiveApi,
    String? baseUrl,
    String? apiKey,
  }) {
    return ApiSettings(
      useLiveApi: useLiveApi ?? this.useLiveApi,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
    );
  }
}
