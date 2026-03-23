import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppColors {
  static const primary = Color(0xFF00C896);
  static const backgroundDark = Color(0xFF0B1E2D);
  static const surfaceDark = Color(0xFF1F2A37);
  static const error = Color(0xFFE53935);

  static const backgroundLight = Color(0xFFF8F9FA);
  static const surfaceLight = Color(0xFFFFFFFF);

  static const textDark = Colors.white;
  static const textLight = Color(0xFF1F2A37);
  static const textGrey = Color(0xFF94A3B8);
}

final themeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

class AppTheme {
  static const primary = AppColors.primary;
  static const surface = AppColors.surfaceDark;
  static const background = AppColors.backgroundDark;
  static const error = AppColors.error;
  static const textPrimary = AppColors.textDark;
  static const textSecondary = AppColors.textGrey;
  static const backgroundDark = AppColors.backgroundDark;
  static const surfaceLight = AppColors.surfaceLight;
  static const textDark = AppColors.textDark;
  static const textLight = AppColors.textLight;
  static const textGrey = AppColors.textGrey;

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.backgroundDark,
        primaryColor: AppColors.primary,
        cardColor: AppColors.surfaceDark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.primary,
          surface: AppColors.surfaceDark,
          error: AppColors.error,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surfaceDark,
          elevation: 0,
          centerTitle: true,
        ),
        navigationRailTheme: const NavigationRailThemeData(
          backgroundColor: AppColors.surfaceDark,
          selectedIconTheme: IconThemeData(color: AppColors.primary),
          unselectedIconTheme: IconThemeData(color: AppColors.textGrey),
          selectedLabelTextStyle: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
          unselectedLabelTextStyle: TextStyle(color: AppColors.textGrey),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surfaceDark,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          hintStyle: const TextStyle(color: AppColors.textGrey),
        ),
      );

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.backgroundLight,
        primaryColor: AppColors.primary,
        cardColor: AppColors.surfaceLight,
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.primary,
          surface: AppColors.surfaceLight,
          error: AppColors.error,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surfaceLight,
          elevation: 0,
          centerTitle: true,
        ),
        navigationRailTheme: const NavigationRailThemeData(
          backgroundColor: AppColors.surfaceLight,
          selectedIconTheme: IconThemeData(color: AppColors.primary),
          unselectedIconTheme: IconThemeData(color: AppColors.textGrey),
          selectedLabelTextStyle: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
          unselectedLabelTextStyle: TextStyle(color: AppColors.textGrey),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surfaceLight,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
          hintStyle: const TextStyle(color: AppColors.textGrey),
        ),
      );
}

class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return IconButton(
      icon: Icon(themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
      onPressed: () {
        ref.read(themeProvider.notifier).state =
            themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
      },
      tooltip: 'Toggle Day/Night Mode',
    );
  }
}
