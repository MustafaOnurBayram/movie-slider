import 'package:equatable/equatable.dart';

/// User domain entity
/// 
/// Represents the core user concept in the application domain.
/// This is a pure domain model without any framework dependencies.
/// 
/// In clean architecture, entities are the innermost layer and contain
/// the most general and high-level business rules.
class User extends Equatable {
  final String id;
  final String email;
  final DateTime createdAt;

  const User({
    required this.id,
    required this.email,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, email, createdAt];

  /// Create a copy with updated fields
  User copyWith({
    String? id,
    String? email,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
