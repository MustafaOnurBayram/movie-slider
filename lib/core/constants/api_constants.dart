/// API configuration constants for Supabase backend
/// 
/// This file contains placeholder values for Supabase credentials.
/// Replace these with actual values from your Supabase project dashboard.
class ApiConstants {
  ApiConstants._();

  /// Supabase project URL
  /// Get this from: Supabase Dashboard > Project Settings > API
  static const String supabaseUrl = 'YOUR_SUPABASE_URL_HERE';

  /// Supabase anonymous key (public key)
  /// Get this from: Supabase Dashboard > Project Settings > API
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY_HERE';

  /// API timeout duration
  static const Duration apiTimeout = Duration(seconds: 30);
}
