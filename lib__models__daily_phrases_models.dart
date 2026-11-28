class PhraseWordBreakdownItem {
  final String used;
  final String basic;
  final String en;
  final String ur;
  final String hi;
  final String ko;

  const PhraseWordBreakdownItem({
    required this.used,
    required this.basic,
    required this.en,
    required this.ur,
    required this.hi,
    required this.ko,
  });

  factory PhraseWordBreakdownItem.fromJson(Map<String, dynamic> json) {
    return PhraseWordBreakdownItem(
      used: (json['used'] ?? '').toString(),
      basic: (json['basic'] ?? '').toString(),
      en: (json['en'] ?? '').toString(),
      ur: (json['ur'] ?? '').toString(),
      hi: (json['hi'] ?? '').toString(),
      ko: (json['ko'] ?? '').toString(),
    );
  }

  String meaningForLang(String lang) {
    switch (lang) {
      case 'ur':
        return ur.isNotEmpty ? ur : en;
      case 'hi':
        return hi.isNotEmpty ? hi : en;
      case 'ko':
        return ko.isNotEmpty ? ko : basic;
      default:
        return en;
    }
  }
}

class DailyPhraseItem {
  final int id;
  final String korean;
  final String english;
  final String? roman;
  final String ur;
  final String hi;
  final List<PhraseWordBreakdownItem> words;

  const DailyPhraseItem({
    required this.id,
    required this.korean,
    required this.english,
    this.roman,
    required this.ur,
    required this.hi,
    required this.words,
  });

  factory DailyPhraseItem.fromJson(Map<String, dynamic> json) {
    final rawWords = json['words'];
    return DailyPhraseItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      korean: (json['korean'] ?? '').toString(),
      english: (json['english'] ?? '').toString(),
      roman: json['roman']?.toString(),
      ur: (json['ur'] ?? '').toString(),
      hi: (json['hi'] ?? '').toString(),
      words: rawWords is List
          ? rawWords
              .whereType<Map<String, dynamic>>()
              .map(PhraseWordBreakdownItem.fromJson)
              .toList(growable: false)
          : const [],
    );
  }

  String translationForLang(String lang) {
    switch (lang) {
      case 'ur':
        return ur.isNotEmpty ? ur : english;
      case 'hi':
        return hi.isNotEmpty ? hi : english;
      case 'ko':
        return korean;
      default:
        return english;
    }
  }
}

class DailyPhraseCategoryItem {
  final int id;
  final String name;
  final String koName;
  final String urName;
  final String hiName;
  final List<DailyPhraseItem> phrases;

  const DailyPhraseCategoryItem({
    required this.id,
    required this.name,
    required this.koName,
    required this.urName,
    required this.hiName,
    required this.phrases,
  });

  factory DailyPhraseCategoryItem.fromJson(Map<String, dynamic> json) {
    final rawPhrases = json['phrases'];
    return DailyPhraseCategoryItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      koName: (json['koName'] ?? '').toString(),
      urName: (json['urName'] ?? '').toString(),
      hiName: (json['hiName'] ?? '').toString(),
      phrases: rawPhrases is List
          ? rawPhrases
              .whereType<Map<String, dynamic>>()
              .map(DailyPhraseItem.fromJson)
              .toList(growable: false)
          : const [],
    );
  }

  String titleForLang(String lang) {
    switch (lang) {
      case 'ur':
        return urName.isNotEmpty ? urName : name;
      case 'hi':
        return hiName.isNotEmpty ? hiName : name;
      case 'ko':
        return koName.isNotEmpty ? koName : name;
      default:
        return name;
    }
  }
}
