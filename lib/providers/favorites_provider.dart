import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import 'storage_provider.dart';

class FavoritesNotifier extends Notifier<List<Product>> {
  @override
  List<Product> build() => ref.read(storageServiceProvider).loadFavorites();

  void toggle(Product product) {
    final isFav = state.any((p) => p.id == product.id);
    state = isFav
        ? state.where((p) => p.id != product.id).toList()
        : [...state, product];
    ref.read(storageServiceProvider).saveFavorites(state);
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesNotifier, List<Product>>(FavoritesNotifier.new);

final isFavoriteProvider = Provider.family<bool, int>(
  (ref, id) => ref.watch(favoritesProvider).any((p) => p.id == id),
);
