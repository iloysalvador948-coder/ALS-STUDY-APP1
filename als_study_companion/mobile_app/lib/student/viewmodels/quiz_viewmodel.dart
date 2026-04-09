import 'package:flutter/material.dart';
import 'package:shared_core/shared_core.dart';
import '../repositories/quiz_repository.dart';

/// ViewModel for student quiz taking.
class QuizViewModel extends ChangeNotifier {
  final QuizRepository _repository = QuizRepository();

  QuizModel? _currentQuiz;
  List<QuestionModel> _questions = [];
  List<QuizModel> _availableQuizzes = [];
  List<QuizModel> _pendingQuizzes = [];
  Set<String> _completedQuizIds = {};
  int _currentQuestionIndex = 0;
  Map<int, int> _selectedAnswers = {};
  bool _isLoading = false;
  bool _isLoadingQuizzes = false;
  bool _isSubmitted = false;
  int _score = 0;
  String? _errorMessage;

  QuizModel? get currentQuiz => _currentQuiz;
  List<QuestionModel> get questions => _questions;
  List<QuizModel> get availableQuizzes => _availableQuizzes;
  List<QuizModel> get pendingQuizzes => _pendingQuizzes;
  Set<String> get completedQuizIds => _completedQuizIds;
  int get currentQuestionIndex => _currentQuestionIndex;
  Map<int, int> get selectedAnswers => _selectedAnswers;
  bool get isLoading => _isLoading;
  bool get isLoadingQuizzes => _isLoadingQuizzes;
  bool get isSubmitted => _isSubmitted;
  int get score => _score;
  String? get errorMessage => _errorMessage;
  QuestionModel? get currentQuestion =>
      _questions.isNotEmpty && _currentQuestionIndex < _questions.length
      ? _questions[_currentQuestionIndex]
      : null;
  bool get isLastQuestion => _currentQuestionIndex == _questions.length - 1;
  int get answeredCount => _selectedAnswers.length;

  /// Load all available published quizzes.
  Future<void> loadAvailableQuizzes() async {
    _isLoadingQuizzes = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final remote = await _repository.fetchRemoteAllQuizzes();
      _availableQuizzes = remote.isNotEmpty
          ? remote
          : await _repository.getAllPublishedQuizzes();
    } catch (e) {
      try {
        _availableQuizzes = await _repository.getAllPublishedQuizzes();
      } catch (_) {
        _errorMessage = 'Failed to load quizzes';
      }
    }

    _isLoadingQuizzes = false;
    notifyListeners();
  }

  /// Load completed quiz IDs for a student.
  Future<void> loadCompletedQuizzes(String studentId) async {
    try {
      final results = await _repository.getCompletedQuizIds(studentId);
      _completedQuizIds = results.map((r) => r['quiz_id'] as String).toSet();

      // Filter pending quizzes
      _pendingQuizzes = _availableQuizzes
          .where((q) => !_completedQuizIds.contains(q.id))
          .toList();

      notifyListeners();
    } catch (e) {
      debugPrint('Error loading completed quizzes: $e');
    }
  }

  /// Load a quiz and its questions.
  Future<void> loadQuiz(String quizId) async {
    _isLoading = true;
    _errorMessage = null;
    _isSubmitted = false;
    _selectedAnswers = {};
    _currentQuestionIndex = 0;
    _score = 0;
    notifyListeners();

    try {
      // Get quiz from local first
      _currentQuiz = await _repository.getQuizById(quizId);

      if (_currentQuiz != null) {
        // Try local questions first
        _questions = await _repository.getQuestionsByQuiz(quizId);

        // If no local questions, try remote
        if (_questions.isEmpty) {
          debugPrint('No local questions found, trying remote...');
          final remoteQuestions = await _repository.fetchRemoteQuestions(
            quizId,
          );
          if (remoteQuestions.isNotEmpty) {
            _questions = remoteQuestions;
          }
        }

        // If still no questions, try fetching from remote quiz data
        if (_questions.isEmpty) {
          debugPrint('No questions found anywhere, fetching from remote...');
          await _repository.fetchRemoteQuestions(quizId);
          _questions = await _repository.getQuestionsByQuiz(quizId);
        }
      }

      if (_questions.isEmpty && _currentQuiz != null) {
        _errorMessage = 'No questions found for this quiz';
        debugPrint(_errorMessage!);
      }
    } catch (e) {
      debugPrint('Error loading quiz: $e');
      _errorMessage = 'Failed to load quiz: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Select an answer for the current question.
  void selectAnswer(int questionIndex, int optionIndex) {
    _selectedAnswers[questionIndex] = optionIndex;
    notifyListeners();
  }

  /// Move to the next question.
  void nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      _currentQuestionIndex++;
      notifyListeners();
    }
  }

  /// Move to the previous question.
  void previousQuestion() {
    if (_currentQuestionIndex > 0) {
      _currentQuestionIndex--;
      notifyListeners();
    }
  }

  /// Submit the quiz and calculate score.
  Future<void> submitQuiz({
    required String studentId,
    required String lessonId,
  }) async {
    _score = 0;
    for (int i = 0; i < _questions.length; i++) {
      if (_selectedAnswers[i] != null &&
          _questions[i].correctOptionIndex != null &&
          _selectedAnswers[i] == _questions[i].correctOptionIndex) {
        _score++;
      }
    }
    _isSubmitted = true;

    // Save quiz result
    final passed = scorePercent >= (_currentQuiz?.passingScore ?? 75);
    try {
      await _repository.saveQuizResult(
        quizId: _currentQuiz!.id,
        studentId: studentId,
        score: _score,
        totalQuestions: _questions.length,
        passed: passed,
        lessonId: lessonId,
      );
      _completedQuizIds.add(_currentQuiz!.id);
      _pendingQuizzes.removeWhere((q) => q.id == _currentQuiz!.id);
    } catch (e) {
      debugPrint('Error saving quiz result: $e');
    }

    notifyListeners();
  }

  /// Get score as percentage.
  double get scorePercent =>
      _questions.isNotEmpty ? (_score / _questions.length) * 100 : 0;

  /// Check if the student passed.
  bool get passed =>
      _currentQuiz != null && scorePercent >= _currentQuiz!.passingScore;

  void resetQuiz() {
    _currentQuiz = null;
    _questions = [];
    _currentQuestionIndex = 0;
    _selectedAnswers = {};
    _isSubmitted = false;
    _score = 0;
    notifyListeners();
  }
}
