import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_core/shared_core.dart';
import 'package:uuid/uuid.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import '../viewmodels/teacher_lesson_viewmodel.dart';
import '../viewmodels/video_upload_viewmodel.dart';

/// View for creating a lesson and uploading video + materials.
class TeacherLessonCreateView extends StatefulWidget {
  const TeacherLessonCreateView({super.key});

  @override
  State<TeacherLessonCreateView> createState() =>
      _TeacherLessonCreateViewState();
}

class _TeacherLessonCreateViewState extends State<TeacherLessonCreateView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subjectController = TextEditingController();
  final _gradeLevelController = TextEditingController();

  int _durationHours = 0;
  int _durationMinutes = 30;

  String? _selectedVideoName;
  PlatformFile? _selectedVideo;
  String? _selectedMaterialName;
  PlatformFile? _selectedMaterial;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _subjectController.dispose();
    _gradeLevelController.dispose();
    super.dispose();
  }

  int get _totalDurationMinutes => (_durationHours * 60) + _durationMinutes;

  String _formatDuration() {
    if (_durationHours > 0 && _durationMinutes > 0) {
      return '$_durationHours hr ${_durationMinutes} min';
    } else if (_durationHours > 0) {
      return '$_durationHours hr';
    } else {
      return '$_durationMinutes min';
    }
  }

  Future<void> _showDurationPicker() async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _DurationPickerSheet(
        initialHours: _durationHours,
        initialMinutes: _durationMinutes,
        onChanged: (hours, minutes) {
          setState(() {
            _durationHours = hours;
            _durationMinutes = minutes;
          });
        },
      ),
    );
  }

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _selectedVideo = result.files.first;
        _selectedVideoName = result.files.first.name;
      });
    }
  }

  Future<void> _pickMaterial() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _selectedMaterial = result.files.first;
        _selectedMaterialName = result.files.first.name;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final uploadVm = context.read<VideoUploadViewModel>();
    final lessonVm = context.read<TeacherLessonViewModel>();
    final authVm = context.read<AuthViewModel>();
    final teacherId = authVm.currentUser?.id ?? '';
    final lessonId = const Uuid().v4();
    final now = DateTime.now();

    String? videoUrl;
    String? materialUrl;

    // Upload video if selected
    if (_selectedVideo?.bytes != null) {
      videoUrl = await uploadVm.uploadLessonVideo(
        lessonId: lessonId,
        videoBytes: _selectedVideo!.bytes!,
        fileName: _selectedVideoName!,
      );
      if (videoUrl == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(uploadVm.errorMessage ?? 'Video upload failed'),
            ),
          );
        }
        return;
      }
    }

    // Upload material if selected
    if (_selectedMaterial?.bytes != null) {
      String contentType = 'application/octet-stream';
      if (_selectedMaterialName != null) {
        final ext = _selectedMaterialName!.split('.').last.toLowerCase();
        switch (ext) {
          case 'pdf':
            contentType = 'application/pdf';
            break;
          case 'doc':
            contentType = 'application/msword';
            break;
          case 'docx':
            contentType =
                'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
            break;
          case 'ppt':
            contentType = 'application/vnd.ms-powerpoint';
            break;
          case 'pptx':
            contentType =
                'application/vnd.openxmlformats-officedocument.presentationml.presentation';
            break;
        }
      }

      materialUrl = await uploadVm.uploadLessonMaterial(
        lessonId: lessonId,
        fileBytes: _selectedMaterial!.bytes!,
        fileName: _selectedMaterialName!,
        contentType: contentType,
      );
      if (materialUrl == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(uploadVm.errorMessage ?? 'Material upload failed'),
            ),
          );
        }
        return;
      }
    }

    final lesson = LessonModel(
      id: lessonId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      subject: _subjectController.text.trim(),
      gradeLevel: _gradeLevelController.text.trim(),
      videoUrl: videoUrl,
      studyGuideUrl: materialUrl,
      teacherId: teacherId,
      durationMinutes: _totalDurationMinutes,
      isPublished: false,
      createdAt: now,
      updatedAt: now,
    );

    final success = await lessonVm.createLesson(lesson);
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lesson created successfully')),
        );
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lessonVm.errorMessage ?? 'Failed to create lesson'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Lesson')),
      body: Consumer<VideoUploadViewModel>(
        builder: (context, uploadVm, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Lesson Title',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => Validators.validateRequired(v, 'Title'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    validator: (v) =>
                        Validators.validateRequired(v, 'Description'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _subjectController,
                          decoration: const InputDecoration(
                            labelText: 'Subject',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) =>
                              Validators.validateRequired(v, 'Subject'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _gradeLevelController,
                          decoration: const InputDecoration(
                            labelText: 'Grade Level',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) =>
                              Validators.validateRequired(v, 'Grade level'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: _showDurationPicker,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Duration',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.access_time),
                      ),
                      child: Text(
                        _formatDuration(),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Video picker
                  _FilePickerTile(
                    icon: Icons.videocam,
                    label: 'Lesson Video',
                    fileName: _selectedVideoName,
                    onPick: _pickVideo,
                    onClear: () => setState(() {
                      _selectedVideo = null;
                      _selectedVideoName = null;
                    }),
                  ),
                  const SizedBox(height: 12),

                  // Material picker
                  _FilePickerTile(
                    icon: Icons.description,
                    label: 'Study Guide / Material',
                    fileName: _selectedMaterialName,
                    onPick: _pickMaterial,
                    onClear: () => setState(() {
                      _selectedMaterial = null;
                      _selectedMaterialName = null;
                    }),
                  ),
                  const SizedBox(height: 24),

                  // Upload progress
                  if (uploadVm.isUploading) ...[
                    LinearProgressIndicator(value: uploadVm.uploadProgress),
                    const SizedBox(height: 8),
                    Text(
                      'Uploading... ${(uploadVm.uploadProgress * 100).toStringAsFixed(0)}%',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (uploadVm.errorMessage != null) ...[
                    Text(
                      uploadVm.errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 16),
                  ],

                  ElevatedButton.icon(
                    onPressed: uploadVm.isUploading ? null : _submit,
                    icon: const Icon(Icons.save),
                    label: Text(
                      uploadVm.isUploading ? 'Uploading...' : 'Create Lesson',
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilePickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? fileName;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _FilePickerTile({
    required this.icon,
    required this.label,
    this.fileName,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(fileName ?? label),
        subtitle: fileName != null
            ? Text('Tap to change')
            : Text('Tap to select'),
        trailing: fileName != null
            ? IconButton(icon: const Icon(Icons.clear), onPressed: onClear)
            : const Icon(Icons.attach_file),
        onTap: onPick,
      ),
    );
  }
}

class _DurationPickerSheet extends StatefulWidget {
  final int initialHours;
  final int initialMinutes;
  final Function(int hours, int minutes) onChanged;

  const _DurationPickerSheet({
    required this.initialHours,
    required this.initialMinutes,
    required this.onChanged,
  });

  @override
  State<_DurationPickerSheet> createState() => _DurationPickerSheetState();
}

class _DurationPickerSheetState extends State<_DurationPickerSheet> {
  late int _hours;
  late int _minutes;

  @override
  void initState() {
    super.initState();
    _hours = widget.initialHours;
    _minutes = widget.initialMinutes;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Lesson Duration',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Hours picker
              Column(
                children: [
                  Text('Hours', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.2),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: _hours > 0
                              ? () {
                                  setState(() => _hours--);
                                  widget.onChanged(_hours, _minutes);
                                }
                              : null,
                        ),
                        Container(
                          width: 50,
                          alignment: Alignment.center,
                          child: Text(
                            '$_hours',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _hours < 12
                              ? () {
                                  setState(() => _hours++);
                                  widget.onChanged(_hours, _minutes);
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Text(':', style: Theme.of(context).textTheme.headlineLarge),
              // Minutes picker
              Column(
                children: [
                  Text(
                    'Minutes',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.2),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: _minutes > 0
                              ? () {
                                  setState(() => _minutes--);
                                  widget.onChanged(_hours, _minutes);
                                }
                              : null,
                        ),
                        Container(
                          width: 50,
                          alignment: Alignment.center,
                          child: Text(
                            '$_minutes',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _minutes < 59
                              ? () {
                                  setState(() => _minutes++);
                                  widget.onChanged(_hours, _minutes);
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
