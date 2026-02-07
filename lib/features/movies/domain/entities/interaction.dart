import 'package:equatable/equatable.dart';

/// Interaction type enum
/// 
/// Represents the type of user interaction with a movie
enum InteractionType {
  like,
  dislike;

  /// Convert to string for database storage
  String toJson() => name;

  /// Create from string (from database)
  static InteractionType fromJson(String json) {
    return InteractionType.values.firstWhere(
      (type) => type.name == json,
      orElse: () => InteractionType.dislike,
    );
  }
}

/// Interaction domain entity
/// 
/// Represents a user's interaction (like/dislike) with a movie.
/// This data is crucial for the AI recommendation system.
class Interaction extends Equatable {
  final String id;
  final String userId;
  final String movieId;
  final InteractionType type;
  final DateTime timestamp;

  const Interaction({
    required this.id,
    required this.userId,
    required this.movieId,
    required this.type,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        movieId,
        type,
        timestamp,
      ];

  /// Create a copy with updated fields
  Interaction copyWith({
    String? id,
    String? userId,
    String? movieId,
    InteractionType? type,
    DateTime? timestamp,
  }) {
    return Interaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      movieId: movieId ?? this.movieId,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  /// Check if interaction is a like
  bool get isLike => type == InteractionType.like;

  /// Check if interaction is a dislike
  bool get isDislike => type == InteractionType.dislike;
}
