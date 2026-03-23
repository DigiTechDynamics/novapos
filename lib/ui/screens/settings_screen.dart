import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/sync_service.dart';
import '../../core/data/dao/settings_dao.dart';
import '../../core/models/user_model.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/providers.dart';
import '../../core/utils/security_utils.dart';
import '../../features/auth/providers/auth_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../widgets/app_card.dart';
import '../../core/repositories/settings_repository.dart';
import '../../core/services/blue_thermal_printer_adapter.dart';
import '../../core/models/receipt_models.dart';
import '../../core/services/printer_service.dart';

// ── provider moved to providers.dart ──────────────────────────────────────────

final _staffProvider = FutureProvider<List<AppUser>>((ref) async {
  final repo = await ref.watch(userRepoProvider.future);
  return repo.getUsers();
});

enum _SettingsTab { general, staff, receipt, printer, security }

// ── screen ─────────────────────────────────────────────────────────────────────
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  _SettingsTab _tab = _SettingsTab.general;

  @override
  void initState() {
    super.initState();
    // Default to security if not supervisor
    final role = ref.read(authProvider).role;
    if (role != UserRole.supervisor) {
      _tab = _SettingsTab.security;
    }
  }

  // form controllers
  late final TextEditingController _bizName;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _vatNo;
  late final TextEditingController _vatPct;
  late final TextEditingController _currency;
  late final TextEditingController _autoLogoutMins;
  late final TextEditingController _cloudSyncUrl;
  late final TextEditingController _cloudApiKey;
  bool _controllersInitialised = false;
  Timer? _debounce;
  bool _saving = false;
  bool _saved = false;

  @override
  void dispose() {
    _debounce?.cancel();
    if (_controllersInitialised) {
      _bizName.dispose();
      _address.dispose();
      _phone.dispose();
      _vatNo.dispose();
      _vatPct.dispose();
      _currency.dispose();
      _autoLogoutMins.dispose();
      _cloudSyncUrl.dispose();
      _cloudApiKey.dispose();
    }
    super.dispose();
  }

  void _initControllers(AppSettings s) {
    if (_controllersInitialised) return;
    _bizName = TextEditingController(text: s.businessName);
    _address = TextEditingController(text: s.address);
    _phone = TextEditingController(text: s.phone);
    _vatNo = TextEditingController(text: s.vatNumber);
    _vatPct = TextEditingController(text: s.vatPercentage.toString());
    _currency = TextEditingController(text: s.currency);
    _autoLogoutMins = TextEditingController(text: s.autoLogoutMinutes.toString());
    _cloudSyncUrl = TextEditingController(text: s.cloudSyncUrl);
    _cloudApiKey = TextEditingController(text: s.cloudApiKey);
    // attach listeners for auto-save
    for (final ctrl in [_bizName, _address, _phone, _vatNo, _vatPct, _currency, _autoLogoutMins, _cloudSyncUrl, _cloudApiKey]) {
      ctrl.addListener(_onFieldChanged);
    }
    _controllersInitialised = true;
  }

  void _onFieldChanged() {
    _debounce?.cancel();
    if (mounted) setState(() => _saved = false);
    _debounce = Timer(const Duration(milliseconds: 800), () {
      _save();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _buildSidebar(ref.watch(authProvider).role),
            Expanded(child: _buildContent()),
          ]),
        ),
      ]),
    );
  }

  // ── HEADER ───────────────────────────────────────────────────────────────────
  Widget _buildHeader() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border(
              bottom: BorderSide(color: AppTheme.backgroundDark, width: 1)),
        ),
        child: Row(children: [
          const Icon(Icons.settings, color: AppColors.primary, size: 26),
          const SizedBox(width: 12),
          const Text('Settings',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Spacer(),
          // live save indicator
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _saving
                ? const Row(key: ValueKey('saving'), mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(width: 14, height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('Saving…', style: TextStyle(color: AppTheme.textGrey, fontSize: 12)),
                  ])
                : _saved
                    ? const Row(key: ValueKey('saved'), mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 16),
                        SizedBox(width: 6),
                        Text('Saved', style: TextStyle(color: Colors.green, fontSize: 12)),
                      ])
                    : const SizedBox.shrink(key: ValueKey('idle')),
          ),
        ]),
      );

  // ── SIDEBAR ──────────────────────────────────────────────────────────────────
  Widget _buildSidebar(UserRole role) => Container(
        width: 220,
        height: double.infinity,
        color: AppTheme.backgroundDark,
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          if (role == UserRole.supervisor) ...[
            _SidebarItem(
              icon: Icons.tune,
              label: 'General',
              selected: _tab == _SettingsTab.general,
              onTap: () => setState(() => _tab = _SettingsTab.general),
            ),
            const SizedBox(height: 4),
            _SidebarItem(
              icon: Icons.people_outline,
              label: 'Staff Management',
              selected: _tab == _SettingsTab.staff,
              onTap: () => setState(() => _tab = _SettingsTab.staff),
            ),
            const SizedBox(height: 4),
            _SidebarItem(
              icon: Icons.receipt_long,
              label: 'Receipt',
              selected: _tab == _SettingsTab.receipt,
              onTap: () => setState(() => _tab = _SettingsTab.receipt),
            ),
            const SizedBox(height: 4),
          ],
          _SidebarItem(
            icon: Icons.security,
            label: 'Security & PIN',
            selected: _tab == _SettingsTab.security,
            onTap: () => setState(() => _tab = _SettingsTab.security),
          ),
        ]),
      );

  // ── CONTENT ──────────────────────────────────────────────────────────────────
  Widget _buildContent() {
    final settingsAsync = ref.watch(settingsProvider);
    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, stack) => Center(child: Text('Error: $e')),
      data: (settings) {
        _initControllers(settings);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: switch (_tab) {
            _SettingsTab.general => _buildGeneral(settings),
            _SettingsTab.staff => _buildStaff(),
            _SettingsTab.receipt => _buildReceipt(settings),
            _SettingsTab.printer => _buildPrinter(settings),
            _SettingsTab.security => _buildSecurity(settings),
          },
        );
      },
    );
  }

  // ── GENERAL TAB ──────────────────────────────────────────────────────────────
  Widget _buildGeneral(AppSettings settings) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader('Business Information',
              Icons.store_mall_directory_outlined),
          const SizedBox(height: 16),
          _SettingsCard(children: [
            _SettingsField(label: 'Business Name', controller: _bizName,
                hint: 'My Store Ltd'),
            _SettingsField(label: 'Address', controller: _address,
                hint: '123 Main Street, City'),
            _SettingsField(label: 'Phone Number', controller: _phone,
                hint: '+1 555 000 0000',
                keyboard: TextInputType.phone),
          ]),
          const SizedBox(height: 24),
          _SectionHeader('Tax Configuration', Icons.percent),
          const SizedBox(height: 16),
          _SettingsCard(children: [
            _SettingsField(label: 'VAT Registration Number', controller: _vatNo,
                hint: 'VAT-123456789'),
            Row(children: [
              Expanded(
                child: _SettingsField(
                    label: 'VAT Percentage (%)',
                    controller: _vatPct,
                    hint: '15',
                    keyboard: TextInputType.number),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _SettingsField(
                    label: 'Currency Code',
                    controller: _currency,
                    hint: 'USD'),
              ),
            ]),
          ]),
          const SizedBox(height: 24),
          _SectionHeader('Cloud Sync', Icons.cloud_sync_outlined),
          const SizedBox(height: 16),
          _SettingsCard(children: [
            _SettingsField(
              label: 'Server URL',
              controller: _cloudSyncUrl,
              hint: 'https://api.novapos.com/v1',
            ),
            _SettingsField(
              label: 'API Key / Secret',
              controller: _cloudApiKey,
              hint: 'sk_live_...',
              obscure: true,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.sync, size: 18),
                label: const Text('Sync Now'),
                onPressed: () async {
                  try {
                    final syncSvc = await ref.read(syncServiceProvider.future);
                    await syncSvc.runOnce();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Sync completed successfully.')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Sync failed: $e'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ],
      );

  // ── RECEIPT TAB ──────────────────────────────────────────────────────────────
  Widget _buildReceipt(AppSettings settings) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader('Receipt Preview', Icons.receipt),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: _SettingsCard(children: [
                _InfoRow('Business Name', settings.businessName),
                _InfoRow('Address', settings.address.isEmpty ? '—' : settings.address),
                _InfoRow('Phone', settings.phone.isEmpty ? '—' : settings.phone),
                _InfoRow('VAT No.', settings.vatNumber.isEmpty ? '—' : settings.vatNumber),
                _InfoRow('VAT Rate', '${settings.vatPercentage}%'),
                _InfoRow('Currency', settings.currency),
              ]),
            ),
            const SizedBox(width: 24),
            Container(
              width: 280,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                    color: Colors.black87, fontFamily: 'monospace', fontSize: 12),
                child: Column(children: [
                  Text(settings.businessName,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black)),
                  if (settings.address.isNotEmpty)
                    Text(settings.address,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  const SizedBox(height: 8),
                  const Divider(color: Colors.black26),
                  _ReceiptRow('Item 1', '${settings.currency}1.50'),
                  _ReceiptRow('Item 2', '${settings.currency}2.00'),
                  const Divider(color: Colors.black26),
                  _ReceiptRow('Subtotal', '${settings.currency}3.50'),
                  _ReceiptRow(
                      'VAT (${settings.vatPercentage}%)',
                      '${settings.currency}${(3.50 * settings.vatPercentage / 100).toStringAsFixed(2)}'),
                  const Divider(color: Colors.black26),
                  _ReceiptRow('TOTAL',
                      '${settings.currency}${(3.50 * (1 + settings.vatPercentage / 100)).toStringAsFixed(2)}',
                      bold: true),
                  const SizedBox(height: 8),
                  const Text('Thank you for your purchase!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: Colors.black45)),
                ]),
              ),
            ),
          ]),
        ],
      );

  // ── SECURITY TAB ─────────────────────────────────────────────────────────────
  Widget _buildSecurity(AppSettings settings) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader('PIN Management', Icons.lock_outline),
          const SizedBox(height: 16),
          _SettingsCard(children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.primary.withAlpha(60)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'PINs are stored as secure hashes. Current demo PINs:\n'
                    '• Admin/Supervisor: 1234\n'
                    '• Cashier: 4321',
                    style: TextStyle(
                        color: AppColors.primary, fontSize: 13, height: 1.5),
                  ),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 24),
          _SectionHeader('Session Settings', Icons.timer_outlined),
          const SizedBox(height: 16),
          _SettingsCard(children: [
            Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Auto-logout after inactivity',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    const Text('Automatically log out after a period of no activity',
                        style: TextStyle(
                            color: AppTheme.textGrey, fontSize: 12)),
                  ],
                ),
              ),
              Switch(
                value: settings.autoLogoutEnabled,
                  onChanged: (v) async {
                    final repo = await ref.read(settingsRepoProvider.future);
                    await repo.saveSettings(settings.copyWith(autoLogoutEnabled: v));
                    ref.invalidate(settingsProvider);
                  },
                activeColor: AppColors.primary,
              ),
            ]),
            if (settings.autoLogoutEnabled) ...[
              const SizedBox(height: 12),
              _SettingsField(
                label: 'Logout after (minutes)',
                controller: _autoLogoutMins,
                hint: '30',
                keyboard: TextInputType.number,
              ),
            ],
          ]),
        ],
      );

  // ── STAFF ───────────────────────────────────────────────────────────────────
  Widget _buildStaff() {
    final staffAsync = ref.watch(_staffProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const _SectionHeader('Staff Members', Icons.people_outline),
        ElevatedButton.icon(
          onPressed: _showAddStaffDialog,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Staff'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size(120, 40),
          ),
        ),
      ]),
      const SizedBox(height: 16),
      _SettingsCard(
        children: [
          staffAsync.when(
            data: (users) => users.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('No staff members yet.')),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withAlpha(50),
                          child: Text(user.name[0].toUpperCase(),
                              style: const TextStyle(color: AppColors.primary)),
                        ),
                        title: Text(user.name,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(user.role.name.toUpperCase(),
                            style: const TextStyle(fontSize: 12)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _deleteStaff(user.id!),
                        ),
                      );
                    },
                  ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
          ),
        ],
      ),
    ]);
  }

  Future<void> _showAddStaffDialog() async {
    final name = TextEditingController();
    final pin = TextEditingController();
    UserRole selectedRole = UserRole.cashier;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add New Staff Member'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pin,
              decoration: const InputDecoration(labelText: '4-Digit PIN'),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 4,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<UserRole>(
              value: selectedRole,
              decoration: const InputDecoration(labelText: 'Role'),
              items: [UserRole.cashier, UserRole.supervisor]
                  .map((r) => DropdownMenuItem(value: r, child: Text(r.name.toUpperCase())))
                  .toList(),
              onChanged: (v) => setDialogState(() => selectedRole = v!),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (name.text.isEmpty || pin.text.length < 4) return;
                final repo = await ref.read(userRepoProvider.future);
                await repo.addUser(AppUser(
                  name: name.text.trim(),
                  pinHash: SecurityUtils.hashPin(pin.text),
                  role: selectedRole,
                ));
                ref.invalidate(_staffProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Add Staff'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteStaff(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Staff Member?'),
        content: const Text('This will deactivate the staff account.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final repo = await ref.read(userRepoProvider.future);
      await repo.deleteUser(id);
      ref.invalidate(_staffProvider);
    }
  }

  // ── PRINTER TAB ─────────────────────────────────────────────────────────────
  List<dynamic> _devices = [];
  bool _scanning = false;

  Future<void> _scanDevices() async {
    if (kIsWeb) return;
    setState(() => _scanning = true);
    try {
      // Re-read blue_thermal_printer logic:
      // We use the dynamic type to avoid compilation errors on web for the specific class
      final instance = ref.read(printerAdapterProvider);
      // In this specific case, we'll access the instance directly if needed
      // But for compilation safety on web, we use dynamic if necessary.
      // Actually, we can check if instance is BlueThermalPrinterAdapter
      if (instance is BlueThermalPrinterAdapter) {
         final devices = await instance.getBondedDevices();
         setState(() => _devices = devices);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bluetooth scan failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _savePrinter(dynamic d) async {
    if (kIsWeb) return;
    final repo = await ref.read(settingsRepoProvider.future);
    final current = await ref.read(settingsProvider.future);
    await repo.saveSettings(current.copyWith(
      printerMac: d.address,
      printerName: d.name,
    ));
    ref.invalidate(settingsProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Printer ${d.name} saved.')),
      );
    }
  }

  Widget _buildPrinter(AppSettings settings) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader('POS Printer', Icons.print_outlined),
          const SizedBox(height: 16),
          _SettingsCard(children: [
            Row(children: [
              const Icon(Icons.bluetooth, color: Colors.blue, size: 20),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Selected Printer', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(settings.printerName ?? 'None selected',
                    style: TextStyle(color: settings.printerName == null ? AppColors.error : AppTheme.textGrey, fontSize: 13)),
              ]),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _scanning ? null : _scanDevices,
                icon: _scanning
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.search, size: 18),
                label: Text(_scanning ? 'Scanning…' : 'Scan for Bonded Devices'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              ),
            ]),
          ]),
          if (_devices.isNotEmpty) ...[
            const SizedBox(height: 24),
            const _SectionHeader('Available Devices', Icons.devices_other),
            const SizedBox(height: 16),
            _SettingsCard(
              children: [
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _devices.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final d = _devices[i];
                    final isSelected = d.address == settings.printerMac;
                    return ListTile(
                      title: Text(d.name ?? 'Unknown Device', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(d.address ?? 'No MAC'),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : OutlinedButton(
                              onPressed: () => _savePrinter(d),
                              child: const Text('Select'),
                            ),
                    );
                  },
                ),
              ],
            ),
          ],
          const SizedBox(height: 32),
          _SectionHeader('Test Print', Icons.receipt_long),
          const SizedBox(height: 16),
          _SettingsCard(children: [
            const Text('Verify your printer connection and formatting.', style: TextStyle(color: AppTheme.textGrey, fontSize: 13)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.print, size: 18),
                label: const Text('Send Test Receipt'),
                onPressed: settings.printerMac == null
                    ? null
                    : () {
                        // Create a dummy receipt
                        final testReceipt = ReceiptData(
                          businessName: settings.businessName,
                          address: settings.address,
                          phone: settings.phone,
                          vatNumber: settings.vatNumber,
                          dateTime: DateTime.now().toString(),
                          cashierName: 'System Test',
                          items: [ReceiptItem(name: 'TEST PRODUCT', qty: 1, price: 1.00)],
                          subtotal: 1.00,
                          vat: 0.15,
                          total: 1.15,
                          paymentMethod: 'cash',
                          amountPaid: 1.15,
                          change: 0,
                          vatPercentage: settings.vatPercentage,
                        );
                        ref.read(printQueueProvider).enqueue(testReceipt);
                      },
              ),
            ),
          ]),
        ],
      );

  // ── AUTO-SAVE ────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    if (!_controllersInitialised) return;
    setState(() { _saving = true; _saved = false; });
    try {
      final updated = AppSettings(
        businessName: _bizName.text.trim().isEmpty ? 'NovaPOS Business' : _bizName.text.trim(),
        address: _address.text.trim(),
        phone: _phone.text.trim(),
        vatNumber: _vatNo.text.trim(),
        vatPercentage: double.tryParse(_vatPct.text) ?? 15,
        currency: _currency.text.trim().isEmpty ? 'USD' : _currency.text.trim().toUpperCase(),
        autoLogoutEnabled: (await ref.read(settingsProvider.future)).autoLogoutEnabled,
        autoLogoutMinutes: int.tryParse(_autoLogoutMins.text) ?? 30,
        cloudSyncUrl: _cloudSyncUrl.text.trim(),
        cloudApiKey: _cloudApiKey.text.trim(),
        printerMac: (await ref.read(settingsProvider.future)).printerMac,
        printerName: (await ref.read(settingsProvider.future)).printerName,
      );
      final repo = await ref.read(settingsRepoProvider.future);
      await repo.saveSettings(updated);
      ref.invalidate(settingsProvider);
      if (mounted) setState(() { _saving = false; _saved = true; });
      // clear 'Saved' indicator after 2s
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) setState(() => _saved = false);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }
}

// ── helpers ──────────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader(this.title, this.icon);

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 10),
        Text(title,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold)),
      ]);
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children
              .expand((w) => [w, const SizedBox(height: 14)])
              .toList()
            ..removeLast(),
        ),
      );
}

class _SettingsField extends StatelessWidget {
  final String label, hint;
  final TextEditingController controller;
  final TextInputType keyboard;
  final bool obscure;

  const _SettingsField({
    required this.label,
    required this.controller,
    this.hint = '',
    this.keyboard = TextInputType.text,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: keyboard,
            obscureText: obscure,
            inputFormatters: keyboard == TextInputType.number
                ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))]
                : null,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: AppTheme.backgroundDark,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ]),
      );
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(
            width: 140,
            child: Text(label,
                style: const TextStyle(
                    color: AppTheme.textGrey, fontSize: 13)),
          ),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.w500)),
        ]),
      );
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SidebarItem(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary.withAlpha(25)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: selected
                  ? Border.all(
                      color: AppColors.primary.withAlpha(80))
                  : null,
            ),
            child: Row(children: [
              Icon(icon,
                  size: 18,
                  color: selected
                      ? AppColors.primary
                      : AppTheme.textGrey),
              const SizedBox(width: 12),
              Text(label,
                  style: TextStyle(
                      color: selected
                          ? AppColors.primary
                          : AppTheme.textGrey,
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal)),
            ]),
          ),
        ),
      );
}

class _ReceiptRow extends StatelessWidget {
  final String label, value;
  final bool bold;
  const _ReceiptRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                    color: Colors.black87)),
            Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                    color: Colors.black87)),
          ],
        ),
      );
}
