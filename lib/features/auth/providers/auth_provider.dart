import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/utils/security_utils.dart';
import '../../../core/providers/providers.dart';

enum UserRole { cashier, supervisor, none }

class AuthState {
  final bool isAuthenticated;
  final String? cashierName;
  final UserRole role;
  final String? error;

  AuthState({
    this.isAuthenticated = false,
    this.cashierName,
    this.role = UserRole.none,
    this.error,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    String? cashierName,
    UserRole? role,
    String? error,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      cashierName: cashierName ?? this.cashierName,
      role: role ?? this.role,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  final _storage = const FlutterSecureStorage();
  Timer? _logoutTimer;

  AuthNotifier(this._ref) : super(AuthState()) {
    _initAutoLogin();
  }

  Future<void> _initAutoLogin() async {
    final token = await _storage.read(key: 'auth_token');
    if (token != null) {
      final name = await _storage.read(key: 'cashier_name');
      final roleStr = await _storage.read(key: 'user_role');
      final role = UserRole.values.firstWhere(
        (e) => e.name == roleStr,
        orElse: () => UserRole.none,
      );

      if (role != UserRole.none) {
        state = state.copyWith(
          isAuthenticated: true,
          cashierName: name ?? 'User',
          role: role,
        );
        resetLogoutTimer();
      }
    }
  }

  Future<void> loginWithPin(String pin) async {
    final hashed = SecurityUtils.hashPin(pin);
    
    try {
      final repo = await _ref.read(userRepoProvider.future);
      final user = await repo.getByPinHash(hashed);

      if (user != null) {
        await _persistLogin(user.name, user.role);
        state = state.copyWith(
          isAuthenticated: true,
          cashierName: user.name,
          role: user.role,
          error: null,
        );
        resetLogoutTimer();
        
        final audit = await _ref.read(auditDaoProvider.future);
        await audit.insertLog(action: 'USER_LOGIN', metadata: {'name': user.name, 'role': user.role.name});
      } else {
        // Fallback for first-run if DB is not yet seeded or for development convenience
        final adminHash = SecurityUtils.hashPin('1234');
        final cashierHash = SecurityUtils.hashPin('4321');
        
        if (hashed == adminHash) {
          await _persistLogin('Admin', UserRole.supervisor);
          state = state.copyWith(
            isAuthenticated: true,
            cashierName: 'Admin',
            role: UserRole.supervisor,
            error: null,
          );
        } else if (hashed == cashierHash) {
          await _persistLogin('Cashier 01', UserRole.cashier);
          state = state.copyWith(
            isAuthenticated: true,
            cashierName: 'Cashier 01',
            role: UserRole.cashier,
            error: null,
          );
        } else {
          state = state.copyWith(isAuthenticated: false, error: 'Invalid PIN');
        }
      }
    } catch (e) {
      state = state.copyWith(isAuthenticated: false, error: 'Login Error: $e');
      final audit = await _ref.read(auditDaoProvider.future);
      await audit.insertLog(action: 'LOGIN_FAILURE', metadata: {'error': e.toString()});
    }
  }

  Future<void> _persistLogin(String name, UserRole role) async {
    await _storage.write(key: 'auth_token', value: 'session_active');
    await _storage.write(key: 'cashier_name', value: name);
    await _storage.write(key: 'user_role', value: role.name);
  }

  Future<void> logout() async {
    _logoutTimer?.cancel();
    _logoutTimer = null;
    final name = state.cashierName;
    await _storage.deleteAll();
    state = AuthState();
    
    final audit = await _ref.read(auditDaoProvider.future);
    await audit.insertLog(action: 'USER_LOGOUT', metadata: {'name': name});
  }

  void resetLogoutTimer() async {
    _logoutTimer?.cancel();
    if (!state.isAuthenticated) return;

    // Get timeout from settings
    int minutes = 30;
    bool enabled = false;
    try {
      final settings = await _ref.read(settingsProvider.future);
      minutes = settings.autoLogoutMinutes;
      enabled = settings.autoLogoutEnabled;
    } catch (_) {}

    if (!enabled || minutes <= 0) return; // Disabled

    _logoutTimer = Timer(Duration(minutes: minutes), () {
      debugPrint('[AUTH] Auto-logout triggered due to inactivity');
      logout();
    });
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
