import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_item.dart';
import '../models/product.dart';
import 'storage_provider.dart';

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => ref.read(storageServiceProvider).loadCart();

  void add(Product product) {
    final exists = state.any((i) => i.product.id == product.id);
    state = exists
        ? _mapQuantity(product.id, 1)
        : [...state, CartItem(product: product, quantity: 1)];
    _save();
  }

  void decrement(int productId) {
    final item = state.firstWhere((i) => i.product.id == productId);
    if (item.quantity <= 1) {
      remove(productId);
      return;
    }
    state = _mapQuantity(productId, -1);
    _save();
  }

  void remove(int productId) {
    state = state.where((i) => i.product.id != productId).toList();
    _save();
  }

  void clear() {
    state = const [];
    _save();
  }

  List<CartItem> _mapQuantity(int productId, int delta) => [
        for (final item in state)
          if (item.product.id == productId)
            item.copyWith(quantity: item.quantity + delta)
          else
            item,
      ];

  void _save() => ref.read(storageServiceProvider).saveCart(state);
}

final cartProvider =
    NotifierProvider<CartNotifier, List<CartItem>>(CartNotifier.new);

final cartTotalProvider = Provider<double>(
  (ref) => ref.watch(cartProvider).fold(0.0, (sum, i) => sum + i.total),
);

final cartCountProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).fold(0, (sum, i) => sum + i.quantity),
);
