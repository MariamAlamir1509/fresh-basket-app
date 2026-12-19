import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../providers/favorites_provider.dart';

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(isFavoriteProvider(product.id));
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
      style: IconButton.styleFrom(
        backgroundColor: colors.surface.withValues(alpha: 0.8),
      ),
      icon: Icon(
        isFav ? Icons.favorite : Icons.favorite_border,
        color: isFav ? colors.error : colors.onSurfaceVariant,
      ),
      onPressed: () => ref.read(favoritesProvider.notifier).toggle(product),
    );
  }
}
