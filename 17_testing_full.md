// NovaPOS Theme System (Production Grade)
// Package: com.digitaltechdynamics.novapos

// =====================================
// 🎯 OBJECTIVE
// =====================================
// Centralized theme system for:
// - Consistent UI/UX
// - Dark/Light mode support
// - Scalable design system

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// =====================================
// 🎨 COLOR PALETTE
// =====================================

class AppColors {
  static const primary = Color(0xFF00C896);
  static const backgroundDark = Color(0xFF0B1E2D);
  static const surfaceDark = Color(0xFF1F2A37);

  static const backgroundLight = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFF5F5F5);

  static const textDark = Colors.white;
  static const textLight = Colors.black;
}

// =====================================
// 🌓 THEME PROVIDER
// =====================================

final themeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

// =====================================
// 🌙 DARK THEME
// =====================================

ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.backgroundDark,
  primaryColor: AppColors.primary,
  cardColor: AppColors.surfaceDark,

  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.surfaceDark,
    elevation: 0,
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  ),
);

// =====================================
// ☀️ LIGHT THEME
// =====================================

ThemeData lightTheme = ThemeData(
  brightness: Brightness.light,
  scaffoldBackgroundColor: AppColors.backgroundLight,
  primaryColor: AppColors.primary,
  cardColor: AppColors.surfaceLight,

  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.surfaceLight,
    elevation: 0,
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  ),
);

// =====================================
// 📱 APP INTEGRATION
// =====================================

class NovaPOSApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      home: Placeholder(),
    );
  }
}

// =====================================
// 🔁 THEME TOGGLE
// =====================================

class ThemeToggleButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return IconButton(
      icon: Icon(themeMode == ThemeMode.dark
          ? Icons.light_mode
          : Icons.dark_mode),
      onPressed: () {
        ref.read(themeProvider.notifier).state =
            themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
      },
    );
  }
}

// =====================================
// 🚀 RESULT
// =====================================

// A centralized theme system that:
// - Supports dark/light mode
// - Ensures consistent design
// - Scales across all screens
