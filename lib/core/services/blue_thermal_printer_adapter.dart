import 'dart:async';
import 'dart:typed_data';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import '../services/printer_service.dart';

class BlueThermalPrinterAdapter implements PrinterAdapter {
  final BlueThermalPrinter _printer = BlueThermalPrinter.instance;
  BluetoothDevice? _device;

  @override
  Future<void> connect(String macAddress) async {
    final devices = await _printer.getBondedDevices();
    final device = devices.firstWhere(
      (d) => d.address == macAddress,
      orElse: () => devices.isNotEmpty ? devices.first : throw Exception('No bonded printer found'),
    );
    _device = device;
    if (await isConnected()) return;
    await _printer.connect(device);
  }

  @override
  Future<void> disconnect() async {
    await _printer.disconnect();
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    if (!await isConnected()) {
      if (_device != null) {
        await _printer.connect(_device!);
      } else {
        throw Exception('Printer not connected');
      }
    }
    await _printer.writeBytes(Uint8List.fromList(bytes));
  }

  @override
  Future<bool> isConnected() async {
    final connected = await _printer.isConnected;
    return connected ?? false;
  }

  @override
  Future<List<dynamic>> getBondedDevices() async {
    return await _printer.getBondedDevices();
  }
}
