import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/receipt_models.dart';
import '../utils/esc_pos_utils.dart';

abstract class PrinterAdapter {
  Future<void> connect(String macAddress);
  Future<void> disconnect();
  Future<void> writeBytes(List<int> bytes);
  Future<bool> isConnected();
  Future<List<dynamic>> getBondedDevices();
}

class MockPrinterAdapter implements PrinterAdapter {
  bool _connected = false;

  @override
  Future<void> connect(String macAddress) async {
    debugPrint('MockPrinter: Connecting to \$macAddress...');
    await Future.delayed(const Duration(milliseconds: 500));
    _connected = true;
    debugPrint('MockPrinter: Connected.');
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
    debugPrint('MockPrinter: Disconnected.');
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    debugPrint('MockPrinter: Writing \${bytes.length} bytes to paper...');
    // Log readable text (approximate)
    final text = String.fromCharCodes(
      bytes.where((b) => b >= 32 && b <= 126 || b == 10),
    );
    debugPrint(
      '\n--- PRINT OUTPUT START ---\n$text\n--- PRINT OUTPUT END ---\n',
    );
  }

  @override
  Future<bool> isConnected() async => _connected;

  @override
  Future<List<dynamic>> getBondedDevices() async => [];
}

class PrinterService {
  final PrinterAdapter adapter;
  final ReceiptBuilder builder;
  String? printerMac;

  PrinterService({required this.adapter, required this.builder, this.printerMac});

  Future<void> printReceipt(ReceiptData data) async {
    if (!await adapter.isConnected()) {
      await adapter.connect(printerMac ?? 'AUTO_DISCOVER');
    }
    final bytes = builder.build(data);
    await adapter.writeBytes(bytes);
  }
}

class PrintJob {
  final ReceiptData data;
  int attempts = 0;
  PrintJob(this.data);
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
        job.attempts++;
        debugPrint(
          'PrintQueue: Error \${e.toString()}. Retry \${job.attempts}/3',
        );
        if (job.attempts >= 3) {
          _queue.removeAt(0);
        } else {
          await Future.delayed(Duration(seconds: 2 * job.attempts));
        }
      }
    }
    _processing = false;
  }
}
