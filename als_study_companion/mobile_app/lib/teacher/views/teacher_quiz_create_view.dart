import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_core/shared_core.dart';
import 'package:uuid/uuid.dart';
import '../../shared/viewmodels/auth_viewmodel.dart';
import '../viewmodels/teacher_lesson_viewmodel.dart';
import '../viewmodels/quiz_creator_viewmodel.dart';

class TeacherQuizCreateView extends StatefulWidget {
  const TeacherQuizCreateView({super.key});

  @override
  State<TeacherQuizCreateView> createState() => _TeacherQuizCreateViewState();
}

class _TeacherQuizCreateViewState extends State<TeacherQuizCreateView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  LessonModel? _selectedLesson;
  int _timeLimitMinutes = 30;
  int _passingScore = 75;
  List<_QuestionData> _questions = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthViewModel>();
      if (auth.currentUser != null) {
        context.read<TeacherLessonViewModel>().loadLessons(
          auth.currentUser!.id,
        );
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lessonVm = context.watch<TeacherLessonViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Quiz'),
        actions: [
          if (_questions.isNotEmpty)
            TextButton.icon(
              onPressed: _isSaving ? null : _saveQuiz,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Save'),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Quiz Details Section
            _buildSectionHeader('Quiz Details', Icons.quiz),
            const SizedBox(height: 12),

            // Lesson Selection
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Lesson',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (lessonVm.isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (lessonVm.lessons.isEmpty)
                      Text(
                        'No lessons available. Create a lesson first.',
                        style: TextStyle(color: theme.colorScheme.error),
                      )
                    else
                      DropdownButtonFormField<LessonModel>(
                        value: _selectedLesson,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        hint: const Text('Choose a lesson'),
                        items: lessonVm.lessons.map((lesson) {
                          return DropdownMenuItem(
                            value: lesson,
                            child: Text(
                              lesson.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _selectedLesson = value);
                        },
                        validator: (value) {
                          if (value == null) return 'Please select a lesson';
                          return null;
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Title & Description
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Quiz Title',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a title';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: InputDecoration(
                        labelText: 'Description (optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Quiz Settings
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quiz Settings',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Time Limit: $_timeLimitMinutes min',
                                style: theme.textTheme.bodyMedium,
                              ),
                              Slider(
                                value: _timeLimitMinutes.toDouble(),
                                min: 5,
                                max: 120,
                                divisions: 23,
                                onChanged: (value) {
                                  setState(() {
                                    _timeLimitMinutes = value.toInt();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Passing Score: $_passingScore%',
                                style: theme.textTheme.bodyMedium,
                              ),
                              Slider(
                                value: _passingScore.toDouble(),
                                min: 50,
                                max: 100,
                                divisions: 10,
                                onChanged: (value) {
                                  setState(() {
                                    _passingScore = value.toInt();
                                  });
                                },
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
            const SizedBox(height: 24),

            // Questions Section
            _buildSectionHeader(
              'Questions (${_questions.length})',
              Icons.help_outline,
            ),
            const SizedBox(height: 12),

            if (_questions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.quiz_outlined,
                        size: 64,
                        color: theme.colorScheme.onSurface.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No questions yet',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Add questions to your quiz',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _questions.length,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) newIndex--;
                    final item = _questions.removeAt(oldIndex);
                    _questions.insert(newIndex, item);
                    for (int i = 0; i < _questions.length; i++) {
                      _questions[i].orderIndex = i;
                    }
                  });
                },
                itemBuilder: (context, index) {
                  return _QuestionCard(
                    key: ValueKey(_questions[index].id),
                    question: _questions[index],
                    questionNumber: index + 1,
                    onEdit: () => _editQuestion(index),
                    onDelete: () {
                      setState(() => _questions.removeAt(index));
                    },
                  );
                },
              ),

            const SizedBox(height: 16),

            // Add Question Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _selectedLesson == null ? null : _addQuestion,
                icon: const Icon(Icons.add),
                label: const Text('Add Question'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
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

  void _addQuestion() {
    _showQuestionEditor(null);
  }

  void _editQuestion(int index) {
    _showQuestionEditor(index);
  }

  void _showQuestionEditor(int? editIndex) {
    final isEditing = editIndex != null;
    final question = isEditing ? _questions[editIndex] : null;

    final questionController = TextEditingController(
      text: question?.questionText ?? '',
    );
    final optionControllers = List.generate(
      4,
      (i) => TextEditingController(
        text: (question != null && question.options.length > i)
            ? question.options[i]
            : '',
      ),
    );
    int correctIndex = question?.correctOptionIndex ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      isEditing ? 'Edit Question' : 'Add Question',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Question Text
                    TextField(
                      controller: questionController,
                      decoration: InputDecoration(
                        labelText: 'Question',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),

                    // Options
                    Text(
                      'Answer Options',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(4, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Radio<int>(
                              value: i,
                              groupValue: correctIndex,
                              onChanged: (value) {
                                setModalState(() => correctIndex = value!);
                              },
                            ),
                            Expanded(
                              child: TextField(
                                controller: optionControllers[i],
                                decoration: InputDecoration(
                                  labelText:
                                      'Option ${String.fromCharCode(65 + i)}',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: correctIndex == i,
                                  fillColor: correctIndex == i
                                      ? Colors.green.withOpacity(0.1)
                                      : null,
                                ),
                              ),
                            ),
                            if (correctIndex == i)
                              const Padding(
                                padding: EdgeInsets.only(left: 8),
                                child: Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Text(
                      'Tap the radio button to mark the correct answer',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          if (questionController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a question'),
                              ),
                            );
                            return;
                          }
                          final hasEmptyOption = optionControllers.any(
                            (c) => c.text.trim().isEmpty,
                          );
                          if (hasEmptyOption) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please fill all options'),
                              ),
                            );
                            return;
                          }

                          final newQuestion = _QuestionData(
                            id: question?.id ?? const Uuid().v4(),
                            questionText: questionController.text.trim(),
                            options: optionControllers
                                .map((c) => c.text.trim())
                                .toList(),
                            correctOptionIndex: correctIndex,
                            orderIndex: isEditing
                                ? editIndex
                                : _questions.length,
                          );

                          setState(() {
                            if (isEditing) {
                              _questions[editIndex] = newQuestion;
                            } else {
                              _questions.add(newQuestion);
                            }
                          });
                          Navigator.pop(ctx);
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          isEditing ? 'Update Question' : 'Add Question',
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveQuiz() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedLesson == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a lesson')));
      return;
    }

    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one question')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final authVm = context.read<AuthViewModel>();
    final quizVm = context.read<QuizCreatorViewModel>();
    final now = DateTime.now();

    final quiz = QuizModel(
      id: const Uuid().v4(),
      lessonId: _selectedLesson!.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      timeLimitMinutes: _timeLimitMinutes,
      passingScore: _passingScore,
      totalQuestions: _questions.length,
      teacherId: authVm.currentUser!.id,
      createdAt: now,
      updatedAt: now,
    );

    bool success = await quizVm.createQuiz(quiz);

    if (success) {
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        final question = QuestionModel(
          id: q.id,
          quizId: quiz.id,
          questionText: q.questionText,
          options: q.options,
          correctOptionIndex: q.correctOptionIndex,
          orderIndex: i,
          createdAt: now,
        );
        await quizVm.addQuestion(question);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Quiz created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } else {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(quizVm.errorMessage ?? 'Failed to create quiz'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class _QuestionData {
  final String id;
  final String questionText;
  final List<String> options;
  final int correctOptionIndex;
  int orderIndex;

  _QuestionData({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctOptionIndex,
    required this.orderIndex,
  });
}

class _QuestionCard extends StatelessWidget {
  final _QuestionData question;
  final int questionNumber;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _QuestionCard({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$questionNumber',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      question.questionText,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.edit,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                      size: 20,
                    ),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Question?'),
                          content: const Text('This action cannot be undone.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                onDelete();
                              },
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  ReorderableDragStartListener(
                    index: question.orderIndex,
                    child: const Icon(Icons.drag_handle),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: question.options.asMap().entries.map((entry) {
                  final isCorrect = entry.key == question.correctOptionIndex;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isCorrect
                          ? Colors.green.withOpacity(0.2)
                          : theme.colorScheme.onSurface.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: isCorrect
                          ? Border.all(color: Colors.green)
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${String.fromCharCode(65 + entry.key)}.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isCorrect ? Colors.green : null,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 12,
                            color: isCorrect ? Colors.green : null,
                          ),
                        ),
                        if (isCorrect) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.check,
                            size: 12,
                            color: Colors.green,
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
