import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import '../viewmodels/download_viewmodel.dart';
import '../viewmodels/lesson_viewmodel.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import 'student_lesson_detail_view.dart';
import 'offline_video_player_view.dart';

class StudentDownloadsView extends StatefulWidget {
  const StudentDownloadsView({super.key});

  @override
  State<StudentDownloadsView> createState() => _StudentDownloadsViewState();
}

class _StudentDownloadsViewState extends State<StudentDownloadsView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadDownloads();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadDownloads();
    }
  }

  Future<void> _loadDownloads() async {
    final authVm = context.read<AuthViewModel>();
    final downloadVm = context.read<DownloadViewModel>();
    if (authVm.currentUser != null) {
      debugPrint('Loading downloads for user: ${authVm.currentUser!.id}');
      await downloadVm.loadDownloads(authVm.currentUser!.id);
      debugPrint('Downloads loaded: ${downloadVm.downloads.length} items');
      debugPrint(
        'Download statuses: ${downloadVm.downloads.map((d) => '${d.status.name}').join(', ')}',
      );
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Downloads'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDownloads,
          ),
          Consumer<DownloadViewModel>(
            builder: (context, downloadVm, _) {
              final totalSize = downloadVm.totalStorageUsed;
              if (totalSize > 0) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: Text(
                      'Using ${_formatFileSize(totalSize)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Consumer<DownloadViewModel>(
        builder: (context, downloadVm, _) {
          if (downloadVm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (downloadVm.downloads.isEmpty) {
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.download_outlined,
                    size: 80,
                    color: theme.colorScheme.onSurface.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No downloads yet',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Download lessons to access them offline.',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            );
          }

          final downloadedLessons = downloadVm.downloads
              .where((d) => d.status == DownloadStatus.downloaded)
              .toList();
          final downloadingLessons = downloadVm.downloads
              .where((d) => d.status == DownloadStatus.downloading)
              .toList();
          final failedLessons = downloadVm.downloads
              .where((d) => d.status == DownloadStatus.failed)
              .toList();

          if (downloadVm.downloads.isEmpty) {
            final theme = Theme.of(context);
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.download_outlined,
                    size: 80,
                    color: theme.colorScheme.onSurface.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No downloads yet',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Downloaded lessons will appear here.',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Tap Download on any lesson to save it offline.',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.4),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }

          // Show debug info if there are any downloads
          if (downloadingLessons.isNotEmpty || failedLessons.isNotEmpty) {
            debugPrint(
              'Download status - downloading: ${downloadingLessons.length}, failed: ${failedLessons.length}, downloaded: ${downloadedLessons.length}',
            );
          }

          if (downloadedLessons.isEmpty) {
            final theme = Theme.of(context);
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.downloading, size: 80, color: Colors.orange[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No completed downloads',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (downloadingLessons.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${downloadingLessons.length} downloading...',
                            style: const TextStyle(color: Colors.orange),
                          ),
                        ],
                      ),
                    ),
                  if (failedLessons.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Icon(Icons.error_outline, color: Colors.red[300], size: 20),
                    const SizedBox(height: 4),
                    Text(
                      'Video not available - teacher may not have uploaded it yet',
                      style: TextStyle(color: Colors.red[400], fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => downloadVm.loadDownloads(
                      context.read<AuthViewModel>().currentUser?.id ?? '',
                    ),
                    child: const Text('Refresh'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadDownloads,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: downloadedLessons.length,
              itemBuilder: (context, index) {
                final download = downloadedLessons[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () =>
                        _playDownloadedVideo(context, download, downloadVm),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.play_circle_filled,
                              color: Theme.of(context).colorScheme.primary,
                              size: 36,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Downloaded Video',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'ID: ${download.lessonId.substring(0, 8)}...',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                ),
                                if (download.fileSizeBytes > 0) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatFileSize(download.fileSizeBytes),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.play_arrow,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: () => _playDownloadedVideo(
                              context,
                              download,
                              downloadVm,
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'delete') {
                                final authVm = context.read<AuthViewModel>();
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Delete Download?'),
                                    content: const Text(
                                      'This will remove the downloaded video from your device.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true &&
                                    authVm.currentUser != null) {
                                  await downloadVm.removeDownload(
                                    download.id,
                                    authVm.currentUser!.id,
                                  );
                                }
                              } else if (value == 'navigate') {
                                _navigateToLesson(context, download.lessonId);
                              }
                            },
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(
                                value: 'navigate',
                                child: Row(
                                  children: [
                                    Icon(Icons.open_in_new),
                                    SizedBox(width: 8),
                                    Text('Open Lesson'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _playDownloadedVideo(
    BuildContext context,
    DownloadModel download,
    DownloadViewModel downloadVm,
  ) async {
    final filePath = download.localFilePath;

    if (filePath == null || filePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No offline video available'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OfflineVideoPlayerView(
          filePath: filePath,
          title: 'Downloaded Video',
        ),
      ),
    );
  }

  void _navigateToLesson(BuildContext context, String lessonId) {
    final lessonVm = context.read<LessonViewModel>();
    final lesson = lessonVm.lessons.where((l) => l.id == lessonId).firstOrNull;

    if (lesson != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => StudentLessonDetailView(lesson: lesson),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lesson not found. Please refresh.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }
}
