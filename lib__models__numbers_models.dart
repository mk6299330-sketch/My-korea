class LocalizedTextMap {
  final String en;
  final String ur;
  final String hi;
  final String ko;

  const LocalizedTextMap({
    required this.en,
    required this.ur,
    required this.hi,
    required this.ko,
  });

  factory LocalizedTextMap.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const LocalizedTextMap(en: '', ur: '', hi: '', ko: '');
    }
    return LocalizedTextMap(
      en: (json['en'] ?? '').toString(),
      ur: (json['ur'] ?? '').toString(),
      hi: (json['hi'] ?? '').toString(),
      ko: (json['ko'] ?? '').toString(),
    );
  }

  String forLang(String lang) {
    switch (lang) {
      case 'ur':
        return ur.isNotEmpty ? ur : en;
      case 'hi':
        return hi.isNotEmpty ? hi : en;
      case 'ko':
        return ko.isNotEmpty ? ko : en;
      default:
        return en;
    }
  }
}

class CounterExampleItem {
  final String korean;
  final String phonetic;
  final LocalizedTextMap meanings;

  const CounterExampleItem({
    required this.korean,
    required this.phonetic,
    required this.meanings,
  });

  factory CounterExampleItem.fromJson(Map<String, dynamic> json) {
    return CounterExampleItem(
      korean: (json['korean'] ?? '').toString(),
      phonetic: (json['phonetic'] ?? '').toString(),
      meanings: LocalizedTextMap.fromJson(
        json['meanings'] as Map<String, dynamic>?,
      ),
    );
  }
}

class KoreanNumberItem {
  final String id;
  final String numeral;
  final String korean;
  final String? shortForm;
  final String phonetic;
  final LocalizedTextMap meanings;
  final LocalizedTextMap? note;
  final CounterExampleItem? example;
  final List<CounterExampleItem> examples;

  const KoreanNumberItem({
    required this.id,
    required this.numeral,
    required this.korean,
    this.shortForm,
    required this.phonetic,
    required this.meanings,
    this.note,
    this.example,
    this.examples = const [],
  });

  factory KoreanNumberItem.fromJson(Map<String, dynamic> json) {
    final rawExamples = json['examples'];
    final parsedExamples = rawExamples is List
        ? rawExamples
            .whereType<Map<String, dynamic>>()
            .map(CounterExampleItem.fromJson)
            .toList(growable: false)
        : const <CounterExampleItem>[];

    final rawExample = json['example'];
    return KoreanNumberItem(
      id: (json['id'] ?? '').toString(),
      numeral: (json['numeral'] ?? '').toString(),
      korean: (json['korean'] ?? '').toString(),
      shortForm: json['shortForm']?.toString(),
      phonetic: (json['phonetic'] ?? '').toString(),
      meanings: LocalizedTextMap.fromJson(
        json['meanings'] as Map<String, dynamic>?,
      ),
      note: json['note'] is Map<String, dynamic>
          ? LocalizedTextMap.fromJson(json['note'] as Map<String, dynamic>)
          : null,
      example: rawExample is Map<String, dynamic>
          ? CounterExampleItem.fromJson(rawExample)
          : null,
      examples: parsedExamples,
    );
  }
}

class GuidePointItem {
  final String title;
  final String body;

  const GuidePointItem({required this.title, required this.body});

  factory GuidePointItem.fromJson(Map<String, dynamic> json) {
    return GuidePointItem(
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
    );
  }
}

class NumberSectionItem {
  final String id;
  final String englishTitle;
  final String koreanSubtitle;
  final LocalizedTextMap tabLabel;
  final String koreanTitle;
  final LocalizedTextMap subtitle;
  final LocalizedTextMap whenToUse;
  final Map<String, List<GuidePointItem>> guidePoints;
  final List<KoreanNumberItem> items;

  const NumberSectionItem({
    required this.id,
    required this.englishTitle,
    required this.koreanSubtitle,
    required this.tabLabel,
    required this.koreanTitle,
    required this.subtitle,
    required this.whenToUse,
    this.guidePoints = const {},
    required this.items,
  });

  factory NumberSectionItem.fromJson(Map<String, dynamic> json) {
    final rawGuides = json['guidePoints'];
    final parsedGuides = <String, List<GuidePointItem>>{};
    if (rawGuides is Map<String, dynamic>) {
      for (final entry in rawGuides.entries) {
        if (entry.value is List) {
          parsedGuides[entry.key] = (entry.value as List)
              .whereType<Map<String, dynamic>>()
              .map(GuidePointItem.fromJson)
              .toList(growable: false);
        }
      }
    }

    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(KoreanNumberItem.fromJson)
            .toList(growable: false)
        : const <KoreanNumberItem>[];

    return NumberSectionItem(
      id: (json['id'] ?? '').toString(),
      englishTitle: (json['englishTitle'] ?? '').toString(),
      koreanSubtitle: (json['koreanSubtitle'] ?? '').toString(),
      tabLabel: LocalizedTextMap.fromJson(
        json['tabLabel'] as Map<String, dynamic>?,
      ),
      koreanTitle: (json['koreanTitle'] ?? '').toString(),
      subtitle: LocalizedTextMap.fromJson(
        json['subtitle'] as Map<String, dynamic>?,
      ),
      whenToUse: LocalizedTextMap.fromJson(
        json['whenToUse'] as Map<String, dynamic>?,
      ),
      guidePoints: parsedGuides,
      items: parsedItems,
    );
  }
}

class CounterCategoryItem {
  final String id;
  final String groupId;
  final String counterHangul;
  final String counterPhonetic;
  final String englishTitle;
  final String koreanSubtitle;
  final String system;
  final List<KoreanNumberItem> items;

  const CounterCategoryItem({
    required this.id,
    required this.groupId,
    required this.counterHangul,
    required this.counterPhonetic,
    required this.englishTitle,
    required this.koreanSubtitle,
    required this.system,
    required this.items,
  });

  factory CounterCategoryItem.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return CounterCategoryItem(
      id: (json['id'] ?? '').toString(),
      groupId: (json['groupId'] ?? '').toString(),
      counterHangul: (json['counterHangul'] ?? '').toString(),
      counterPhonetic: (json['counterPhonetic'] ?? '').toString(),
      englishTitle: (json['englishTitle'] ?? '').toString(),
      koreanSubtitle: (json['koreanSubtitle'] ?? '').toString(),
      system: (json['system'] ?? 'native').toString(),
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(KoreanNumberItem.fromJson)
              .toList(growable: false)
          : const [],
    );
  }
}

class CounterGroupItem {
  final String id;
  final String englishTitle;
  final String koreanSubtitle;
  final List<CounterCategoryItem> counters;

  const CounterGroupItem({
    required this.id,
    required this.englishTitle,
    required this.koreanSubtitle,
    required this.counters,
  });

  factory CounterGroupItem.fromJson(Map<String, dynamic> json) {
    final rawCounters = json['counters'];
    return CounterGroupItem(
      id: (json['id'] ?? '').toString(),
      englishTitle: (json['englishTitle'] ?? '').toString(),
      koreanSubtitle: (json['koreanSubtitle'] ?? '').toString(),
      counters: rawCounters is List
          ? rawCounters
              .whereType<Map<String, dynamic>>()
              .map(CounterCategoryItem.fromJson)
              .toList(growable: false)
          : const [],
    );
  }
}

class KoreanNumbersDataset {
  final List<NumberSectionItem> sections;
  final List<CounterGroupItem> counterGroups;

  const KoreanNumbersDataset({
    required this.sections,
    required this.counterGroups,
  });

  factory KoreanNumbersDataset.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    final rawGroups = json['counterGroups'];
    return KoreanNumbersDataset(
      sections: rawSections is List
          ? rawSections
              .whereType<Map<String, dynamic>>()
              .map(NumberSectionItem.fromJson)
              .toList(growable: false)
          : const [],
      counterGroups: rawGroups is List
          ? rawGroups
              .whereType<Map<String, dynamic>>()
              .map(CounterGroupItem.fromJson)
              .toList(growable: false)
          : const [],
    );
  }
}
