import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/movies/presentation/screens/swipe_screen.dart';
import '../../features/movies/presentation/screens/my_list_screen.dart';
import '../../features/movies/presentation/screens/movie_detail_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../theme/app_theme.dart';

/// Router configuration for the application
/// 
/// Uses GoRouter for navigation with:
/// - Authentication redirect
/// - Bottom navigation for main screens
/// - State preservation across tabs
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/swipe',
    redirect: (context, state) {
      // Check if user is authenticated
      final isAuthenticated = authState.value != null;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      // If not authenticated and trying to access protected route, redirect to login
      if (!isAuthenticated && !isAuthRoute) {
        return '/login';
      }

      // If authenticated and on auth route, redirect to swipe
      if (isAuthenticated && isAuthRoute) {
        return '/swipe';
      }

      // No redirect needed
      return null;
    },
    routes: [
      // Auth routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Main app with bottom navigation
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainScaffold(navigationShell: navigationShell);
        },
        branches: [
          // Swipe tab
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/swipe',
                builder: (context, state) => const SwipeScreen(),
              ),
            ],
          ),

          // My List tab
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/my-list',
                builder: (context, state) => const MyListScreen(),
              ),
            ],
          ),

          // Profile tab
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Movie detail (separate from bottom nav)
      GoRoute(
        path: '/movie/:id',
        builder: (context, state) {
          // Note: In a real app, we'd fetch the movie by ID
          // For now, movie detail is accessed via direct navigation
          // with the movie object passed as extra
          return const Scaffold(
            body: Center(
              child: Text('Movie detail - navigate via MaterialPageRoute'),
            ),
          );
        },
      ),
    ],
  );
});

/// Main scaffold with bottom navigation
/// 
/// Wraps the current screen with a bottom navigation bar.
/// Uses StatefulNavigationShell to preserve state across tabs.
class MainScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffold({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.movie),
            label: 'Swipe',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'My List',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
