import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/railway_models.dart';
import '../services/rail_api_service.dart';

final railApiServiceProvider = Provider<RailApiService>((ref) => RailApiService());

/// Ticks every 2 seconds to drive smooth live train movement on the radar map.
final liveTickProvider = StreamProvider<int>((ref) async* {
  var tick = 0;
  yield tick;
  while (true) {
    await Future<void>.delayed(const Duration(seconds: 2));
    tick++;
    yield tick * 2;
  }
});

class MapFilterNotifier extends Notifier<String> {
  @override
  String build() => 'ALL';

  void setFilter(String value) => state = value;
}

final mapFilterProvider = NotifierProvider<MapFilterNotifier, String>(MapFilterNotifier.new);

class MapLayerNotifier extends Notifier<MapLayerStyle> {
  @override
  MapLayerStyle build() => MapLayerStyle.darkRadar;

  void setLayer(MapLayerStyle style) => state = style;
}

final mapLayerProvider = NotifierProvider<MapLayerNotifier, MapLayerStyle>(MapLayerNotifier.new);

class SelectedTrainNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? trainNumber) => state = trainNumber;
}

final selectedTrainNumberProvider = NotifierProvider<SelectedTrainNotifier, String?>(SelectedTrainNotifier.new);

class ActiveTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = index;
}

final activeTabProvider = NotifierProvider<ActiveTabNotifier, int>(ActiveTabNotifier.new);

class InTrainSharingNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void toggle(String trainNumber) {
    state = (state == trainNumber) ? null : trainNumber;
  }

  void stop() => state = null;
}

/// Holds the train number for which the user has turned on crowdsourced "In Train?" GPS mode.
final inTrainSharingProvider = NotifierProvider<InTrainSharingNotifier, String?>(InTrainSharingNotifier.new);

class RecentSearchesNotifier extends Notifier<List<String>> {
  static const _key = 'recent_train_searches';

  @override
  List<String> build() {
    _load();
    return const ['12301', '22436', '12951', '12841'];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_key);
    if (saved != null && saved.isNotEmpty) {
      state = saved;
    }
  }

  Future<void> add(String trainNumber) async {
    final updated = [trainNumber, ...state.where((e) => e != trainNumber)].take(6).toList();
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, updated);
  }
}

final recentSearchesProvider = NotifierProvider<RecentSearchesNotifier, List<String>>(RecentSearchesNotifier.new);

class ApiSettingsNotifier extends Notifier<ApiSettings> {
  static const _kUseLive = 'api_use_live';
  static const _kBaseUrl = 'api_base_url';
  static const _kApiKey = 'api_key';

  @override
  ApiSettings build() {
    _load();
    return const ApiSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = ApiSettings(
      useLiveApi: prefs.getBool(_kUseLive) ?? false,
      baseUrl: prefs.getString(_kBaseUrl) ?? 'https://api.railradar.in',
      apiKey: prefs.getString(_kApiKey) ?? '',
    );
  }

  Future<void> update(ApiSettings settings) async {
    state = settings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kUseLive, settings.useLiveApi);
    await prefs.setString(_kBaseUrl, settings.baseUrl);
    await prefs.setString(_kApiKey, settings.apiKey);
  }
}

final apiSettingsProvider = NotifierProvider<ApiSettingsNotifier, ApiSettings>(ApiSettingsNotifier.new);

/// All currently live trains computed from the simulation engine.
final liveTrainsProvider = Provider<List<LiveTrain>>((ref) {
  final api = ref.watch(railApiServiceProvider);
  final tickAsync = ref.watch(liveTickProvider);
  final elapsed = tickAsync.value ?? 0;
  final sharingTrain = ref.watch(inTrainSharingProvider);
  return api.computeLiveTrains(
    elapsedSeconds: elapsed,
    crowdsourcedTrainNumber: sharingTrain,
  );
});

/// Trains filtered by the active chip on the Radar Map screen.
final filteredTrainsProvider = Provider<List<LiveTrain>>((ref) {
  final trains = ref.watch(liveTrainsProvider);
  final filter = ref.watch(mapFilterProvider);
  return switch (filter) {
    'VB' => trains.where((t) => t.template.category == TrainCategory.vandeBharat).toList(),
    'RAJ' => trains.where((t) => t.template.category == TrainCategory.rajdhani).toList(),
    'EXP' => trains
        .where((t) =>
            t.template.category == TrainCategory.express ||
            t.template.category == TrainCategory.shatabdi ||
            t.template.category == TrainCategory.duronto)
        .toList(),
    'LOCAL' => trains.where((t) => t.template.category == TrainCategory.suburban).toList(),
    'DELAYED' => trains.where((t) => t.delayMinutes > 10).toList(),
    _ => trains,
  };
});

final selectedTrainProvider = Provider<LiveTrain?>((ref) {
  final number = ref.watch(selectedTrainNumberProvider);
  if (number == null) return null;
  final trains = ref.watch(liveTrainsProvider);
  for (final t in trains) {
    if (t.template.number == number) return t;
  }
  return null;
});
