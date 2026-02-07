import 'package:equatable/equatable.dart';

/// Movie domain entity
/// 
/// Represents a movie in the application domain.
/// Contains all movie information needed for the recommendation system.
class Movie extends Equatable {
  final String id;
  final String title;
  final String description;
  final List<String> genres;
  final double rating;
  final String posterUrl;

  const Movie({
    required this.id,
    required this.title,
    required this.description,
    required this.genres,
    required this.rating,
    required this.posterUrl,
  });

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        genres,
        rating,
        posterUrl,
      ];

  /// Create a copy with updated fields
  Movie copyWith({
    String? id,
    String? title,
    String? description,
    List<String>? genres,
    double? rating,
    String? posterUrl,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      genres: genres ?? this.genres,
      rating: rating ?? this.rating,
      posterUrl: posterUrl ?? this.posterUrl,
    );
  }

  /// Genre display string (e.g., "Action, Drama, Thriller")
  String get genresDisplay => genres.join(', ');

  /// Check if movie has a specific genre
  bool hasGenre(String genre) {
    return genres.any(
      (g) => g.toLowerCase() == genre.toLowerCase(),
    );
  }
}
