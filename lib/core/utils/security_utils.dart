import 'dart:convert';
import 'package:crypto/crypto.dart';

class SecurityUtils {
  static const String _globalSalt = "nova_pos_production_salt_2026";

  static String hashPin(String pin) {
    final bytes = utf8.encode(pin + _globalSalt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static bool verifyPin(String pin, String hashedPin) {
    return hashPin(pin) == hashedPin;
  }
}
