import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/movie.dart';
import '../../domain/entities/interaction.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../data/repositories/movie_repository_impl.dart';
import '../../../../core/errors/failures.dart';

/// Provider for MovieRepository instance
final movieRepositoryProvider = Provider<MovieRepository>((ref) {
  return MovieRepositoryImpl();
});

/// State for movie list
class MovieListState {
  final List<Movie> movies;
  final bool isLoading;
  final String? errorMessage;
  final bool hasMore;

  const MovieListState({
    this.movies = const [],
    this.isLoading = false,
    this.errorMessage,
    this.hasMore = true,
  });

  MovieListState copyWith({
    List<Movie>? movies,
    bool? isLoading,
    String? errorMessage,
    bool? hasMore,
  }) {
    return MovieListState(
      movies: movies ?? this.movies,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

/// Movie list controller
/// 
/// Manages fetching and state of the movie list for swiping
class MovieListController extends StateNotifier<MovieListState> {
  final MovieRepository _repository;
  int _currentOffset = 0;
  static const int _pageSize = 10;

  MovieListController(this._repository) : super(const MovieListState()) {
    // Load initial movies
    loadMovies();
  }

  /// Load movies from repository
  Future<void> loadMovies({bool refresh = false}) async {
    if (state.isLoading) return;

    // If refreshing, reset offset
    if (refresh) {
      _currentOffset = 0;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
    );

    final result = await _repository.getMovies(
      limit: _pageSize,
      offset: _currentOffset,
      excludeInteractedMovies: true,
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
        );
      },
      (newMovies) {
        final updatedMovies = refresh
            ? newMovies
            : [...state.movies, ...newMovies];

        state = state.copyWith(
          movies: updatedMovies,
          isLoading: false,
          hasMore: newMovies.length >= _pageSize,
        );

        _currentOffset += newMovies.length;
      },
    );
  }

  /// Remove a movie from the list (after swiping)
  void removeMovie(String movieId) {
    final updatedMovies = state.movies
        .where((movie) => movie.id != movieId)
        .toList();

    state = state.copyWith(movies: updatedMovies);

    // Load more movies if running low
    if (updatedMovies.length < 3 && state.hasMore) {
      loadMovies();
    }
  }

  /// Refresh the movie list
  Future<void> refresh() async {
    await loadMovies(refresh: true);
  }

  /// Clear error message
  void clearError() {
    state = state.copyWith(errorMessage: null);
  }
}

/// Provider for movie list controller
final movieListControllerProvider =
    StateNotifierProvider<MovieListController, MovieListState>((ref) {
  final repository = ref.watch(movieRepositoryProvider);
  return MovieListController(repository);
});

/// Interaction controller for recording swipes
class InteractionController extends StateNotifier<bool> {
  final MovieRepository _repository;

  InteractionController(this._repository) : super(false);

  /// Record a like interaction
  Future<bool> recordLike(String movieId) async {
    return _recordInteraction(movieId, InteractionType.like);
  }

  /// Record a dislike interaction
  Future<bool> recordDislike(String movieId) async {
    return _recordInteraction(movieId, InteractionType.dislike);
  }

  /// Internal method to record interaction
  Future<bool> _recordInteraction(
    String movieId,
    InteractionType type,
  ) async {
    state = true; // Loading

    final result = await _repository.recordInteraction(
      movieId: movieId,
      type: type,
    );

    state = false; // Done loading

    return result.fold(
      (failure) {
        // Log error but don't block UI
        print('Failed to record interaction: ${failure.message}');
        return false;
      },
      (interaction) => true,
    );
  }
}

/// Provider for interaction controller
final interactionControllerProvider =
    StateNotifierProvider<InteractionController, bool>((ref) {
  final repository = ref.watch(movieRepositoryProvider);
  return InteractionController(repository);
});

/// Provider for liked movies
final likedMoviesProvider = FutureProvider<List<Movie>>((ref) async {
  final repository = ref.watch(movieRepositoryProvider);
  final result = await repository.getLikedMovies();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (movies) => movies,
  );
});

/// Provider for user statistics
final userStatisticsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final repository = ref.watch(movieRepositoryProvider);
  final result = await repository.getUserStatistics();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (stats) => stats,
  );
});
