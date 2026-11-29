import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/db_service.dart';
import 'dashboard_tab.dart';
import 'foods_tab.dart';
import 'profile_tab.dart';
import 'progress_tab.dart';

/// Main screen with the bottom navigation bar.
class HomeScreen extends StatefulWidget {
  final int userId;
  const HomeScreen({super.key, required this.userId});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserProfile? _profile;
  int _index = 0;

  static const _titles = ['Today', 'Compare & Swap', 'Progress', 'Profile'];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final p = await DbService.instance.getProfile(widget.userId);
    if (mounted) setState(() => _profile = p);
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // A new tab widget is created on every switch, so it reloads fresh data.
    final tabs = <Widget>[
      DashboardTab(profile: profile),
      FoodsTab(profile: profile),
      ProgressTab(profile: profile, onProfileChanged: _loadProfile),
      ProfileTab(profile: profile, onProfileChanged: _loadProfile),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: tabs[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.compare_arrows), label: 'Compare'),
          NavigationDestination(icon: Icon(Icons.show_chart), label: 'Progress'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
