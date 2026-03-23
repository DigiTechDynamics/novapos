import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/numeric_keypad.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _onKeyPress(String value) {
    if (_pin.length < 4) {
      setState(() {
        _pin += value;
      });
      if (_pin.length == 4) {
        _submitPin();
      }
    }
  }

  void _onBackspace() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
      });
    }
  }

  Future<void> _submitPin() async {
    final authNotifier = ref.read(authProvider.notifier);
    await authNotifier.loginWithPin(_pin);

    if (!mounted) return;
    final authState = ref.read(authProvider);
    if (authState.isAuthenticated) {
      // Navigate to the main shell on successful login.
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } else {
      _shakeController.forward(from: 0.0);
      setState(() {
        _pin = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authState.error ?? 'Invalid PIN',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.point_of_sale, size: 80, color: AppColors.primary),
            const SizedBox(height: 16),
            Text('NovaPOS', style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 32),
            const Text(
              'Enter your PIN to login',
              style: TextStyle(fontSize: 18, color: AppColors.textGrey),
            ),
            const SizedBox(height: 24),

            // Shake Animation for PIN Display
            AnimatedBuilder(
              animation: _shakeController,
              builder: (context, child) {
                final sineValue = sin(_shakeController.value * 4 * pi);
                final dx = sineValue * 12;
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              index < _pin.length
                                  ? AppColors.primary
                                  : Theme.of(context).cardColor,
                          border:
                              index < _pin.length
                                  ? null
                                  : Border.all(color: AppColors.textGrey),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
            const SizedBox(height: 48),

            NumericKeypad(onKeyPress: _onKeyPress, onBackspace: _onBackspace),
          ],
        ),
      ),
    );
  }
}
