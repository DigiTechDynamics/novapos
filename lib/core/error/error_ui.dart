import 'package:flutter/material.dart';
import 'app_failure.dart';

/// Shows a themed SnackBar for any [AppFailure], with appropriate icons/colors.
void showFailureSnackBar(BuildContext context, AppFailure failure) {
  final (icon, color) = switch (failure) {
    DatabaseFailure() => (Icons.storage_rounded, Colors.redAccent),
    AuthFailure() => (Icons.lock_outline, Colors.orange),
    ValidationFailure() => (Icons.warning_amber_rounded, Colors.amber),
    NetworkFailure() => (Icons.wifi_off_rounded, Colors.blueGrey),
    PrinterFailure() => (Icons.print_disabled_rounded, Colors.deepOrange),
    UnknownFailure() => (Icons.error_outline, Colors.red),
  };

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      content: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              failure.message,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
      duration: const Duration(seconds: 4),
    ),
  );
}
