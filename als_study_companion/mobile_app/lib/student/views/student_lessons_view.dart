import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import '../../shared/widgets/animated_button.dart';
import '../../shared/widgets/animated_card.dart';
import '../../shared/widgets/shimmer_loading.dart';
import '../../shared/widgets/animated_list_item.dart';
import '../viewmodels/lesson_viewmodel.dart';
import '../viewmodels/progress_viewmodel.dart';
import '../viewmodels/bookmark_viewmodel.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import 'student_lesson_detail_view.dart';

class StudentLessonsView extends StatefulWidget {
  const StudentLessonsView({super.key});

  @override
  State<StudentLessonsView> createState() => _StudentLessonsViewState();
}

class _StudentLessonsViewState extends State<StudentLessonsView>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _searchQuery = '';
  String? _selectedSubject;
  String? _selectedStatus;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LessonViewModel>().loadLessons();
      _loadProgress();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadProgress();
    }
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

  List<String> _getUniqueSubjects(List<LessonModel> lessons) {
    final subjects = lessons.map((l) => l.subject).toSet().toList();
    subjects.sort();
    return subjects;
  }

  List<LessonModel> _filterLessons(List<LessonModel> lessons) {
    return lessons.where((lesson) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          lesson.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          lesson.subject.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          lesson.description.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesSubject =
          _selectedSubject == null || lesson.subject == _selectedSubject;

      final progress = _getLessonProgress(
        lesson.id,
        context.read<ProgressViewModel>(),
      );
      String status;
      if (progress >= 100) {
        status = 'completed';
      } else if (progress > 0) {
        status = 'in_progress';
      } else {
        status = 'not_started';
      }

      final matchesStatus =
          _selectedStatus == null || status == _selectedStatus;

      return matchesSearch && matchesSubject && matchesStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Consumer3<LessonViewModel, ProgressViewModel, BookmarkViewModel>(
        builder: (context, lessonVm, progressVm, bookmarkVm, _) {
          if (lessonVm.isLoading) {
            return _buildLoadingState();
          }

          if (lessonVm.errorMessage != null) {
            return _buildErrorState(lessonVm);
          }

          if (lessonVm.lessons.isEmpty) {
            return _buildEmptyState();
          }

          final filteredLessons = _filterLessons(lessonVm.lessons);
          final subjects = _getUniqueSubjects(lessonVm.lessons);

          return RefreshIndicator(
            onRefresh: () async {
              await lessonVm.loadLessons();
              await _loadProgress();
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _buildFiltersAndStats(
                    filteredLessons,
                    progressVm,
                    subjects,
                  ),
                ),
                if (filteredLessons.isEmpty)
                  SliverFillRemaining(child: _buildNoResultsState())
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final lesson = filteredLessons[index];
                        final progress = _getLessonProgress(
                          lesson.id,
                          progressVm,
                        );
                        return AnimatedListItem(
                          index: index,
                          child: _buildLessonCard(
                            lesson,
                            progressVm,
                            progress,
                            bookmarkVm,
                          ),
                        );
                      }, childCount: filteredLessons.length),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: _showSearch ? _buildSearchField() : const Text('Lessons'),
      actions: [
        if (!_showSearch) ...[
          AnimatedIconButton(
            icon: Icons.search,
            onPressed: () {
              setState(() => _showSearch = true);
            },
          ),
        ],
        AnimatedIconButton(
          icon: _showSearch ? Icons.close : Icons.filter_list,
          onPressed: () {
            if (_showSearch) {
              setState(() {
                _showSearch = false;
                _searchQuery = '';
                _searchController.clear();
              });
            } else {
              _showFilterBottomSheet();
            }
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      autofocus: true,
      decoration: InputDecoration(
        hintText: 'Search lessons...',
        border: InputBorder.none,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
      ),
      style: const TextStyle(color: Colors.white),
      onChanged: (value) {
        setState(() => _searchQuery = value);
      },
    );
  }

  Widget _buildFiltersAndStats(
    List<LessonModel> filteredLessons,
    ProgressViewModel progressVm,
    List<String> subjects,
  ) {
    final completedCount = filteredLessons
        .where((l) => _getLessonProgress(l.id, progressVm) >= 100)
        .length;
    final inProgressCount = filteredLessons.where((l) {
      final p = _getLessonProgress(l.id, progressVm);
      return p > 0 && p < 100;
    }).length;
    final notStartedCount = filteredLessons
        .where((l) => _getLessonProgress(l.id, progressVm) == 0)
        .length;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressSummary(
            filteredLessons.length,
            completedCount,
            inProgressCount,
          ),
          const SizedBox(height: 16),
          if (subjects.isNotEmpty) _buildSubjectChips(subjects),
          if (_selectedSubject != null || _selectedStatus != null) ...[
            const SizedBox(height: 12),
            _buildActiveFilters(),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressSummary(int total, int completed, int inProgress) {
    final percent = total > 0 ? ((completed / total) * 100).round() : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF1E88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Overall Progress',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$percent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: 10,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(Icons.check_circle, '$completed', 'Completed'),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.3),
              ),
              _buildStatItem(Icons.play_circle, '$inProgress', 'In Progress'),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.3),
              ),
              _buildStatItem(
                Icons.circle_outlined,
                '${total - completed - inProgress}',
                'Not Started',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.8)),
        ),
      ],
    );
  }

  Widget _buildSubjectChips(List<String> subjects) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip('All', null, subjects.isEmpty),
          ...subjects.map(
            (subject) =>
                _buildFilterChip(subject, subject, _selectedSubject == subject),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? value, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedSubject = value;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFilters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_selectedSubject != null)
          _buildActiveChip(
            _selectedSubject!,
            () => setState(() => _selectedSubject = null),
          ),
        if (_selectedStatus != null)
          _buildActiveChip(
            _selectedStatus!.replaceAll('_', ' ').toUpperCase(),
            () => setState(() => _selectedStatus = null),
          ),
      ],
    );
  }

  Widget _buildActiveChip(String label, VoidCallback onRemove) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.secondary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              Icons.close,
              size: 16,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildFilterSheet(),
    );
  }

  Widget _buildFilterSheet() {
    return StatefulBuilder(
      builder: (context, setSheetState) {
        final theme = Theme.of(context);
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Filter Lessons',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildStatusChip('All', null, setSheetState),
                  _buildStatusChip('Completed', 'completed', setSheetState),
                  _buildStatusChip('In Progress', 'in_progress', setSheetState),
                  _buildStatusChip('Not Started', 'not_started', setSheetState),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: AnimatedButton(
                      label: 'Clear',
                      style: AnimatedButtonStyle.secondary,
                      onPressed: () {
                        setSheetState(() {
                          _selectedStatus = null;
                        });
                        setState(() {});
                        Navigator.pop(context);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnimatedButton(
                      label: 'Apply',
                      onPressed: () {
                        setState(() {});
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(
    String label,
    String? value,
    StateSetter setSheetState,
  ) {
    final isSelected = _selectedStatus == value;
    return GestureDetector(
      onTap: () {
        setSheetState(() {
          _selectedStatus = value;
        });
        setState(() {});
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const ShimmerCard(height: 180),
          const SizedBox(height: 16),
          for (int i = 0; i < 3; i++) ...[const ShimmerCard()],
        ],
      ),
    );
  }

  Widget _buildErrorState(LessonViewModel lessonVm) {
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
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[300],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              lessonVm.errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: 24),
            AnimatedButton(
              label: 'Retry',
              icon: Icons.refresh,
              onPressed: () => lessonVm.loadLessons(),
            ),
          ],
        ),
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
                color: const Color(0xFF1565C0).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.book_outlined,
                size: 64,
                color: theme.colorScheme.onSurface.withOpacity(0.3),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No lessons available yet',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Lessons will appear here once your teacher publishes them.',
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

  Widget _buildNoResultsState() {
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
                Icons.search_off,
                size: 64,
                color: Colors.orange[300],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No lessons found',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or filters',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 24),
            AnimatedButton(
              label: 'Clear Filters',
              icon: Icons.clear,
              style: AnimatedButtonStyle.secondary,
              onPressed: () {
                setState(() {
                  _searchQuery = '';
                  _searchController.clear();
                  _selectedSubject = null;
                  _selectedStatus = null;
                });
              },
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
    final isBookmarked = bookmarkVm.isBookmarked(lesson.id);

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
                  onTap: () => bookmarkVm.toggleBookmark(lesson.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isBookmarked
                          ? Colors.orange.withOpacity(0.1)
                          : Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: isBookmarked
                          ? Colors.orange
                          : Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.5),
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
