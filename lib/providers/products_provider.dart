import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import 'api_provider.dart';

class ProductsState {
  const ProductsState({
    this.items = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
    this.query = '',
  });

  final List<Product> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final String query;

  ProductsState copyWith({
    List<Product>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    bool clearError = false,
    String? query,
  }) {
    return ProductsState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
      query: query ?? this.query,
    );
  }
}

class ProductsNotifier extends Notifier<ProductsState> {
  static const _pageSize = 20;

  ApiService get _api => ref.read(apiServiceProvider);

  @override
  ProductsState build() {
    Future.microtask(loadInitial);
    return const ProductsState(isLoading: true);
  }

  Future<void> loadInitial() => _loadFirstPage(showLoading: true);

  /// Used by pull-to-refresh: keeps the current list visible meanwhile.
  Future<void> refresh() => _loadFirstPage(showLoading: false);

  Future<void> _loadFirstPage({required bool showLoading}) async {
    if (showLoading) {
      state = state.copyWith(isLoading: true, clearError: true);
    }
    try {
      final page = await _api.fetchProducts(
        skip: 0,
        limit: _pageSize,
        query: state.query,
      );
      state = state.copyWith(
        items: page.products,
        hasMore: page.hasMore,
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      state = showLoading
          ? state.copyWith(isLoading: false, items: const [], error: e.message)
          : state;
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final page = await _api.fetchProducts(
        skip: state.items.length,
        limit: _pageSize,
        query: state.query,
      );
      state = state.copyWith(
        items: [...state.items, ...page.products],
        hasMore: page.hasMore,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.message);
    }
  }

  Future<void> search(String query) {
    state = state.copyWith(query: query.trim());
    return loadInitial();
  }

  /// Retry the request that failed (first page or next page).
  Future<void> retry() => state.items.isEmpty ? loadInitial() : loadMore();
}

final productsProvider =
    NotifierProvider<ProductsNotifier, ProductsState>(ProductsNotifier.new);
