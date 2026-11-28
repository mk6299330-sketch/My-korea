import 'package:flutter/material.dart';
import 'books_library_models.dart';

class PracticeChapterName {
  final String ko;
  final String en;
  const PracticeChapterName({required this.ko, required this.en});

  factory PracticeChapterName.fromJson(Map<String, dynamic> json) {
    return PracticeChapterName(
      ko: (json['ko'] as String?) ?? '',
      en: (json['en'] as String?) ?? '',
    );
  }
}

class PracticeMetaDataset {
  final Map<int, PracticeChapterName> chapterNames;
  final Map<int, String> motivationalMessages;

  const PracticeMetaDataset({
    required this.chapterNames,
    required this.motivationalMessages,
  });

  factory PracticeMetaDataset.fromJson(Map<String, dynamic> json) {
    final rawNames = (json['chapterNames'] as Map<String, dynamic>?) ?? const {};
    final names = <int, PracticeChapterName>{};
    rawNames.forEach((k, v) {
      final ch = int.tryParse(k);
      if (ch != null && v is Map<String, dynamic>) {
        names[ch] = PracticeChapterName.fromJson(v);
      }
    });

    final rawMsgs = (json['motivationalMessages'] as Map<String, dynamic>?) ?? const {};
    final msgs = <int, String>{};
    rawMsgs.forEach((k, v) {
      final ch = int.tryParse(k);
      if (ch != null && v != null) {
        msgs[ch] = v.toString();
      }
    });

    return PracticeMetaDataset(chapterNames: names, motivationalMessages: msgs);
  }

  String koreanTitleFor(int ch) => chapterNames[ch]?.ko ?? '';
  String englishTitleFor(int ch) => chapterNames[ch]?.en ?? 'Chapter $ch';
  String motivationalFor(int ch) =>
      motivationalMessages[ch] ??
      'Fantastic job completing Chapter $ch! Keep up your dedication and continue learning Korean every day!';
}

class PracticeWordItem {
  final int id;
  final String korean;
  final String roman;
  final String english;
  final Map<String, String> meanings;
  final String category;
  final int chapter;
  final String? localAsset;
  final String? imageUrl;

  const PracticeWordItem({
    required this.id,
    required this.korean,
    required this.roman,
    required this.english,
    required this.meanings,
    required this.category,
    required this.chapter,
    this.localAsset,
    this.imageUrl,
  });

  factory PracticeWordItem.fromEpsVocabItem(EpsVocabItem item, int chapter) {
    final en = (item.meanings['en'] ?? '').trim();
    return PracticeWordItem(
      id: item.id,
      korean: item.korean.trim(),
      roman: item.phonetic.trim(),
      english: en,
      meanings: item.meanings,
      category: item.category.trim(),
      chapter: chapter,
      localAsset: item.localAsset,
      imageUrl: item.imageUrl,
    );
  }

  bool get hasVisualMedia =>
      (localAsset != null && localAsset!.isNotEmpty) ||
      (imageUrl != null && imageUrl!.isNotEmpty);

  String meaningFor(String lang) {
    if (lang == 'ko') return english;
    final val = (meanings[lang] ?? '').trim();
    if (val.isNotEmpty) return val;
    return english;
  }
}

enum VocabActivityId {
  menu,
  flashCards,
  wordMatch,
  pictureMatch,
  wordQuiz,
  pictureQuiz,
  wordPuzzle,
  listenChoose,
  typeWord,
  memoryMatch,
  mistakesBook,
}

enum SequentialModuleId {
  flashcards,
  pictureMatch,
  pictureQuiz,
  listenChoose,
  wordQuiz,
  wordPuzzle,
}

class VocabActivitySettings {
  final int book;
  final int chapter;
  final String orderMode; // 'original' | 'shuffle'

  const VocabActivitySettings({
    this.book = 1,
    this.chapter = 1,
    this.orderMode = 'original',
  });

  VocabActivitySettings copyWith({
    int? book,
    int? chapter,
    String? orderMode,
  }) {
    final nextCh = (chapter ?? this.chapter).clamp(1, 60);
    final nextBook = book ?? (nextCh > 30 ? 2 : 1);
    return VocabActivitySettings(
      book: nextBook == 2 ? 2 : 1,
      chapter: nextCh,
      orderMode: orderMode == 'shuffle' ? 'shuffle' : 'original',
    );
  }

  Map<String, dynamic> toJson() => {
        'book': book,
        'chapter': chapter,
        'orderMode': orderMode,
      };

  factory VocabActivitySettings.fromJson(Map<String, dynamic> json) {
    final ch = ((json['chapter'] as num?)?.toInt() ?? 1).clamp(1, 60);
    final bk = ((json['book'] as num?)?.toInt() ?? (ch > 30 ? 2 : 1)) == 2 ? 2 : 1;
    final om = (json['orderMode'] as String?) == 'shuffle' ? 'shuffle' : 'original';
    return VocabActivitySettings(book: bk, chapter: ch, orderMode: om);
  }
}

class ChapterProgressState {
  final int maxUnlockedChapter;
  final List<int> completedChapters;
  final List<int> studyCompletedChapters;
  final Map<int, int> chapterScores;

  const ChapterProgressState({
    this.maxUnlockedChapter = 1,
    this.completedChapters = const [],
    this.studyCompletedChapters = const [],
    this.chapterScores = const {},
  });

  factory ChapterProgressState.fromJson(Map<String, dynamic> json) {
    final maxU = ((json['maxUnlockedChapter'] as num?)?.toInt() ?? 1).clamp(1, 60);
    final comp = ((json['completedChapters'] as List<dynamic>?) ?? const [])
        .map((e) => (e as num?)?.toInt())
        .whereType<int>()
        .where((c) => c >= 1 && c <= 60)
        .toSet()
        .toList()
      ..sort();
    final study = ((json['studyCompletedChapters'] as List<dynamic>?) ?? const [])
        .map((e) => (e as num?)?.toInt())
        .whereType<int>()
        .where((c) => c >= 1 && c <= 60)
        .toSet()
        .toList()
      ..sort();
    final rawScores = (json['chapterScores'] as Map<String, dynamic>?) ?? const {};
    final scores = <int, int>{};
    rawScores.forEach((k, v) {
      final ch = int.tryParse(k);
      final sc = (v as num?)?.toInt();
      if (ch != null && sc != null && ch >= 1 && ch <= 60) {
        scores[ch] = sc.clamp(0, 100);
      }
    });
    return ChapterProgressState(
      maxUnlockedChapter: maxU,
      completedChapters: comp,
      studyCompletedChapters: study,
      chapterScores: scores,
    );
  }

  Map<String, dynamic> toJson() => {
        'maxUnlockedChapter': maxUnlockedChapter,
        'completedChapters': completedChapters,
        'studyCompletedChapters': studyCompletedChapters,
        'chapterScores': chapterScores.map((k, v) => MapEntry(k.toString(), v)),
      };
}

enum MistakesBookActivityType {
  wordMatch,
  pictureMatch,
  wordQuiz,
  pictureQuiz,
  wordPuzzle,
  listenChoose,
  typeWord,
}

extension MistakesBookActivityTypeX on MistakesBookActivityType {
  String get storageId {
    switch (this) {
      case MistakesBookActivityType.wordMatch:
        return 'word_match';
      case MistakesBookActivityType.pictureMatch:
        return 'picture_match';
      case MistakesBookActivityType.wordQuiz:
        return 'word_quiz';
      case MistakesBookActivityType.pictureQuiz:
        return 'picture_quiz';
      case MistakesBookActivityType.wordPuzzle:
        return 'word_puzzle';
      case MistakesBookActivityType.listenChoose:
        return 'listen_choose';
      case MistakesBookActivityType.typeWord:
        return 'type_word';
    }
  }

  static MistakesBookActivityType? fromStorageId(String? id) {
    for (final value in MistakesBookActivityType.values) {
      if (value.storageId == id) return value;
    }
    return null;
  }
}

class MistakesBookSectionInfo {
  final MistakesBookActivityType id;
  final String title;
  final String shortTitle;
  final Color badgeColor;
  final Color accentColor;

  const MistakesBookSectionInfo({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.badgeColor,
    required this.accentColor,
  });
}

const List<MistakesBookSectionInfo> kMistakesBookSections = [
  MistakesBookSectionInfo(
    id: MistakesBookActivityType.wordMatch,
    title: 'Word Match Mistakes',
    shortTitle: 'Word Match',
    badgeColor: Color(0xFFE4EDFF),
    accentColor: Color(0xFF3B82F6),
  ),
  MistakesBookSectionInfo(
    id: MistakesBookActivityType.pictureMatch,
    title: 'Picture Match Mistakes',
    shortTitle: 'Picture Match',
    badgeColor: Color(0xFFFFF0D9),
    accentColor: Color(0xFFF59E0B),
  ),
  MistakesBookSectionInfo(
    id: MistakesBookActivityType.wordQuiz,
    title: 'Word Quiz Mistakes',
    shortTitle: 'Word Quiz',
    badgeColor: Color(0xFFF4E6FF),
    accentColor: Color(0xFF8B5CF6),
  ),
  MistakesBookSectionInfo(
    id: MistakesBookActivityType.pictureQuiz,
    title: 'Picture Quiz Mistakes',
    shortTitle: 'Picture Quiz',
    badgeColor: Color(0xFFFFE7E5),
    accentColor: Color(0xFFEF4444),
  ),
  MistakesBookSectionInfo(
    id: MistakesBookActivityType.wordPuzzle,
    title: 'Word Puzzle Mistakes',
    shortTitle: 'Word Puzzle',
    badgeColor: Color(0xFFDFF4F5),
    accentColor: Color(0xFF06B6D4),
  ),
  MistakesBookSectionInfo(
    id: MistakesBookActivityType.listenChoose,
    title: 'Listen & Choose Mistakes',
    shortTitle: 'Listen & Choose',
    badgeColor: Color(0xFFE8EAFD),
    accentColor: Color(0xFF6366F1),
  ),
  MistakesBookSectionInfo(
    id: MistakesBookActivityType.typeWord,
    title: 'Type the Word Mistakes',
    shortTitle: 'Type the Word',
    badgeColor: Color(0xFFFCE8F1),
    accentColor: Color(0xFFEC4899),
  ),
];

class MistakesBookRecord {
  final String id;
  final MistakesBookActivityType activityType;
  final String word;
  final String question;
  final String userAnswer;
  final String correctAnswer;
  final int? chapter;
  final String? roman;
  final String timestamp;

  const MistakesBookRecord({
    required this.id,
    required this.activityType,
    required this.word,
    required this.question,
    required this.userAnswer,
    required this.correctAnswer,
    this.chapter,
    this.roman,
    required this.timestamp,
  });

  factory MistakesBookRecord.fromJson(Map<String, dynamic> json) {
    final type = MistakesBookActivityTypeX.fromStorageId(json['activityType'] as String?) ??
        MistakesBookActivityType.wordMatch;
    return MistakesBookRecord(
      id: (json['id'] as String?) ?? '',
      activityType: type,
      word: (json['word'] as String?) ?? '',
      question: (json['question'] as String?) ?? '',
      userAnswer: (json['userAnswer'] as String?) ?? '',
      correctAnswer: (json['correctAnswer'] as String?) ?? '',
      chapter: (json['chapter'] as num?)?.toInt(),
      roman: json['roman'] as String?,
      timestamp: (json['timestamp'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'activityType': activityType.storageId,
        'word': word,
        'question': question,
        'userAnswer': userAnswer,
        'correctAnswer': correctAnswer,
        'chapter': chapter,
        'roman': roman,
        'timestamp': timestamp,
      };
}

class FlashcardDeckTheme {
  final Color bg;
  final Color innerBorder;
  final Color speakerBg;
  final Color speakerActiveBg;

  const FlashcardDeckTheme({
    required this.bg,
    required this.innerBorder,
    required this.speakerBg,
    required this.speakerActiveBg,
  });
}

const List<FlashcardDeckTheme> kFlashcardDeckColors = [
  FlashcardDeckTheme(
    bg: Color(0xFF7CA154),
    innerBorder: Color(0xFFF4ECD4),
    speakerBg: Color(0xFF63863F),
    speakerActiveBg: Color(0xFF537333),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFFE28127),
    innerBorder: Color(0xFFFAF0DA),
    speakerBg: Color(0xFFC46816),
    speakerActiveBg: Color(0xFFAD580E),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFF8A63B5),
    innerBorder: Color(0xFFF3EAD5),
    speakerBg: Color(0xFF6F4999),
    speakerActiveBg: Color(0xFF5D3B84),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFF578CD5),
    innerBorder: Color(0xFFF2EAD7),
    speakerBg: Color(0xFF3D6FB7),
    speakerActiveBg: Color(0xFF2F5DA2),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFFDB7491),
    innerBorder: Color(0xFFF8EFE0),
    speakerBg: Color(0xFFBC5774),
    speakerActiveBg: Color(0xFFA64561),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFFC79224),
    innerBorder: Color(0xFFF9F0D9),
    speakerBg: Color(0xFFA97914),
    speakerActiveBg: Color(0xFF92670D),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFF4A9C91),
    innerBorder: Color(0xFFF2EAD6),
    speakerBg: Color(0xFF378076),
    speakerActiveBg: Color(0xFF2B6B62),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFFDC6F5A),
    innerBorder: Color(0xFFF8ECDB),
    speakerBg: Color(0xFFBD5541),
    speakerActiveBg: Color(0xFFA64431),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFF6575CA),
    innerBorder: Color(0xFFF2EAD8),
    speakerBg: Color(0xFF4B5BB0),
    speakerActiveBg: Color(0xFF3C4B9B),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFF8C923B),
    innerBorder: Color(0xFFF7EFD8),
    speakerBg: Color(0xFF717729),
    speakerActiveBg: Color(0xFF5E631F),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFFD37A52),
    innerBorder: Color(0xFFFAF0DC),
    speakerBg: Color(0xFFB66039),
    speakerActiveBg: Color(0xFF9F4F2B),
  ),
  FlashcardDeckTheme(
    bg: Color(0xFF529B75),
    innerBorder: Color(0xFFF4EDDB),
    speakerBg: Color(0xFF3B805C),
    speakerActiveBg: Color(0xFF2E6B4B),
  ),
];

FlashcardDeckTheme getFlashcardDeckTheme(int cardIndex, int totalCards) {
  final paletteLen = kFlashcardDeckColors.length;
  if (totalCards <= 1) return kFlashcardDeckColors[0];
  final safeIdx = ((cardIndex % totalCards) + totalCards) % totalCards;
  if (totalCards < 5) {
    return kFlashcardDeckColors[safeIdx % paletteLen];
  }
  if (safeIdx == totalCards - 2) {
    final forbidden = <int>{
      (totalCards - 4) % paletteLen,
      (totalCards - 3) % paletteLen,
      0,
      1,
    };
    const candidates = [3, 4, 5, 6, 7, 8, 9, 10, 11, 2];
    final picked = candidates.firstWhere((c) => !forbidden.contains(c), orElse: () => 3);
    return kFlashcardDeckColors[picked];
  }
  if (safeIdx == totalCards - 1) {
    final prevForbidden = <int>{
      (totalCards - 4) % paletteLen,
      (totalCards - 3) % paletteLen,
      0,
      1,
    };
    const prevCandidates = [3, 4, 5, 6, 7, 8, 9, 10, 11, 2];
    final prevColor = prevCandidates.firstWhere((c) => !prevForbidden.contains(c), orElse: () => 3);
    final forbidden = <int>{
      (totalCards - 3) % paletteLen,
      prevColor,
      0,
      1,
      2,
    };
    const candidates = [4, 5, 6, 7, 8, 9, 10, 11, 3];
    final picked = candidates.firstWhere((c) => !forbidden.contains(c), orElse: () => 4);
    return kFlashcardDeckColors[picked];
  }
  return kFlashcardDeckColors[safeIdx % paletteLen];
}

class PracticeLanguageOption {
  final String code;
  final String name;
  final String nativeName;
  final String flag;

  const PracticeLanguageOption({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
  });
}

const List<PracticeLanguageOption> kPracticeTranslationLanguages = [
  PracticeLanguageOption(code: 'en', name: 'English', nativeName: 'English', flag: '🇺🇸'),
  PracticeLanguageOption(code: 'ur', name: 'Urdu', nativeName: 'اردو', flag: '🇵🇰'),
  PracticeLanguageOption(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी', flag: '🇮🇳'),
  PracticeLanguageOption(code: 'ko', name: 'Korean', nativeName: '한국어', flag: '🇰🇷'),
];
