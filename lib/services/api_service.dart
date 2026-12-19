import 'package:dio/dio.dart';

import '../models/product.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ProductPage {
  const ProductPage({required this.products, required this.hasMore});
  final List<Product> products;
  final bool hasMore;
}

class ApiService {
  const ApiService(this._dio);

  final Dio _dio;

  static const _category = 'groceries';

  Future<ProductPage> fetchProducts({
    required int skip,
    required int limit,
    String query = '',
  }) async {
    try {
      if (query.isEmpty) {
        final response = await _dio.get<Map<String, dynamic>>(
          '/products/category/$_category',
          queryParameters: {'limit': limit, 'skip': skip},
        );
        final data = response.data!;
        final products = _parseProducts(data['products']);
        final total = data['total'] as int;
        return ProductPage(
          products: products,
          hasMore: skip + products.length < total,
        );
      }
      final response = await _dio.get<Map<String, dynamic>>(
        '/products/search',
        queryParameters: {'q': query, 'limit': 100},
      );
      final products = _parseProducts(response.data!['products'])
          .where((p) => p.category == _category)
          .toList();
      return ProductPage(products: products, hasMore: false);
    } on DioException catch (e) {
      throw ApiException(_messageFor(e));
    }
  }

  Future<String> login(String username, String password) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'username': username, 'password': password},
      );
      final data = response.data!;
      return (data['accessToken'] ?? data['token']) as String;
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw const ApiException('Invalid username or password');
      }
      throw ApiException(_messageFor(e));
    }
  }

  List<Product> _parseProducts(dynamic raw) => (raw as List)
      .map((e) => Product.fromJson(e as Map<String, dynamic>))
      .toList();

  String _messageFor(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The request timed out. Please try again.';
      case DioExceptionType.connectionError:
        return 'No internet connection. Check your network and retry.';
      case DioExceptionType.badResponse:
        return 'Server error (${e.response?.statusCode}). Please try later.';
      case DioExceptionType.cancel:
        return 'The request was cancelled.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
