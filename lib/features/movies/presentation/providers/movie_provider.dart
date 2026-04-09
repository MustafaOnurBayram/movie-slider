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
/// Manages fetching and state of the movie list for swiping.
/// Uses offset-based pagination against Supabase movies table.
class MovieListController extends StateNotifier<MovieListState> {
  final MovieRepository _repository;
  int _offset = 0;
  static const int _limit = 20;

  MovieListController(this._repository) : super(const MovieListState()) {
    print('>>> CONTROLLER CREATED — offset=$_offset');
    loadMovies();
  }

  /// Load movies from Supabase (offset-based pagination)
  Future<void> loadMovies({bool refresh = false}) async {
    print('>>> loadMovies() CALLED — refresh=$refresh, offset=$_offset, '
        'isLoading=${state.isLoading}, hasMore=${state.hasMore}, '
        'moviesInStack=${state.movies.length}');

    if (state.isLoading) {
      print('>>> SKIPPED: already loading');
      return;
    }
    if (!refresh && !state.hasMore) {
      print('>>> SKIPPED: hasMore=false');
      return;
    }

    if (refresh) {
      print('>>> REFRESH: resetting offset to 0');
      _offset = 0;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
    );

    final result = await _repository.getMovies(
      offset: _offset,
      limit: _limit,
    );

    result.fold(
      (failure) {
        print('>>> FETCH ERROR: ${failure.message}');
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
        );
      },
      (newMovies) {
        print('>>> FETCH SUCCESS: ${newMovies.length} movies at offset=$_offset');

        _offset += newMovies.length;

        final hasMore = newMovies.length >= _limit;

        final updatedMovies = refresh
            ? newMovies
            : [...state.movies, ...newMovies];

        print('>>> STATE UPDATE: total=${updatedMovies.length}, hasMore=$hasMore');

        state = state.copyWith(
          movies: updatedMovies,
          isLoading: false,
          hasMore: hasMore,
        );
      },
    );
  }

  /// Remove a movie from the list (after swiping)
  void removeMovie(String movieId) {
    final updatedMovies = state.movies
        .where((movie) => movie.id != movieId)
        .toList();

    state = state.copyWith(movies: updatedMovies);

    print('>>> removeMovie($movieId): ${updatedMovies.length} movies remaining, '
        'hasMore=${state.hasMore}, offset=$_offset');

    // Load more movies when running low
    if (updatedMovies.length < 5 && state.hasMore) {
      print('>>> TRIGGER: ${updatedMovies.length} < 5 — calling loadMovies()');
      loadMovies();
    } else if (updatedMovies.length < 5 && !state.hasMore) {
      print('>>> NO TRIGGER: ${updatedMovies.length} < 5 but hasMore=false');
    }
  }

  /// Refresh the movie list
  Future<void> refresh() async {
    print('>>> refresh() CALLED');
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
  final Ref _ref;

  InteractionController(this._repository, this._ref) : super(false);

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
        print('Failed to record interaction: ${failure.message}');
        return false;
      },
      (interaction) {
        // Invalidate stats and liked movies so they re-fetch
        _ref.invalidate(userStatisticsProvider);
        _ref.invalidate(likedMoviesProvider);
        return true;
      },
    );
  }
}

/// Provider for interaction controller
final interactionControllerProvider =
    StateNotifierProvider<InteractionController, bool>((ref) {
  final repository = ref.watch(movieRepositoryProvider);
  return InteractionController(repository, ref);
});

/// Provider for liked movies
final likedMoviesProvider =
    FutureProvider.autoDispose<List<Movie>>((ref) async {
  final repository = ref.watch(movieRepositoryProvider);
  final result = await repository.getLikedMovies();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (movies) => movies,
  );
});

/// Provider for user statistics
final userStatisticsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final repository = ref.watch(movieRepositoryProvider);
  final result = await repository.getUserStatistics();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (stats) => stats,
  );
});

/// Provider for personalized recommendations via Supabase RPC
///
/// Uses autoDispose so invalidation properly re-triggers the fetch.
/// Interacted movies are excluded inside the repository.
final userRecommendationsProvider =
    FutureProvider.autoDispose<List<Movie>>((ref) async {
  final repository = ref.watch(movieRepositoryProvider);
  final result = await repository.getUserRecommendations();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (movies) {
      // Shuffle so each refresh shows different order
      final shuffled = List<Movie>.from(movies)..shuffle();
      return shuffled;
    },
  );
});
