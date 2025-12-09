import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';
import 'prescriptions_screen.dart';
import 'reports_screen.dart';
import 'nearby_hospitals_screen.dart'; // Import the new screen

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // Updated list of screens
  final List<Widget> _screens = const [
    DashboardScreen(),
    NearbyHospitalsScreen(), // Added at index 1
    PrescriptionsScreen(),
    ReportsScreen(),
    ProfileScreen(),
  ];

  // Updated titles
  final List<String> _titles = const [
    'Dashboard',
    'Nearby Hospitals',
    'My Prescriptions',
    'Lab Reports',
    'My Profile',
  ];

  void _onMenuItemSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_currentIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: AppDrawer(
        currentIndex: _currentIndex,
        onItemSelected: _onMenuItemSelected,
      ),
      body: _screens[_currentIndex],
    );
  }
}
