import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/indian_rail_data.dart';
import '../providers/rail_providers.dart';
import '../theme/radar_theme.dart';
import '../widgets/radar_widgets.dart';

class StationBoardScreen extends ConsumerStatefulWidget {
  const StationBoardScreen({super.key});

  @override
  ConsumerState<StationBoardScreen> createState() => _StationBoardScreenState();
}

class _StationBoardScreenState extends ConsumerState<StationBoardScreen> {
  String _stationCode = 'NDLS';
  int _windowHours = 4;
  bool _includePassing = true;

  @override
  Widget build(BuildContext context) {
    final trains = ref.watch(liveTrainsProvider);
    final api = ref.watch(railApiServiceProvider);
    final station = IndianRailData.stations[_stationCode]!;
    final entries = api.getStationBoard(
      trains: trains,
      stationCode: _stationCode,
      windowHours: _windowHours,
      includePassing: _includePassing,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Live Station Board')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: DropdownButtonFormField<String>(
              initialValue: _stationCode,
              dropdownColor: RadarColors.surfaceElevated,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.train_rounded, color: RadarColors.primary),
                labelText: 'Select Station',
              ),
              items: IndianRailData.sortedStations
                  .map(
                    (s) => DropdownMenuItem<String>(
                      value: s.code,
                      child: Text(
                        '${s.name} (${s.code})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _stationCode = value);
              },
            ),
          ),

          // Window chips & passing toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final h in const [2, 4, 6, 8])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('${h}h'),
                      selected: _windowHours == h,
                      selectedColor: RadarColors.primary.withValues(alpha: 0.22),
                      backgroundColor: RadarColors.surface,
                      side: BorderSide(color: _windowHours == h ? RadarColors.primary : RadarColors.border),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _windowHours == h ? RadarColors.primary : RadarColors.textSecondary,
                      ),
                      onSelected: (_) => setState(() => _windowHours = h),
                    ),
                  ),
                const Spacer(),
                FilterChip(
                  label: const Text('Non-Stop'),
                  selected: _includePassing,
                  selectedColor: RadarColors.secondary.withValues(alpha: 0.22),
                  backgroundColor: RadarColors.surface,
                  side: BorderSide(color: _includePassing ? RadarColors.secondary : RadarColors.border),
                  labelStyle: TextStyle(
                    fontSize: 11,
                    color: _includePassing ? RadarColors.secondary : RadarColors.textSecondary,
                  ),
                  onSelected: (v) => setState(() => _includePassing = v),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Text(
                  '${station.city}, ${station.state} • ${station.platforms} Platforms',
                  style: const TextStyle(color: RadarColors.textSecondary, fontSize: 12),
                ),
                const Spacer(),
                Text(
                  '${entries.length} trains',
                  style: const TextStyle(
                    color: RadarColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: entries.isEmpty
                ? const Center(
                    child: Text(
                      'No trains in this window.\nTry increasing the hour window.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: RadarColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final entry = entries[i];
                      final train = entry.train;
                      final schedMin =
                          (train.template.startOffsetMinutes + entry.stop.arrivalMinutesFromStart) %
                              (24 * 60);
                      final estMin = (schedMin + train.delayMinutes) % (24 * 60);
                      String fmt(int m) =>
                          '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
                      final etaLabel = entry.minutesAway < 60
                          ? 'In ${entry.minutesAway}m'
                          : 'In ${entry.minutesAway ~/ 60}h ${entry.minutesAway % 60}m';

                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            ref.read(selectedTrainNumberProvider.notifier).select(train.template.number);
                            ref.read(recentSearchesProvider.notifier).add(train.template.number);
                            ref.read(activeTabProvider.notifier).setTab(1);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    TrainCategoryChip(category: train.template.category),
                                    const SizedBox(width: 8),
                                    Text(
                                      train.template.number,
                                      style: const TextStyle(
                                        color: RadarColors.primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (entry.stop.isPassing) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: RadarColors.minorDelay.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'PASS',
                                          style: TextStyle(
                                            color: RadarColors.minorDelay,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                    const Spacer(),
                                    DelayBadge(delayMinutes: train.delayMinutes, compact: true),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  train.template.name,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.schedule_rounded, size: 14, color: RadarColors.primary),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${fmt(estMin)} ($etaLabel)',
                                      style: const TextStyle(
                                        color: RadarColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    if (train.delayMinutes > 0) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        fmt(schedMin),
                                        style: const TextStyle(
                                          color: RadarColors.textSecondary,
                                          fontSize: 11,
                                          decoration: TextDecoration.lineThrough,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: RadarColors.surfaceElevated,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: RadarColors.border),
                                      ),
                                      child: Text(
                                        entry.stop.platform,
                                        style: const TextStyle(
                                          color: RadarColors.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${train.template.originCode} → ${train.template.destinationCode}',
                                      style: const TextStyle(color: RadarColors.textSecondary, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
