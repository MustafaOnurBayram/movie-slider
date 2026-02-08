/// API configuration constants for Supabase backend
/// 
/// This file contains placeholder values for Supabase credentials.
/// Replace these with actual values from your Supabase project dashboard.
class ApiConstants {
  ApiConstants._();

  /// Supabase project URL
  /// Get this from: Supabase Dashboard > Project Settings > API
  static const String supabaseUrl = 'https://uywrntwsrttalsrrxcws.supabase.co';

  /// Supabase anonymous key (public key)
  /// Get this from: Supabase Dashboard > Project Settings > API
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InV5d3JudHdzcnR0YWxzcnJ4Y3dzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA1NTQ0MDgsImV4cCI6MjA4NjEzMDQwOH0.C5oJ7cUz9Q338ULGZbCcmbeLjtqk9osaEFHYEvnN15E';

  /// TMDB API configuration
  /// Get API key from: https://www.themoviedb.org/settings/api
  static const String tmdbBaseUrl = 'https://api.themoviedb.org/3';
  static const String tmdbApiKey = '3e6af9877728aeed9c475413c4ccabfb';
  static const String tmdbImageBaseUrl = 'https://image.tmdb.org/t/p/w500';

  /// API timeout duration
  static const Duration apiTimeout = Duration(seconds: 30);
}
