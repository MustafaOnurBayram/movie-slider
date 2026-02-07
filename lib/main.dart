import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config/theme/app_theme.dart';
import 'config/routes/app_router.dart';
import 'shared/services/supabase_service.dart';

/// Application entry point
/// 
/// Initializes:
/// 1. Supabase client for backend communication
/// 2. Riverpod for state management
/// 3. GoRouter for navigation
/// 4. Material Design 3 theme
void main() async {
  // Ensure Flutter bindings are initialized before async operations
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase client
  // This connects to the backend and sets up authentication
  try {
    await SupabaseService().initialize();
  } catch (e) {
    // If Supabase initialization fails (e.g., invalid credentials),
    // the app will still run but backend features won't work
    debugPrint('Supabase initialization error: $e');
    debugPrint(
      'App will run in offline mode. Configure Supabase credentials in api_constants.dart',
    );
  }

  // Run app wrapped in ProviderScope for Riverpod state management
  runApp(
    const ProviderScope(
      child: MovieSliderApp(),
    ),
  );
}

/// Root application widget
/// 
/// Sets up:
/// - Material Design 3 theme
/// - GoRouter for navigation
/// - App-wide configuration
class MovieSliderApp extends ConsumerWidget {
  const MovieSliderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'MovieSlider',
      debugShowCheckedModeBanner: false,

      // Apply custom dark theme
      theme: AppTheme.darkTheme,

      // GoRouter configuration
      routerConfig: router,
    );
  }
}
