import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/movie_model.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/failures.dart';

/// Remote data source for TMDB API
/// 
/// Responsible for fetching movie data from The Movie Database (TMDB).
/// This is part of the data layer and handles all HTTP communication with TMDB.
class TmdbRemoteDataSource {
  final http.Client _client;

  TmdbRemoteDataSource({http.Client? client}) 
      : _client = client ?? http.Client();

  /// Fetch popular movies from TMDB
  /// 
  /// Returns a list of MovieModel objects mapped from TMDB response.
  /// Uses pagination via the page parameter.
  Future<List<MovieModel>> getPopularMovies({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final uri = Uri.parse(
        '${ApiConstants.tmdbBaseUrl}/movie/popular',
      ).replace(
        queryParameters: {
          'api_key': ApiConstants.tmdbApiKey,
          'page': page.toString(),
          'language': 'en-US',
        },
      );

      final response = await _client
          .get(uri)
          .timeout(ApiConstants.apiTimeout);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body) as Map<String, dynamic>;
        final results = jsonData['results'] as List<dynamic>;

        // Map TMDB results to MovieModel
        final movies = results
            .take(limit)
            .map((json) => _mapTmdbToMovieModel(json as Map<String, dynamic>))
            .toList();

        return movies;
      } else if (response.statusCode == 401) {
        throw const NetworkFailure('Invalid TMDB API key');
      } else if (response.statusCode == 404) {
        throw const NotFoundFailure('TMDB endpoint not found');
      } else {
        throw NetworkFailure(
          'TMDB API error: ${response.statusCode} - ${response.body}',
        );
      }
    } on http.ClientException catch (e) {
      throw NetworkFailure('Network error: ${e.message}');
    } catch (e) {
      if (e is Failure) rethrow;
      throw NetworkFailure('Failed to fetch movies from TMDB: $e');
    }
  }

  /// Fetch movie details by TMDB ID
  /// 
  /// Note: This is optional for now, but useful for future enhancements
  Future<MovieModel> getMovieDetails(int tmdbId) async {
    try {
      final uri = Uri.parse(
        '${ApiConstants.tmdbBaseUrl}/movie/$tmdbId',
      ).replace(
        queryParameters: {
          'api_key': ApiConstants.tmdbApiKey,
          'language': 'en-US',
        },
      );

      final response = await _client
          .get(uri)
          .timeout(ApiConstants.apiTimeout);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body) as Map<String, dynamic>;
        return _mapTmdbToMovieModel(jsonData);
      } else if (response.statusCode == 404) {
        throw const NotFoundFailure('Movie not found on TMDB');
      } else {
        throw NetworkFailure('TMDB API error: ${response.statusCode}');
      }
    } catch (e) {
      if (e is Failure) rethrow;
      throw NetworkFailure('Failed to fetch movie details: $e');
    }
  }

  /// Map TMDB JSON response to MovieModel
  /// 
  /// TMDB response structure:
  /// {
  ///   "id": 123,
  ///   "title": "Movie Title",
  ///   "overview": "Description...",
  ///   "poster_path": "/abc123.jpg",
  ///   "vote_average": 7.5,
  ///   "genre_ids": [28, 12, 16]  // or "genres": [{"id": 28, "name": "Action"}]
  /// }
  MovieModel _mapTmdbToMovieModel(Map<String, dynamic> json) {
    // Get poster URL - handle null poster_path
    final posterPath = json['poster_path'] as String?;
    final posterUrl = posterPath != null
        ? '${ApiConstants.tmdbImageBaseUrl}$posterPath'
        : '';

    // Map genre IDs to genre names
    // For now, we'll use a simple genre mapping
    // In production, you'd fetch genre list from TMDB and cache it
    final genreIds = (json['genre_ids'] as List<dynamic>?)
            ?.map((e) => e as int)
            .toList() 
        ?? [];
    
    final genres = genreIds
        .map((id) => _getGenreName(id))
        .toList();

    // Alternative: if genres array is present (from movie details endpoint)
    if (json.containsKey('genres') && json['genres'] is List) {
      final genresList = json['genres'] as List<dynamic>;
      genres.clear();
      genres.addAll(
        genresList.map((g) => g['name'] as String).toList(),
      );
    }

    return MovieModel(
      id: json['id'].toString(), // Convert TMDB int ID to string
      title: json['title'] as String? ?? '',
      description: json['overview'] as String? ?? '',
      posterUrl: posterUrl,
      rating: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      genres: genres,
    );
  }

  /// Map TMDB genre ID to genre name
  /// 
  /// This is a simplified mapping. In production, fetch from:
  /// GET /genre/movie/list
  String _getGenreName(int genreId) {
    const genreMap = {
      28: 'Action',
      12: 'Adventure',
      16: 'Animation',
      35: 'Comedy',
      80: 'Crime',
      99: 'Documentary',
      18: 'Drama',
      10751: 'Family',
      14: 'Fantasy',
      36: 'History',
      27: 'Horror',
      10402: 'Music',
      9648: 'Mystery',
      10749: 'Romance',
      878: 'Science Fiction',
      10770: 'TV Movie',
      53: 'Thriller',
      10752: 'War',
      37: 'Western',
    };

    return genreMap[genreId] ?? 'Unknown';
  }

  /// Dispose HTTP client
  void dispose() {
    _client.close();
  }
}
