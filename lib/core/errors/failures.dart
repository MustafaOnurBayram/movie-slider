import 'package:equatable/equatable.dart';

/// Base class for all failures in the application
/// 
/// Using the Failure pattern allows us to handle errors functionally
/// instead of using exceptions, making error handling more predictable
/// and testable in clean architecture.
abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object> get props => [message];
}

/// Failure for server-related errors (5xx, network issues)
class ServerFailure extends Failure {
  const ServerFailure([String message = 'Server error occurred']) : super(message);
}

/// Failure for authentication errors (invalid credentials, session expired)
class AuthFailure extends Failure {
  const AuthFailure([String message = 'Authentication failed']) : super(message);
}

/// Failure for database/query errors
class DatabaseFailure extends Failure {
  const DatabaseFailure([String message = 'Database operation failed']) : super(message);
}

/// Failure for network connectivity issues
class NetworkFailure extends Failure {
  const NetworkFailure([String message = 'Network connection failed']) : super(message);
}

/// Failure for validation errors (form validation, data integrity)
class ValidationFailure extends Failure {
  const ValidationFailure([String message = 'Validation error']) : super(message);
}

/// Failure for not found errors (404, resource not found)
class NotFoundFailure extends Failure {
  const NotFoundFailure([String message = 'Resource not found']) : super(message);
}
