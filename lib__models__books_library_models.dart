class ReadingChapterInfo {
  final int chapterId;
  final int bookId;
  final String ko;
  final String en;
  final String pdfFileName;
  final String pdfUrl;

  const ReadingChapterInfo({
    required this.chapterId,
    required this.bookId,
    required this.ko,
    required this.en,
    required this.pdfFileName,
    required this.pdfUrl,
  });

  factory ReadingChapterInfo.fromJson(Map<String, dynamic> json) {
    return ReadingChapterInfo(
      chapterId: (json['chapterId'] as num?)?.toInt() ?? 1,
      bookId: (json['bookId'] as num?)?.toInt() ?? 1,
      ko: (json['ko'] as String?) ?? '',
      en: (json['en'] as String?) ?? '',
      pdfFileName: (json['pdfFileName'] as String?) ?? '',
      pdfUrl: (json['pdfUrl'] as String?) ?? '',
    );
  }
}

class ReadingBookInfo {
  final int id;
  final String title;
  final String subtitle;
  final String assetImage;
  final List<ReadingChapterInfo> chapters;

  const ReadingBookInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetImage,
    required this.chapters,
  });

  factory ReadingBookInfo.fromJson(Map<String, dynamic> json) {
    final rawChapters = (json['chapters'] as List<dynamic>?) ?? const [];
    return ReadingBookInfo(
      id: (json['id'] as num?)?.toInt() ?? 1,
      title: (json['title'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      assetImage: (json['assetImage'] as String?) ?? '',
      chapters: rawChapters
          .whereType<Map<String, dynamic>>()
          .map(ReadingChapterInfo.fromJson)
          .toList(growable: false),
    );
  }
}

class ReadingBooksDataset {
  final List<ReadingBookInfo> books;

  const ReadingBooksDataset({required this.books});

  factory ReadingBooksDataset.fromJson(Map<String, dynamic> json) {
    final rawBooks = (json['books'] as List<dynamic>?) ?? const [];
    return ReadingBooksDataset(
      books: rawBooks
          .whereType<Map<String, dynamic>>()
          .map(ReadingBookInfo.fromJson)
          .toList(growable: false),
    );
  }
}

class GrammarPoint {
  final String pattern;
  final String explanation;
  final String example;
  final List<String> bullets;

  const GrammarPoint({
    required this.pattern,
    required this.explanation,
    required this.example,
    this.bullets = const [],
  });

  factory GrammarPoint.fromJson(Map<String, dynamic> json) {
    final rawBullets = (json['bullets'] as List<dynamic>?) ?? const [];
    return GrammarPoint(
      pattern: (json['pattern'] as String?) ?? '',
      explanation: (json['explanation'] as String?) ?? '',
      example: (json['example'] as String?) ?? '',
      bullets: rawBullets.whereType<String>().toList(growable: false),
    );
  }

  List<String> get examplesList => example
      .split(' / ')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList(growable: false);
}

class GrammarChapter {
  final int chapterNumber;
  final String title;
  final GrammarPoint? grammar1;
  final GrammarPoint? grammar2;

  const GrammarChapter({
    required this.chapterNumber,
    required this.title,
    this.grammar1,
    this.grammar2,
  });

  factory GrammarChapter.fromJson(Map<String, dynamic> json) {
    final g1 = json['grammar1'];
    final g2 = json['grammar2'];
    return GrammarChapter(
      chapterNumber: (json['chapterNumber'] as num?)?.toInt() ?? 1,
      title: (json['title'] as String?) ?? '',
      grammar1: g1 is Map<String, dynamic> ? GrammarPoint.fromJson(g1) : null,
      grammar2: g2 is Map<String, dynamic> ? GrammarPoint.fromJson(g2) : null,
    );
  }
}

class ChapterBaseTitle {
  final String ko;
  final String en;

  const ChapterBaseTitle({required this.ko, required this.en});

  factory ChapterBaseTitle.fromJson(Map<String, dynamic> json) {
    return ChapterBaseTitle(
      ko: (json['ko'] as String?) ?? '',
      en: (json['en'] as String?) ?? '',
    );
  }
}

class GrammarDataset {
  final String koreanTitle;
  final Map<String, String> titles;
  final Map<String, String> bookLabels;
  final Map<String, String> chaptersLabels;
  final Map<String, String> chapterComingSoonLabels;
  final Map<String, String> grammar1Labels;
  final Map<String, String> grammar2Labels;
  final Map<String, String> explanationLabels;
  final Map<String, String> exampleLabels;
  final Map<int, ChapterBaseTitle> chapterBaseTitles;
  final Map<String, List<GrammarChapter>> chaptersByLang;

  const GrammarDataset({
    required this.koreanTitle,
    required this.titles,
    required this.bookLabels,
    required this.chaptersLabels,
    required this.chapterComingSoonLabels,
    required this.grammar1Labels,
    required this.grammar2Labels,
    required this.explanationLabels,
    required this.exampleLabels,
    required this.chapterBaseTitles,
    required this.chaptersByLang,
  });

  static Map<String, String> _strMap(dynamic raw) {
    if (raw is! Map) return const {};
    return raw.map((k, v) => MapEntry(k.toString(), (v ?? '').toString()));
  }

  factory GrammarDataset.fromJson(Map<String, dynamic> json) {
    final meta = (json['meta'] as Map<String, dynamic>?) ?? const {};
    final rawBase = (json['chapterBaseTitles'] as Map<String, dynamic>?) ?? const {};
    final baseTitles = <int, ChapterBaseTitle>{};
    rawBase.forEach((k, v) {
      final numKey = int.tryParse(k);
      if (numKey != null && v is Map<String, dynamic>) {
        baseTitles[numKey] = ChapterBaseTitle.fromJson(v);
      }
    });

    final rawByLang = (json['chaptersByLang'] as Map<String, dynamic>?) ?? const {};
    final byLang = <String, List<GrammarChapter>>{};
    rawByLang.forEach((lang, list) {
      if (list is List) {
        byLang[lang] = list
            .whereType<Map<String, dynamic>>()
            .map(GrammarChapter.fromJson)
            .toList(growable: false);
      }
    });

    return GrammarDataset(
      koreanTitle: (meta['koreanTitle'] as String?) ?? '한국어 문법',
      titles: _strMap(meta['titles']),
      bookLabels: _strMap(meta['bookLabels']),
      chaptersLabels: _strMap(meta['chaptersLabels']),
      chapterComingSoonLabels: _strMap(meta['chapterComingSoonLabels']),
      grammar1Labels: _strMap(meta['grammar1Labels']),
      grammar2Labels: _strMap(meta['grammar2Labels']),
      explanationLabels: _strMap(meta['explanationLabels']),
      exampleLabels: _strMap(meta['exampleLabels']),
      chapterBaseTitles: baseTitles,
      chaptersByLang: byLang,
    );
  }
}

class ConversationLine {
  final String speaker;
  final String korean;
  final String audioUrl;
  final Map<String, String> translations;

  const ConversationLine({
    required this.speaker,
    required this.korean,
    required this.audioUrl,
    required this.translations,
  });

  factory ConversationLine.fromJson(Map<String, dynamic> json) {
    final rawTr = (json['translations'] as Map<String, dynamic>?) ?? const {};
    return ConversationLine(
      speaker: (json['speaker'] as String?) ?? '',
      korean: (json['korean'] as String?) ?? '',
      audioUrl: (json['audioUrl'] as String?) ?? '',
      translations: rawTr.map((k, v) => MapEntry(k, (v ?? '').toString())),
    );
  }

  String translationFor(String lang) {
    if (lang == 'ko') return '';
    return translations[lang] ?? translations['en'] ?? '';
  }
}

class ConversationQuestion {
  final String question;
  final String answer;

  const ConversationQuestion({required this.question, required this.answer});

  factory ConversationQuestion.fromJson(Map<String, dynamic> json) {
    return ConversationQuestion(
      question: (json['question'] as String?) ?? '',
      answer: (json['answer'] as String?) ?? '',
    );
  }
}

class ConversationDialogue {
  final String title;
  final List<ConversationLine> lines;
  final List<ConversationQuestion> questions;

  const ConversationDialogue({
    required this.title,
    required this.lines,
    required this.questions,
  });

  factory ConversationDialogue.fromJson(Map<String, dynamic> json) {
    final rawLines = (json['lines'] as List<dynamic>?) ?? const [];
    final rawQuestions = (json['questions'] as List<dynamic>?) ?? const [];
    return ConversationDialogue(
      title: (json['title'] as String?) ?? '',
      lines: rawLines
          .whereType<Map<String, dynamic>>()
          .map(ConversationLine.fromJson)
          .toList(growable: false),
      questions: rawQuestions
          .whereType<Map<String, dynamic>>()
          .map(ConversationQuestion.fromJson)
          .toList(growable: false),
    );
  }
}

class EpsVocabToggleNote {
  final String korean;
  final String phonetic;
  final Map<String, String> meanings;

  const EpsVocabToggleNote({
    required this.korean,
    required this.phonetic,
    required this.meanings,
  });

  factory EpsVocabToggleNote.fromJson(Map<String, dynamic> json) {
    final rawMeanings = (json['meanings'] as Map<String, dynamic>?) ?? const {};
    return EpsVocabToggleNote(
      korean: (json['korean'] as String?) ?? '',
      phonetic: (json['phonetic'] as String?) ?? '',
      meanings: rawMeanings.map((k, v) => MapEntry(k, (v ?? '').toString())),
    );
  }

  String meaningFor(String lang) => meanings[lang] ?? meanings['en'] ?? '';
}

class EpsVocabItem {
  final int id;
  final String korean;
  final String phonetic;
  final String category;
  final Map<String, String> meanings;
  final String? localAsset;
  final String? imageUrl;
  final EpsVocabToggleNote? toggleNote;

  const EpsVocabItem({
    required this.id,
    required this.korean,
    required this.phonetic,
    required this.category,
    required this.meanings,
    this.localAsset,
    this.imageUrl,
    this.toggleNote,
  });

  factory EpsVocabItem.fromJson(Map<String, dynamic> json) {
    final rawMeanings = (json['meanings'] as Map<String, dynamic>?) ?? const {};
    final noteJson = json['toggleNote'];
    return EpsVocabItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      korean: (json['korean'] as String?) ?? '',
      phonetic: (json['phonetic'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      meanings: rawMeanings.map((k, v) => MapEntry(k, (v ?? '').toString())),
      localAsset: json['localAsset'] as String?,
      imageUrl: json['imageUrl'] as String?,
      toggleNote: noteJson is Map<String, dynamic>
          ? EpsVocabToggleNote.fromJson(noteJson)
          : null,
    );
  }

  String meaningFor(String lang) {
    if (lang == 'ko') return '';
    return meanings[lang] ?? meanings['en'] ?? '';
  }

  List<String> get categoryTags {
    final base = category.isNotEmpty ? category : (id <= 18 ? 'Country' : 'Vocabulary');
    final stripped = base
        .replaceAll(RegExp(r'\s*\([^)]*[\uAC00-\uD7AF\u1100-\u11FF][^)]*\)'), '')
        .replaceAll(RegExp(r'[\uAC00-\uD7AF\u1100-\u11FF]'), '')
        .replaceAll(RegExp(r'[()]'), '')
        .trim();
    final parts = stripped
        .split(RegExp(r'[/,&]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    return parts.isNotEmpty ? parts : [stripped.isNotEmpty ? stripped : 'Vocabulary'];
  }
}

class VocabExtraSentence {
  final int? num;
  final String headingKo;
  final String? headingSubKo;
  final String? headingPhonetic;
  final Map<String, String> headingMeanings;
  final String korean;
  final String phonetic;
  final Map<String, String> meanings;

  const VocabExtraSentence({
    this.num,
    required this.headingKo,
    this.headingSubKo,
    this.headingPhonetic,
    required this.headingMeanings,
    required this.korean,
    required this.phonetic,
    required this.meanings,
  });

  factory VocabExtraSentence.fromJson(Map<String, dynamic> json) {
    final rawHm = (json['headingMeanings'] as Map<String, dynamic>?) ?? const {};
    final rawM = (json['meanings'] as Map<String, dynamic>?) ?? const {};
    return VocabExtraSentence(
      num: (json['num'] as num?)?.toInt(),
      headingKo: (json['headingKo'] as String?) ?? '',
      headingSubKo: json['headingSubKo'] as String?,
      headingPhonetic: json['headingPhonetic'] as String?,
      headingMeanings: rawHm.map((k, v) => MapEntry(k, (v ?? '').toString())),
      korean: (json['korean'] as String?) ?? '',
      phonetic: (json['phonetic'] as String?) ?? '',
      meanings: rawM.map((k, v) => MapEntry(k, (v ?? '').toString())),
    );
  }
}

class VocabExtraGroup {
  final String titleKo;
  final String titleEn;
  final List<VocabExtraSentence> sentences;

  const VocabExtraGroup({
    required this.titleKo,
    required this.titleEn,
    required this.sentences,
  });

  factory VocabExtraGroup.fromJson(Map<String, dynamic> json) {
    final raw = (json['sentences'] as List<dynamic>?) ?? const [];
    return VocabExtraGroup(
      titleKo: (json['titleKo'] as String?) ?? '',
      titleEn: (json['titleEn'] as String?) ?? '',
      sentences: raw
          .whereType<Map<String, dynamic>>()
          .map(VocabExtraSentence.fromJson)
          .toList(growable: false),
    );
  }
}

class EpsChapterVocab {
  final List<EpsVocabItem> tab1;
  final List<EpsVocabItem> tab2;

  const EpsChapterVocab({required this.tab1, required this.tab2});

  factory EpsChapterVocab.fromJson(Map<String, dynamic> json) {
    final t1 = (json['tab1'] as List<dynamic>?) ?? const [];
    final t2 = (json['tab2'] as List<dynamic>?) ?? const [];
    return EpsChapterVocab(
      tab1: t1
          .whereType<Map<String, dynamic>>()
          .map(EpsVocabItem.fromJson)
          .toList(growable: false),
      tab2: t2
          .whereType<Map<String, dynamic>>()
          .map(EpsVocabItem.fromJson)
          .toList(growable: false),
    );
  }
}

class EpsVocabDataset {
  final Map<int, EpsChapterVocab> chapters;
  final Map<String, VocabExtraGroup> extraSentences;

  const EpsVocabDataset({
    required this.chapters,
    required this.extraSentences,
  });

  factory EpsVocabDataset.fromJson(Map<String, dynamic> json) {
    final rawCh = (json['chapters'] as Map<String, dynamic>?) ?? const {};
    final chaptersMap = <int, EpsChapterVocab>{};
    rawCh.forEach((k, v) {
      final numKey = int.tryParse(k);
      if (numKey != null && v is Map<String, dynamic>) {
        chaptersMap[numKey] = EpsChapterVocab.fromJson(v);
      }
    });

    final rawEx = (json['extraSentences'] as Map<String, dynamic>?) ?? const {};
    final extraMap = <String, VocabExtraGroup>{};
    rawEx.forEach((k, v) {
      if (v is Map<String, dynamic>) {
        extraMap[k] = VocabExtraGroup.fromJson(v);
      }
    });

    return EpsVocabDataset(
      chapters: chaptersMap,
      extraSentences: extraMap,
    );
  }
}
