import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_service.dart';
import '../services/storage_service.dart';
import 'api_provider.dart';
import 'storage_provider.dart';

class AuthState {
  const AuthState({required this.isLoggedIn, required this.onboardingDone});

  final bool isLoggedIn;
  final bool onboardingDone;

  AuthState copyWith({bool? isLoggedIn, bool? onboardingDone}) => AuthState(
        isLoggedIn: isLoggedIn ?? this.isLoggedIn,
        onboardingDone: onboardingDone ?? this.onboardingDone,
      );
}

class AuthNotifier extends Notifier<AuthState> {
  StorageService get _storage => ref.read(storageServiceProvider);

  @override
  AuthState build() => AuthState(
        isLoggedIn: _storage.token != null,
        onboardingDone: _storage.onboardingDone,
      );

  Future<void> completeOnboarding() async {
    await _storage.setOnboardingDone();
    state = state.copyWith(onboardingDone: true);
  }

  /// Returns an error message, or null on success.
  Future<String?> login(String username, String password) async {
    try {
      final token = await ref.read(apiServiceProvider).login(username, password);
      await _storage.saveToken(token);
      state = state.copyWith(isLoggedIn: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> logout() async {
    await _storage.clearToken();
    state = state.copyWith(isLoggedIn: false);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
