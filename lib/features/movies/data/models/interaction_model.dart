import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/interaction.dart';

part 'interaction_model.g.dart';

/// Interaction data model with JSON serialization
/// 
/// This is the data layer representation of Interaction.
/// It extends the domain entity and adds JSON serialization for Supabase.
@JsonSerializable()
class InteractionModel extends Interaction {
  const InteractionModel({
    required super.id,
    required super.userId,
    required super.movieId,
    required super.type,
    required super.timestamp,
  });

  /// Create InteractionModel from domain entity
  factory InteractionModel.fromEntity(Interaction interaction) {
    return InteractionModel(
      id: interaction.id,
      userId: interaction.userId,
      movieId: interaction.movieId,
      type: interaction.type,
      timestamp: interaction.timestamp,
    );
  }

  /// Create InteractionModel from JSON (from Supabase response)
  /// 
  /// Expected JSON format from Supabase 'interactions' table:
  /// {
  ///   "id": "uuid-string",
  ///   "user_id": "user-uuid",
  ///   "movie_id": "movie-uuid",
  ///   "interaction_type": "like",
  ///   "timestamp": "2024-01-01T00:00:00Z"
  /// }
  factory InteractionModel.fromJson(Map<String, dynamic> json) {
    return InteractionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      movieId: json['movie_id'] as String,
      type: InteractionType.fromJson(json['interaction_type'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  /// Convert to JSON for Supabase requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'movie_id': movieId,
      'interaction_type': type.toJson(),
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Convert to domain entity
  Interaction toEntity() {
    return Interaction(
      id: id,
      userId: userId,
      movieId: movieId,
      type: type,
      timestamp: timestamp,
    );
  }
}
