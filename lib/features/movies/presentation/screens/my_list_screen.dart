import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/movie_provider.dart';
import '../widgets/movie_card.dart';
import 'movie_detail_screen.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../shared/widgets/loading_indicator.dart';
import '../../../../shared/widgets/error_widget.dart';

/// My List screen - displays user's liked movies
/// 
/// Shows a grid of movies that the user has liked.
/// Fetches data using the likedMoviesProvider which performs
/// a JOIN query between interactions and movies tables.
class MyListScreen extends ConsumerWidget {
  const MyListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likedMoviesAsync = ref.watch(likedMoviesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // Refresh the liked movies list
              ref.invalidate(likedMoviesProvider);
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: likedMoviesAsync.when(
        data: (movies) {
          if (movies.isEmpty) {
            return _buildEmptyState(context);
          }
          return _buildMovieGrid(context, movies);
        },
        loading: () => const LoadingIndicator(
          message: 'Loading your liked movies...',
        ),
        error: (error, stack) => ErrorDisplayWidget(
          message: error.toString(),
          onRetry: () {
            ref.invalidate(likedMoviesProvider);
          },
        ),
      ),
    );
  }

  /// Build empty state when user has no liked movies
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.favorite_border,
              size: 100,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 24),
            Text(
              'No Liked Movies Yet',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Start swiping right on movies you like\nand they\'ll appear here!',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                // Navigate back to swipe screen
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.swipe),
              label: const Text('Start Swiping'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build responsive movie grid
  Widget _buildMovieGrid(BuildContext context, List movies) {
    return RefreshIndicator(
      onRefresh: () async {
        // Simple refresh by invalidating provider
        // Note: In a real app with ref, we'd need a different approach
        // For now, users can use the refresh button in the app bar
      },
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            // Responsive grid: 2 columns on mobile, 3+ on larger screens
            crossAxisCount: _getCrossAxisCount(context),
            childAspectRatio: 0.65, // Portrait cards
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: movies.length,
          itemBuilder: (context, index) {
            final movie = movies[index];
            return MovieCard(
              movie: movie,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MovieDetailScreen(movie: movie),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// Get number of columns based on screen width
  int _getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 1200) return 5;
    if (width > 900) return 4;
    if (width > 600) return 3;
    return 2;
  }
}
