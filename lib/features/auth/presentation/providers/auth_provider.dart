import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../../../core/errors/failures.dart';

/// Provider for AuthRepository instance
/// 
/// This provider creates and provides the AuthRepository implementation.
/// Using a provider allows easy dependency injection and testing.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

/// Provider for current user state
/// 
/// This stream provider listens to auth state changes and provides
/// the current user (or null if not authenticated).
/// 
/// AsyncValue<User?> automatically handles loading, data, and error states.
final authStateProvider = StreamProvider<User?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges;
});

/// Provider for checking if user is authenticated
/// 
/// This derived provider returns true if a user is logged in.
final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.value != null;
});

/// Auth controller state
/// 
/// Holds the current auth operation state (idle, loading, error, success)
class AuthState {
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  const AuthState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  AuthState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }
}

/// Auth controller for handling auth actions
/// 
/// This notifier manages authentication operations (login, register, logout)
/// and their associated loading/error states.
class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;

  AuthController(this._authRepository) : super(const AuthState());

  /// Register a new user
  Future<bool> register({
    required String email,
    required String password,
  }) async {
    // Set loading state
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );

    // Call repository
    final result = await _authRepository.register(
      email: email,
      password: password,
    );

    // Handle result
    return result.fold(
      (failure) {
        // Error case
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
        );
        return false;
      },
      (user) {
        // Success case
        state = state.copyWith(
          isLoading: false,
          successMessage: 'Registration successful! Welcome ${user.email}',
        );
        return true;
      },
    );
  }

  /// Log in an existing user
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    // Set loading state
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );

    // Call repository
    final result = await _authRepository.login(
      email: email,
      password: password,
    );

    // Handle result
    return result.fold(
      (failure) {
        // Error case
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
        );
        return false;
      },
      (user) {
        // Success case
        state = state.copyWith(
          isLoading: false,
          successMessage: 'Welcome back, ${user.email}!',
        );
        return true;
      },
    );
  }

  /// Log out the current user
  Future<bool> logout() async {
    state = state.copyWith(isLoading: true);

    final result = await _authRepository.logout();

    return result.fold(
      (failure) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
        );
        return false;
      },
      (_) {
        state = state.copyWith(
          isLoading: false,
          successMessage: 'Logged out successfully',
        );
        return true;
      },
    );
  }

  /// Clear error/success messages
  void clearMessages() {
    state = state.copyWith(
      errorMessage: null,
      successMessage: null,
    );
  }
}

/// Provider for AuthController
/// 
/// This StateNotifierProvider creates and provides the AuthController
/// which handles all authentication actions.
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthController(repository);
});
