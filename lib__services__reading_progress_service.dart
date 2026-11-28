import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ReadingProgressService {
  ReadingProgressService._internal();
  static final ReadingProgressService instance = ReadingProgressService._internal();

  static const int targetStudySeconds = 600; // 10 minutes active study per chapter
  static const _kCompletedChapters = 'my_korea_completed_reading_chapters_v1';
  static const _kLastBook = 'my_korea_reading_last_book_v1';
  static const _kLastChapter = 'my_korea_reading_last_chapter_v1';
  static const _kStudySecondsMap = 'my_korea_reading_study_seconds_v1';

  Set<int> _completed = <int>{};
  Map<String, int> _studySeconds = <String, int>{};
  int _lastBook = 1;
  int _lastChapter = 1;
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_kCompletedChapters) ?? const <String>[];
    _completed = rawList.map(int.tryParse).whereType<int>().toSet();
    _lastBook = prefs.getInt(_kLastBook) ?? 1;
    _lastChapter = prefs.getInt(_kLastChapter) ?? 1;

    final rawTimes = prefs.getString(_kStudySecondsMap);
    if (rawTimes != null && rawTimes.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTimes);
        if (decoded is Map<String, dynamic>) {
          _studySeconds = decoded.map(
            (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
          );
        }
      } catch (_) {
        _studySeconds = <String, int>{};
      }
    }
    _loaded = true;
  }

  bool isCompleted(int chapterId) => _completed.contains(chapterId);
  int get lastBook => _lastBook;
  int get lastChapter => _lastChapter;

  int getStudySeconds(int bookId, int chapterId) {
    return (_studySeconds['${bookId}_$chapterId'] ?? 0).clamp(0, targetStudySeconds);
  }

  int completedCountForBook(int bookId) {
    final minCh = bookId == 2 ? 31 : 1;
    final maxCh = bookId == 2 ? 60 : 30;
    return _completed.where((c) => c >= minCh && c <= maxCh).length;
  }

  Future<void> setLastVisited(int bookId, int chapterId) async {
    await ensureLoaded();
    _lastBook = bookId == 2 ? 2 : 1;
    _lastChapter = chapterId.clamp(1, 60);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastBook, _lastBook);
    await prefs.setInt(_kLastChapter, _lastChapter);
  }

  Future<void> saveStudySeconds(int bookId, int chapterId, int seconds) async {
    await ensureLoaded();
    final clamped = seconds.clamp(0, targetStudySeconds);
    _studySeconds['${bookId}_$chapterId'] = clamped;
    if (clamped >= targetStudySeconds) {
      _completed.add(chapterId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kStudySecondsMap, jsonEncode(_studySeconds));
    if (clamped >= targetStudySeconds) {
      await prefs.setStringList(
        _kCompletedChapters,
        _completed.map((e) => e.toString()).toList()..sort(),
      );
    }
  }

  Future<void> markCompleted(int chapterId) async {
    await ensureLoaded();
    if (_completed.contains(chapterId)) return;
    _completed.add(chapterId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kCompletedChapters,
      _completed.map((e) => e.toString()).toList()..sort(),
    );
  }

  Future<void> toggleCompleted(int chapterId) async {
    await ensureLoaded();
    if (_completed.contains(chapterId)) {
      _completed.remove(chapterId);
    } else {
      _completed.add(chapterId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kCompletedChapters,
      _completed.map((e) => e.toString()).toList()..sort(),
    );
  }
}
