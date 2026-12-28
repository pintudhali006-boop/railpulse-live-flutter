import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/rail_providers.dart';
import 'screens/live_status_screen.dart';
import 'screens/planner_settings_screen.dart';
import 'screens/radar_map_screen.dart';
import 'screens/station_board_screen.dart';
import 'theme/radar_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: RailPulseApp()));
}

class RailPulseApp extends StatelessWidget {
  const RailPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RailPulse Live',
      debugShowCheckedModeBanner: false,
      theme: RadarTheme.dark,
      home: const _HomeShell(),
    );
  }
}

class _HomeShell extends ConsumerWidget {
  const _HomeShell();

  static const _screens = [
    RadarMapScreen(),
    LiveStatusScreen(),
    StationBoardScreen(),
    PlannerSettingsScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabIndex = ref.watch(activeTabProvider);

    return Scaffold(
      body: IndexedStack(
        index: tabIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: (i) => ref.read(activeTabProvider.notifier).setTab(i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.radar_rounded),
            selectedIcon: Icon(Icons.radar_rounded),
            label: 'Radar Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.manage_search_rounded),
            label: 'Live Status',
          ),
          NavigationDestination(
            icon: Icon(Icons.departure_board_rounded),
            selectedIcon: Icon(Icons.departure_board_rounded),
            label: 'Stations',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
