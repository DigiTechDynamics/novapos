import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/product.dart';
import '../../../core/models/sale.dart';
import '../../../core/providers/providers.dart';
import '../../../core/models/receipt_models.dart';
import '../../../core/data/dao/settings_dao.dart';
import '../../../features/dashboard/providers/dashboard_provider.dart';
import '../../../features/auth/providers/auth_provider.dart';
import 'package:intl/intl.dart';

class CartState {
  final List<SaleItem> items;
  final double vatRate; // current tax rate (e.g. 0.15)

  CartState({this.items = const [], this.vatRate = 0.15});

  double get subtotal =>
      items.fold(0, (sum, item) => sum + (item.sellingPrice * item.quantity));
  double get vat => subtotal * vatRate;
  double get total => subtotal + vat;

  CartState copyWith({List<SaleItem>? items, double? vatRate}) {
    return CartState(
      items: items ?? this.items,
      vatRate: vatRate ?? this.vatRate,
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  final Ref ref;

  CartNotifier(this.ref) : super(CartState()) {
    // Sync VAT rate with settings
    ref.listen<AsyncValue<AppSettings>>(settingsProvider, (prev, next) {
      next.whenData((settings) {
        state = state.copyWith(vatRate: settings.vatPercentage / 100);
      });
    }, fireImmediately: true);
  }

  void addProduct(Product product, int quantity) {
    if (product.id == null) return;

    final existingIndex = state.items.indexWhere(
      (item) => item.productId == product.id,
    );
    if (existingIndex >= 0) {
      final updatedList = List<SaleItem>.from(state.items);
      final current = updatedList[existingIndex];
      updatedList[existingIndex] = SaleItem(
        productId: current.productId,
        productName: current.productName,
        quantity: current.quantity + quantity,
        sellingPrice: current.sellingPrice,
        costPrice: current.costPrice,
      );
      state = state.copyWith(items: updatedList);
    } else {
      final newItem = SaleItem(
        productId: product.id!,
        productName: product.name,
        quantity: quantity,
        sellingPrice: product.sellingPrice,
        costPrice: product.costPrice,
      );
      state = state.copyWith(items: [...state.items, newItem]);
    }
  }

  Future<void> addProductByBarcode(String barcode) async {
    final repo = await ref.read(productRepoProvider.future);
    final products = await repo.getProducts();
    try {
      final product = products.firstWhere((p) => p.barcode == barcode);
      addProduct(product, 1);
    } catch (_) {
      // Product not found with this barcode
      rethrow;
    }
  }

  void incrementItem(int productId) {
    final updatedList = List<SaleItem>.from(state.items);
    final index = updatedList.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      final current = updatedList[index];
      updatedList[index] = SaleItem(
        productId: current.productId,
        productName: current.productName,
        quantity: current.quantity + 1,
        sellingPrice: current.sellingPrice,
        costPrice: current.costPrice,
      );
      state = state.copyWith(items: updatedList);
    }
  }

  void decrementItem(int productId) {
    final updatedList = List<SaleItem>.from(state.items);
    final index = updatedList.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      final current = updatedList[index];
      if (current.quantity > 1) {
        updatedList[index] = SaleItem(
          productId: current.productId,
          productName: current.productName,
          quantity: current.quantity - 1,
          sellingPrice: current.sellingPrice,
          costPrice: current.costPrice,
        );
        state = state.copyWith(items: updatedList);
      } else {
        removeItem(productId);
      }
    }
  }

  void removeItem(int productId) {
    state = state.copyWith(
      items: state.items.where((item) => item.productId != productId).toList(),
    );
  }

  void clearCart() {
    state = CartState();
  }

  Future<ReceiptData> checkout(String paymentMethod, double amountPaid) async {
    final useCase = await ref.read(createSaleUseCaseProvider.future);
    // load live business settings for the receipt
    final settingsDao = await ref.read(settingsDaoProvider.future);
    final settings = await settingsDao.getSettings();

    final sale = Sale(
      items: state.items,
      paymentMethod: paymentMethod,
      amountPaid: amountPaid,
    );

    await useCase.execute(sale);

    final auth = ref.read(authProvider);

    final receiptData = ReceiptData(
      businessName: settings.businessName,
      address: settings.address,
      phone: settings.phone,
      vatNumber: settings.vatNumber.isEmpty ? null : settings.vatNumber,
      dateTime: DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
      cashierName: auth.cashierName ?? 'System',
      items: state.items
          .map((e) => ReceiptItem(
                name: e.productName ?? 'Product',
                qty: e.quantity,
                price: e.sellingPrice,
              ))
          .toList(),
      subtotal: state.subtotal,
      vat: state.vat,
      total: state.total,
      paymentMethod: paymentMethod,
      amountPaid: amountPaid,
      change: amountPaid - state.total,
      vatPercentage: settings.vatPercentage,
    );

    ref.read(printQueueProvider).enqueue(receiptData);
    clearCart();
    // ── signal dashboard + reports to refresh ──────────────────────────────
    ref.read(saleCompletedProvider.notifier).state++;
    return receiptData;
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref);
});
