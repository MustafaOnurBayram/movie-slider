import '../entities/user.dart';
import '../../../../core/errors/failures.dart';

/// Authentication repository interface
/// 
/// Defines the contract for authentication operations.
/// This is part of the domain layer and is framework-agnostic.
/// 
/// The actual implementation (in the data layer) will use Supabase,
/// but by using this interface, we keep the domain layer independent
/// of specific technologies, making the code more testable and maintainable.
abstract class AuthRepository {
  /// Get the currently authenticated user
  /// 
  /// Returns the User if authenticated, null otherwise
  User? get currentUser;

  /// Stream of authentication state changes
  /// 
  /// Emits a User when logged in, null when logged out
  Stream<User?> get authStateChanges;

  /// Check if a user is currently authenticated
  bool get isAuthenticated;

  /// Register a new user with email and password
  /// 
  /// Returns the newly created User on success
  /// Returns Failure if registration fails (e.g., email already exists)
  Future<Either<Failure, User>> register({
    required String email,
    required String password,
  });

  /// Sign in with email and password
  /// 
  /// Returns the authenticated User on success
  /// Returns Failure if login fails (e.g., invalid credentials)
  Future<Either<Failure, User>> login({
    required String email,
    required String password,
  });

  /// Sign out the current user
  /// 
  /// Returns Failure if sign out fails
  Future<Either<Failure, void>> logout();
}

/// Either type for functional error handling
/// 
/// Represents a value of one of two possible types (Left or Right).
/// By convention:
/// - Left represents failure
/// - Right represents success
class Either<L, R> {
  final L? _left;
  final R? _right;

  const Either.left(L left)
      : _left = left,
        _right = null;

  const Either.right(R right)
      : _left = null,
        _right = right;

  /// Check if this is a Left (failure)
  bool get isLeft => _left != null;

  /// Check if this is a Right (success)
  bool get isRight => _right != null;

  /// Fold both cases into a single value
  T fold<T>(
    T Function(L left) onLeft,
    T Function(R right) onRight,
  ) {
    if (isLeft) {
      return onLeft(_left as L);
    } else {
      return onRight(_right as R);
    }
  }

  /// Get the left value (unsafe - only use if you know it's Left)
  L get left => _left!;

  /// Get the right value (unsafe - only use if you know it's Right)
  R get right => _right!;
}
