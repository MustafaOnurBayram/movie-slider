import 'package:flutter/material.dart';
import '../../../../config/theme/app_theme.dart';

/// Genre affinity bar chart widget
/// 
/// Displays genre preferences as horizontal bars.
/// No external chart library needed - uses simple Flutter widgets.
class GenreChart extends StatelessWidget {
  final Map<String, int> genreAffinity;

  const GenreChart({
    super.key,
    required this.genreAffinity,
  });

  @override
  Widget build(BuildContext context) {
    if (genreAffinity.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'No genre data yet.\nStart liking movies to see your preferences!',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // Sort genres by count (descending)
    final sortedGenres = genreAffinity.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Get max value for scaling bars
    final maxCount = sortedGenres.first.value;

    // Take top 10 genres
    final topGenres = sortedGenres.take(10).toList();

    return Column(
      children: topGenres.map((entry) {
        return _GenreBar(
          genre: entry.key,
          count: entry.value,
          maxCount: maxCount,
        );
      }).toList(),
    );
  }
}

/// Individual genre bar widget
class _GenreBar extends StatelessWidget {
  final String genre;
  final int count;
  final int maxCount;

  const _GenreBar({
    required this.genre,
    required this.count,
    required this.maxCount,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = count / maxCount;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Genre name and count
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                genre,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  count.toString(),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 12,
              backgroundColor: AppTheme.cardBackground,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getColorForGenre(genre),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Get color for genre (simple color rotation)
  Color _getColorForGenre(String genre) {
    final colors = [
      AppTheme.primaryRed,
      AppTheme.accentGold,
      AppTheme.successGreen,
      const Color(0xFF9C27B0), // Purple
      const Color(0xFF2196F3), // Blue
      const Color(0xFFFF9800), // Orange
      const Color(0xFF00BCD4), // Cyan
      const Color(0xFFE91E63), // Pink
    ];
    
    final index = genre.hashCode % colors.length;
    return colors[index.abs()];
  }
}
