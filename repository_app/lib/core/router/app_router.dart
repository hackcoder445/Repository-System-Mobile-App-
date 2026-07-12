import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:repository_app/features/auth/auth_provider.dart';
import 'package:repository_app/features/auth/login_screen.dart';
import 'package:repository_app/features/auth/register_screen.dart';
import 'package:repository_app/features/home/home_screen.dart';
import 'package:repository_app/features/item/item_detail_screen.dart';
import 'package:repository_app/features/library/library_screen.dart';
import 'package:repository_app/features/profile/profile_screen.dart';
import 'package:repository_app/features/review/review_screen.dart';
import 'package:repository_app/features/search/search_screen.dart';
import 'package:repository_app/features/shell/main_shell.dart';
import 'package:repository_app/features/splash/splash_screen.dart';
import 'package:repository_app/features/upload/upload_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: _AuthRefreshListenable(ref),
    redirect: (context, state) {
      final isLoading = authState.isLoading;
      final user = authState.valueOrNull;
      final isAuth = user != null;
      final path = state.matchedLocation;

      if (isLoading) {
        return path == '/splash' ? null : '/splash';
      }

      if (path == '/splash') {
        return isAuth ? '/home' : '/login';
      }

      final authRoutes = ['/login', '/register'];
      if (!isAuth && !authRoutes.contains(path)) return '/login';
      if (isAuth && authRoutes.contains(path)) return '/home';

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
          GoRoute(path: '/upload', builder: (_, __) => const UploadScreen()),
          GoRoute(path: '/library', builder: (_, __) => const LibraryScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
      GoRoute(
        path: '/items/:id',
        builder: (_, state) => ItemDetailScreen(id: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: '/reviews', builder: (_, __) => const ReviewScreen()),
    ],
  );
});

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(this.ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
  }
  final Ref ref;
}
