import 'package:flutter/material.dart';

class AppRoutes {
  static const login = '/login';
  static const pos = '/pos';
  static const dashboard = '/dashboard';
  static const products = '/products';
  static const reports = '/reports';
  static const settings = '/settings';
}

class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static Future<dynamic>? navigateTo(String routeName, {Object? arguments}) {
    return navigatorKey.currentState?.pushNamed(routeName, arguments: arguments);
  }

  static Future<dynamic>? replaceWith(String routeName, {Object? arguments}) {
    return navigatorKey.currentState?.pushReplacementNamed(routeName, arguments: arguments);
  }

  static Future<dynamic>? popAndPush(String routeName, {Object? arguments}) {
    return navigatorKey.currentState?.popAndPushNamed(routeName, arguments: arguments);
  }

  static void goBack() {
    return navigatorKey.currentState?.pop();
  }
}
