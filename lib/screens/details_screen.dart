import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/snackbar.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../widgets/favorite_button.dart';
import '../widgets/product_image.dart';

class DetailsScreen extends ConsumerWidget {
  const DetailsScreen({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(product.title),
        actions: [FavoriteButton(product: product)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Hero(
                    tag: 'product-${product.id}',
                    child: ProductImage(url: product.thumbnail, fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(product.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(product.rating.toStringAsFixed(1)),
                  const SizedBox(width: 12),
                  Chip(label: Text(product.category)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                product.priceLabel,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(product.description, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: const Icon(Icons.add_shopping_cart),
            label: Text('Add to cart · ${product.priceLabel}'),
            onPressed: () {
              ref.read(cartProvider.notifier).add(product);
              showAppSnackBar(context, '${product.title} added to cart');
            },
          ),
        ),
      ),
    );
  }
}
