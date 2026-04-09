import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import '../viewmodels/quiz_creator_viewmodel.dart';
import 'teacher_quiz_create_view.dart';

class TeacherQuizzesView extends StatefulWidget {
  const TeacherQuizzesView({super.key});

  @override
  State<TeacherQuizzesView> createState() => _TeacherQuizzesViewState();
}

class _TeacherQuizzesViewState extends State<TeacherQuizzesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadQuizzes();
    });
  }

  Future<void> _loadQuizzes() async {
    final auth = context.read<AuthViewModel>();
    if (auth.currentUser != null) {
      await context.read<QuizCreatorViewModel>().loadQuizzes(
        auth.currentUser!.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Quizzes'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuizzes),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context)
              .push(
                MaterialPageRoute(
                  builder: (_) => const TeacherQuizCreateView(),
                ),
              )
              .then((_) => _loadQuizzes());
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Quiz'),
      ),
      body: Consumer<QuizCreatorViewModel>(
        builder: (context, vm, child) {
          if (vm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (vm.quizzes.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.quiz_outlined,
                    size: 80,
                    color: theme.colorScheme.onSurface.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No quizzes created yet',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap + to create your first quiz',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            );
          }

          final publishedQuizzes = vm.quizzes
              .where((q) => q.isPublished)
              .toList();
          final unpublishedQuizzes = vm.quizzes
              .where((q) => !q.isPublished)
              .toList();

          return RefreshIndicator(
            onRefresh: _loadQuizzes,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (unpublishedQuizzes.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Drafts (${unpublishedQuizzes.length})',
                    Icons.edit_note,
                  ),
                  const SizedBox(height: 8),
                  ...unpublishedQuizzes.map(
                    (quiz) => _QuizCard(
                      quiz: quiz,
                      onTogglePublish: (isPublished) =>
                          _togglePublish(vm, quiz.id, isPublished),
                      onDelete: () => _deleteQuiz(vm, quiz),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                if (publishedQuizzes.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Published (${publishedQuizzes.length})',
                    Icons.check_circle,
                  ),
                  const SizedBox(height: 8),
                  ...publishedQuizzes.map(
                    (quiz) => _QuizCard(
                      quiz: quiz,
                      onTogglePublish: (isPublished) =>
                          _togglePublish(vm, quiz.id, isPublished),
                      onDelete: () => _deleteQuiz(vm, quiz),
                    ),
                  ),
                ],
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 22),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePublish(
    QuizCreatorViewModel vm,
    String quizId,
    bool isPublished,
  ) async {
    final success = await vm.publishQuiz(quizId, isPublished);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isPublished ? 'Quiz published!' : 'Quiz unpublished'),
          backgroundColor: isPublished ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  Future<void> _deleteQuiz(QuizCreatorViewModel vm, QuizModel quiz) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Quiz?'),
        content: Text(
          'Are you sure you want to delete "${quiz.title}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await vm.deleteQuiz(quiz.id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Quiz deleted')));
      }
    }
  }
}

class _QuizCard extends StatelessWidget {
  final QuizModel quiz;
  final Function(bool) onTogglePublish;
  final VoidCallback onDelete;

  const _QuizCard({
    required this.quiz,
    required this.onTogglePublish,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: quiz.isPublished
                        ? Colors.green.withOpacity(0.1)
                        : theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.quiz,
                    color: quiz.isPublished
                        ? Colors.green
                        : theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quiz.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.help_outline,
                            size: 14,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${quiz.totalQuestions} questions',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.timer_outlined,
                            size: 14,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${quiz.timeLimitMinutes} min',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'publish') {
                      onTogglePublish(!quiz.isPublished);
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'publish',
                      child: Row(
                        children: [
                          Icon(
                            quiz.isPublished
                                ? Icons.visibility_off
                                : Icons.publish,
                            size: 20,
                            color: quiz.isPublished
                                ? Colors.orange
                                : Colors.green,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            quiz.isPublished ? 'Unpublish' : 'Publish',
                            style: TextStyle(
                              color: quiz.isPublished
                                  ? Colors.orange
                                  : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: Colors.red,
                          ),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: quiz.isPublished
                        ? Colors.green.withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: quiz.isPublished ? Colors.green : Colors.orange,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        quiz.isPublished ? Icons.check_circle : Icons.edit_note,
                        size: 14,
                        color: quiz.isPublished ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        quiz.isPublished ? 'Published' : 'Draft',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: quiz.isPublished
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => onTogglePublish(!quiz.isPublished),
                  icon: Icon(
                    quiz.isPublished ? Icons.visibility_off : Icons.publish,
                    size: 18,
                  ),
                  label: Text(quiz.isPublished ? 'Unpublish' : 'Publish'),
                  style: TextButton.styleFrom(
                    foregroundColor: quiz.isPublished
                        ? Colors.orange
                        : Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
