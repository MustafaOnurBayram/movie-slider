import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/user.dart';

part 'user_model.g.dart';

/// User data model with JSON serialization
/// 
/// This is the data layer representation of User.
/// It extends the domain entity and adds JSON serialization capabilities
/// for communication with Supabase backend.
/// 
/// The @JsonSerializable annotation generates toJson/fromJson methods
/// via build_runner code generation.
@JsonSerializable()
class UserModel extends User {
  const UserModel({
    required super.id,
    required super.email,
    required super.createdAt,
  });

  /// Create UserModel from domain entity
  factory UserModel.fromEntity(User user) {
    return UserModel(
      id: user.id,
      email: user.email,
      createdAt: user.createdAt,
    );
  }

  /// Create UserModel from JSON (from Supabase response)
  /// 
  /// Expected JSON format:
  /// {
  ///   "id": "uuid-string",
  ///   "email": "user@example.com",
  ///   "created_at": "2024-01-01T00:00:00Z"
  /// }
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Convert to JSON for Supabase requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Convert to domain entity
  User toEntity() {
    return User(
      id: id,
      email: email,
      createdAt: createdAt,
    );
  }
}
