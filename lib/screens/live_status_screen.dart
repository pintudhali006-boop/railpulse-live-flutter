import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/railway_models.dart';
import '../providers/rail_providers.dart';
import '../theme/radar_theme.dart';
import '../widgets/radar_widgets.dart';

class LiveStatusScreen extends ConsumerStatefulWidget {
  const LiveStatusScreen({super.key});

  @override
  ConsumerState<LiveStatusScreen> createState() => _LiveStatusScreenState();
}

class _LiveStatusScreenState extends ConsumerState<LiveStatusScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trains = ref.watch(liveTrainsProvider);
    final selected = ref.watch(selectedTrainProvider);
    final recents = ref.watch(recentSearchesProvider);
    final sharingTrain = ref.watch(inTrainSharingProvider);

    final matches = _query.trim().isEmpty
        ? <LiveTrain>[]
        : trains.where((t) {
            final q = _query.trim().toLowerCase();
            return t.template.number.contains(q) ||
                t.template.name.toLowerCase().contains(q) ||
                t.template.originCode.toLowerCase() == q ||
                t.template.destinationCode.toLowerCase() == q;
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Train Status'),
        actions: [
          if (selected != null)
            TextButton.icon(
              onPressed: () {
                ref.read(activeTabProvider.notifier).setTab(0);
              },
              icon: const Icon(Icons.map_rounded, size: 17),
              label: const Text('On Map'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search 5-digit number or train name (e.g. 12301)',
                prefixIcon: const Icon(Icons.search_rounded, color: RadarColors.primary),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),

          Expanded(
            child: _query.trim().isNotEmpty
                ? _SearchResultsList(
                    matches: matches,
                    onSelect: (t) {
                      ref.read(selectedTrainNumberProvider.notifier).select(t.template.number);
                      ref.read(recentSearchesProvider.notifier).add(t.template.number);
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  )
                : selected != null
                    ? _TrainTimelineDetail(
                        train: selected,
                        isSharing: sharingTrain == selected.template.number,
                        onToggleShare: () =>
                            ref.read(inTrainSharingProvider.notifier).toggle(selected.template.number),
                        onBackToList: () =>
                            ref.read(selectedTrainNumberProvider.notifier).select(null),
                      )
                    : _RecentAndPopularView(
                        trains: trains,
                        recents: recents,
                        onSelect: (numStr) {
                          ref.read(selectedTrainNumberProvider.notifier).select(numStr);
                          ref.read(recentSearchesProvider.notifier).add(numStr);
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultsList extends StatelessWidget {
  const _SearchResultsList({required this.matches, required this.onSelect});

  final List<LiveTrain> matches;
  final ValueChanged<LiveTrain> onSelect;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return const Center(
        child: Text(
          'No matching trains found.\nTry 12301, 22436, 12951, or "Vande Bharat".',
          textAlign: TextAlign.center,
          style: TextStyle(color: RadarColors.textSecondary),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      itemCount: matches.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final t = matches[i];
        return Card(
          child: ListTile(
            onTap: () => onSelect(t),
            leading: TrainCategoryChip(category: t.template.category),
            title: Text(
              '${t.template.number} • ${t.template.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            subtitle: Text(
              '${t.template.originCode} → ${t.template.destinationCode} • ${t.speedKmh.round()} km/h',
              style: const TextStyle(color: RadarColors.textSecondary, fontSize: 12),
            ),
            trailing: DelayBadge(delayMinutes: t.delayMinutes, compact: true),
          ),
        );
      },
    );
  }
}

class _RecentAndPopularView extends StatelessWidget {
  const _RecentAndPopularView({
    required this.trains,
    required this.recents,
    required this.onSelect,
  });

  final List<LiveTrain> trains;
  final List<String> recents;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final recentTrains = recents
        .map((numStr) => trains.where((t) => t.template.number == numStr).firstOrNull)
        .whereType<LiveTrain>()
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (recentTrains.isNotEmpty) ...[
          const Text(
            'RECENTLY TRACKED',
            style: TextStyle(
              color: RadarColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in recentTrains)
                ActionChip(
                  backgroundColor: RadarColors.surface,
                  side: const BorderSide(color: RadarColors.border),
                  label: Text('${t.template.number}  ${t.template.originCode}→${t.template.destinationCode}'),
                  onPressed: () => onSelect(t.template.number),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        const Text(
          'ALL ACTIVE TRAINS',
          style: TextStyle(
            color: RadarColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        for (final t in trains)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                onTap: () => onSelect(t.template.number),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                title: Row(
                  children: [
                    TrainCategoryChip(category: t.template.category),
                    const SizedBox(width: 8),
                    Text(
                      t.template.number,
                      style: const TextStyle(color: RadarColors.primary, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    const Spacer(),
                    DelayBadge(delayMinutes: t.delayMinutes, compact: true),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.template.name,
                        style: const TextStyle(
                          color: RadarColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${t.template.originCode} → ${t.template.destinationCode}  •  Next: ${t.nextStop.stationName}',
                        style: const TextStyle(color: RadarColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TrainTimelineDetail extends StatelessWidget {
  const _TrainTimelineDetail({
    required this.train,
    required this.isSharing,
    required this.onToggleShare,
    required this.onBackToList,
  });

  final LiveTrain train;
  final bool isSharing;
  final VoidCallback onToggleShare;
  final VoidCallback onBackToList;

  String _formatMinutes(int baseMinutes) {
    final total = baseMinutes % (24 * 60);
    final h = (total ~/ 60).toString().padLeft(2, '0');
    final m = (total % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final stops = train.template.stops;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: onBackToList,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    ),
                    TrainCategoryChip(category: train.template.category),
                    const SizedBox(width: 8),
                    Text(
                      train.template.number,
                      style: const TextStyle(
                        color: RadarColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    DelayBadge(delayMinutes: train.delayMinutes),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  train.template.name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${train.template.runningDays}  •  ${train.template.totalDistanceKm} km total',
                  style: const TextStyle(color: RadarColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatPill(
                      icon: Icons.speed_rounded,
                      label: 'Live Speed',
                      value: '${train.speedKmh.round()} km/h',
                    ),
                    StatPill(
                      icon: Icons.groups_rounded,
                      label: 'Passenger GPS',
                      value: '${train.passengersSharingGps} active',
                      color: RadarColors.onTime,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'COACH POSITION',
                  style: TextStyle(
                    color: RadarColors.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 8),
                CoachStrip(coaches: train.template.coaches),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onToggleShare,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isSharing ? RadarColors.onTime : RadarColors.primary,
                      side: BorderSide(color: isSharing ? RadarColors.onTime : RadarColors.border),
                    ),
                    icon: Icon(isSharing ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded),
                    label: Text(
                      isSharing
                          ? 'You are sharing live GPS for this train'
                          : 'In Train? Share Anonymous GPS',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'ROUTE TIMELINE',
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
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            child: Column(
              children: List.generate(stops.length, (i) {
                final stop = stops[i];
                final passed = i <= train.lastPassedIndex;
                final isNext = i == train.nextStopIndex;
                final schedTime = _formatMinutes(train.template.startOffsetMinutes + stop.arrivalMinutesFromStart);
                final estTime = _formatMinutes(
                  train.template.startOffsetMinutes + stop.arrivalMinutesFromStart + train.delayMinutes,
                );

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 28,
                        child: Column(
                          children: [
                            Expanded(
                              child: Container(
                                width: 2.5,
                                color: i == 0
                                    ? Colors.transparent
                                    : (passed || isNext ? RadarColors.primary : RadarColors.border),
                              ),
                            ),
                            Container(
                              width: isNext ? 14 : 10,
                              height: isNext ? 14 : 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: passed
                                    ? RadarColors.onTime
                                    : isNext
                                        ? RadarColors.primary
                                        : RadarColors.surfaceElevated,
                                border: Border.all(
                                  color: passed
                                      ? RadarColors.onTime
                                      : isNext
                                          ? RadarColors.primary
                                          : RadarColors.textSecondary,
                                  width: 2,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                width: 2.5,
                                color: i == stops.length - 1
                                    ? Colors.transparent
                                    : (passed ? RadarColors.primary : RadarColors.border),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            stop.stationName,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                                              color: isNext
                                                  ? RadarColors.primary
                                                  : passed
                                                      ? RadarColors.textSecondary
                                                      : RadarColors.textPrimary,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          stop.stationCode,
                                          style: const TextStyle(color: RadarColors.textSecondary, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${stop.distanceKm} km  •  ${stop.platform}${stop.haltMinutes > 0 ? '  •  Halt ${stop.haltMinutes}m' : ''}${stop.isPassing ? '  •  Non-stop' : ''}',
                                      style: const TextStyle(color: RadarColors.textSecondary, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    estTime,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: train.delayMinutes > 5
                                          ? RadarColors.forDelay(train.delayMinutes)
                                          : RadarColors.textPrimary,
                                    ),
                                  ),
                                  if (train.delayMinutes > 0)
                                    Text(
                                      schedTime,
                                      style: const TextStyle(
                                        color: RadarColors.textSecondary,
                                        fontSize: 10.5,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}
