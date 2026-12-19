import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';
import '../models/product.dart';

class StorageService {
  const StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingKey = 'onboarding_done';
  static const _tokenKey = 'auth_token';
  static const _darkModeKey = 'dark_mode';
  static const _favoritesKey = 'favorites';
  static const _cartKey = 'cart';

  bool get onboardingDone => _prefs.getBool(_onboardingKey) ?? false;
  Future<bool> setOnboardingDone() => _prefs.setBool(_onboardingKey, true);

  String? get token => _prefs.getString(_tokenKey);
  Future<bool> saveToken(String token) => _prefs.setString(_tokenKey, token);
  Future<bool> clearToken() => _prefs.remove(_tokenKey);

  bool get isDarkMode => _prefs.getBool(_darkModeKey) ?? false;
  Future<bool> setDarkMode(bool value) => _prefs.setBool(_darkModeKey, value);

  List<Product> loadFavorites() =>
      _decodeList(_favoritesKey).map(Product.fromJson).toList();

  Future<bool> saveFavorites(List<Product> items) => _prefs.setString(
        _favoritesKey,
        jsonEncode(items.map((p) => p.toJson()).toList()),
      );

  List<CartItem> loadCart() =>
      _decodeList(_cartKey).map(CartItem.fromJson).toList();

  Future<bool> saveCart(List<CartItem> items) => _prefs.setString(
        _cartKey,
        jsonEncode(items.map((i) => i.toJson()).toList()),
      );

  List<Map<String, dynamic>> _decodeList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }
}
