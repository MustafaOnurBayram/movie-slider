import '../entities/movie.dart';
import '../entities/interaction.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

/// Movie repository interface
/// 
/// Defines the contract for movie-related data operations.
/// This interface allows the presentation layer to work with movies
/// without knowing the details of data storage or retrieval.
abstract class MovieRepository {
  /// Fetch a batch of movies for swiping
  /// 
  /// [limit] - Number of movies to fetch (default: 10)
  /// [offset] - Pagination offset for fetching more movies
  /// [excludeInteractedMovies] - If true, excludes movies the user has already swiped
  /// 
  /// Returns a list of movies or a Failure
  Future<Either<Failure, List<Movie>>> getMovies({
    int limit = 10,
    int offset = 0,
    bool excludeInteractedMovies = true,
  });

  /// Get a single movie by ID
  /// 
  /// Returns the movie or a Failure if not found
  Future<Either<Failure, Movie>> getMovieById(String movieId);

  /// Record a user's interaction with a movie
  /// 
  /// [movieId] - ID of the movie being interacted with
  /// [type] - Type of interaction (like or dislike)
  /// 
  /// Returns the created Interaction or a Failure
  Future<Either<Failure, Interaction>> recordInteraction({
    required String movieId,
    required InteractionType type,
  });

  /// Get all movies that the user has liked
  /// 
  /// Returns a list of liked movies or a Failure
  Future<Either<Failure, List<Movie>>> getLikedMovies();

  /// Get user's interaction statistics
  /// 
  /// Returns a map with statistics:
  /// - 'totalLikes': total number of likes
  /// - 'totalDislikes': total number of dislikes
  /// - 'genreAffinity': map of genre to count
  Future<Either<Failure, Map<String, dynamic>>> getUserStatistics();

  /// Delete an interaction (unlike a movie)
  /// 
  /// [movieId] - ID of the movie to unlike
  /// 
  /// Returns success or Failure
  Future<Either<Failure, void>> deleteInteraction(String movieId);

  /// Get AI-based movie recommendations (Future feature)
  /// 
  /// This method is a placeholder for future AI integration.
  /// It will call a Python-based AI service to get personalized recommendations
  /// based on the user's interaction history.
  /// 
  /// For now, it can return popular movies or random movies.
  Future<Either<Failure, List<Movie>>> getAIRecommendations({
    int limit = 10,
  });
}
