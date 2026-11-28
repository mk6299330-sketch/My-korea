class KoreanLetterItem {
  final String letter;
  final String name;
  final String romanization;
  final String soundDescription;
  final String exampleWord;
  final String exampleRoman;
  final String exampleMeaning;
  final String iconEmoji;

  const KoreanLetterItem({
    required this.letter,
    required this.name,
    required this.romanization,
    required this.soundDescription,
    required this.exampleWord,
    required this.exampleRoman,
    required this.exampleMeaning,
    required this.iconEmoji,
  });

  factory KoreanLetterItem.fromJson(Map<String, dynamic> json) {
    return KoreanLetterItem(
      letter: (json['letter'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      romanization: (json['romanization'] ?? '').toString(),
      soundDescription: (json['soundDescription'] ?? '').toString(),
      exampleWord: (json['exampleWord'] ?? '').toString(),
      exampleRoman: (json['exampleRoman'] ?? '').toString(),
      exampleMeaning: (json['exampleMeaning'] ?? '').toString(),
      iconEmoji: (json['iconEmoji'] ?? '').toString(),
    );
  }
}

class BasicKoreanDataset {
  final List<KoreanLetterItem> consonants;
  final List<KoreanLetterItem> vowels;
  final List<KoreanLetterItem> doubleConsonants;
  final List<KoreanLetterItem> compoundVowels;
  final List<KoreanLetterItem> batchim;

  const BasicKoreanDataset({
    required this.consonants,
    required this.vowels,
    required this.doubleConsonants,
    required this.compoundVowels,
    required this.batchim,
  });

  factory BasicKoreanDataset.fromJson(Map<String, dynamic> json) {
    List<KoreanLetterItem> parseList(String key) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(KoreanLetterItem.fromJson)
          .toList(growable: false);
    }

    return BasicKoreanDataset(
      consonants: parseList('consonants'),
      vowels: parseList('vowels'),
      doubleConsonants: parseList('doubleConsonants'),
      compoundVowels: parseList('compoundVowels'),
      batchim: parseList('batchim'),
    );
  }
}
