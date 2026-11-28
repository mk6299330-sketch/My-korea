class DictionaryCategory {
  final int id;
  final int number;
  final String nameKo;
  final String nameEn;
  final List<int> wordIds;

  const DictionaryCategory({
    required this.id,
    required this.number,
    required this.nameKo,
    required this.nameEn,
    required this.wordIds,
  });

  factory DictionaryCategory.fromJson(Map<String, dynamic> json) {
    final rawIds = (json['wordIds'] as List<dynamic>?) ?? const [];
    return DictionaryCategory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      number: (json['number'] as num?)?.toInt() ?? 0,
      nameKo: (json['nameKo'] as String?) ?? '',
      nameEn: (json['nameEn'] as String?) ?? '',
      wordIds: rawIds.map((e) => (e as num).toInt()).toList(growable: false),
    );
  }
}

class WordTenseForm {
  final String ko;
  final String en;
  final String sKo;
  final String sEn;
  final String sUr;

  const WordTenseForm({
    required this.ko,
    required this.en,
    required this.sKo,
    required this.sEn,
    required this.sUr,
  });

  factory WordTenseForm.fromJson(Map<String, dynamic> json) {
    return WordTenseForm(
      ko: (json['ko'] as String?) ?? '',
      en: (json['en'] as String?) ?? '',
      sKo: (json['sKo'] as String?) ?? '',
      sEn: (json['sEn'] as String?) ?? '',
      sUr: (json['sUr'] as String?) ?? '',
    );
  }
}

class WordTenses {
  final WordTenseForm present;
  final WordTenseForm past;
  final WordTenseForm future;

  const WordTenses({
    required this.present,
    required this.past,
    required this.future,
  });

  factory WordTenses.fromJson(Map<String, dynamic> json) {
    return WordTenses(
      present: WordTenseForm.fromJson((json['present'] as Map<String, dynamic>?) ?? const {}),
      past: WordTenseForm.fromJson((json['past'] as Map<String, dynamic>?) ?? const {}),
      future: WordTenseForm.fromJson((json['future'] as Map<String, dynamic>?) ?? const {}),
    );
  }
}

class DictionaryEntry {
  final int id;
  final String korean;
  final String roman;
  final String category;
  final String pos;
  final Map<String, String> meanings;
  final String exampleKo;
  final String exampleEn;
  final String exampleUr;
  final String? localAsset;
  final String? imageUrl;
  final WordTenses? tenses;

  const DictionaryEntry({
    required this.id,
    required this.korean,
    required this.roman,
    required this.category,
    required this.pos,
    required this.meanings,
    required this.exampleKo,
    required this.exampleEn,
    required this.exampleUr,
    this.localAsset,
    this.imageUrl,
    this.tenses,
  });

  factory DictionaryEntry.fromJson(Map<String, dynamic> json) {
    final rawM = (json['meanings'] as Map<String, dynamic>?) ?? const {};
    final rawEx = (json['example'] as Map<String, dynamic>?) ?? const {};
    final rawTenses = json['tenses'];
    return DictionaryEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      korean: (json['korean'] as String?) ?? '',
      roman: (json['roman'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      pos: (json['pos'] as String?) ?? '',
      meanings: rawM.map((k, v) => MapEntry(k, (v ?? '').toString())),
      exampleKo: (rawEx['ko'] as String?) ?? '',
      exampleEn: (rawEx['en'] as String?) ?? '',
      exampleUr: (rawEx['ur'] as String?) ?? '',
      localAsset: json['localAsset'] as String?,
      imageUrl: json['imageUrl'] as String?,
      tenses: rawTenses is Map<String, dynamic> ? WordTenses.fromJson(rawTenses) : null,
    );
  }

  String meaningFor(String lang) {
    if (lang == 'ko') return korean;
    return meanings[lang] ?? meanings['en'] ?? '';
  }

  String localizedPos(String lang) {
    if (lang == 'ur') {
      switch (pos) {
        case 'Noun':
          return 'اسم (Noun)';
        case 'Action Verb':
          return 'فعل (Action Verb)';
        case 'Descriptive Verb':
          return 'صفت (Descriptive Verb)';
        case 'Adverb':
          return 'متعلق فعل (Adverb)';
        case 'Pronoun':
          return 'ضمیر (Pronoun)';
        case 'Particle':
          return 'حرف ربط (Particle)';
        case 'Determiner':
          return 'اسم صفت اشاری (Determiner)';
        case 'Conjunction':
          return 'حرف عطف (Conjunction)';
        case 'Interjection':
          return 'حرف استعجاب (Interjection)';
        case 'Numeral':
          return 'عدد / گنتی (Numeral)';
      }
    }
    if (lang == 'ko') {
      switch (pos) {
        case 'Noun':
          return '명사';
        case 'Action Verb':
          return '동사';
        case 'Descriptive Verb':
          return '형용사';
        case 'Adverb':
          return '부사';
        case 'Pronoun':
          return '대명사';
        case 'Particle':
          return '조사';
        case 'Determiner':
          return '관형사';
        case 'Conjunction':
          return '접속사';
        case 'Interjection':
          return '감탄사';
        case 'Numeral':
          return '수사';
      }
    }
    return pos;
  }

  bool matchesQuery(String lowerQuery) {
    if (korean.toLowerCase().contains(lowerQuery)) return true;
    if (roman.toLowerCase().contains(lowerQuery)) return true;
    if (category.toLowerCase().contains(lowerQuery)) return true;
    for (final v in meanings.values) {
      if (v.toLowerCase().contains(lowerQuery)) return true;
    }
    return false;
  }
}

class DictionaryDataset {
  final List<DictionaryCategory> categories;
  final List<DictionaryEntry> entries;
  final Map<int, DictionaryEntry> entryById;

  DictionaryDataset({
    required this.categories,
    required this.entries,
  }) : entryById = {for (final e in entries) e.id: e};

  factory DictionaryDataset.fromJson(Map<String, dynamic> json) {
    final rawCats = (json['categories'] as List<dynamic>?) ?? const [];
    final rawEntries = (json['entries'] as List<dynamic>?) ?? const [];
    final parsedEntries = rawEntries
        .whereType<Map<String, dynamic>>()
        .map(DictionaryEntry.fromJson)
        .toList(growable: false);
    return DictionaryDataset(
      categories: rawCats
          .whereType<Map<String, dynamic>>()
          .map(DictionaryCategory.fromJson)
          .toList(growable: false),
      entries: parsedEntries,
    );
  }
}
