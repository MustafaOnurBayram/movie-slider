import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/movie_provider.dart';
import '../widgets/swipeable_card.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../shared/widgets/loading_indicator.dart';
import '../../../../shared/widgets/error_widget.dart';
import 'movie_detail_screen.dart';

/// Main swipe screen for discovering movies
/// 
/// Displays a stack of swipeable movie cards.
/// Users can swipe right to like or left to dislike.
/// Interactions are recorded immediately to the backend.
class SwipeScreen extends ConsumerWidget {
  const SwipeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movieListState = ref.watch(movieListControllerProvider);
    final interactionController = ref.read(interactionControllerProvider.notifier);
    final movieListController = ref.read(movieListControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Movies'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              movieListController.refresh();
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildBody(
        context,
        movieListState,
        interactionController,
        movieListController,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MovieListState state,
    InteractionController interactionController,
    MovieListController movieListController,
  ) {
    // Show error if present
    if (state.errorMessage != null && state.movies.isEmpty) {
      return ErrorDisplayWidget(
        message: state.errorMessage!,
        onRetry: () => movieListController.loadMovies(refresh: true),
      );
    }

    // Show loading for initial load
    if (state.isLoading && state.movies.isEmpty) {
      return const LoadingIndicator(
        message: 'Loading movies...',
      );
    }

    // Show empty state
    if (state.movies.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.movie_outlined,
              size: 80,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 24),
            Text(
              'No more movies!',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Check back later for new recommendations',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => movieListController.refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    // Show movie cards
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Card stack
            Expanded(
              child: Stack(
                children: [
                  // Show up to 3 cards in stack for depth effect
                  for (int i = state.movies.length > 3 ? 2 : state.movies.length - 1;
                      i >= 0;
                      i--)
                    _buildCardAtIndex(
                      context,
                      state.movies[i],
                      i,
                      interactionController,
                      movieListController,
                    ),
                ],
              ),
            ),

            // Action buttons
            const SizedBox(height: 20),
            _buildActionButtons(
              context,
              state.movies.isNotEmpty ? state.movies.first : null,
              interactionController,
              movieListController,
            ),
          ],
        ),
      ),
    );
  }

  /// Build card at specific index with scale effect
  Widget _buildCardAtIndex(
    BuildContext context,
    movie,
    int index,
    InteractionController interactionController,
    MovieListController movieListController,
  ) {
    final scale = 1 - (index * 0.05);
    final verticalOffset = index * 10.0;

    return Positioned.fill(
      top: verticalOffset,
      child: Transform.scale(
        scale: scale,
        child: IgnorePointer(
          ignoring: index != 0, // Only top card is interactive
          child: SwipeableCard(
            movie: movie,
            onLike: () {
              _handleLike(movie.id, interactionController, movieListController);
            },
            onDislike: () {
              _handleDislike(movie.id, interactionController, movieListController);
            },
            onTap: () {
              // Navigate to movie detail screen
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MovieDetailScreen(movie: movie),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Build action buttons (dislike, info, like)
  Widget _buildActionButtons(
    BuildContext context,
    movie,
    InteractionController interactionController,
    MovieListController movieListController,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Dislike button
        FloatingActionButton(
          onPressed: movie != null
              ? () => _handleDislike(
                    movie.id,
                    interactionController,
                    movieListController,
                  )
              : null,
          backgroundColor: AppTheme.errorRed,
          heroTag: 'dislike',
          child: const Icon(Icons.close, size: 32),
        ),

        // Info button
        FloatingActionButton(
          onPressed: movie != null
              ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MovieDetailScreen(movie: movie),
                    ),
                  );
                }
              : null,
          backgroundColor: AppTheme.cardBackground,
          heroTag: 'info',
          child: const Icon(Icons.info_outline, size: 28),
        ),

        // Like button
        FloatingActionButton(
          onPressed: movie != null
              ? () => _handleLike(
                    movie.id,
                    interactionController,
                    movieListController,
                  )
              : null,
          backgroundColor: AppTheme.successGreen,
          heroTag: 'like',
          child: const Icon(Icons.favorite, size: 32),
        ),
      ],
    );
  }

  /// Handle like action
  void _handleLike(
    String movieId,
    InteractionController interactionController,
    MovieListController movieListController,
  ) {
    // Record interaction
    interactionController.recordLike(movieId);

    // Remove from stack
    movieListController.removeMovie(movieId);
  }

  /// Handle dislike action
  void _handleDislike(
    String movieId,
    InteractionController interactionController,
    MovieListController movieListController,
  ) {
    // Record interaction
    interactionController.recordDislike(movieId);

    // Remove from stack
    movieListController.removeMovie(movieId);
  }
}
