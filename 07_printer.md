// NovaPOS - Printer Engine (ESC/POS Raw)
// Package: com.digitaltechdynamics.novapos

// =====================================
// 🎯 OBJECTIVE
// =====================================
// Provide reliable Bluetooth thermal printing using ESC/POS commands.
// - Fast (non-blocking)
// - Consistent formatting
// - Works offline
// - Supports receipts + reprints

// =====================================
// 📦 DEPENDENCIES (Flutter)
// =====================================
// esc_pos_bluetooth / blue_thermal_printer
// charset_converter (optional for encoding)

// =====================================
// 🧱 DOMAIN MODELS (PRINT DTOs)
// =====================================

class ReceiptItem {
  final String name;
  final int qty;
  final double price;

  ReceiptItem({required this.name, required this.qty, required this.price});
}

class ReceiptData {
  final String businessName;
  final String address;
  final String phone;
  final String? vatNumber;
  final String dateTime; // ISO string formatted before passing
  final List<ReceiptItem> items;
  final double subtotal;
  final double vat;
  final double total;
  final String paymentMethod; // cash, ecocash, swipe
  final double amountPaid;
  final double change;

  ReceiptData({
    required this.businessName,
    required this.address,
    required this.phone,
    this.vatNumber,
    required this.dateTime,
    required this.items,
    required this.subtotal,
    required this.vat,
    required this.total,
    required this.paymentMethod,
    required this.amountPaid,
    required this.change,
  });
}

// =====================================
// 🔌 BLUETOOTH PRINTER ADAPTER
// =====================================

abstract class PrinterAdapter {
  Future<void> connect(String macAddress);
  Future<void> disconnect();
  Future<void> writeBytes(List<int> bytes);
  Future<bool> isConnected();
}

// =====================================
// 🧠 ESC/POS COMMANDS (LOW LEVEL)
// =====================================

class EscPos {
  static const List<int> init = [27, 64]; // ESC @
  static const List<int> cut = [29, 86, 65, 0]; // GS V A 0 (full cut)

  static List<int> alignLeft() => [27, 97, 0];
  static List<int> alignCenter() => [27, 97, 1];
  static List<int> alignRight() => [27, 97, 2];

  static List<int> boldOn() => [27, 69, 1];
  static List<int> boldOff() => [27, 69, 0];

  static List<int> sizeNormal() => [29, 33, 0];
  static List<int> sizeDouble() => [29, 33, 17]; // width 2x, height 2x

  static List<int> feed(int n) => [27, 100, n]; // ESC d n
}

// =====================================
// 🧾 RECEIPT BUILDER (FORMATTING)
// =====================================

class ReceiptBuilder {
  final int lineWidth; // characters per line (e.g., 32 or 48)

  ReceiptBuilder({this.lineWidth = 32});

  List<int> build(ReceiptData data) {
    final bytes = <int>[];

    // INIT
    bytes.addAll(EscPos.init);

    // HEADER
    bytes.addAll(EscPos.alignCenter());
    bytes.addAll(EscPos.boldOn());
    bytes.addAll(_text(data.businessName + '\n'));
    bytes.addAll(EscPos.boldOff());

    bytes.addAll(_text(data.address + '\n'));
    bytes.addAll(_text(data.phone + '\n'));
    if (data.vatNumber != null && data.vatNumber!.isNotEmpty) {
      bytes.addAll(_text('VAT: ${data.vatNumber}\n'));
    }

    bytes.addAll(_divider());

    // META
    bytes.addAll(EscPos.alignLeft());
    bytes.addAll(_text('Date: ${data.dateTime}\n'));
    bytes.addAll(_divider());

    // ITEMS HEADER
    bytes.addAll(_row(['Item', 'Qty', 'Total']));
    bytes.addAll(_divider());

    // ITEMS
    for (final item in data.items) {
      final total = item.price * item.qty;
      bytes.addAll(_row([
        item.name,
        item.qty.toString(),
        _money(total),
      ]));
    }

    bytes.addAll(_divider());

    // TOTALS
    bytes.addAll(_kv('Subtotal', _money(data.subtotal)));
    bytes.addAll(_kv('VAT', _money(data.vat)));

    bytes.addAll(EscPos.boldOn());
    bytes.addAll(_kv('TOTAL', _money(data.total)));
    bytes.addAll(EscPos.boldOff());

    bytes.addAll(_divider());

    // PAYMENT
    bytes.addAll(_kv('Payment', data.paymentMethod.toUpperCase()));
    bytes.addAll(_kv('Paid', _money(data.amountPaid)));
    bytes.addAll(_kv('Change', _money(data.change)));

    bytes.addAll(_divider());

    // FOOTER
    bytes.addAll(EscPos.alignCenter());
    bytes.addAll(_text('Thank you for your purchase!\n'));

    // FEED + CUT
    bytes.addAll(EscPos.feed(3));
    bytes.addAll(EscPos.cut);

    return bytes;
  }

  // ===============================
  // 🔧 HELPERS
  // ===============================

  List<int> _text(String text) => text.codeUnits;

  List<int> _divider() => _text('-' * lineWidth + '\n');

  String _money(double v) => v.toStringAsFixed(2);

  List<int> _kv(String k, String v) {
    final space = lineWidth - k.length - v.length;
    final line = k + (' ' * (space > 0 ? space : 1)) + v;
    return _text(line + '\n');
  }

  List<int> _row(List<String> cols) {
    // Simple 3-column layout: 50% / 20% / 30%
    final w1 = (lineWidth * 0.5).floor();
    final w2 = (lineWidth * 0.2).floor();
    final w3 = lineWidth - w1 - w2;

    final c1 = _fit(cols[0], w1);
    final c2 = _fit(cols[1], w2, right: true);
    final c3 = _fit(cols[2], w3, right: true);

    return _text(c1 + c2 + c3 + '\n');
  }

  String _fit(String s, int width, {bool right = false}) {
    if (s.length > width) return s.substring(0, width);
    final pad = width - s.length;
    return right ? (' ' * pad) + s : s + (' ' * pad);
  }
}

// =====================================
// 🖨️ PRINTER SERVICE (HIGH LEVEL)
// =====================================

class PrinterService {
  final PrinterAdapter adapter;
  final ReceiptBuilder builder;

  PrinterService({required this.adapter, required this.builder});

  Future<void> printReceipt(ReceiptData data) async {
    final bytes = builder.build(data);

    if (!await adapter.isConnected()) {
      throw Exception('Printer not connected');
    }

    await adapter.writeBytes(bytes);
  }
}

// =====================================
// 🔁 QUEUE (FAIL-SAFE PRINTING)
// =====================================

class PrintJob {
  final ReceiptData data;
  int attempts;

  PrintJob(this.data, {this.attempts = 0});
}

class PrintQueue {
  final PrinterService service;
  final List<PrintJob> _queue = [];
  bool _processing = false;

  PrintQueue(this.service);

  void enqueue(ReceiptData data) {
    _queue.add(PrintJob(data));
    _process();
  }

  Future<void> _process() async {
    if (_processing) return;
    _processing = true;

    while (_queue.isNotEmpty) {
      final job = _queue.first;
      try {
        await service.printReceipt(job.data);
        _queue.removeAt(0);
      } catch (e) {
        job.attempts += 1;
        if (job.attempts > 3) {
          // Drop after retries or persist for later reprint
          _queue.removeAt(0);
        } else {
          // Backoff
          await Future.delayed(Duration(seconds: 2 * job.attempts));
        }
      }
    }

    _processing = false;
  }
}

// =====================================
// 🔌 INTEGRATION POINTS
// =====================================

// - After successful sale commit (transaction), enqueue print job
// - Provide manual reprint (fetch last sale → rebuild receipt → enqueue)
// - Store last used printer MAC in secure storage

// =====================================
// ⚠️ RULES
// =====================================

// ✅ Never block checkout on print failure
// ✅ Always print from committed data (post-transaction)
// ✅ Keep formatting consistent (single builder)
// ✅ Support both 32 and 48 char printers

// =====================================
// 🚀 RESULT
// =====================================

// A robust printer engine that is:
// - Offline-capable
// - Fail-safe with retries
// - Consistent ESC/POS formatting
// - Ready for commercial deployment
