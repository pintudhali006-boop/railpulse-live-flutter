import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../data/indian_rail_data.dart';
import '../models/railway_models.dart';
import '../providers/rail_providers.dart';
import '../theme/radar_theme.dart';
import '../widgets/radar_widgets.dart';

class RadarMapScreen extends ConsumerStatefulWidget {
  const RadarMapScreen({super.key});

  @override
  ConsumerState<RadarMapScreen> createState() => _RadarMapScreenState();
}

class _RadarMapScreenState extends ConsumerState<RadarMapScreen> {
  final MapController _mapController = MapController();
  static const LatLng _indiaCenter = LatLng(22.5, 79.0);

  void _showLayerPicker(BuildContext context, MapLayerStyle current) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: RadarColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Map Layer',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              for (final style in MapLayerStyle.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    switch (style) {
                      MapLayerStyle.darkRadar => Icons.dark_mode_rounded,
                      MapLayerStyle.lightStreet => Icons.map_rounded,
                      MapLayerStyle.offlineGrid => Icons.grid_4x4_rounded,
                    },
                    color: style == current ? RadarColors.primary : RadarColors.textSecondary,
                  ),
                  title: Text(style.label),
                  subtitle: Text(
                    switch (style) {
                      MapLayerStyle.darkRadar => 'CartoDB Dark Matter live radar tiles',
                      MapLayerStyle.lightStreet => 'OpenStreetMap crisp daylight view',
                      MapLayerStyle.offlineGrid => 'Zero-data radar grid (works offline)',
                    },
                    style: const TextStyle(color: RadarColors.textSecondary, fontSize: 12),
                  ),
                  trailing: style == current
                      ? const Icon(Icons.check_circle_rounded, color: RadarColors.primary)
                      : null,
                  onTap: () {
                    ref.read(mapLayerProvider.notifier).setLayer(style);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _showLegend(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: RadarColors.surface,
        title: const Text('Radar Legend'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LegendRow(color: RadarColors.onTime, label: 'On Time (0 – 5 min delay)'),
            SizedBox(height: 8),
            _LegendRow(color: RadarColors.minorDelay, label: 'Minor Delay (6 – 20 min)'),
            SizedBox(height: 8),
            _LegendRow(color: RadarColors.delayed, label: 'Delayed (> 20 min)'),
            SizedBox(height: 8),
            _LegendRow(color: RadarColors.primary, label: 'Your GPS Shared ("In Train?")'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trains = ref.watch(filteredTrainsProvider);
    final selected = ref.watch(selectedTrainProvider);
    final filter = ref.watch(mapFilterProvider);
    final layer = ref.watch(mapLayerProvider);
    final sharingTrain = ref.watch(inTrainSharingProvider);

    final routePolylines = <Polyline>[];
    // Background faint network lines
    for (final train in trains) {
      final isSelected = selected?.template.number == train.template.number;
      routePolylines.add(
        Polyline(
          points: train.template.stops.map((s) => s.location).toList(),
          strokeWidth: isSelected ? 3.5 : 1.0,
          color: isSelected
              ? RadarColors.primary
              : RadarColors.secondary.withValues(alpha: layer == MapLayerStyle.lightStreet ? 0.25 : 0.16),
        ),
      );
    }

    final stationMarkers = <Marker>[];
    for (final station in IndianRailData.stations.values) {
      stationMarkers.add(
        Marker(
          point: station.location,
          width: 48,
          height: 22,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: layer == MapLayerStyle.lightStreet
                      ? const Color(0xFF334155)
                      : const Color(0xFFCBD5E1),
                  shape: BoxShape.circle,
                ),
              ),
              Text(
                station.code,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  color: layer == MapLayerStyle.lightStreet
                      ? const Color(0xFF1E293B)
                      : RadarColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final trainMarkers = trains.map((train) {
      final isSelected = selected?.template.number == train.template.number;
      return Marker(
        point: train.position,
        width: isSelected ? 64 : 44,
        height: isSelected ? 64 : 44,
        child: TrainRadarMarker(
          train: train,
          isSelected: isSelected,
          isSharing: sharingTrain == train.template.number,
          onTap: () {
            ref.read(selectedTrainNumberProvider.notifier).select(train.template.number);
            _mapController.move(train.position, _mapController.camera.zoom.clamp(5.2, 8.5));
          },
        ),
      );
    }).toList();

    return Scaffold(
      body: Stack(
        children: [
          // Offline radar grid background
          Container(
            color: layer == MapLayerStyle.lightStreet ? const Color(0xFFE2E8F0) : RadarColors.bg,
            child: CustomPaint(
              painter: layer == MapLayerStyle.offlineGrid ? _RadarGridPainter() : null,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _indiaCenter,
                  initialZoom: 4.8,
                  minZoom: 4.0,
                  maxZoom: 13.0,
                  onTap: (_, _) {
                    ref.read(selectedTrainNumberProvider.notifier).select(null);
                  },
                ),
                children: [
                  if (layer == MapLayerStyle.darkRadar)
                    TileLayer(
                      urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                      subdomains: const ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'com.railpulse.radar',
                    ),
                  if (layer == MapLayerStyle.lightStreet)
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.railpulse.radar',
                    ),
                  PolylineLayer(polylines: routePolylines),
                  MarkerLayer(markers: stationMarkers),
                  MarkerLayer(markers: trainMarkers),
                ],
              ),
            ),
          ),

          // Top overlay bar & filters
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: RadarColors.bg.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: RadarColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: RadarColors.onTime,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: RadarColors.onTime.withValues(alpha: 0.7),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 9),
                              const Expanded(
                                child: Text(
                                  'RailPulse Live',
                                  style: TextStyle(
                                    color: RadarColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: RadarColors.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${trains.length} LIVE',
                                  style: const TextStyle(
                                    color: RadarColors.primary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _MapIconButton(
                        icon: Icons.layers_rounded,
                        tooltip: 'Layers',
                        onTap: () => _showLayerPicker(context, layer),
                      ),
                      const SizedBox(width: 8),
                      _MapIconButton(
                        icon: Icons.info_outline_rounded,
                        tooltip: 'Legend',
                        onTap: () => _showLegend(context),
                      ),
                    ],
                  ),
                ),

                // Filter chips
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      for (final item in const [
                        ('ALL', 'All Trains'),
                        ('LOCAL', 'Local / EMU'),
                        ('VB', 'Vande Bharat'),
                        ('RAJ', 'Rajdhani'),
                        ('EXP', 'Express'),
                        ('DELAYED', 'Delayed'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(item.$2),
                            selected: filter == item.$1,
                            selectedColor: RadarColors.primary.withValues(alpha: 0.22),
                            backgroundColor: RadarColors.bg.withValues(alpha: 0.88),
                            side: BorderSide(
                              color: filter == item.$1 ? RadarColors.primary : RadarColors.border,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: filter == item.$1
                                  ? RadarColors.primary
                                  : RadarColors.textSecondary,
                            ),
                            onSelected: (_) {
                              ref.read(mapFilterProvider.notifier).setFilter(item.$1);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Recenter button
          Positioned(
            right: 14,
            bottom: selected != null ? 268 : 18,
            child: FloatingActionButton.small(
              heroTag: 'recenter_btn',
              backgroundColor: RadarColors.surface,
              foregroundColor: RadarColors.primary,
              onPressed: () {
                _mapController.move(_indiaCenter, 4.8);
              },
              child: const Icon(Icons.my_location_rounded),
            ),
          ),

          // Demo mode badge
          if (selected == null)
            Positioned(
              left: 14,
              bottom: 18,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: RadarColors.bg.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: RadarColors.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sensors_rounded, size: 14, color: RadarColors.primary),
                    SizedBox(width: 6),
                    Text(
                      'Tap any train to track live • Demo Engine',
                      style: TextStyle(color: RadarColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),

          // Selected Train Bottom Sheet
          if (selected != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: _SelectedTrainCard(
                train: selected,
                isSharing: sharingTrain == selected.template.number,
                onToggleSharing: () {
                  ref.read(inTrainSharingProvider.notifier).toggle(selected.template.number);
                },
                onClose: () {
                  ref.read(selectedTrainNumberProvider.notifier).select(null);
                },
                onOpenDetails: () {
                  ref.read(recentSearchesProvider.notifier).add(selected.template.number);
                  ref.read(activeTabProvider.notifier).setTab(1);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _SelectedTrainCard extends StatelessWidget {
  const _SelectedTrainCard({
    required this.train,
    required this.isSharing,
    required this.onToggleSharing,
    required this.onClose,
    required this.onOpenDetails,
  });

  final LiveTrain train;
  final bool isSharing;
  final VoidCallback onToggleSharing;
  final VoidCallback onClose;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RadarColors.surface.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: RadarColors.primary.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
              const Spacer(),
              DelayBadge(delayMinutes: train.delayMinutes, compact: true),
              const SizedBox(width: 6),
              InkWell(
                onTap: onClose,
                child: const Icon(Icons.close_rounded, color: RadarColors.textSecondary, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            train.template.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: RadarColors.textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${train.previousStop.stationName}  →  Next: ${train.nextStop.stationName} (${train.nextStop.platform})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: RadarColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatPill(
                  icon: Icons.speed_rounded,
                  label: 'Speed',
                  value: '${train.speedKmh.round()} km/h',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatPill(
                  icon: Icons.route_rounded,
                  label: 'Covered',
                  value: '${train.distanceCoveredKm}/${train.template.totalDistanceKm} km',
                  color: RadarColors.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatPill(
                  icon: Icons.groups_rounded,
                  label: 'GPS Pings',
                  value: '${train.passengersSharingGps}',
                  color: RadarColors.onTime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: train.progress,
              minHeight: 5,
              backgroundColor: RadarColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(RadarColors.primary),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onToggleSharing,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isSharing ? RadarColors.onTime : RadarColors.primary,
                    side: BorderSide(color: isSharing ? RadarColors.onTime : RadarColors.border),
                  ),
                  icon: Icon(isSharing ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded, size: 17),
                  label: Text(isSharing ? 'Sharing GPS' : 'In Train?'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onOpenDetails,
                  style: FilledButton.styleFrom(
                    backgroundColor: RadarColors.primary,
                    foregroundColor: RadarColors.bg,
                  ),
                  icon: const Icon(Icons.timeline_rounded, size: 17),
                  label: const Text('Full Status'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: RadarColors.bg.withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: RadarColors.border),
          ),
          child: Icon(icon, color: RadarColors.textPrimary, size: 20),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
      ],
    );
  }
}

class _RadarGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = RadarColors.primary.withValues(alpha: 0.08)
      ..strokeWidth = 1;

    const step = 42.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    final center = Offset(size.width / 2, size.height / 2);
    for (final r in [80.0, 160.0, 240.0]) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = RadarColors.primary.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
