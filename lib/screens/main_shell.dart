import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tracker_provider.dart';
import 'applications_screen.dart';
import 'deadlines_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrackerProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackerProvider>();

    if (provider.isLoading &&
        provider.applications.isEmpty &&
        !provider.connectionFailed) {
      return const Scaffold(
        backgroundColor: Color(0xFFF4F6F9),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF1F3864)),
              SizedBox(height: 16),
              Text(
                'Connecting to SQL Server & loading applications...',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF1F3864),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final effectiveIndex = provider.connectionFailed ? 2 : _selectedIndex;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: effectiveIndex,
            onDestinationSelected: (idx) {
              setState(() {
                _selectedIndex = idx;
              });
            },
            backgroundColor: Colors.white,
            selectedIconTheme: const IconThemeData(
              color: Color(0xFF2A8C9E),
              size: 26,
            ),
            unselectedIconTheme: const IconThemeData(
              color: Colors.blueGrey,
              size: 22,
            ),
            selectedLabelTextStyle: const TextStyle(
              color: Color(0xFF2A8C9E),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            unselectedLabelTextStyle: const TextStyle(
              color: Colors.blueGrey,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
            labelType: NavigationRailLabelType.all,
            leading: Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1F3864), Color(0xFF2A8C9E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1F3864).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.work_history_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tracker',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: Color(0xFF1F3864),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Refresh Data',
                        icon: const Icon(Icons.refresh, color: Colors.blueGrey),
                        onPressed: provider.isLoading
                            ? null
                            : () => provider.refreshData(),
                      ),
                      const SizedBox(height: 8),
                      Tooltip(
                        message: provider.connectionFailed
                            ? 'Connection Error'
                            : 'SQL Server Connected',
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: provider.connectionFailed
                                ? Colors.red
                                : Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.folder_copy_outlined),
                selectedIcon: Icon(Icons.folder_copy),
                label: Text('Applications'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.event_note_outlined),
                selectedIcon: Icon(Icons.event_note),
                label: Text('Deadlines'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: Text('Settings'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1, color: Colors.black12),
          Expanded(
            child: IndexedStack(
              index: effectiveIndex,
              children: const [
                ApplicationsScreen(),
                DeadlinesScreen(),
                SettingsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
