import 'package:flutter/material.dart';
import 'package:shared_core/shared_core.dart';
import '../repositories/quiz_creator_repository.dart';

/// ViewModel for creating and managing quizzes.
class QuizCreatorViewModel extends ChangeNotifier {
  final QuizCreatorRepository _repository = QuizCreatorRepository();

  List<QuizModel> _quizzes = [];
  List<QuestionModel> _questions = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<QuizModel> get quizzes => _quizzes;
  List<QuestionModel> get questions => _questions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadQuizzes(String teacherId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Try remote first, fallback to local
      final remote = await _repository.fetchRemoteQuizzes(teacherId);
      _quizzes = remote.isNotEmpty
          ? remote
          : await _repository.getQuizzesByTeacher(teacherId);
    } catch (e) {
      try {
        _quizzes = await _repository.getQuizzesByTeacher(teacherId);
      } catch (_) {
        _errorMessage = 'Failed to load quizzes: ${e.toString()}';
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadQuestions(String quizId) async {
    try {
      _questions = await _repository.getQuestionsByQuiz(quizId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load questions: ${e.toString()}';
      notifyListeners();
    }
  }

  Future<bool> createQuiz(QuizModel quiz) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      // Save to local database first
      await _repository.createQuiz(quiz);
      // Try to push to remote, but don't fail if RLS policy blocks it
      try {
        await _repository.pushQuiz(quiz);
      } catch (syncError) {
        debugPrint('Remote sync failed (will sync later): $syncError');
      }
      _quizzes.insert(0, quiz);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create quiz: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> addQuestion(QuestionModel question) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      // Save to local database first
      await _repository.addQuestion(question);
      // Try to push to remote, but don't fail if RLS policy blocks it
      try {
        await _repository.pushQuestion(question);
      } catch (syncError) {
        debugPrint('Remote sync failed (will sync later): $syncError');
      }
      _questions.add(question);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add question: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteQuiz(String quizId) async {
    try {
      await _repository.deleteQuiz(quizId);
      _quizzes.removeWhere((q) => q.id == quizId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete quiz: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  Future<bool> publishQuiz(String quizId, bool isPublished) async {
    try {
      await _repository.publishQuiz(quizId, isPublished);
      final index = _quizzes.indexWhere((q) => q.id == quizId);
      if (index >= 0) {
        _quizzes[index] = _quizzes[index].copyWith(isPublished: isPublished);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update quiz: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }
}
