import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import '../../shared/widgets/animated_card.dart';
import '../../shared/widgets/shimmer_loading.dart';
import '../../shared/widgets/animated_list_item.dart';
import '../viewmodels/lesson_viewmodel.dart';
import '../viewmodels/progress_viewmodel.dart';
import '../viewmodels/bookmark_viewmodel.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import 'student_lesson_detail_view.dart';

class BookmarksView extends StatefulWidget {
  const BookmarksView({super.key});

  @override
  State<BookmarksView> createState() => _BookmarksViewState();
}

class _BookmarksViewState extends State<BookmarksView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProgress();
    });
  }

  Future<void> _loadProgress() async {
    final authVm = context.read<AuthViewModel>();
    if (authVm.currentUser != null) {
      await context.read<ProgressViewModel>().loadProgress(
        authVm.currentUser!.id,
      );
    }
  }

  double _getLessonProgress(String lessonId, ProgressViewModel progressVm) {
    for (final progress in progressVm.progressList) {
      if (progress.lessonId == lessonId) {
        return progress.progressPercent;
      }
    }
    return 0.0;
  }

  Color _getProgressColor(double percent) {
    if (percent >= 100) return const Color(0xFF388E3C);
    if (percent > 0) return const Color(0xFFF57C00);
    return const Color(0xFF757575);
  }

  IconData _getProgressIcon(double percent) {
    if (percent >= 100) return Icons.check_circle;
    if (percent > 0) return Icons.play_circle_outline;
    return Icons.circle_outlined;
  }

  String _formatDuration(int totalMinutes) {
    if (totalMinutes >= 60) {
      final hours = totalMinutes ~/ 60;
      final mins = totalMinutes % 60;
      if (mins > 0) return '${hours}h ${mins}m';
      return '${hours}h';
    }
    return '${totalMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: Consumer3<LessonViewModel, ProgressViewModel, BookmarkViewModel>(
        builder: (context, lessonVm, progressVm, bookmarkVm, _) {
          final bookmarkedLessons = bookmarkVm.getBookmarkedLessons(
            lessonVm.lessons,
          );

          if (lessonVm.isLoading || bookmarkVm.isLoading) {
            return _buildLoadingState();
          }

          if (bookmarkedLessons.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              await lessonVm.loadLessons();
              await _loadProgress();
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: bookmarkedLessons.length,
              itemBuilder: (context, index) {
                final lesson = bookmarkedLessons[index];
                final progress = _getLessonProgress(lesson.id, progressVm);
                return AnimatedListItem(
                  index: index,
                  child: _buildLessonCard(
                    lesson,
                    progressVm,
                    progress,
                    bookmarkVm,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: ShimmerCard(),
      ),
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bookmark_border,
                size: 64,
                color: Colors.orange[300],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No bookmarks yet',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the bookmark icon on any lesson to save it here',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonCard(
    LessonModel lesson,
    ProgressViewModel progressVm,
    double progress,
    BookmarkViewModel bookmarkVm,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedCard(
        padding: const EdgeInsets.all(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => StudentLessonDetailView(lesson: lesson),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getProgressColor(progress).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getProgressIcon(progress),
                    color: _getProgressColor(progress),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          lesson.subject,
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 14,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDuration(lesson.durationMinutes),
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => bookmarkVm.removeBookmark(lesson.id),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bookmark,
                      color: Colors.orange,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
            if (progress > 0) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress / 100,
                        minHeight: 6,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.1),
                        valueColor: AlwaysStoppedAnimation(
                          _getProgressColor(progress),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${progress.round()}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _getProgressColor(progress),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
