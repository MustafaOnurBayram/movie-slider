import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/movie.dart';

part 'movie_model.g.dart';

/// Movie data model with JSON serialization
/// 
/// This is the data layer representation of Movie.
/// It extends the domain entity and adds JSON serialization for Supabase.
@JsonSerializable()
class MovieModel extends Movie {
  const MovieModel({
    required super.id,
    required super.title,
    required super.description,
    required super.genres,
    required super.rating,
    required super.posterUrl,
  });

  /// Create MovieModel from domain entity
  factory MovieModel.fromEntity(Movie movie) {
    return MovieModel(
      id: movie.id,
      title: movie.title,
      description: movie.description,
      genres: movie.genres,
      rating: movie.rating,
      posterUrl: movie.posterUrl,
    );
  }

  /// Create MovieModel from JSON (from Supabase response)
  /// 
  /// Expected JSON format from Supabase 'movies' table:
  /// {
  ///   "id": "uuid-string",
  ///   "title": "Movie Title",
  ///   "description": "Movie description...",
  ///   "genres": ["Action", "Drama"],
  ///   "rating": 8.5,
  ///   "poster_url": "https://example.com/poster.jpg"
  /// }
  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      genres: (json['genres'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      posterUrl: json['poster_url'] as String? ?? '',
    );
  }

  /// Convert to JSON for Supabase requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'genres': genres,
      'rating': rating,
      'poster_url': posterUrl,
    };
  }

  /// Convert to domain entity
  Movie toEntity() {
    return Movie(
      id: id,
      title: title,
      description: description,
      genres: genres,
      rating: rating,
      posterUrl: posterUrl,
    );
  }
}
