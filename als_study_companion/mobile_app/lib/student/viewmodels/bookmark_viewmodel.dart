import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_core/shared_core.dart';

class BookmarkViewModel extends ChangeNotifier {
  static const String _bookmarksKey = 'bookmarked_lessons';

  final Set<String> _bookmarkedLessonIds = {};
  bool _isLoading = false;

  Set<String> get bookmarkedLessonIds => Set.unmodifiable(_bookmarkedLessonIds);
  bool get isLoading => _isLoading;

  BookmarkViewModel() {
    _loadBookmarks();
  }

  bool isBookmarked(String lessonId) => _bookmarkedLessonIds.contains(lessonId);

  Future<void> _loadBookmarks() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final bookmarksJson = prefs.getStringList(_bookmarksKey) ?? [];
      _bookmarkedLessonIds.clear();
      _bookmarkedLessonIds.addAll(bookmarksJson);
    } catch (e) {
      debugPrint('Error loading bookmarks: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleBookmark(String lessonId) async {
    if (_bookmarkedLessonIds.contains(lessonId)) {
      _bookmarkedLessonIds.remove(lessonId);
    } else {
      _bookmarkedLessonIds.add(lessonId);
    }
    notifyListeners();
    await _saveBookmarks();
  }

  Future<void> addBookmark(String lessonId) async {
    if (!_bookmarkedLessonIds.contains(lessonId)) {
      _bookmarkedLessonIds.add(lessonId);
      notifyListeners();
      await _saveBookmarks();
    }
  }

  Future<void> removeBookmark(String lessonId) async {
    if (_bookmarkedLessonIds.contains(lessonId)) {
      _bookmarkedLessonIds.remove(lessonId);
      notifyListeners();
      await _saveBookmarks();
    }
  }

  Future<void> _saveBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_bookmarksKey, _bookmarkedLessonIds.toList());
    } catch (e) {
      debugPrint('Error saving bookmarks: $e');
    }
  }

  List<LessonModel> getBookmarkedLessons(List<LessonModel> allLessons) {
    return allLessons
        .where((lesson) => _bookmarkedLessonIds.contains(lesson.id))
        .toList();
  }
}
