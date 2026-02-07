import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';
import '../../../../core/errors/failures.dart';
import '../../../../shared/services/supabase_service.dart';

/// Implementation of AuthRepository using Supabase
/// 
/// This class is in the data layer and implements the repository interface
/// defined in the domain layer. It handles all communication with Supabase Auth.
class AuthRepositoryImpl implements AuthRepository {
  final SupabaseService _supabaseService;

  AuthRepositoryImpl({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService();

  /// Get Supabase client instance
  SupabaseClient get _client => _supabaseService.client;

  @override
  User? get currentUser {
    final supabaseUser = _client.auth.currentUser;
    if (supabaseUser == null) return null;

    // Convert Supabase User to our domain User entity
    return UserModel(
      id: supabaseUser.id,
      email: supabaseUser.email ?? '',
      createdAt: DateTime.parse(supabaseUser.createdAt),
    ).toEntity();
  }

  @override
  Stream<User?> get authStateChanges {
    // Map Supabase auth state changes to our domain User entity
    return _client.auth.onAuthStateChange.map((authState) {
      final supabaseUser = authState.session?.user;
      if (supabaseUser == null) return null;

      return UserModel(
        id: supabaseUser.id,
        email: supabaseUser.email ?? '',
        createdAt: DateTime.parse(supabaseUser.createdAt),
      ).toEntity();
    });
  }

  @override
  bool get isAuthenticated => currentUser != null;

  @override
  Future<Either<Failure, User>> register({
    required String email,
    required String password,
  }) async {
    try {
      // Supabase Auth sign up
      final response = await _client.auth.signUp(
        email: email,
        password: password,
      );

      // Check if user was created
      final supabaseUser = response.user;
      if (supabaseUser == null) {
        return const Either.left(
          AuthFailure('Registration failed. Please try again.'),
        );
      }

      // Convert to domain User entity
      final user = UserModel(
        id: supabaseUser.id,
        email: supabaseUser.email ?? email,
        createdAt: DateTime.parse(supabaseUser.createdAt),
      ).toEntity();

      // Insert user record into our users table
      // This creates the corresponding record in the database
      await _client.from('users').insert({
        'id': user.id,
        'email': user.email,
        'created_at': user.createdAt.toIso8601String(),
      });

      return Either.right(user);
    } on AuthException catch (e) {
      // Supabase-specific auth errors
      return Either.left(AuthFailure(e.message));
    } catch (e) {
      // Generic errors
      return Either.left(AuthFailure('Registration failed: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, User>> login({
    required String email,
    required String password,
  }) async {
    try {
      // Supabase Auth sign in with password
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      // Check if login was successful
      final supabaseUser = response.user;
      if (supabaseUser == null) {
        return const Either.left(
          AuthFailure('Login failed. Invalid credentials.'),
        );
      }

      // Convert to domain User entity
      final user = UserModel(
        id: supabaseUser.id,
        email: supabaseUser.email ?? email,
        createdAt: DateTime.parse(supabaseUser.createdAt),
      ).toEntity();

      return Either.right(user);
    } on AuthException catch (e) {
      // Handle specific Supabase auth errors
      return Either.left(AuthFailure(e.message));
    } catch (e) {
      // Handle generic errors
      return Either.left(AuthFailure('Login failed: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      // Sign out from Supabase Auth
      await _client.auth.signOut();
      return const Either.right(null);
    } catch (e) {
      return Either.left(AuthFailure('Logout failed: ${e.toString()}'));
    }
  }
}
