import 'package:flutter/material.dart';
import '../../domain/entities/movie.dart';
import '../../../../config/theme/app_theme.dart';

/// Swipeable movie card widget
/// 
/// Displays a movie with poster, title, rating, and genres.
/// Supports drag gestures for swiping left (dislike) or right (like).
class SwipeableCard extends StatefulWidget {
  final Movie movie;
  final VoidCallback onLike;
  final VoidCallback onDislike;
  final VoidCallback? onTap;

  const SwipeableCard({
    super.key,
    required this.movie,
    required this.onLike,
    required this.onDislike,
    this.onTap,
  });

  @override
  State<SwipeableCard> createState() => _SwipeableCardState();
}

class _SwipeableCardState extends State<SwipeableCard>
    with SingleTickerProviderStateMixin {
  double _dragDistance = 0.0;
  bool _isDragging = false;
  late AnimationController _animationController;
  late Animation<Offset> _positionAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: AppTheme.swipeDuration,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Handle drag update
  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _dragDistance += details.delta.dx;
      _isDragging = true;
    });
  }

  /// Handle drag end
  void _onPanEnd(DragEndDetails details) {
    const double swipeThreshold = 100.0;

    if (_dragDistance.abs() >= swipeThreshold) {
      // Swipe detected - animate out
      _animateSwipe(_dragDistance > 0);
    } else {
      // Return to center
      _resetPosition();
    }
  }

  /// Animate swipe off screen
  void _animateSwipe(bool isRight) {
    final screenWidth = MediaQuery.of(context).size.width;
    final targetOffset = isRight ? screenWidth : -screenWidth;

    _positionAnimation = Tween<Offset>(
      begin: Offset(_dragDistance, 0),
      end: Offset(targetOffset, 0),
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: AppTheme.swipeCurve,
      ),
    );

    _animationController.forward(from: 0).then((_) {
      // Call appropriate callback
      if (isRight) {
        widget.onLike();
      } else {
        widget.onDislike();
      }

      // Reset for next card
      _resetPosition();
    });
  }

  /// Reset card to center position
  void _resetPosition() {
    setState(() {
      _dragDistance = 0.0;
      _isDragging = false;
    });
    _animationController.reset();
  }

  /// Get rotation angle based on drag distance
  double get _rotation {
    const double maxRotation = 0.1; // radians
    const double rotationFactor = 0.0005;
    return _dragDistance * rotationFactor * maxRotation;
  }

  /// Get opacity for like/dislike overlay
  double get _overlayOpacity {
    return (_dragDistance.abs() / 100).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final currentOffset = _animationController.isAnimating
        ? _positionAnimation.value
        : Offset(_dragDistance, 0);

    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onTap: widget.onTap,
      child: Transform.translate(
        offset: currentOffset,
        child: Transform.rotate(
          angle: _rotation,
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                image: widget.movie.posterUrl.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(widget.movie.posterUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
                color: widget.movie.posterUrl.isEmpty
                    ? AppTheme.cardBackground
                    : null,
              ),
              child: Stack(
                children: [
                  // Gradient overlay for text readability
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.8),
                        ],
                        stops: const [0.5, 1.0],
                      ),
                    ),
                  ),

                  // Like overlay (right swipe)
                  if (_dragDistance > 0)
                    Opacity(
                      opacity: _overlayOpacity,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: AppTheme.successGreen.withOpacity(0.3),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.favorite,
                            size: 100,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ),
                    ),

                  // Dislike overlay (left swipe)
                  if (_dragDistance < 0)
                    Opacity(
                      opacity: _overlayOpacity,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: AppTheme.errorRed.withOpacity(0.3),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.close,
                            size: 100,
                            color: AppTheme.errorRed,
                          ),
                        ),
                      ),
                    ),

                  // Movie info
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Rating badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.accentGold,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star,
                                  size: 16,
                                  color: AppTheme.darkBackground,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.movie.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: AppTheme.darkBackground,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Title
                          Text(
                            widget.movie.title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  shadows: [
                                    Shadow(
                                      offset: const Offset(0, 2),
                                      blurRadius: 4,
                                      color: Colors.black.withOpacity(0.5),
                                    ),
                                  ],
                                ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),

                          // Genres
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: widget.movie.genres
                                .take(3)
                                .map(
                                  (genre) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryRed,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      genre,
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
