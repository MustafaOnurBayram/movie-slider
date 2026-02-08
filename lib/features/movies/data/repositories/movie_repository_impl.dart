import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/movie.dart';
import '../../domain/entities/interaction.dart';
import '../../domain/repositories/movie_repository.dart';
import '../models/movie_model.dart';
import '../models/interaction_model.dart';
import '../data_sources/tmdb_remote_data_source.dart';
import '../../../../core/errors/failures.dart';
import '../../../../shared/services/supabase_service.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

/// Implementation of MovieRepository using hybrid data source
/// 
/// HYBRID APPROACH:
/// - Movie content: Fetched from TMDB API (popular movies)
/// - User interactions: Stored in Supabase (likes/dislikes)
/// - Statistics & liked movies: Queried from Supabase
/// 
/// This design allows the app to display rich movie content from TMDB
/// while maintaining user interaction history in Supabase for future AI analysis.
class MovieRepositoryImpl implements MovieRepository {
  final TmdbRemoteDataSource _tmdbDataSource;
  
  MovieRepositoryImpl({TmdbRemoteDataSource? tmdbDataSource})
      : _tmdbDataSource = tmdbDataSource ?? TmdbRemoteDataSource();
  /// Get Supabase client instance
  SupabaseClient get _client => SupabaseService.client;

  /// Get current user ID (required for most operations)
  String? get _currentUserId => _client.auth.currentUser?.id;


  @override
  Future<Either<Failure, List<Movie>>> getMovies({
    int limit = 10,
    int offset = 0,
    bool excludeInteractedMovies = true,
  }) async {
    try {
      // Check if user is authenticated
      if (_currentUserId == null) {
        return const Either.left(
          AuthFailure('User not authenticated'),
        );
      }

      // Calculate TMDB page based on offset
      // TMDB uses 1-based pagination, 20 results per page
      final page = (offset ~/ 20) + 1;
      
      // Fetch movies from TMDB
      final tmdbMovies = await _tmdbDataSource.getPopularMovies(
        page: page,
        limit: limit + 20, // Fetch extra to account for filtering
      );

      // If excluding interacted movies, filter them out
      List<Movie> movies = tmdbMovies.map((m) => m.toEntity()).toList();
      
      if (excludeInteractedMovies) {
        // Get list of movie IDs the user has already interacted with
        final interactedResponse = await _client
            .from('interactions')
            .select('movie_id')
            .eq('user_id', _currentUserId!);

        final interactedMovieIds = (interactedResponse as List)
            .map((e) => e['movie_id'] as String)
            .toSet();

        // Filter out interacted movies
        movies = movies
            .where((movie) => !interactedMovieIds.contains(movie.id))
            .toList();
      }

      // Apply client-side pagination (since we can't control TMDB's page size exactly)
      final startIndex = offset % 20;
      final endIndex = (startIndex + limit).clamp(0, movies.length);
      
      if (startIndex >= movies.length) {
        return const Either.right([]);
      }

      final paginatedMovies = movies.sublist(startIndex, endIndex);

      return Either.right(paginatedMovies);
    } on Failure catch (f) {
      return Either.left(f);
    } on PostgrestException catch (e) {
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      return Either.left(
        NetworkFailure('Failed to fetch movies: ${e.toString()}'),
      );
    }
  }


  @override
  Future<Either<Failure, Movie>> getMovieById(String movieId) async {
    try {
      // Movie ID from TMDB is stored as string
      // Parse it to int for TMDB API call
      final tmdbId = int.tryParse(movieId);
      
      if (tmdbId == null) {
        return const Either.left(
          NotFoundFailure('Invalid movie ID format'),
        );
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

  @override
  Future<Either<Failure, Interaction>> recordInteraction({
    required String movieId,
    required InteractionType type,
  }) async {
    try {
      // Check authentication
      if (_currentUserId == null) {
        return const Either.left(
          AuthFailure('User not authenticated'),
        );
      }

      // Create interaction record
      final interactionData = {
        'user_id': _currentUserId,
        'movie_id': movieId,
        'interaction_type': type.toJson(),
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Insert into database (using upsert to handle duplicates)
      // If user swipes the same movie again, it updates the interaction
      final response = await _client
          .from('interactions')
          .upsert(interactionData)
          .select()
          .single();

      final interaction = InteractionModel.fromJson(response).toEntity();
      return Either.right(interaction);
    } on PostgrestException catch (e) {
      return Either.left(DatabaseFailure(e.message));
    } catch (e) {
      return Either.left(
        DatabaseFailure('Failed to record interaction: ${e.toString()}'),
      );
    }
  }


  @override
  Future<Either<Failure, List<Movie>>> getLikedMovies() async {
    try {
      // Check authentication
      if (_currentUserId == null) {
        return const Either.left(
          AuthFailure('User not authenticated'),
        );
      }

      // Get liked movie IDs from Supabase interactions table
      final response = await _client
          .from('interactions')
          .select('movie_id')
          .eq('user_id', _currentUserId!)
          .eq('interaction_type', 'like')
          .order('timestamp', ascending: false);

      final movieIds = (response as List)
          .map((item) => item['movie_id'] as String)
          .toList();

      if (movieIds.isEmpty) {
        return const Either.right([]);
      }

      // Fetch movie details from TMDB for each liked movie
      final List<Movie> likedMovies = [];
      
      for (final movieId in movieIds) {
        final tmdbId = int.tryParse(movieId);
        if (tmdbId != null) {
          try {
            final movieModel = await _tmdbDataSource.getMovieDetails(tmdbId);
            likedMovies.add(movieModel.toEntity());
          } catch (e) {
            // Skip movies that can't be fetched (e.g., deleted from TMDB)
            // Log error in production
            continue;
          }
        }
      }

      return Either.right(likedMovies);
    } on Failure catch (f) {
      return Either.left(f);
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
      // Check authentication
      if (_currentUserId == null) {
        return const Either.left(
          AuthFailure('User not authenticated'),
        );
      }

      // Get all user interactions
      final response = await _client
          .from('interactions')
          .select('interaction_type, movie_id')
          .eq('user_id', _currentUserId!);

      final interactions = response as List;

      // Calculate statistics
      int totalLikes = 0;
      int totalDislikes = 0;
      final Map<String, int> genreAffinity = {};

      // First pass: count likes and dislikes
      final List<String> likedMovieIds = [];
      
      for (var interaction in interactions) {
        final type = interaction['interaction_type'] as String;
        
        if (type == 'like') {
          totalLikes++;
          likedMovieIds.add(interaction['movie_id'] as String);
        } else if (type == 'dislike') {
          totalDislikes++;
        }
      }

      // Second pass: fetch movie details from TMDB for liked movies
      // and calculate genre affinity
      for (final movieId in likedMovieIds) {
        final tmdbId = int.tryParse(movieId);
        if (tmdbId != null) {
          try {
            final movieModel = await _tmdbDataSource.getMovieDetails(tmdbId);
            
            // Count genres
            for (var genre in movieModel.genres) {
              genreAffinity[genre] = (genreAffinity[genre] ?? 0) + 1;
            }
          } catch (e) {
            // Skip movies that can't be fetched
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
      // Check authentication
      if (_currentUserId == null) {
        return const Either.left(
          AuthFailure('User not authenticated'),
        );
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


  @override
  Future<Either<Failure, List<Movie>>> getAIRecommendations({
    int limit = 10,
  }) async {
    // TODO: Implement AI recommendations when Python service is ready
    // For now, return popular movies from TMDB
    
    try {
      final movieModels = await _tmdbDataSource.getPopularMovies(
        page: 1,
        limit: limit,
      );

      final movies = movieModels.map((m) => m.toEntity()).toList();
      return Either.right(movies);
    } on Failure catch (f) {
      return Either.left(f);
    } catch (e) {
      return Either.left(
        NetworkFailure('Failed to fetch recommendations: ${e.toString()}'),
      );
    }
  }
}
