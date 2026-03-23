import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import 'dashboard_screen.dart';
import 'pos_screen.dart';
import 'products_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import '../../core/navigation/navigation_service.dart';
import '../../core/providers/providers.dart';

class MainShell extends ConsumerStatefulWidget {
  final String initialRoute;
  const MainShell({super.key, this.initialRoute = '/dashboard'});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int? _lastIndex;

  int _getInitialIndex(String route, bool isSupervisor) {
    if (route == '/pos') return 0;
    if (route == '/dashboard') return 1;
    if (route == '/products' && isSupervisor) return 2;
    if (route == '/reports' && isSupervisor) return 3;
    if (route == '/settings' && isSupervisor) return 4;
    return isSupervisor ? 1 : 0;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isSupervisor = authState.role == UserRole.supervisor;

    int selectedIndex = _lastIndex ?? _getInitialIndex(widget.initialRoute, isSupervisor);

    final List<Widget> accessibleScreens = [
      const PosScreen(),
      const DashboardScreen(),
      if (isSupervisor) const ProductsScreen(),
      if (isSupervisor) const ReportsScreen(),
      if (isSupervisor) const SettingsScreen(),
    ];

    // Ensure selectedIndex isn't out of bounds after role change
    if (selectedIndex >= accessibleScreens.length) {
      selectedIndex = 0;
    }

    final List<NavigationRailDestination> destinations = [
      const NavigationRailDestination(
        icon: Icon(Icons.shopping_cart_outlined),
        selectedIcon: Icon(Icons.shopping_cart),
        label: Text('POS'),
      ),
      const NavigationRailDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: Text('Dashboard'),
      ),
      if (isSupervisor)
        const NavigationRailDestination(
          icon: Icon(Icons.inventory_2_outlined),
          selectedIcon: Icon(Icons.inventory_2),
          label: Text('Products'),
        ),
      if (isSupervisor)
        const NavigationRailDestination(
          icon: Icon(Icons.assessment_outlined),
          selectedIcon: Icon(Icons.assessment),
          label: Text('Reports'),
        ),
      if (isSupervisor)
        const NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('Settings'),
        ),
    ];

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            backgroundColor: Theme.of(context).cardColor,
            selectedIndex: selectedIndex,
            onDestinationSelected: (int index) {
              setState(() {
                _lastIndex = index;
              });
            },
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.only(bottom: 24.0, top: 16.0),
              child: Icon(
                Icons.point_of_sale,
                color: Theme.of(context).primaryColor,
                size: 32,
              ),
            ),
            trailing: Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: IconButton(
                icon: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
                onPressed: () {
                  ref.read(authProvider.notifier).logout();
                  ref.read(syncServiceProvider.future).then((s) => s.stop());
                  NavigationService.replaceWith('/login');
                },
                tooltip: 'Logout ${authState.cashierName ?? ""}',
              ),
            ),
            destinations: destinations,
          ),
          VerticalDivider(
            thickness: 1,
            width: 1,
            color: Theme.of(context).scaffoldBackgroundColor,
          ),
          Expanded(child: accessibleScreens[selectedIndex]),
        ],
      ),
    );
  }
}
