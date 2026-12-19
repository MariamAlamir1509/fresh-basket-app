# Fresh Basket 🥕🍎

A small but real Flutter app for buying fresh fruits and vegetables. You browse products from a real API, search, save favorites, fill a cart, and everything is saved on your phone.

The goal of this project is to practice the core Flutter topics on a real app:

- **State management with Riverpod:** `Provider`, `Notifier`, derived providers, `Provider.family`.
- **Networking with Dio:** `BaseOptions`, timeouts, GET / POST, pagination, and `DioException`.
- **Navigation with go_router:** passing data and a route guard with `redirect`.
- **Forms, local storage, theming and assets.**
- **How they connect:** Dio does the HTTP call, Riverpod holds the result, and the UI rebuilds.

## Screenshots

| Onboarding | Login | Home |
|:---:|:---:|:---:|
| ![Onboarding](screenshots/onboarding.jpg) | ![Login](screenshots/login.jpg) | ![Home](screenshots/home.jpg) |

| Details | Cart | Favorites |
|:---:|:---:|:---:|
| ![Details](screenshots/details.jpg) | ![Cart](screenshots/cart.jpg) | ![Favorites](screenshots/favorites.jpg) |

## Download

[⬇️ Download the release APK](https://github.com/MariamAlamir1509/fresh-basket-app/releases/latest)

## What the app does

| Screen | Route | What happens |
|---|---|---|
| Onboarding | `/onboarding` | 3 pages with local images (`Image.asset`). Shown **once**, then saved. |
| Login | `/login` | A validated form. Sends `POST /auth/login` and saves the token. |
| Home | `/` | Loads products from `GET /products/category/groceries`, page by page as you scroll. Search, pull to refresh, and loading / error / empty / retry states. |
| Details | `/product/:id` | Receives the `Product` through `extra`. Hero image, add to cart, favorite. |
| Cart | `/cart` | Quantity +/-, swipe to remove, total price, checkout (demo). |
| Favorites | `/favorites` | Grid of saved products. |

Cart, favorites, theme (light / dark), login and onboarding are **saved with `shared_preferences`**, so they are still there after closing and reopening the app.

## Project structure

```
lib/
├── main.dart                  # ProviderScope + SharedPreferences override
├── app.dart                   # MaterialApp.router (theme + router)
├── core/
│   ├── router/app_router.dart # go_router: routes + redirect guard
│   ├── theme/app_theme.dart   # Light and dark ThemeData
│   ├── constants/             # Shared grid delegate and padding
│   └── utils/                 # Snackbar helper
├── models/
│   ├── product.dart           # Product.fromJson (data IN) / toJson (to save)
│   └── cart_item.dart         # CartItem
├── services/
│   ├── api_service.dart       # All Dio calls + error handling
│   └── storage_service.dart   # All shared_preferences reads / writes
├── providers/                 # All Riverpod providers and notifiers
├── screens/                   # onboarding, login, home, details, cart, favorites
└── widgets/                   # ProductCard, CartTile, ErrorView, EmptyView, ...
assets/images/                 # Local images
```

Every layer has one job:

```
UI (screens)  ──watch/read──▶  Providers  ──calls──▶  Services  ──Dio──▶  DummyJSON API
     ▲                             │                      └────shared_preferences──▶  device
     └────────── rebuild ──────────┘
```

The screens never touch Dio or `shared_preferences` directly. They only talk to providers.

## How to run it

No API key is needed. The API is public.

```bash
git clone https://github.com/MariamAlamir1509/fresh-basket-app.git
cd fresh-basket-app
flutter pub get
flutter run
```

Test account for login: **username** `emilys` / **password** `emilyspass`

Build the release APK:

```bash
flutter build apk --release
```

The file is created at `build/app/outputs/flutter-apk/app-release.apk`.

> Android release builds need `<uses-permission android:name="android.permission.INTERNET"/>` in `android/app/src/main/AndroidManifest.xml`.

## Step 0: Test the API before writing any code

Before writing Dart, check that the API works and look at the JSON it sends back. These are the requests the app makes:

```bash
# Products (page 1, 10 items)
curl "https://dummyjson.com/products/category/groceries?limit=10&skip=0"

# Search
curl "https://dummyjson.com/products/search?q=apple"

# Login
curl -X POST https://dummyjson.com/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"emilys","password":"emilyspass"}'
```

Looking at the real response first tells us exactly what to write in Dart. For example, the list is inside `products`, there is a `total` field we use for pagination, and the login token is in `accessToken`.

## Part 1: Dio (talking to the API)

All network code lives in `lib/services/api_service.dart`. Dio itself is created once in `lib/providers/api_provider.dart`.

### Configuring Dio once

```dart
Dio(
  BaseOptions(
    baseUrl: 'https://dummyjson.com',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ),
);
```

- `baseUrl` lets us write `_dio.get('/products/...')` instead of the full URL.
- The timeouts stop the app from waiting forever on a bad connection.

### GET: paginated list

```dart
final response = await _dio.get<Map<String, dynamic>>(
  '/products/category/groceries',
  queryParameters: {'limit': limit, 'skip': skip},
);
final products = _parseProducts(response.data!['products']);
final total = response.data!['total'] as int;
return ProductPage(products: products, hasMore: skip + products.length < total);
```

Dio decodes the JSON for us. We turn each map into a `Product` with `Product.fromJson`. The `total` field tells us if there is another page.

### POST: login

```dart
final response = await _dio.post<Map<String, dynamic>>(
  '/auth/login',
  data: {'username': username, 'password': password},
);
return (response.data!['accessToken'] ?? response.data!['token']) as String;
```

We use `POST` because login sends data to the server. Everything else is `GET`.

### Handling errors

Dio throws a `DioException`. `_messageFor` turns it into a message a person can read:

| `DioExceptionType` | Message shown |
|---|---|
| `connectionTimeout`, `sendTimeout`, `receiveTimeout` | The request timed out. Please try again. |
| `connectionError` | No internet connection. Check your network and retry. |
| `badResponse` | Server error (status code). Please try later. |
| `cancel` | The request was cancelled. |
| anything else | Something went wrong. Please try again. |

For login, status `400` becomes "Invalid username or password".

The service then throws a plain `ApiException(message)`, and the Notifier catches it with `try / on ApiException`. The UI never sees `DioException`.

## Part 2: Riverpod (managing the state)

All providers are in `lib/providers/`. Each one is a different kind of provider, chosen for a reason.

### 1. Provider: a value that never changes

```dart
final dioProvider = Provider<Dio>((ref) => Dio(...));
final apiServiceProvider = Provider<ApiService>((ref) => ApiService(ref.watch(dioProvider)));
```

Used for dependencies (Dio, the API service, the storage service). There is one instance, shared by everyone. A `Provider` can also **calculate a value** from other providers:

```dart
final cartTotalProvider = Provider<double>(
  (ref) => ref.watch(cartProvider).fold(0.0, (sum, i) => sum + i.total),
);
```

When the cart changes, the total updates by itself.

### 2. Notifier: state we can change

```dart
class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => ref.read(storageServiceProvider).loadCart(); // load saved cart

  void add(Product product) { ... state = [...state, CartItem(product: product, quantity: 1)]; _save(); }
  void remove(int productId) { ... }
}
```

- `build()` returns the starting state. Here it reads what was saved on the device.
- Every method creates a **new** state (`[...state, x]`) and then saves it. Riverpod compares the old and new state, so changing the same list in place (`state.add(x)`) would **not** rebuild the UI.

The same pattern is used for `FavoritesNotifier`, `ThemeModeNotifier` and `AuthNotifier`. They are shared between pages with no constructor parameters:

- `ProductCard` writes it: `ref.read(cartProvider.notifier).add(product)`
- `HomeScreen` reads it: `ref.watch(cartCountProvider)` for the AppBar badge

### 3. Notifier with a state class: pagination, search and retry

The product list needs more than one value (items, loading, loading more, has more, error, query), so `ProductsNotifier` uses a small state class:

```dart
class ProductsState {
  final List<Product> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final String query;
}
```

```dart
Future<void> loadMore() async {
  if (state.isLoading || state.isLoadingMore || !state.hasMore) return;   // guard
  state = state.copyWith(isLoadingMore: true, clearError: true);          // 1. show spinner
  try {
    final page = await _api.fetchProducts(skip: state.items.length, limit: _pageSize, query: state.query);
    state = state.copyWith(items: [...state.items, ...page.products], hasMore: page.hasMore, isLoadingMore: false);  // 2a. success
  } on ApiException catch (e) {
    state = state.copyWith(isLoadingMore: false, error: e.message);       // 2b. failure
  }
}
```

Things to notice:

- Old items stay in `state.items` while the next page loads, so the list does not disappear.
- `retry()` checks the list: empty means reload the first page, otherwise load the next page again.
- `build()` uses `Future.microtask(loadInitial)` so loading starts **after** the initial state is returned.

### Why HomeScreen does not use `.when()`

We could use a `FutureProvider` with `.when()`, but `.when()` shows only one of loading / error / data. In an infinite list we want to keep seeing the old products while the next page loads, so `_ProductsBody` reads the fields itself:

```dart
if (state.isLoading) return const LoadingGrid();
if (state.error != null && state.items.isEmpty) return ErrorView(message: state.error!, onRetry: notifier.retry);
if (state.items.isEmpty) return EmptyView(...);
return RefreshIndicator(child: CustomScrollView(...));   // grid + footer (spinner / retry)
```

### 4. Provider.family: one provider per item

```dart
final isFavoriteProvider = Provider.family<bool, int>(
  (ref, id) => ref.watch(favoritesProvider).any((p) => p.id == id),
);
```

Each card passes its product `id`, so it watches only its own favorite status.

### ref.watch vs ref.read

| Use it in | Why |
|---|---|
| `ref.watch` in `build()` methods | Rebuild when the value changes |
| `ref.read` in callbacks (`onPressed`, `onTap`, notifier methods) | Get the value once, no rebuild |

To call a method, use `ref.read(provider.notifier)`. To get the state, use `ref.watch(provider)`.

### Which provider should I use?

| I need… | Use | In this app |
|---|---|---|
| A fixed object (Dio, service) | `Provider` | `dioProvider`, `apiServiceProvider`, `storageServiceProvider` |
| A value calculated from other providers | `Provider` | `cartTotalProvider`, `cartCountProvider` |
| One value per item | `Provider.family` | `isFavoriteProvider` |
| Simple state that I change | `Notifier` | cart, favorites, theme, auth |
| State with several fields (loading, error, pagination) | `Notifier` + state class | `productsProvider` |
| Load data once, UI only reads it | `FutureProvider` | not needed here, because the list needs pagination, search and retry |

## Part 3: go_router (navigation and route guard)

All routes are in `lib/core/router/app_router.dart`.

### Passing data

```dart
context.push('/product/${product.id}', extra: product);   // send
DetailsScreen(product: state.extra! as Product)            // receive
```

If the details route is opened without a product (for example a deep link), it redirects to Home.

### The guard

```dart
redirect: (context, state) {
  final auth = ref.read(authProvider);
  final location = state.matchedLocation;

  if (!auth.onboardingDone) return location == '/onboarding' ? null : '/onboarding';
  if (!auth.isLoggedIn)     return location == '/login' ? null : '/login';
  if (location == '/login' || location == '/onboarding') return '/';
  return null;   // allow
}
```

`redirect` returns another path, or `null` to allow the navigation.

### Re-running the guard when auth changes

```dart
final refresh = ValueNotifier<int>(0);
ref.listen(authProvider, (previous, next) => refresh.value++);
// GoRouter(refreshListenable: refresh, ...)
```

We use `ref.listen` and `refreshListenable` instead of `ref.watch`. With `watch`, the whole router would be rebuilt and we would lose the navigation stack. This way only `redirect` runs again, so logging in or out moves the user automatically.

## Part 4: Forms and validation

The login form (`lib/screens/login_screen.dart`) uses `Form`, two `TextFormField`s and a `GlobalKey<FormState>`:

```dart
if (!_formKey.currentState!.validate()) return;
```

| Field | Rules and messages |
|---|---|
| Username | Required ("Please enter your username"), at least 3 characters |
| Password | Required ("Please enter your password"), at least 6 characters |

After `await`, the screen checks `if (!mounted) return;` before using `setState` or `context`. Both controllers are disposed in `dispose()`.

## Part 5: Local storage

All `shared_preferences` code is in `lib/services/storage_service.dart`.

| Saved data | Type | Key |
|---|---|---|
| Onboarding finished | `bool` | `onboarding_done` |
| Login token | `String` | `auth_token` |
| Dark mode | `bool` | `dark_mode` |
| Favorites | JSON `String` | `favorites` |
| Cart | JSON `String` | `cart` |

`shared_preferences` stores only simple types, so lists of objects are saved with `jsonEncode(items.map((p) => p.toJson()))` and loaded with `jsonDecode` + `fromJson`.

The flow: a Notifier changes its state and **saves immediately**. When the app starts, `main.dart` awaits `SharedPreferences.getInstance()` and passes it to Riverpod with an override, and each Notifier's `build()` reads its saved value.

## Part 6: Theming

Colors and text styles are defined once in `lib/core/theme/app_theme.dart` with `ColorScheme.fromSeed` (light and dark). Widgets use `Theme.of(context)` and never hardcode colors. Change `_seedColor` and the whole app changes.

## Packages used

| Package | Version | Why |
|---|---|---|
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | ^2.5.1 | State management |
| [go_router](https://pub.dev/packages/go_router) | ^14.0.0 | Navigation, passing data and the route guard |
| [dio](https://pub.dev/packages/dio) | ^5.4.0 | HTTP client |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | ^2.2.0 | Local storage |
| [flutter_lints](https://pub.dev/packages/flutter_lints) | ^4.0.0 | Lint rules (dev) |
| [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons) | dev | App icon (dev) |

**API:** the free [DummyJSON](https://dummyjson.com) API.

## Requirements checklist

- [x] 3+ screens with `go_router`, data passing and a route guard
- [x] Responsive layouts with no overflow (`SliverGridDelegateWithMaxCrossAxisExtent`, `Expanded`, `maxLines`)
- [x] Riverpod for state management
- [x] Form with validation
- [x] `dio` through state management, with loading / error / empty states, retry and pagination
- [x] `shared_preferences` data that persists after restart
- [x] `ThemeData` for colors and text styles, images with `Image.asset`
- [x] Organized folders and reusable widgets
- [x] `const`, `super.key`, private `_State` classes
- [x] Controllers disposed, Dart naming conventions

**Bonus:** dark mode, Hero animation, pull to refresh.

## Notes and limitations

- The login endpoint is a test API, and the token is saved in `shared_preferences`, which is not secure storage for a real app.
- Checkout is a demo: it only clears the cart.
- Search loads up to 100 results at once and keeps only the groceries category, so it has no pagination.

Happy coding!
