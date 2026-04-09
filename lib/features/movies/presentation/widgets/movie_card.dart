import 'package:flutter/material.dart';
import '../../domain/entities/movie.dart';
import '../../../../config/theme/app_theme.dart';

/// Movie card widget — works in both grid and list contexts.
///
/// In grid mode (default): vertical card with Expanded poster.
/// In list mode: horizontal card with fixed 160px height.
class MovieCard extends StatelessWidget {
  final Movie movie;
  final VoidCallback? onTap;
  final bool listMode;

  const MovieCard({
    super.key,
    required this.movie,
    this.onTap,
    this.listMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: listMode ? _buildListCard(context) : _buildGridCard(context),
    );
  }

  // ─── Grid layout (MyListScreen, bounded by GridView) ────────

  Widget _buildGridCard(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Poster (fills available space)
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _posterImage(),
                // Rating badge
                Positioned(
                  top: 8,
                  right: 8,
                  child: _ratingBadge(),
                ),
              ],
            ),
          ),
          // Title + genres
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movie.title,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  movie.genresDisplay,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── List layout (ForYouScreen, inside ListView — unbounded) ─

  Widget _buildListCard(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster (fixed width)
            SizedBox(
              width: 110,
              height: 160,
              child: _posterImage(),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movie.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      movie.genresDisplay,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    _ratingBadge(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Shared widgets ────────────────────────────────────────

  Widget _posterImage() {
    if (movie.posterUrl.isNotEmpty) {
      return Image.network(
        movie.posterUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: AppTheme.cardBackground,
            child: const Icon(
              Icons.movie,
              size: 48,
              color: AppTheme.textSecondary,
            ),
          );
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: AppTheme.cardBackground,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.primaryRed,
                ),
              ),
            ),
          );
        },
      );
    }
    return Container(
      color: AppTheme.cardBackground,
      child: const Icon(
        Icons.movie,
        size: 48,
        color: AppTheme.textSecondary,
      ),
    );
  }

  Widget _ratingBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.accentGold,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.star,
            size: 12,
            color: AppTheme.darkBackground,
          ),
          const SizedBox(width: 2),
          Text(
            movie.rating.toStringAsFixed(1),
            style: const TextStyle(
              color: AppTheme.darkBackground,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
