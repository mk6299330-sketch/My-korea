import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/practice_models.dart';
import 'data_repository.dart';

class PracticeProgressService extends ChangeNotifier {
  PracticeProgressService._internal();
  static final PracticeProgressService instance = PracticeProgressService._internal();

  static const _kVocabPracticeKey = 'vocab_practice_v1';
  static const _kMistakesBookKey = 'mistakes_book_v1';

  static const Map<SequentialModuleId, String> _kModuleKeys = {
    SequentialModuleId.flashcards: 'my_korea_flashcards_progress_v2',
    SequentialModuleId.pictureMatch: 'my_korea_picture_match_progress_v1',
    SequentialModuleId.pictureQuiz: 'my_korea_picture_quiz_progress_v1',
    SequentialModuleId.listenChoose: 'my_korea_listen_choose_progress_v1',
    SequentialModuleId.wordQuiz: 'my_korea_word_quiz_progress_v1',
    SequentialModuleId.wordPuzzle: 'my_korea_word_puzzle_progress_v1',
  };

  static const int kPassPercentage = 60;

  SharedPreferences? _prefs;
  bool _initialized = false;
  final Random _rng = Random();

  final Map<VocabActivityId, VocabActivitySettings> _activitySettings = {
    for (final act in VocabActivityId.values) act: const VocabActivitySettings(),
  };

  int _totalAttempts = 0;
  int _totalCorrect = 0;
  int _totalIncorrect = 0;
  int _score = 0;

  final Map<SequentialModuleId, ChapterProgressState> _moduleProgress = {
    for (final mod in SequentialModuleId.values) mod: const ChapterProgressState(),
  };

  List<MistakesBookRecord> _mistakes = [];

  int get totalAttempts => _totalAttempts;
  int get totalCorrect => _totalCorrect;
  int get totalIncorrect => _totalIncorrect;
  int get score => _score;
  int get totalMistakesCount => _mistakes.length;
  List<MistakesBookRecord> get allMistakes => List.unmodifiable(_mistakes);

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    final prefs = _prefs!;

    // Load Vocab Practice Settings & Stats
    final rawPractice = prefs.getString(_kVocabPracticeKey);
    if (rawPractice != null && rawPractice.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPractice);
        if (decoded is Map<String, dynamic>) {
          _totalAttempts = (decoded['totalAttempts'] as num?)?.toInt() ?? 0;
          _totalCorrect = (decoded['totalCorrect'] as num?)?.toInt() ?? 0;
          _totalIncorrect = (decoded['totalIncorrect'] as num?)?.toInt() ?? 0;
          _score = (decoded['score'] as num?)?.toInt() ?? 0;
          final rawByAct = (decoded['settingsByActivity'] as Map<String, dynamic>?) ?? const {};
          for (final act in VocabActivityId.values) {
            final item = rawByAct[_activityKey(act)];
            if (item is Map<String, dynamic>) {
              _activitySettings[act] = VocabActivitySettings.fromJson(item);
            }
          }
        }
      } catch (_) {}
    }

    // Load 6 sequential module progress trackers
    for (final entry in _kModuleKeys.entries) {
      final raw = prefs.getString(entry.value);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            _moduleProgress[entry.key] = ChapterProgressState.fromJson(decoded);
          }
        } catch (_) {}
      }
    }

    // Load Mistakes Book
    final rawMistakes = prefs.getString(_kMistakesBookKey);
    if (rawMistakes != null && rawMistakes.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawMistakes);
        if (decoded is List<dynamic>) {
          _mistakes = decoded
              .whereType<Map<String, dynamic>>()
              .map(MistakesBookRecord.fromJson)
              .where((r) => r.word.trim().isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }

    _initialized = true;
    notifyListeners();
  }

  String _activityKey(VocabActivityId id) {
    switch (id) {
      case VocabActivityId.menu:
        return 'menu';
      case VocabActivityId.flashCards:
        return 'flash_cards';
      case VocabActivityId.wordMatch:
        return 'word_match';
      case VocabActivityId.pictureMatch:
        return 'picture_match';
      case VocabActivityId.wordQuiz:
        return 'word_quiz';
      case VocabActivityId.pictureQuiz:
        return 'picture_quiz';
      case VocabActivityId.wordPuzzle:
        return 'word_puzzle';
      case VocabActivityId.listenChoose:
        return 'listen_choose';
      case VocabActivityId.typeWord:
        return 'type_word';
      case VocabActivityId.memoryMatch:
        return 'memory_match';
      case VocabActivityId.mistakesBook:
        return 'mistakes_book';
    }
  }

  VocabActivitySettings settingsFor(VocabActivityId id) {
    return _activitySettings[id] ?? const VocabActivitySettings();
  }

  VocabActivitySettings clampedSettingsFor(
    VocabActivityId id,
    SequentialModuleId? seqModule, {
    required bool focusModeEnabled,
  }) {
    final saved = settingsFor(id);
    if (seqModule == null || !focusModeEnabled) return saved;
    final maxUnlocked = progressFor(seqModule).maxUnlockedChapter;
    if (saved.chapter > maxUnlocked) {
      final fixed = saved.copyWith(chapter: maxUnlocked, book: maxUnlocked > 30 ? 2 : 1);
      _activitySettings[id] = fixed;
      _persistVocabPractice();
      return fixed;
    }
    return saved;
  }

  Future<VocabActivitySettings> updateActivitySettings(
    VocabActivityId id, {
    int? chapter,
    int? book,
    String? orderMode,
  }) async {
    await init();
    final cur = settingsFor(id);
    final updated = cur.copyWith(
      chapter: chapter,
      book: book,
      orderMode: orderMode,
    );
    _activitySettings[id] = updated;
    notifyListeners();
    await _persistVocabPractice();
    return updated;
  }

  Future<void> _persistVocabPractice() async {
    final byAct = <String, dynamic>{};
    _activitySettings.forEach((k, v) {
      byAct[_activityKey(k)] = v.toJson();
    });
    final payload = {
      'totalAttempts': _totalAttempts,
      'totalCorrect': _totalCorrect,
      'totalIncorrect': _totalIncorrect,
      'score': _score,
      'settingsByActivity': byAct,
    };
    await _prefs?.setString(_kVocabPracticeKey, jsonEncode(payload));
  }

  Future<void> recordWordCorrect({int points = 10}) async {
    _totalAttempts += 1;
    _totalCorrect += 1;
    _score += points;
    await _persistVocabPractice();
  }

  Future<void> recordWordMistake() async {
    _totalAttempts += 1;
    _totalIncorrect += 1;
    await _persistVocabPractice();
  }

  Future<void> recordSessionComplete() async {
    _score += 20;
    await _persistVocabPractice();
  }

  ChapterProgressState progressFor(SequentialModuleId module) {
    return _moduleProgress[module] ?? const ChapterProgressState();
  }

  int effectiveMaxUnlocked(SequentialModuleId module, {required bool focusModeEnabled}) {
    if (!focusModeEnabled) return 60;
    return progressFor(module).maxUnlockedChapter;
  }

  Future<void> markStudyCompleted(SequentialModuleId module, int chapter) async {
    await init();
    final cur = progressFor(module);
    final study = {...cur.studyCompletedChapters, chapter}.toList()..sort();
    final updated = ChapterProgressState(
      maxUnlockedChapter: cur.maxUnlockedChapter,
      completedChapters: cur.completedChapters,
      studyCompletedChapters: study,
      chapterScores: cur.chapterScores,
    );
    _moduleProgress[module] = updated;
    notifyListeners();
    await _prefs?.setString(_kModuleKeys[module]!, jsonEncode(updated.toJson()));
  }

  Future<int?> completeChapter(
    SequentialModuleId module,
    int chapter,
    int percentage, {
    int passPercentage = kPassPercentage,
  }) async {
    await init();
    final cur = progressFor(module);
    final safePct = percentage.clamp(0, 100);
    final passed = safePct >= passPercentage;

    final nextScores = Map<int, int>.from(cur.chapterScores);
    final prevBest = nextScores[chapter] ?? 0;
    if (safePct > prevBest) {
      nextScores[chapter] = safePct;
    }

    final completedSet = {...cur.completedChapters};
    final studySet = {...cur.studyCompletedChapters};
    int nextMaxUnlocked = cur.maxUnlockedChapter;
    int? newlyUnlockedChapter;

    if (passed) {
      completedSet.add(chapter);
      studySet.add(chapter);
      if (chapter >= nextMaxUnlocked && chapter < 60) {
        nextMaxUnlocked = chapter + 1;
        newlyUnlockedChapter = chapter + 1;
      }
    }

    final updated = ChapterProgressState(
      maxUnlockedChapter: nextMaxUnlocked,
      completedChapters: completedSet.toList()..sort(),
      studyCompletedChapters: studySet.toList()..sort(),
      chapterScores: nextScores,
    );
    _moduleProgress[module] = updated;
    notifyListeners();
    await _prefs?.setString(_kModuleKeys[module]!, jsonEncode(updated.toJson()));
    return newlyUnlockedChapter;
  }

  List<MistakesBookRecord> mistakesForSection(MistakesBookActivityType section) {
    return _mistakes.where((m) => m.activityType == section).toList(growable: false);
  }

  int countForSection(MistakesBookActivityType section) {
    int count = 0;
    for (final m in _mistakes) {
      if (m.activityType == section) count += 1;
    }
    return count;
  }

  Future<void> recordMistake({
    required MistakesBookActivityType activityType,
    required String word,
    required String question,
    required String userAnswer,
    required String correctAnswer,
    int? chapter,
    String? roman,
  }) async {
    await init();
    final cleanWord = word.trim();
    if (cleanWord.isEmpty) return;

    final vocab = await DataRepository.instance.loadEpsVocab();
    if (!DataRepository.instance.isWordInBooksLibrary(vocab, cleanWord)) {
      return;
    }

    final cleanUser = userAnswer.trim().isEmpty ? '(incorrect)' : userAnswer.trim();
    final cleanCorrect = correctAnswer.trim().isEmpty ? cleanWord : correctAnswer.trim();
    final cleanQuestion = question.trim().isEmpty ? cleanWord : question.trim();
    final now = DateTime.now().toIso8601String();

    final existingIdx = _mistakes.indexWhere(
      (r) =>
          r.activityType == activityType &&
          r.word.toLowerCase() == cleanWord.toLowerCase() &&
          r.userAnswer.toLowerCase() == cleanUser.toLowerCase(),
    );

    if (existingIdx >= 0) {
      final existing = _mistakes[existingIdx];
      _mistakes.removeAt(existingIdx);
      _mistakes.insert(
        0,
        MistakesBookRecord(
          id: existing.id,
          activityType: activityType,
          word: cleanWord,
          question: cleanQuestion,
          userAnswer: cleanUser,
          correctAnswer: cleanCorrect,
          chapter: chapter ?? existing.chapter,
          roman: roman ?? existing.roman,
          timestamp: now,
        ),
      );
    } else {
      final randSuffix = _rng.nextInt(99999).toString().padLeft(5, '0');
      _mistakes.insert(
        0,
        MistakesBookRecord(
          id: 'mistake_${DateTime.now().millisecondsSinceEpoch}_$randSuffix',
          activityType: activityType,
          word: cleanWord,
          question: cleanQuestion,
          userAnswer: cleanUser,
          correctAnswer: cleanCorrect,
          chapter: chapter,
          roman: roman,
          timestamp: now,
        ),
      );
    }

    notifyListeners();
    await _persistMistakes();
  }

  Future<void> deleteMistake(String id) async {
    await init();
    _mistakes.removeWhere((m) => m.id == id);
    notifyListeners();
    await _persistMistakes();
  }

  Future<void> clearSectionMistakes(MistakesBookActivityType section) async {
    await init();
    _mistakes.removeWhere((m) => m.activityType == section);
    notifyListeners();
    await _persistMistakes();
  }

  Future<void> _persistMistakes() async {
    final encoded = jsonEncode(_mistakes.map((m) => m.toJson()).toList());
    await _prefs?.setString(_kMistakesBookKey, encoded);
  }
}
