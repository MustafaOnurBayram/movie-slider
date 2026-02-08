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
  WidgetsFlutterBinding.ensureInitialized();

  await SupabaseService.initialize();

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
