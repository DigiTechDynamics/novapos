import '../models/receipt_models.dart';

class EscPos {
  static const List<int> init = [27, 64];
  static const List<int> cut = [29, 86, 65, 0];
  static const List<int> feed3 = [27, 100, 3];

  static List<int> alignCenter() => [27, 97, 1];
  static List<int> alignLeft() => [27, 97, 0];
  static List<int> boldOn() => [27, 69, 1];
  static List<int> boldOff() => [27, 69, 0];
}

class ReceiptBuilder {
  final int lineWidth; // e.g., 32 for 58mm or 48 for 80mm

  ReceiptBuilder({this.lineWidth = 32});

  List<int> build(ReceiptData data) {
    final bytes = <int>[];

    bytes.addAll(EscPos.init);

    // Header
    bytes.addAll(EscPos.alignCenter());
    bytes.addAll(EscPos.boldOn());
    bytes.addAll(_text('${data.businessName}\n'));
    bytes.addAll(EscPos.boldOff());
    bytes.addAll(_text('${data.address}\n'));
    bytes.addAll(_text('${data.phone}\n'));
    if (data.vatNumber != null) bytes.addAll(_text('VAT: ${data.vatNumber}\n'));
    bytes.addAll(_divider());

    // Meta
    bytes.addAll(EscPos.alignLeft());
    bytes.addAll(_text('Date: ${data.dateTime}\n'));
    bytes.addAll(_text('Cashier: ${data.cashierName}\n'));
    bytes.addAll(_divider());

    // Items
    bytes.addAll(_row(['Item', 'Qty', 'Total']));
    bytes.addAll(_divider());
    for (final item in data.items) {
      bytes.addAll(
        _row([
          item.name,
          item.qty.toString(),
          (item.price * item.qty).toStringAsFixed(2),
        ]),
      );
    }
    bytes.addAll(_divider());

    // Totals
    bytes.addAll(_kv('Subtotal', data.subtotal.toStringAsFixed(2)));
    bytes.addAll(_kv('VAT', data.vat.toStringAsFixed(2)));
    bytes.addAll(EscPos.boldOn());
    bytes.addAll(_kv('TOTAL', data.total.toStringAsFixed(2)));
    bytes.addAll(EscPos.boldOff());
    bytes.addAll(_divider());

    // Payments
    bytes.addAll(
      _kv('Paid (${data.paymentMethod})', data.amountPaid.toStringAsFixed(2)),
    );
    bytes.addAll(_kv('Change', data.change.toStringAsFixed(2)));
    bytes.addAll(_divider());

    // Footer
    bytes.addAll(EscPos.alignCenter());
    bytes.addAll(_text('Thank you for shopping!\n'));
    bytes.addAll(EscPos.feed3);
    bytes.addAll(EscPos.cut);

    return bytes;
  }

  List<int> _text(String text) => text.codeUnits;

  List<int> _divider() => _text('-' * lineWidth + '\n');

  List<int> _kv(String k, String v) {
    final space = lineWidth - k.length - v.length;
    final line = k + (' ' * (space > 0 ? space : 1)) + v;
    return _text('$line\n');
  }

  List<int> _row(List<String> cols) {
    final w1 = (lineWidth * 0.5).floor();
    final w2 = (lineWidth * 0.2).floor();
    final w3 = lineWidth - w1 - w2;

    final c1 = _fit(cols[0], w1);
    final c2 = _fit(cols[1], w2, right: true);
    final c3 = _fit(cols[2], w3, right: true);

    return _text('$c1$c2$c3\n');
  }

  String _fit(String s, int width, {bool right = false}) {
    if (s.length > width) return s.substring(0, width);
    final pad = width - s.length;
    return right ? (' ' * pad) + s : s + (' ' * pad);
  }
}
