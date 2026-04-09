import '../entities/movie.dart';
import '../entities/interaction.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

/// Movie repository interface
///
/// Defines the contract for movie-related data operations.
/// Recommendations are 100% database-driven via Supabase RPC.
abstract class MovieRepository {
  /// Fetch a batch of movies for swiping from Supabase
  ///
  /// [offset] - number of rows to skip
  /// [limit] - number of rows to return (default 20)
  /// Automatically excludes movies the user already interacted with.
  Future<Either<Failure, List<Movie>>> getMovies({
    int offset = 0,
    int limit = 20,
  });

  /// Get a single movie by ID
  Future<Either<Failure, Movie>> getMovieById(String movieId);

  /// Record a user's interaction with a movie
  Future<Either<Failure, Interaction>> recordInteraction({
    required String movieId,
    required InteractionType type,
  });

  /// Get all movies that the user has liked
  Future<Either<Failure, List<Movie>>> getLikedMovies();

  /// Get user's interaction statistics
  Future<Either<Failure, Map<String, dynamic>>> getUserStatistics();

  /// Delete an interaction (unlike a movie)
  Future<Either<Failure, void>> deleteInteraction(String movieId);

  /// Get personalized recommendations via Supabase RPC
  ///
  /// Calls `get_user_recommendations(input_user_id)` which:
  /// - Finds genres of liked movies
  /// - Calculates genre similarity
  /// - Normalizes vote_average
  /// - Applies log scaling to popularity
  /// - Excludes already liked movies
  /// - Returns ranked results by final_score
  ///
  /// All scoring happens in SQL. The app only displays results.
  Future<Either<Failure, List<Movie>>> getUserRecommendations();

  /// Get movie-to-movie recommendations via Supabase RPC
  ///
  /// Calls `get_hybrid_recommendations(movie_id)` which returns
  /// similar movies based on genre and popularity scoring in SQL.
  Future<Either<Failure, List<Movie>>> getMovieRecommendations(int movieId);
}
