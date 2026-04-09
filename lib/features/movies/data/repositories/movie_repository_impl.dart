import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/movie.dart';
import '../../domain/entities/interaction.dart';
import '../../domain/repositories/movie_repository.dart';
import '../models/movie_model.dart';
import '../data_sources/tmdb_remote_data_source.dart';
import '../../../../core/errors/failures.dart';
import '../../../../shared/services/supabase_service.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

/// Implementation of MovieRepository
///
/// ARCHITECTURE:
/// - Movie content: Fetched from TMDB API
/// - User interactions: Stored in Supabase
/// - Recommendations: 100% database-driven via Supabase RPC
///   (no embeddings, no AI scoring in app — all SQL)
class MovieRepositoryImpl implements MovieRepository {
  final TmdbRemoteDataSource _tmdbDataSource;

  MovieRepositoryImpl({TmdbRemoteDataSource? tmdbDataSource})
      : _tmdbDataSource = tmdbDataSource ?? TmdbRemoteDataSource();

  SupabaseClient get _client => SupabaseService.client;
  String? get _currentUserId => _client.auth.currentUser?.id;

  // ─── Movies (from Supabase) ────────────────────────────────

  @override
  Future<Either<Failure, List<Movie>>> getMovies({
    int offset = 0,
    int limit = 20,
  }) async {
    try {
      if (_currentUserId == null) {
        return const Either.left(AuthFailure('User not authenticated'));
      }

      print('>>> getMovies: offset=$offset, limit=$limit');

      // Get interacted movie IDs to exclude
      final interactedResponse = await _client
          .from('interactions')
          .select('movie_id')
          .eq('user_id', _currentUserId!);

      final interactedIds = (interactedResponse as List)
          .map((e) => e['movie_id'] as int)
          .toList();

      print('>>> getMovies: excluding ${interactedIds.length} interacted movies');

      // Query Supabase movies table, excluding interacted
      var query = _client
          .from('movies')
          .select('id, title, overview, genre_ids, vote_average, popularity, poster_path');

      // Apply exclusion filter if there are interacted movies
      if (interactedIds.isNotEmpty) {
        // Use .not('id', 'in', '(ids)') to exclude
        query = query.not('id', 'in', interactedIds);
      }

      final response = await query
          .order('popularity', ascending: false)
          .range(offset, offset + limit - 1);

      final rows = (response as List).cast<Map<String, dynamic>>();
      print('>>> getMovies: Supabase returned ${rows.length} movies');

      // Map rows to Movie entities
      final movies = rows.map((row) {
        final genreIds = (row['genre_ids'] as List?)?.cast<int>() ?? [];
        final posterPath = row['poster_path'] as String?;
        return Movie(
          id: (row['id'] as int).toString(),
          title: row['title'] as String? ?? 'Unknown',
          description: row['overview'] as String? ?? '',
          genres: genreIds.map((id) => _genreIdToName(id)).toList(),
          rating: (row['vote_average'] as num?)?.toDouble() ?? 0.0,
          posterUrl: posterPath != null
              ? 'https://image.tmdb.org/t/p/w500$posterPath'
              : 'https://via.placeholder.com/300x450',
        );
      }).toList();

      return Either.right(movies);
    } on PostgrestException catch (e) {
      print('>>> getMovies ERROR: ${e.message}');
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      print('>>> getMovies ERROR: $e');
      return Either.left(
        NetworkFailure('Failed to fetch movies: ${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, Movie>> getMovieById(String movieId) async {
    try {
      final tmdbId = int.tryParse(movieId);
      if (tmdbId == null) {
        return const Either.left(NotFoundFailure('Invalid movie ID format'));
      }

      final movieModel = await _tmdbDataSource.getMovieDetails(tmdbId);
      return Either.right(movieModel.toEntity());
    } on Failure catch (f) {
      return Either.left(f);
    } catch (e) {
      return Either.left(
        NetworkFailure('Failed to fetch movie: ${e.toString()}'),
      );
    }
  }

  // ─── Interactions ─────────────────────────────────────────

  @override
  Future<Either<Failure, Interaction>> recordInteraction({
    required String movieId,
    required InteractionType type,
  }) async {
    try {
      final userId = _currentUserId;
      print('=== RECORD INTERACTION DEBUG ===');
      print('Current user: ${_client.auth.currentUser?.id}');
      print('movie_id: $movieId (type: ${movieId.runtimeType})');
      print('interaction type: ${type.toJson()}');

      if (userId == null) {
        print('INSERT ERROR: User not authenticated');
        return const Either.left(AuthFailure('User not authenticated'));
      }

      final movieIdInt = int.tryParse(movieId);
      if (movieIdInt == null) {
        print('INSERT ERROR: Invalid movie_id format: $movieId');
        return Either.left(
          DatabaseFailure('Invalid movie_id format: $movieId'),
        );
      }

      final interactionData = {
        'user_id': userId,
        'movie_id': movieIdInt,
        'type': type.toJson(),
      };

      print('Inserting data: $interactionData');

      try {
        final response = await _client
            .from('interactions')
            .insert(interactionData)
            .select()
            .single();

        print('INSERT SUCCESS: $response');

        final interaction = Interaction(
          id: response['id'].toString(),
          userId: response['user_id'] as String,
          movieId: response['movie_id'].toString(),
          type: InteractionType.fromJson(response['type'] as String),
          timestamp: DateTime.parse(response['created_at'] as String),
        );

        return Either.right(interaction);
      } catch (e) {
        print('INSERT ERROR: $e');
        rethrow;
      }
    } on PostgrestException catch (e) {
      print('POSTGREST ERROR: code=${e.code}, message=${e.message}, details=${e.details}');
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      print('GENERAL ERROR: $e');
      return Either.left(
        DatabaseFailure('Failed to record interaction: ${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, List<Movie>>> getLikedMovies() async {
    try {
      if (_currentUserId == null) {
        return const Either.left(AuthFailure('User not authenticated'));
      }

      // Get liked movie IDs
      final interactionResponse = await _client
          .from('interactions')
          .select('movie_id')
          .eq('user_id', _currentUserId!)
          .eq('type', 'like')
          .order('created_at', ascending: false);

      final movieIds = (interactionResponse as List)
          .map((item) => item['movie_id'] as int)
          .toList();

      if (movieIds.isEmpty) {
        return const Either.right([]);
      }

      // Fetch movie details from Supabase movies table
      final moviesResponse = await _client
          .from('movies')
          .select('id, title, overview, genre_ids, vote_average, popularity, poster_path')
          .inFilter('id', movieIds);

      final rows = (moviesResponse as List).cast<Map<String, dynamic>>();

      // Preserve the liked order (most recent first)
      final movieMap = <int, Map<String, dynamic>>{};
      for (final row in rows) {
        movieMap[row['id'] as int] = row;
      }

      final List<Movie> likedMovies = [];
      for (final id in movieIds) {
        final row = movieMap[id];
        if (row != null) {
          final genreIds = (row['genre_ids'] as List?)?.cast<int>() ?? [];
          final posterPath = row['poster_path'] as String?;
          likedMovies.add(Movie(
            id: (row['id'] as int).toString(),
            title: row['title'] as String? ?? 'Unknown',
            description: row['overview'] as String? ?? '',
            genres: genreIds.map((gid) => _genreIdToName(gid)).toList(),
            rating: (row['vote_average'] as num?)?.toDouble() ?? 0.0,
            posterUrl: posterPath != null
                ? 'https://image.tmdb.org/t/p/w500$posterPath'
                : 'https://via.placeholder.com/300x450',
          ));
        }
      }

      return Either.right(likedMovies);
    } on PostgrestException catch (e) {
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      return Either.left(
        NetworkFailure('Failed to fetch liked movies: ${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getUserStatistics() async {
    try {
      if (_currentUserId == null) {
        return const Either.left(AuthFailure('User not authenticated'));
      }

      final response = await _client
          .from('interactions')
          .select('type, movie_id')
          .eq('user_id', _currentUserId!);

      final interactions = response as List;

      int totalLikes = 0;
      int totalDislikes = 0;
      final Map<String, int> genreAffinity = {};
      final List<String> likedMovieIds = [];

      for (var interaction in interactions) {
        final type = interaction['type'] as String;
        if (type == 'like') {
          totalLikes++;
          likedMovieIds.add(interaction['movie_id'].toString());
        } else if (type == 'dislike') {
          totalDislikes++;
        }
      }

      for (final movieId in likedMovieIds) {
        final tmdbId = int.tryParse(movieId);
        if (tmdbId != null) {
          try {
            final movieModel = await _tmdbDataSource.getMovieDetails(tmdbId);
            for (var genre in movieModel.genres) {
              genreAffinity[genre] = (genreAffinity[genre] ?? 0) + 1;
            }
          } catch (e) {
            continue;
          }
        }
      }

      return Either.right({
        'totalLikes': totalLikes,
        'totalDislikes': totalDislikes,
        'genreAffinity': genreAffinity,
      });
    } on Failure catch (f) {
      return Either.left(f);
    } on PostgrestException catch (e) {
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      return Either.left(
        NetworkFailure('Failed to fetch statistics: ${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteInteraction(String movieId) async {
    try {
      if (_currentUserId == null) {
        return const Either.left(AuthFailure('User not authenticated'));
      }

      await _client
          .from('interactions')
          .delete()
          .eq('user_id', _currentUserId!)
          .eq('movie_id', movieId);

      return const Either.right(null);
    } on PostgrestException catch (e) {
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      return Either.left(
        DatabaseFailure('Failed to delete interaction: ${e.toString()}'),
      );
    }
  }

  // ─── Recommendations (100% database-driven) ──────────────

  @override
  Future<Either<Failure, List<Movie>>> getUserRecommendations() async {
    try {
      if (_currentUserId == null) {
        return const Either.left(AuthFailure('User not authenticated'));
      }

      print('>>> RECS: Calling get_user_recommendations for $_currentUserId');

      final response = await _client.rpc(
        'get_user_recommendations',
        params: {'input_user_id': _currentUserId},
      );

      final results = (response as List).cast<Map<String, dynamic>>();
      print('>>> RECS: RPC returned ${results.length} movies');

      if (results.isEmpty) {
        return const Either.right([]);
      }

      // Extract movie IDs from RPC (works whether RPC returns full rows or just IDs)
      final recIds = results.map((row) {
        final id = row['id'] ?? row['movie_id'];
        return id is int ? id : int.tryParse(id.toString()) ?? 0;
      }).where((id) => id > 0).toList();

      print('>>> RECS: Extracted ${recIds.length} movie IDs from RPC');

      // Exclude movies the user already interacted with
      final interactedResponse = await _client
          .from('interactions')
          .select('movie_id')
          .eq('user_id', _currentUserId!);

      final interactedIds = (interactedResponse as List)
          .map((e) => e['movie_id'] as int)
          .toSet();

      final filteredIds = recIds.where((id) => !interactedIds.contains(id)).toList();

      if (filteredIds.isEmpty) {
        print('>>> RECS: All recommendations already interacted with');
        return const Either.right([]);
      }

      // Fetch full movie data from movies table (poster_path, genre_ids, etc.)
      final moviesResponse = await _client
          .from('movies')
          .select('id, title, overview, genre_ids, vote_average, popularity, poster_path')
          .inFilter('id', filteredIds);

      final rows = (moviesResponse as List).cast<Map<String, dynamic>>();

      // Preserve RPC ranking order
      final movieMap = <int, Map<String, dynamic>>{};
      for (final row in rows) {
        movieMap[row['id'] as int] = row;
      }

      final List<Movie> movies = [];
      for (final id in filteredIds) {
        final row = movieMap[id];
        if (row != null) {
          final genreIds = (row['genre_ids'] as List?)?.cast<int>() ?? [];
          final posterPath = row['poster_path'] as String?;
          movies.add(Movie(
            id: (row['id'] as int).toString(),
            title: row['title'] as String? ?? 'Unknown',
            description: row['overview'] as String? ?? '',
            genres: genreIds.map((gid) => _genreIdToName(gid)).toList(),
            rating: (row['vote_average'] as num?)?.toDouble() ?? 0.0,
            posterUrl: posterPath != null
                ? 'https://image.tmdb.org/t/p/w500$posterPath'
                : 'https://via.placeholder.com/300x450',
          ));
        }
      }

      print('>>> RECS: Returning ${movies.length} movies with full data');
      return Either.right(movies);
    } on PostgrestException catch (e) {
      print('>>> RECS ERROR: ${e.message}');
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      print('>>> RECS ERROR: $e');
      return Either.left(
        NetworkFailure('Failed to get recommendations: ${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, List<Movie>>> getMovieRecommendations(
    int movieId,
  ) async {
    try {
      print('>>> MOVIE RECS: Calling get_hybrid_recommendations for movie $movieId');

      final response = await _client.rpc(
        'get_hybrid_recommendations',
        params: {'movie_id': movieId},
      );

      final results = (response as List).cast<Map<String, dynamic>>();
      print('>>> MOVIE RECS: RPC returned ${results.length} movies');

      if (results.isEmpty) {
        return const Either.right([]);
      }

      final List<Movie> movies = [];
      for (final row in results) {
        final id = row['id'] as int;
        final genreIds = (row['genre_ids'] as List?)?.cast<int>() ?? [];
        final posterPath = row['poster_path'] as String?;
        movies.add(Movie(
          id: id.toString(),
          title: row['title'] as String? ?? 'Unknown',
          description: row['overview'] as String? ?? '',
          genres: genreIds.map((gid) => _genreIdToName(gid)).toList(),
          rating: (row['vote_average'] as num?)?.toDouble() ?? 0.0,
          posterUrl: posterPath != null
              ? 'https://image.tmdb.org/t/p/w500$posterPath'
              : 'https://via.placeholder.com/300x450',
        ));
      }

      return Either.right(movies);
    } on PostgrestException catch (e) {
      print('>>> MOVIE RECS ERROR: ${e.message}');
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      print('>>> MOVIE RECS ERROR: $e');
      return Either.left(
        NetworkFailure('Failed to get movie recommendations: ${e.toString()}'),
      );
    }
  }

  // ─── Helpers ──────────────────────────────────────────────

  String _genreIdToName(int genreId) {
    const genreMap = {
      28: 'Action', 12: 'Adventure', 16: 'Animation',
      35: 'Comedy', 80: 'Crime', 99: 'Documentary',
      18: 'Drama', 10751: 'Family', 14: 'Fantasy',
      36: 'History', 27: 'Horror', 10402: 'Music',
      9648: 'Mystery', 10749: 'Romance', 878: 'Science Fiction',
      10770: 'TV Movie', 53: 'Thriller', 10752: 'War', 37: 'Western',
    };
    return genreMap[genreId] ?? 'Unknown';
  }
}
