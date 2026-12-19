import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../providers/favorites_provider.dart';
import '../widgets/empty_view.dart';
import '../widgets/product_card.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: favorites.isEmpty
          ? const EmptyView(
              icon: Icons.favorite_border,
              message: 'No favorites yet.\nTap the heart on any product.',
            )
          : GridView.builder(
              padding: kPagePadding,
              gridDelegate: kProductGridDelegate,
              itemCount: favorites.length,
              itemBuilder: (context, i) {
                final product = favorites[i];
                return ProductCard(
                  product: product,
                  onTap: () =>
                      context.push('/product/${product.id}', extra: product),
                );
              },
            ),
    );
  }
}
