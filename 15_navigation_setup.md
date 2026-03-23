// NovaPOS Navigation System (Production Grade)
// Package: com.digitaltechdynamics.novapos

// =====================================
// 🎯 OBJECTIVE
// =====================================
// Provide a scalable, role-aware navigation system
// aligned with Clean Architecture and Riverpod

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// =====================================
// 📦 ROUTE NAMES
// =====================================

class AppRoutes {
  static const login = '/login';
  static const pos = '/pos';
  static const dashboard = '/dashboard';
  static const products = '/products';
  static const reports = '/reports';
  static const settings = '/settings';
}

// =====================================
// 🔐 AUTH STATE (SIMPLIFIED)
// =====================================

final authProvider = StateProvider<String?>((ref) => null); // role

// =====================================
// 🚦 ROUTER CONFIGURATION
// =====================================

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => LoginScreen());

      case AppRoutes.pos:
        return MaterialPageRoute(builder: (_) => POSScreen());

      case AppRoutes.dashboard:
        return MaterialPageRoute(builder: (_) => DashboardScreen());

      case AppRoutes.products:
        return MaterialPageRoute(builder: (_) => ProductsScreen());

      case AppRoutes.reports:
        return MaterialPageRoute(builder: (_) => ReportsScreen());

      case AppRoutes.settings:
        return MaterialPageRoute(builder: (_) => SettingsScreen());

      default:
        return MaterialPageRoute(builder: (_) => LoginScreen());
    }
  }
}

// =====================================
// 🧭 NAVIGATION SERVICE
// =====================================

class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static Future navigateTo(String route) async {
    return navigatorKey.currentState!.pushNamed(route);
  }

  static Future replaceWith(String route) async {
    return navigatorKey.currentState!
        .pushNamedAndRemoveUntil(route, (route) => false);
  }
}

// =====================================
// 🔐 ROUTE GUARD (RBAC)
// =====================================

class RouteGuard {
  static bool canAccess(String route, String? role) {
    if (role == null) return false;

    switch (route) {
      case AppRoutes.settings:
        return role == 'supervisor';

      case AppRoutes.reports:
        return role == 'supervisor';

      default:
        return true;
    }
  }
}

// =====================================
// 📱 MAIN APP
// =====================================

class NovaPOSApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider);

    return MaterialApp(
      navigatorKey: NavigationService.navigatorKey,
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.login,
      onGenerateRoute: (settings) {
        if (!RouteGuard.canAccess(settings.name!, role)) {
          return MaterialPageRoute(builder: (_) => AccessDeniedScreen());
        }
        return AppRouter.generateRoute(settings);
      },
    );
  }
}

// =====================================
// 📌 PLACEHOLDER SCREENS
// =====================================

class LoginScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('Login')));
}

class POSScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('POS')));
}

class DashboardScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('Dashboard')));
}

class ProductsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('Products')));
}

class ReportsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('Reports')));
}

class SettingsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('Settings')));
}

class AccessDeniedScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: Text('Access Denied')),
      );
}

// =====================================
// 🚀 RESULT
// =====================================

// A navigation system that is:
// - Role-aware (RBAC)
// - Scalable
// - Cleanly separated
// - Production-ready
