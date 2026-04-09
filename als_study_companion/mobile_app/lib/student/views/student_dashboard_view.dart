import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import '../../shared/views/role_selection_view.dart';
import '../../shared/views/profile_view.dart';
import '../../shared/views/settings_view.dart';
import '../../shared/widgets/animated_button.dart';
import '../viewmodels/lesson_viewmodel.dart';
import '../viewmodels/download_viewmodel.dart';
import '../viewmodels/bookmark_viewmodel.dart';
import '../viewmodels/quiz_viewmodel.dart';
import '../../shared/viewmodels/sync_viewmodel.dart';
import 'student_lesson_detail_view.dart';
import 'student_lessons_view.dart';
import 'student_progress_view.dart';
import 'student_downloads_view.dart';
import 'student_quizzes_view.dart';
import 'student_quiz_view.dart';
import '../../teacher/viewmodels/announcement_viewmodel.dart';
import '../../core/database/database_helper.dart';

class StudentDashboardView extends StatefulWidget {
  const StudentDashboardView({super.key});

  @override
  State<StudentDashboardView> createState() => _StudentDashboardViewState();
}

class _StudentDashboardViewState extends State<StudentDashboardView> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: _buildBody(), bottomNavigationBar: _buildBottomNav());
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return const _HomePageContent();
      case 1:
        return const StudentLessonsView();
      case 2:
        return const StudentQuizzesView();
      case 3:
        return const StudentProgressView();
      case 4:
        return const StudentDownloadsView();
      default:
        return const _HomePageContent();
    }
  }

  Widget _buildBottomNav() {
    final bookmarkVm = context.watch<BookmarkViewModel>();
    final count = bookmarkVm.bookmarkedLessonIds.length;

    return NavigationBar(
      selectedIndex: _currentIndex,
      onDestinationSelected: (index) => setState(() => _currentIndex = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.book_outlined),
          selectedIcon: Icon(Icons.book),
          label: 'Lessons',
        ),
        NavigationDestination(
          icon: Icon(Icons.quiz_outlined),
          selectedIcon: Icon(Icons.quiz),
          label: 'Quizzes',
        ),
        NavigationDestination(
          icon: Icon(Icons.trending_up_outlined),
          selectedIcon: Icon(Icons.trending_up),
          label: 'Progress',
        ),
        NavigationDestination(
          icon: Icon(Icons.download_outlined),
          selectedIcon: Icon(Icons.download),
          label: 'Downloads',
        ),
      ],
    );
  }
}

class _HomePageContent extends StatefulWidget {
  const _HomePageContent();

  @override
  State<_HomePageContent> createState() => _HomePageContentState();
}

class _HomePageContentState extends State<_HomePageContent> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnnouncementViewModel>().loadAnnouncements();
      context.read<LessonViewModel>().loadLessons();
      final quizVm = context.read<QuizViewModel>();
      quizVm.loadAvailableQuizzes().then((_) {
        final authVm = context.read<AuthViewModel>();
        if (authVm.currentUser != null) {
          quizVm.loadCompletedQuizzes(authVm.currentUser!.id);
        }
      });
      final authVm = context.read<AuthViewModel>();
      if (authVm.currentUser != null) {
        context.read<DownloadViewModel>().loadDownloads(authVm.currentUser!.id);
      }
    });
  }

  Future<String> _getTeacherName(String authorId) async {
    final db = DatabaseHelper.instance;
    var res = await db.queryWhere(
      DbConstants.tableTeachers,
      where: 'id = ?',
      whereArgs: [authorId],
    );
    if (res.isNotEmpty) return res.first['full_name'] as String;

    res = await db.queryWhere(
      DbConstants.tableUsers,
      where: 'id = ?',
      whereArgs: [authorId],
    );
    if (res.isNotEmpty) return res.first['full_name'] as String;

    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    final syncVm = context.watch<SyncViewModel>();
    final lessonVm = context.watch<LessonViewModel>();
    final downloadVm = context.watch<DownloadViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final announceVm = context.watch<AnnouncementViewModel>();
    final quizVm = context.watch<QuizViewModel>();
    final theme = Theme.of(context);

    final myAnnouncements = announceVm.announcements.where((a) {
      if (a.alsCenterId != null &&
          a.alsCenterId != authVm.currentUser?.alsCenterId) {
        return false;
      }
      return a.targetRole == 'all' || a.targetRole == 'student';
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ALS Study Companion'),
        actions: [
          IconButton(
            icon: syncVm.isSyncing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.appBarTheme.foregroundColor,
                    ),
                  )
                : Icon(Icons.sync, color: theme.appBarTheme.foregroundColor),
            onPressed: syncVm.isSyncing ? null : () => syncVm.syncAll(),
          ),
          PopupMenuButton<String>(
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: theme.appBarTheme.foregroundColor?.withOpacity(
                0.2,
              ),
              child: authVm.currentUser?.profilePictureUrl != null
                  ? ClipOval(
                      child: Image.network(
                        authVm.currentUser!.profilePictureUrl!,
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.person,
                          size: 18,
                          color: theme.appBarTheme.foregroundColor,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.person,
                      size: 18,
                      color: theme.appBarTheme.foregroundColor,
                    ),
            ),
            onSelected: (value) {
              if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileView()),
                );
              } else if (value == 'settings') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsView()),
                );
              } else if (value == 'logout') {
                _showLogoutDialog();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'profile', child: Text('My Profile')),
              const PopupMenuItem(value: 'settings', child: Text('Settings')),
              const PopupMenuItem(
                value: 'logout',
                child: Text('Logout', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => syncVm.syncAll(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(authVm, theme),
              const SizedBox(height: 20),
              _buildStatsRow(lessonVm, downloadVm, quizVm, theme),
              const SizedBox(height: 24),
              _buildSectionTitle('Recent Lessons', theme),
              const SizedBox(height: 12),
              _buildRecentLessons(lessonVm, theme),
              const SizedBox(height: 24),
              _buildSectionTitle('Pending Quizzes', theme),
              const SizedBox(height: 12),
              _buildQuizzesSection(quizVm, authVm, theme),
              const SizedBox(height: 24),
              _buildSectionTitle('Announcements', theme),
              const SizedBox(height: 12),
              _buildAnnouncementsList(myAnnouncements, theme),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildWelcomeCard(AuthViewModel authVm, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E3A5F), const Color(0xFF0D47A1)]
              : [const Color(0xFF1565C0), const Color(0xFF1E88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.school, color: Colors.white, size: 24),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Welcome',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome back,',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
            ),
          ),
          Text(
            authVm.currentUser?.fullName ?? '',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(
    LessonViewModel lessonVm,
    DownloadViewModel downloadVm,
    QuizViewModel quizVm,
    ThemeData theme,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Lessons',
            lessonVm.lessons.length.toString(),
            Icons.book,
            theme,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            'Quizzes',
            quizVm.availableQuizzes.length.toString(),
            Icons.quiz,
            theme,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            'Downloads',
            downloadVm.downloads.length.toString(),
            Icons.download_done,
            theme,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    ThemeData theme,
  ) {
    final primaryColor = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              theme.brightness == Brightness.dark ? 0.3 : 0.05,
            ),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryColor, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentLessons(LessonViewModel lessonVm, ThemeData theme) {
    if (lessonVm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (lessonVm.lessons.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'No lessons available yet',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ),
      );
    }

    return Column(
      children: lessonVm.lessons.take(5).map((lesson) {
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.play_circle_outline,
                color: theme.colorScheme.primary,
              ),
            ),
            title: Text(
              lesson.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(lesson.subject),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudentLessonDetailView(lesson: lesson),
                ),
              );
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuizzesSection(
    QuizViewModel quizVm,
    AuthViewModel authVm,
    ThemeData theme,
  ) {
    if (quizVm.isLoadingQuizzes) {
      return const Center(child: CircularProgressIndicator());
    }

    if (quizVm.pendingQuizzes.isEmpty) {
      if (quizVm.availableQuizzes.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.quiz_outlined,
                  size: 48,
                  color: theme.colorScheme.onSurface.withOpacity(0.3),
                ),
                const SizedBox(height: 12),
                Text(
                  'No quizzes available yet',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.withOpacity(0.3)),
          ),
          child: Center(
            child: Column(
              children: [
                const Icon(Icons.check_circle, size: 48, color: Colors.green),
                const SizedBox(height: 12),
                Text(
                  'All quizzes completed!',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You have completed all available quizzes.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      }
    }

    return Column(
      children: quizVm.pendingQuizzes.take(3).map((quiz) {
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.quiz, color: Colors.orange),
            ),
            title: Text(
              quiz.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${quiz.totalQuestions} questions • ${quiz.timeLimitMinutes} min',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Pending',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      StudentQuizView(quizId: quiz.id, lessonId: quiz.lessonId),
                ),
              ).then((_) {
                // Reload completed quizzes after returning
                final authVmContext = context.read<AuthViewModel>();
                if (authVmContext.currentUser != null) {
                  context.read<QuizViewModel>().loadCompletedQuizzes(
                    authVmContext.currentUser!.id,
                  );
                }
              });
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAnnouncementsList(List announcements, ThemeData theme) {
    if (announcements.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'No announcements',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ),
      );
    }

    return Column(
      children: announcements.take(5).map((announcement) {
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.campaign, color: theme.colorScheme.primary),
            ),
            title: Text(
              announcement.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: FutureBuilder<String>(
              future: _getTeacherName(announcement.authorId),
              builder: (context, snapshot) {
                return Text(
                  snapshot.data ?? '...',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                );
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showLogoutDialog() {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final authVm = context.read<AuthViewModel>();
              await authVm.signOut();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const RoleSelectionView()),
                  (route) => false,
                );
              }
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
