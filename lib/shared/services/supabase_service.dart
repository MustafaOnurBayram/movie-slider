import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/api_constants.dart';

/// Singleton service for Supabase client management
/// 
/// This service provides centralized access to the Supabase client
/// throughout the application. Using a singleton ensures we have
/// only one instance of the client, which is important for:
/// - Auth state consistency
/// - Connection pooling
/// - Memory efficiency
class SupabaseService {
  SupabaseService._internal();
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;

  SupabaseClient? _client;

  /// Initialize Supabase client with credentials from ApiConstants
  /// 
  /// This should be called once at app startup in main.dart
  Future<void> initialize() async {
    await Supabase.initialize(
      url: ApiConstants.supabaseUrl,
      anonKey: ApiConstants.supabaseAnonKey,
    );
    _client = Supabase.instance.client;
  }

  /// Get the Supabase client instance
  /// 
  /// Throws an exception if client hasn't been initialized
  SupabaseClient get client {
    if (_client == null) {
      throw Exception(
        'SupabaseService not initialized. Call initialize() first.',
      );
    }
    return _client!;
  }

  /// Get the current authenticated user
  User? get currentUser => client.auth.currentUser;

  /// Get auth state changes stream
  /// 
  /// This stream emits events whenever the authentication state changes
  /// (login, logout, token refresh, etc.)
  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  /// Check if user is currently authenticated
  bool get isAuthenticated => currentUser != null;
}
