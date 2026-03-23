import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/providers.dart';

/// Incremented after every completed sale.
/// Any provider that watches this will automatically re-fetch.
final saleCompletedProvider = StateProvider<int>((_) => 0);

final dashboardStateProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(saleCompletedProvider); // re-fetch when a sale completes
  final useCase = await ref.watch(getDashboardDataProvider.future);
  return await useCase.execute();
});
