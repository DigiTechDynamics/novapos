import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/database_helper.dart';
import 'core/theme/app_theme.dart';
import 'core/navigation/navigation_service.dart';
import 'core/navigation/app_router.dart';
import 'features/auth/providers/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await DatabaseHelper.instance.database;
    debugPrint("✅ Database Initialized Successfully!");
  } catch (e) {
    debugPrint("❌ Database Initialization Failed: $e");
  }

  runApp(const ProviderScope(child: NovaPOSApp()));
}

class NovaPOSApp extends ConsumerWidget {
  const NovaPOSApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeProvider);

    return Listener(
      onPointerDown: (_) => ref.read(authProvider.notifier).resetLogoutTimer(),
      child: MaterialApp(
        title: 'NovaPOS',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        navigatorKey: NavigationService.navigatorKey,
        debugShowCheckedModeBanner: false,
        initialRoute: authState.isAuthenticated ? AppRoutes.dashboard : AppRoutes.login,
        onGenerateRoute: (settings) =>
            AppRouter.generateRoute(settings, ref.read(authProvider).role),
      ),
    );
  }
}
