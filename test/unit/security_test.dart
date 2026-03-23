import 'package:flutter_test/flutter_test.dart';
import 'package:novapos_android/core/utils/security_utils.dart';
import 'package:novapos_android/core/utils/esc_pos_utils.dart';
import 'package:novapos_android/core/models/receipt_models.dart';

void main() {
  group('SecurityUtils Tests', () {
    test('hashPin returns a consistent SHA-256 hash', () {
      const pin = '1234';
      final hash1 = SecurityUtils.hashPin(pin);
      final hash2 = SecurityUtils.hashPin(pin);
      
      expect(hash1, equals(hash2));
      expect(hash1.length, equals(64)); 
    });

    test('verifyPin correct vs incorrect PIN', () {
      const pin = '1234';
      final hash = SecurityUtils.hashPin(pin);
      
      expect(SecurityUtils.verifyPin(pin, hash), isTrue);
      expect(SecurityUtils.verifyPin('wrong', hash), isFalse);
    });
  });

  group('ReceiptBuilder Tests', () {
    final builder = ReceiptBuilder(lineWidth: 32);
    final data = ReceiptData(
      businessName: 'Test Shop',
      address: 'Test Addr',
      phone: '123',
      dateTime: '2026-03-19',
      cashierName: 'Test Cashier',
      items: [ReceiptItem(name: 'Bread', qty: 2, price: 10.0)],
      subtotal: 20.0,
      vat: 3.0,
      vatPercentage: 15.0,
      vatNumber: 'VAT123',
      total: 23.0,
      paymentMethod: 'cash',
      amountPaid: 30.0,
      change: 7.0,
    );

    test('build() produces bytes starting with ESC @ (init)', () {
      final bytes = builder.build(data);
      expect(bytes.sublist(0, 2), equals([27, 64])); 
    });

    test('build() includes business name in output', () {
      final bytes = builder.build(data);
      final text = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
      expect(text, contains('Test Shop'));
    });

    test('build() includes totals correctly', () {
      final bytes = builder.build(data);
      final text = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
      expect(text, contains('TOTAL'));
      expect(text, contains('23.00'));
      expect(text, contains('Bread'));
    });
  });
}
