import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../widgets/stat_card.dart';
import '../widgets/genre_chart.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../movies/presentation/providers/movie_provider.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../shared/widgets/loading_indicator.dart';
import '../../../../shared/widgets/error_widget.dart';

/// Profile screen - displays user information and statistics
/// 
/// Shows:
/// - User basic info (email, account creation date)
/// - Interaction statistics (total likes, dislikes)
/// - Genre affinity chart
/// - AI insights placeholder
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final statisticsAsync = ref.watch(userStatisticsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          // Logout button
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authControllerProvider.notifier).logout();
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: authState.when(
        data: (user) {
          if (user == null) {
            return const Center(
              child: Text('Not logged in'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User info section
                _buildUserInfoCard(context, user),
                const SizedBox(height: 24),

                // Statistics section
                Text(
                  'Statistics',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                _buildStatisticsSection(context, statisticsAsync),
                const SizedBox(height: 24),

                // Genre affinity section
                Text(
                  'Genre Preferences',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                _buildGenreAffinitySection(context, statisticsAsync),
                const SizedBox(height: 24),

                // AI Insights placeholder
                Text(
                  'AI Insights',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                _buildAIInsightsCard(context),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
        loading: () => const LoadingIndicator(),
        error: (error, stack) => ErrorDisplayWidget(
          message: error.toString(),
        ),
      ),
    );
  }

  /// Build user information card
  Widget _buildUserInfoCard(BuildContext context, user) {
    final dateFormat = DateFormat('MMMM dd, yyyy');
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Profile icon
            const CircleAvatar(
              radius: 50,
              backgroundColor: AppTheme.primaryRed,
              child: Icon(
                Icons.person,
                size: 50,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            // Email
            Text(
              user.email,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),

            // Member since
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Member since ${dateFormat.format(user.createdAt)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build statistics section with stat cards
  Widget _buildStatisticsSection(
    BuildContext context,
    AsyncValue<Map<String, dynamic>> statisticsAsync,
  ) {
    return statisticsAsync.when(
      data: (stats) {
        final totalLikes = stats['totalLikes'] as int? ?? 0;
        final totalDislikes = stats['totalDislikes'] as int? ?? 0;
        final totalInteractions = totalLikes + totalDislikes;

        return Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Likes',
                value: totalLikes.toString(),
                icon: Icons.favorite,
                iconColor: AppTheme.successGreen,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: StatCard(
                label: 'Dislikes',
                value: totalDislikes.toString(),
                icon: Icons.close,
                iconColor: AppTheme.errorRed,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: StatCard(
                label: 'Total',
                value: totalInteractions.toString(),
                icon: Icons.swipe,
                iconColor: AppTheme.accentGold,
              ),
            ),
          ],
        );
      },
      loading: () => const LoadingIndicator(message: 'Loading stats...'),
      error: (error, stack) => ErrorDisplayWidget(
        message: 'Failed to load statistics',
        onRetry: null,
      ),
    );
  }

  /// Build genre affinity section with chart
  Widget _buildGenreAffinitySection(
    BuildContext context,
    AsyncValue<Map<String, dynamic>> statisticsAsync,
  ) {
    return statisticsAsync.when(
      data: (stats) {
        final genreAffinity = stats['genreAffinity'] as Map<String, dynamic>? ?? {};
        
        // Convert to Map<String, int>
        final genreMap = genreAffinity.map(
          (key, value) => MapEntry(key, value as int),
        );

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: GenreChart(genreAffinity: genreMap),
          ),
        );
      },
      loading: () => const LoadingIndicator(message: 'Loading genres...'),
      error: (error, stack) => ErrorDisplayWidget(
        message: 'Failed to load genre preferences',
        onRetry: null,
      ),
    );
  }

  /// Build AI insights placeholder card
  Widget _buildAIInsightsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.psychology,
                  color: AppTheme.accentGold,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  'AI Recommendations',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Placeholder content
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.accentGold.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Coming Soon',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppTheme.accentGold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Our AI recommendation engine is learning your preferences. '
                    'Keep swiping to help us understand your taste better!',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Based on your activity, we\'ll provide:',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  _buildInsightBullet('Personalized movie recommendations'),
                  _buildInsightBullet('Similar movies you might enjoy'),
                  _buildInsightBullet('Hidden gems matching your taste'),
                  _buildInsightBullet('Genre-based suggestions'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build insight bullet point
  Widget _buildInsightBullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '•  ',
            style: TextStyle(
              color: AppTheme.accentGold,
              fontSize: 16,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
