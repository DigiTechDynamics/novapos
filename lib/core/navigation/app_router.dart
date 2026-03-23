import 'package:flutter/material.dart';
import '../navigation/navigation_service.dart';
import '../../ui/screens/login_screen.dart';
import '../../ui/screens/main_shell.dart';
import '../../features/auth/providers/auth_provider.dart';


// Placeholder screens for guard-only routes
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Reports')));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Settings')));
}

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Products')));
}

class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Access Denied')),
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock_person, size: 80, color: Colors.redAccent),
          const SizedBox(height: 20),
          const Text('Permission Required', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text('You do not have the required role to view this page.'),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () => NavigationService.goBack(),
            child: const Text('Go Back'),
          ),
        ],
      ),
    ),
  );
}



class RouteGuard {
  static bool canAccess(String route, UserRole role) {
    if (role == UserRole.none) return false;

    switch (route) {
      case AppRoutes.settings:
      case AppRoutes.reports:
        return role == UserRole.supervisor;
      default:
        return true;
    }
  }
}

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings, UserRole userRole) {
    if (!RouteGuard.canAccess(settings.name ?? '', userRole)) {
      if (settings.name == AppRoutes.login) {
         return MaterialPageRoute(builder: (_) => const LoginScreen());
      }
      return MaterialPageRoute(builder: (_) => const AccessDeniedScreen());
    }

    // 2) Normal route generation
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case AppRoutes.dashboard:
      case AppRoutes.pos:
      case AppRoutes.products:
      case AppRoutes.reports:
      case AppRoutes.settings:
        // By default, all authenticated routes go through MainShell which handles selection
        return MaterialPageRoute(
          builder: (_) => MainShell(
            initialRoute: settings.name ?? AppRoutes.dashboard,
          ),
        );
      default:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
    }
  }
}
