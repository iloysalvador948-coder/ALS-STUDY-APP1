import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import '../viewmodels/progress_viewmodel.dart';

class StudentProgressView extends StatefulWidget {
  const StudentProgressView({super.key});

  @override
  State<StudentProgressView> createState() => _StudentProgressViewState();
}

class _StudentProgressViewState extends State<StudentProgressView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authVm = context.read<AuthViewModel>();
      if (authVm.currentUser != null) {
        context.read<ProgressViewModel>().loadProgress(authVm.currentUser!.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Progress')),
      body: Consumer<ProgressViewModel>(
        builder: (context, progressVm, child) {
          if (progressVm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final completedCount = progressVm.progressList
              .where((p) => p.progressPercent >= 100)
              .length;
          final inProgressCount = progressVm.progressList
              .where((p) => p.progressPercent > 0 && p.progressPercent < 100)
              .length;
          final notStartedCount = progressVm.progressList
              .where((p) => p.progressPercent == 0)
              .length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          'Overall Progress',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 120,
                          width: 120,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CircularProgressIndicator(
                                value: progressVm.overallProgress / 100,
                                strokeWidth: 12,
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withOpacity(0.1),
                              ),
                              Center(
                                child: Text(
                                  '${progressVm.overallProgress.toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _ProgressStat(
                              label: 'Completed',
                              value: completedCount.toString(),
                            ),
                            _ProgressStat(
                              label: 'In Progress',
                              value: inProgressCount.toString(),
                            ),
                            _ProgressStat(
                              label: 'Not Started',
                              value: notStartedCount.toString(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Lesson Progress',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (progressVm.progressList.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No progress data yet.\nStart a lesson to track your progress!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  ...progressVm.progressList.map(
                    (progress) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getProgressColor(
                            progress.progressPercent,
                          ),
                          child: Icon(
                            _getProgressIcon(progress.progressPercent),
                            color: Colors.white,
                          ),
                        ),
                        title: Text('Lesson: ${progress.lessonId}'),
                        subtitle: LinearProgressIndicator(
                          value: progress.progressPercent / 100,
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.1),
                        ),
                        trailing: Text(
                          '${progress.progressPercent.toStringAsFixed(0)}%',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Color _getProgressColor(double percent) {
    if (percent >= 100) return Colors.green;
    if (percent > 0) return Colors.orange;
    return Colors.grey;
  }

  IconData _getProgressIcon(double percent) {
    if (percent >= 100) return Icons.check;
    if (percent > 0) return Icons.play_arrow;
    return Icons.hourglass_empty;
  }
}

class _ProgressStat extends StatelessWidget {
  final String label;
  final String value;

  const _ProgressStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ],
    );
  }
}
