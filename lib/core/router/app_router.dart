import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../screens/cart_screen.dart';
import '../../screens/details_screen.dart';
import '../../screens/favorites_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/onboarding_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Re-runs `redirect` whenever the auth state changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider, (previous, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.matchedLocation;

      if (!auth.onboardingDone) {
        return location == '/onboarding' ? null : '/onboarding';
      }
      if (!auth.isLoggedIn) {
        return location == '/login' ? null : '/login';
      }
      if (location == '/login' || location == '/onboarding') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/product/:id',
        // Opened without a product (e.g. deep link)? Go back home.
        redirect: (context, state) => state.extra is Product ? null : '/',
        builder: (context, state) =>
            DetailsScreen(product: state.extra! as Product),
      ),
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
    ],
  );
});
