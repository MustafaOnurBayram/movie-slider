import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/api_constants.dart';

/// Centralized Supabase service
///
/// Provides a single, globally accessible SupabaseClient instance.
/// This design ensures:
/// - Consistent authentication state
/// - Single connection pool
/// - Clean separation of infrastructure layer
class SupabaseService {
  SupabaseService._();

  static late final SupabaseClient _client;

  /// Initialize Supabase with credentials from ApiConstants
  ///
  /// This must be called once at app startup (in main.dart)
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: ApiConstants.supabaseUrl,
      anonKey: ApiConstants.supabaseAnonKey,
    );

    _client = Supabase.instance.client;
  }

  /// Access the initialized Supabase client
  ///
  /// Throws if accessed before initialization
  static SupabaseClient get client => _client;

  /// Current authenticated user (null if not logged in)
  static User? get currentUser => _client.auth.currentUser;

  /// Authentication state changes stream
  ///
  /// Emits events on login, logout, token refresh, etc.
  static Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  /// Whether a user is currently authenticated
  static bool get isAuthenticated => currentUser != null;
}
