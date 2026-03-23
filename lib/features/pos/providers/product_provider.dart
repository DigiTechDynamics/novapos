import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/product.dart';
import '../../../core/providers/providers.dart';

final productListingProvider = FutureProvider<List<Product>>((ref) async {
  final useCase = await ref.watch(getProductsUseCaseProvider.future);
  return await useCase.execute();
});
