import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/products_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_grid.dart';
import '../widgets/product_card.dart';

enum _MenuAction { theme, logout }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = _scrollController.position;
    final hasError = ref.read(productsProvider).error != null;
    if (!hasError && position.pixels >= position.maxScrollExtent - 200) {
      ref.read(productsProvider.notifier).loadMore();
    }
  }

  void _onMenuSelected(_MenuAction action) {
    switch (action) {
      case _MenuAction.theme:
        ref.read(themeModeProvider.notifier).toggle();
      case _MenuAction.logout:
        ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartCountProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fresh Basket'),
        actions: [
          IconButton(
            tooltip: 'Favorites',
            icon: const Icon(Icons.favorite_border),
            onPressed: () => context.push('/favorites'),
          ),
          Badge.count(
            count: cartCount,
            isLabelVisible: cartCount > 0,
            child: IconButton(
              tooltip: 'Cart',
              icon: const Icon(Icons.shopping_cart_outlined),
              onPressed: () => context.push('/cart'),
            ),
          ),
          PopupMenuButton<_MenuAction>(
            onSelected: _onMenuSelected,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _MenuAction.theme,
                child: Text(isDark ? 'Light mode' : 'Dark mode'),
              ),
              const PopupMenuItem(
                value: _MenuAction.logout,
                child: Text('Log out'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _SearchField(
            controller: _searchController,
            onSubmitted: (q) => ref.read(productsProvider.notifier).search(q),
          ),
          Expanded(child: _ProductsBody(controller: _scrollController)),
        ],
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller, required this.onSubmitted});

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        controller: widget.controller,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        onSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          hintText: 'Search fruits & vegetables',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: widget.controller.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    widget.controller.clear();
                    widget.onSubmitted('');
                    setState(() {});
                  },
                ),
        ),
      ),
    );
  }
}

class _ProductsBody extends ConsumerWidget {
  const _ProductsBody({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(productsProvider);
    final notifier = ref.read(productsProvider.notifier);

    if (state.isLoading) return const LoadingGrid();
    if (state.error != null && state.items.isEmpty) {
      return ErrorView(message: state.error!, onRetry: notifier.retry);
    }
    if (state.items.isEmpty) {
      return EmptyView(
        icon: Icons.search_off,
        message: state.query.isEmpty
            ? 'No products available'
            : 'No results for "${state.query}"',
      );
    }

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: CustomScrollView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: kProductGridDelegate,
              delegate: SliverChildBuilderDelegate(
                childCount: state.items.length,
                (context, i) {
                  final product = state.items[i];
                  return ProductCard(
                    product: product,
                    onTap: () =>
                        context.push('/product/${product.id}', extra: product),
                  );
                },
              ),
            ),
          ),
          SliverToBoxAdapter(child: _Footer(state: state, onRetry: notifier.retry)),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});

  final ProductsState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(state.error!, textAlign: TextAlign.center),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    return const SizedBox(height: 24);
  }
}
