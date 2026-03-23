import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:novapos_android/ui/screens/pos_screen.dart';
import 'package:novapos_android/ui/widgets/product_card.dart';
import 'package:novapos_android/ui/widgets/cart_panel.dart';
import 'package:novapos_android/core/models/product.dart';
import 'package:novapos_android/features/pos/providers/product_provider.dart';

void main() {
  testWidgets('PosScreen displays product list and cart', (WidgetTester tester) async {
    final List<Product> mockProducts = [
      Product(
        id: 1,
        name: 'Burger',
        sellingPrice: 12.0,
        costPrice: 5.0,
        stock: 10,
      ),
      Product(
        id: 2,
        name: 'Coke',
        sellingPrice: 3.0,
        costPrice: 1.0,
        stock: 50,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productListingProvider.overrideWith((ref) => mockProducts),
        ],
        child: const MaterialApp(home: PosScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Verify products are shown
    expect(find.text('Burger'), findsOneWidget);
    expect(find.text('Coke'), findsOneWidget);
    expect(find.byType(ProductCard), findsNWidgets(2));

    // Verify empty cart
    expect(find.text('Cart is empty'), findsOneWidget);
  });

  testWidgets('Tapping product adds it to cart', (WidgetTester tester) async {
    final List<Product> mockProducts = [
      Product(
        id: 1,
        name: 'Burger',
        sellingPrice: 12.0,
        costPrice: 5.0,
        stock: 10,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productListingProvider.overrideWith((ref) => mockProducts),
        ],
        child: const MaterialApp(home: PosScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Tap 'Burger' card (assuming it triggers addProduct)
    await tester.tap(find.text('Burger'));
    await tester.pump();

    // Verify 'Cart is empty' is gone and Burger is in cartPanel
    expect(find.text('Cart is empty'), findsNothing);
    expect(find.byType(CartPanel), findsOneWidget);
    expect(find.text('12.00'), findsAtLeastNWidgets(1));
  });
}
