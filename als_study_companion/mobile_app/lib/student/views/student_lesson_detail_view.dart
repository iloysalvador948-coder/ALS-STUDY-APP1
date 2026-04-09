import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../repositories/quiz_repository.dart';
import '../viewmodels/quiz_viewmodel.dart';
import '../viewmodels/download_viewmodel.dart';
import '../viewmodels/progress_viewmodel.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import 'student_quiz_view.dart';
import 'offline_video_player_view.dart';

/// Detailed view for a single lesson.
class StudentLessonDetailView extends StatefulWidget {
  final LessonModel lesson;

  const StudentLessonDetailView({super.key, required this.lesson});

  @override
  State<StudentLessonDetailView> createState() =>
      _StudentLessonDetailViewState();
}

class _StudentLessonDetailViewState extends State<StudentLessonDetailView> {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _hasMarkedVideoComplete = false;
  QuizModel? _lessonQuiz;
  bool _isLoadingQuiz = true;
  bool _isDownloadingFile = false;
  bool _isDownloadingLesson = false;
  bool _isFullscreen = false;

  String _formatDuration(int totalMinutes) {
    if (totalMinutes >= 60) {
      final hours = totalMinutes ~/ 60;
      final mins = totalMinutes % 60;
      if (mins > 0) {
        return '$hours hr $mins min';
      }
      return '$hours hr';
    }
    return '$totalMinutes min';
  }

  @override
  void initState() {
    super.initState();
    _loadDownloadsAndInitVideo();
    _loadQuiz();
  }

  Future<void> _loadDownloadsAndInitVideo() async {
    // Load downloads first so we can check for local files
    final authVm = context.read<AuthViewModel>();
    final downloadVm = context.read<DownloadViewModel>();

    if (authVm.currentUser != null) {
      await downloadVm.loadDownloads(authVm.currentUser!.id);
    }

    // Then initialize video (will check for local file first)
    if (widget.lesson.videoUrl != null && widget.lesson.videoUrl!.isNotEmpty) {
      _initVideo();
    }
  }

  Future<void> _loadQuiz() async {
    final repo = QuizRepository();
    final quizzes = await repo.getQuizzesByLesson(widget.lesson.id);
    if (mounted) {
      setState(() {
        if (quizzes.isNotEmpty) {
          _lessonQuiz = quizzes.first;
        }
        _isLoadingQuiz = false;
      });
    }
  }

  Future<void> _openStudyGuide() async {
    if (widget.lesson.studyGuideUrl == null) return;

    setState(() => _isDownloadingFile = true);

    try {
      // First, try opening directly with url_launcher
      final uri = Uri.parse(widget.lesson.studyGuideUrl!);

      // Try external application mode first
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        setState(() => _isDownloadingFile = false);
        return;
      }

      // If direct launch fails, download and open
      setState(() => _isDownloadingFile = true);

      // Download the file
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        // Get the file name from URL
        final fileName = widget.lesson.studyGuideUrl!.split('/').last;
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);

        // Open with url_launcher
        if (await canLaunchUrl(Uri.file(file.path))) {
          await launchUrl(
            Uri.file(file.path),
            mode: LaunchMode.externalApplication,
          );
        } else {
          throw Exception('No app available to open this file');
        }
      } else {
        throw Exception('Failed to download file');
      }
    } catch (e) {
      debugPrint('Error opening study guide: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open the study guide: ${e.toString()}'),
            action: SnackBarAction(
              label: 'Copy Link',
              onPressed: () {
                // Could add clipboard functionality here
              },
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloadingFile = false);
      }
    }
  }

  Future<void> _downloadLesson() async {
    if (widget.lesson.videoUrl == null || widget.lesson.videoUrl!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No video available to download')),
      );
      return;
    }

    final authVm = context.read<AuthViewModel>();
    final downloadVm = context.read<DownloadViewModel>();
    final studentId = authVm.currentUser?.id;

    if (studentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to download lessons')),
      );
      return;
    }

    // Debug: show the video URL
    debugPrint('=== LESSON VIDEO DEBUG ===');
    debugPrint('Lesson ID: ${widget.lesson.id}');
    debugPrint('Video URL: ${widget.lesson.videoUrl}');
    debugPrint('============================');

    setState(() => _isDownloadingLesson = true);

    try {
      final success = await downloadVm.startDownload(
        lessonId: widget.lesson.id,
        studentId: studentId,
        videoUrl: widget.lesson.videoUrl!,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Lesson downloaded for offline viewing!'),
              backgroundColor: Colors.green,
            ),
          );
        } else if (downloadVm.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(downloadVm.errorMessage!),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloadingLesson = false);
      }
    }
  }

  Future<void> _initVideo() async {
    try {
      // First, check if there's a local downloaded file
      final downloadVm = context.read<DownloadViewModel>();
      final authVm = context.read<AuthViewModel>();

      String? localFilePath;

      if (authVm.currentUser != null) {
        // Find the download for this lesson
        final downloads = downloadVm.downloads;
        for (final download in downloads) {
          if (download.lessonId == widget.lesson.id &&
              download.status == DownloadStatus.downloaded &&
              download.localFilePath != null) {
            localFilePath = download.localFilePath;
            break;
          }
        }
      }

      if (localFilePath != null) {
        // Play from local file
        debugPrint('Playing from local file: $localFilePath');
        _videoController = VideoPlayerController.file(File(localFilePath));
      } else {
        // Play from network
        debugPrint('Playing from network: ${widget.lesson.videoUrl}');
        _videoController = VideoPlayerController.networkUrl(
          Uri.parse(widget.lesson.videoUrl!),
        );
      }

      await _videoController!.initialize();

      // Listen for video completion
      _videoController!.addListener(_onVideoProgressChanged);

      if (mounted) {
        setState(() => _isVideoInitialized = true);
      }
    } catch (e) {
      debugPrint('Error initializing video: $e');
    }
  }

  void _onVideoProgressChanged() {
    if (_videoController == null || !mounted) return;

    final position = _videoController!.value.position;
    final duration = _videoController!.value.duration;

    if (duration.inSeconds > 0) {
      final progressPercent = (position.inSeconds / duration.inSeconds) * 100;

      // Mark as complete when 90% or more has been watched
      if (progressPercent >= 90 && !_hasMarkedVideoComplete) {
        _hasMarkedVideoComplete = true;
        _markLessonComplete();
      }
    }

    // Check if video has ended
    if (_videoController!.value.position >= _videoController!.value.duration &&
        _videoController!.value.duration.inSeconds > 0 &&
        !_hasMarkedVideoComplete) {
      _hasMarkedVideoComplete = true;
      _markLessonComplete();
    }
  }

  Future<void> _markLessonComplete() async {
    final authVm = context.read<AuthViewModel>();
    final progressVm = context.read<ProgressViewModel>();

    if (authVm.currentUser != null) {
      await progressVm.updateLessonProgress(
        studentId: authVm.currentUser!.id,
        lessonId: widget.lesson.id,
        progressPercent: 100,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Lesson completed! Great job!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  DownloadModel? _getLocalDownload() {
    final downloadVm = context.read<DownloadViewModel>();
    for (final download in downloadVm.downloads) {
      if (download.lessonId == widget.lesson.id &&
          download.status == DownloadStatus.downloaded &&
          download.localFilePath != null) {
        return download;
      }
    }
    return null;
  }

  Future<void> _playOfflineVideo() async {
    final download = _getLocalDownload();
    if (download?.localFilePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No offline video available')),
      );
      return;
    }

    final filePath = download!.localFilePath!;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OfflineVideoPlayerView(
          filePath: filePath,
          title: widget.lesson.title,
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Refresh progress when leaving the lesson
    final authVm = context.read<AuthViewModel>();
    final progressVm = context.read<ProgressViewModel>();
    if (authVm.currentUser != null) {
      progressVm.loadProgress(authVm.currentUser!.id);
    }
    _videoController?.removeListener(_onVideoProgressChanged);
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _isFullscreen ? null : AppBar(title: Text(widget.lesson.subject)),
      body: _isFullscreen
          ? _buildFullscreenVideo()
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Video Player Section
                  if (widget.lesson.videoUrl != null &&
                      widget.lesson.videoUrl!.isNotEmpty)
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Container(
                        color: Colors.black,
                        child: _isVideoInitialized
                            ? Stack(
                                alignment: Alignment.center,
                                children: [
                                  VideoPlayer(_videoController!),
                                  _VideoControls(
                                    controller: _videoController!,
                                    onFullscreen: _toggleFullscreen,
                                    isFullscreen: _isFullscreen,
                                  ),
                                ],
                              )
                            : const Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else
                    Container(
                      height: 200,
                      width: double.infinity,
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: const Icon(
                        Icons.book,
                        size: 64,
                        color: Colors.white,
                      ),
                    ),

                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.lesson.title,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Chip(label: Text(widget.lesson.subject)),
                            const SizedBox(width: 8),
                            Text(
                              _formatDuration(widget.lesson.durationMinutes),
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 16),
                        Text(
                          'Description',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.lesson.description,
                          style: TextStyle(
                            height: 1.5,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (widget.lesson.studyGuideUrl != null)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _isDownloadingFile
                                  ? null
                                  : _openStudyGuide,
                              icon: _isDownloadingFile
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.picture_as_pdf),
                              label: Text(
                                _isDownloadingFile
                                    ? 'Opening...'
                                    : 'Open Study Guide',
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        if (widget.lesson.videoUrl != null)
                          Consumer<DownloadViewModel>(
                            builder: (context, downloadVm, _) {
                              final progress = downloadVm.getProgress(
                                widget.lesson.id,
                              );
                              final isDownloading =
                                  progress > 0 && progress < 1;

                              return SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed:
                                      (isDownloading || _isDownloadingLesson)
                                      ? null
                                      : _downloadLesson,
                                  icon: isDownloading || _isDownloadingLesson
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.download),
                                  label: Text(
                                    isDownloading
                                        ? 'Downloading... ${(progress * 100).toStringAsFixed(0)}%'
                                        : _isDownloadingLesson
                                        ? 'Preparing...'
                                        : 'Download Video',
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 8),
                        Text(
                          'Note: Download requires the teacher to upload a video.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.5),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Show "Open with external player" for downloaded videos
                        Consumer<DownloadViewModel>(
                          builder: (context, downloadVm, _) {
                            final localDownload = _getLocalDownload();
                            if (localDownload != null) {
                              return SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: _playOfflineVideo,
                                  icon: const Icon(Icons.play_circle_outline),
                                  label: const Text('Play Offline Video'),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                        const SizedBox(height: 24),
                        if (_isLoadingQuiz)
                          const Center(child: CircularProgressIndicator())
                        else if (_lessonQuiz != null)
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton.icon(
                              onPressed: () {
                                context.read<QuizViewModel>().loadQuiz(
                                  _lessonQuiz!.id,
                                );
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => StudentQuizView(
                                      quizId: _lessonQuiz!.id,
                                      lessonId: widget.lesson.id,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.quiz),
                              label: const Text('Take Quiz'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildFullscreenVideo() {
    return Container(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_isVideoInitialized && _videoController != null)
            Center(
              child: AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: VideoPlayer(_videoController!),
              ),
            ),
          if (_isVideoInitialized && _videoController != null)
            Positioned.fill(
              child: _VideoControls(
                controller: _videoController!,
                onFullscreen: _toggleFullscreen,
                isFullscreen: _isFullscreen,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _toggleFullscreen() async {
    if (_isFullscreen) {
      // Exit fullscreen
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      // Enter fullscreen
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    setState(() {
      _isFullscreen = !_isFullscreen;
    });
  }
}

class _VideoControls extends StatefulWidget {
  final VideoPlayerController controller;
  final VoidCallback onFullscreen;
  final bool isFullscreen;

  const _VideoControls({
    required this.controller,
    required this.onFullscreen,
    required this.isFullscreen,
  });

  @override
  State<_VideoControls> createState() => _VideoControlsState();
}

class _VideoControlsState extends State<_VideoControls> {
  bool _showControls = true;

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  void _togglePlayPause() {
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
    } else {
      widget.controller.play();
    }
    setState(() {});
  }

  void _seekForward() {
    final newPosition =
        widget.controller.value.position + const Duration(seconds: 10);
    if (newPosition < widget.controller.value.duration) {
      widget.controller.seekTo(newPosition);
    }
    setState(() {});
  }

  void _seekBackward() {
    final newPosition =
        widget.controller.value.position - const Duration(seconds: 10);
    if (newPosition > Duration.zero) {
      widget.controller.seekTo(newPosition);
    } else {
      widget.controller.seekTo(Duration.zero);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showControls = !_showControls;
        });
      },
      child: AnimatedOpacity(
        opacity: _showControls ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 300),
        child: Container(
          color: Colors.black38,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Spacer(),
              // Center controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.replay_10,
                      color: Colors.white,
                      size: 36,
                    ),
                    onPressed: _seekBackward,
                  ),
                  const SizedBox(width: 20),
                  IconButton(
                    icon: Icon(
                      widget.controller.value.isPlaying
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_filled,
                      color: Colors.white,
                      size: 64,
                    ),
                    onPressed: _togglePlayPause,
                  ),
                  const SizedBox(width: 20),
                  IconButton(
                    icon: const Icon(
                      Icons.forward_10,
                      color: Colors.white,
                      size: 36,
                    ),
                    onPressed: _seekForward,
                  ),
                ],
              ),
              const Spacer(),
              // Bottom progress bar and time
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    VideoProgressIndicator(
                      widget.controller,
                      allowScrubbing: true,
                      colors: VideoProgressColors(
                        playedColor: Theme.of(context).colorScheme.primary,
                        bufferedColor: Colors.white30,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(widget.controller.value.position),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            widget.isFullscreen
                                ? Icons.fullscreen_exit
                                : Icons.fullscreen,
                            color: Colors.white,
                          ),
                          onPressed: widget.onFullscreen,
                        ),
                        Text(
                          _formatDuration(widget.controller.value.duration),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
