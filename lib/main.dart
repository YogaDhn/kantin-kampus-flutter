import 'package:material_ui/material_ui.dart';

import 'pages/dashboard_page.dart';
import 'pages/kasir_page.dart';
import 'pages/menu_page.dart';
import 'pages/riwayat_page.dart';
import 'theme/app_theme.dart';
import 'widgets/floating_bottom_nav.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kantin Kampus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigationShell(),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  final GlobalKey<DashboardPageState> _dashboardKey =
      GlobalKey<DashboardPageState>();
  final GlobalKey<MenuPageState> _menuKey = GlobalKey<MenuPageState>();
  final GlobalKey<KasirPageState> _kasirKey = GlobalKey<KasirPageState>();
  final GlobalKey<RiwayatPageState> _riwayatKey =
      GlobalKey<RiwayatPageState>();

  static const List<FloatingNavItem> _navItems = [
    FloatingNavItem(label: 'Dashboard', icon: Icons.dashboard_rounded),
    FloatingNavItem(label: 'Kasir', icon: Icons.point_of_sale_rounded),
    FloatingNavItem(label: 'Menu', icon: Icons.restaurant_menu_rounded),
    FloatingNavItem(label: 'Riwayat', icon: Icons.receipt_long_rounded),
  ];

  void _reloadTabData(int index) {
    if (index == 0) {
      _dashboardKey.currentState?.reload();
    } else if (index == 1) {
      _kasirKey.currentState?.reload();
    } else if (index == 2) {
      _menuKey.currentState?.reload();
    } else if (index == 3) {
      _riwayatKey.currentState?.reload();
    }
  }

  void _selectTab(int index) {
    if (index == _currentIndex) {
      _reloadTabData(index);
      return;
    }

    setState(() {
      _currentIndex = index;
    });

    _reloadTabData(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardPage(
            key: _dashboardKey,
            onOpenKasir: () => _selectTab(1),
            onOpenRiwayat: () => _selectTab(3),
          ),
          KasirPage(
            key: _kasirKey,
            onBackToDashboard: () => _selectTab(0),
            onOrderCompleted: () {
              _dashboardKey.currentState?.reload();
              _riwayatKey.currentState?.reload();
            },
          ),
          MenuPage(
            key: _menuKey,
            onBackToDashboard: () => _selectTab(0),
          ),
          RiwayatPage(
            key: _riwayatKey,
          ),
        ],
      ),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: _currentIndex,
        items: _navItems,
        onTap: _selectTab,
      ),
    );
  }
}