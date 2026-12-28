import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/indian_rail_data.dart';
import '../models/railway_models.dart';
import '../providers/rail_providers.dart';
import '../theme/radar_theme.dart';
import '../widgets/radar_widgets.dart';

class PlannerSettingsScreen extends ConsumerStatefulWidget {
  const PlannerSettingsScreen({super.key});

  @override
  ConsumerState<PlannerSettingsScreen> createState() => _PlannerSettingsScreenState();
}

class _PlannerSettingsScreenState extends ConsumerState<PlannerSettingsScreen> {
  String _fromCode = 'HWH';
  String _toCode = 'NDLS';
  late final TextEditingController _baseUrlController;
  late final TextEditingController _apiKeyController;
  String? _testMessage;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(apiSettingsProvider);
    _baseUrlController = TextEditingController(text: settings.baseUrl);
    _apiKeyController = TextEditingController(text: settings.apiKey);
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _testApi(ApiSettings settings) async {
    setState(() {
      _testing = true;
      _testMessage = null;
    });
    final updated = settings.copyWith(
      baseUrl: _baseUrlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
    );
    await ref.read(apiSettingsProvider.notifier).update(updated);
    final res = await ref.read(railApiServiceProvider).testConnection(updated);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testMessage = res.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final trains = ref.watch(liveTrainsProvider);
    final api = ref.watch(railApiServiceProvider);
    final results = api.findTrainsBetween(
      trains: trains,
      fromCode: _fromCode,
      toCode: _toCode,
    );
    final settings = ref.watch(apiSettingsProvider);
    final sharingTrain = ref.watch(inTrainSharingProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Planner & Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // Trains Between Stations
          const Text(
            'TRAINS BETWEEN STATIONS',
            style: TextStyle(
              color: RadarColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _fromCode,
                    dropdownColor: RadarColors.surfaceElevated,
                    decoration: const InputDecoration(
                      labelText: 'From Station',
                      prefixIcon: Icon(Icons.trip_origin_rounded, color: RadarColors.onTime, size: 18),
                    ),
                    items: IndianRailData.sortedStations
                        .map((s) => DropdownMenuItem(value: s.code, child: Text('${s.name} (${s.code})')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _fromCode = v);
                    },
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() {
                          final tmp = _fromCode;
                          _fromCode = _toCode;
                          _toCode = tmp;
                        });
                      },
                      icon: const Icon(Icons.swap_vert_rounded, size: 18),
                      label: const Text('Swap'),
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _toCode,
                    dropdownColor: RadarColors.surfaceElevated,
                    decoration: const InputDecoration(
                      labelText: 'To Station',
                      prefixIcon: Icon(Icons.location_on_rounded, color: RadarColors.delayed, size: 18),
                    ),
                    items: IndianRailData.sortedStations
                        .map((s) => DropdownMenuItem(value: s.code, child: Text('${s.name} (${s.code})')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _toCode = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  if (results.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No direct trains in demo dataset for this pair.\nTry HWH → NDLS, NDLS → BSB, or HWH → MAS.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: RadarColors.textSecondary, fontSize: 12),
                      ),
                    )
                  else
                    for (final t in results)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        decoration: BoxDecoration(
                          color: RadarColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: RadarColors.border),
                        ),
                        child: ListTile(
                          onTap: () {
                            ref.read(selectedTrainNumberProvider.notifier).select(t.template.number);
                            ref.read(recentSearchesProvider.notifier).add(t.template.number);
                            ref.read(activeTabProvider.notifier).setTab(1);
                          },
                          leading: TrainCategoryChip(category: t.template.category),
                          title: Text(
                            '${t.template.number} • ${t.template.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${t.template.runningDays} • ${t.speedKmh.round()} km/h',
                            style: const TextStyle(fontSize: 11.5, color: RadarColors.textSecondary),
                          ),
                          trailing: DelayBadge(delayMinutes: t.delayMinutes, compact: true),
                        ),
                      ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Crowdsourced GPS card
          const Text(
            'CROWDSOURCED GPS ("IN TRAIN?")',
            style: TextStyle(
              color: RadarColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(
                sharingTrain != null ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                color: sharingTrain != null ? RadarColors.onTime : RadarColors.textSecondary,
              ),
              title: Text(
                sharingTrain != null ? 'Sharing GPS for Train $sharingTrain' : 'Not sharing GPS right now',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: const Text(
                'Select any train on the Radar Map or Live Status tab and tap "In Train?" to contribute anonymous pings.',
                style: TextStyle(color: RadarColors.textSecondary, fontSize: 12),
              ),
              trailing: sharingTrain != null
                  ? TextButton(
                      onPressed: () => ref.read(inTrainSharingProvider.notifier).stop(),
                      child: const Text('Stop'),
                    )
                  : null,
            ),
          ),

          const SizedBox(height: 20),

          // API Integration Settings
          const Text(
            'DATA SOURCE & API SETTINGS',
            style: TextStyle(
              color: RadarColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use Live REST API', style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      settings.useLiveApi
                          ? 'Connecting to configured REST endpoint'
                          : 'Using Built-in Indian Railways Demo Engine',
                      style: const TextStyle(color: RadarColors.textSecondary, fontSize: 12),
                    ),
                    value: settings.useLiveApi,
                    onChanged: (v) {
                      ref.read(apiSettingsProvider.notifier).update(settings.copyWith(useLiveApi: v));
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _baseUrlController,
                    decoration: const InputDecoration(
                      labelText: 'API Base URL',
                      hintText: 'https://api.railradar.in',
                      prefixIcon: Icon(Icons.link_rounded, size: 18),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'API Key (Optional for Demo)',
                      hintText: 'Paste Bearer token from railradar.in/docs',
                      prefixIcon: Icon(Icons.key_rounded, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _testing ? null : () => _testApi(settings),
                      style: FilledButton.styleFrom(
                        backgroundColor: RadarColors.primary,
                        foregroundColor: RadarColors.bg,
                      ),
                      icon: _testing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: RadarColors.bg),
                            )
                          : const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: Text(_testing ? 'Testing...' : 'Save & Test Connection'),
                    ),
                  ),
                  if (_testMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _testMessage!,
                      style: const TextStyle(color: RadarColors.primary, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          const Center(
            child: Text(
              'RailPulse Live • Independent Flutter Prototype\nNot affiliated with Indian Railways, CRIS, or IRCTC.',
              textAlign: TextAlign.center,
              style: TextStyle(color: RadarColors.textSecondary, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
