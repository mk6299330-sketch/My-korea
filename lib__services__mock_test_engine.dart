import 'dart:math';

import '../models/books_library_models.dart';
import '../models/dictionary_models.dart';
import '../models/mock_test_models.dart';

const String _kMockBaseUrl =
    "https://rvyclvcttmywjconzxeh.supabase.co/storage/v1/object/public/mk6299330@gmail.com's%20Org/Icons/";

const List<MockSectionItemConfig> kMockReadingSections = [
  MockSectionItemConfig(
    id: 'picture_quiz',
    title: 'Picture Quiz',
    koreanSubtitle: '그림 문제',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/1.png',
    isReading: true,
    isImplemented: true,
  ),
  MockSectionItemConfig(
    id: 'fill_in_the_blanks',
    title: 'Fill in the Blanks',
    koreanSubtitle: '빈칸 채우기',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/2.png',
    isReading: true,
    isImplemented: true,
  ),
  MockSectionItemConfig(
    id: 'vocabulary_quiz',
    title: 'Vocabulary',
    koreanSubtitle: '기본 어휘',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/3.png',
    isReading: true,
    isImplemented: true,
  ),
  MockSectionItemConfig(
    id: 'synonyms',
    title: 'Synonyms',
    koreanSubtitle: '유의어',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/4.png',
    isReading: true,
    isImplemented: true,
  ),
  MockSectionItemConfig(
    id: 'antonyms',
    title: 'Antonyms',
    koreanSubtitle: '반의어',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/5.png',
    isReading: true,
    isImplemented: true,
  ),
  MockSectionItemConfig(
    id: 'related_words',
    title: 'Related Words',
    koreanSubtitle: '관계있는 것 찾기',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/6.png',
    isReading: true,
    isImplemented: false,
  ),
  MockSectionItemConfig(
    id: 'grammar_quiz',
    title: 'Grammar Quiz',
    koreanSubtitle: '문법 퀴즈',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/7.png',
    isReading: true,
    isImplemented: false,
  ),
  MockSectionItemConfig(
    id: 'signs_graphs_notices',
    title: 'Signs, Graphs & Notices',
    koreanSubtitle: '표지판, 그래프 및 안내문',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/8.png',
    isReading: true,
    isImplemented: false,
  ),
  MockSectionItemConfig(
    id: 'passage_reading',
    title: 'Passage Reading',
    koreanSubtitle: '지문 읽기',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20reading/9.png',
    isReading: true,
    isImplemented: false,
  ),
];

const List<MockSectionItemConfig> kMockListeningSections = [
  MockSectionItemConfig(
    id: 'listen_choose_picture',
    title: 'Listen & Choose Picture',
    koreanSubtitle: '그림 듣기',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20listening/1.png',
    isReading: false,
    isImplemented: true,
  ),
  MockSectionItemConfig(
    id: 'sound_word_listening',
    title: 'Word Listening',
    koreanSubtitle: '단어 듣기',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20listening/2.png',
    isReading: false,
    isImplemented: true,
  ),
  MockSectionItemConfig(
    id: 'question_response',
    title: 'Question & Response',
    koreanSubtitle: '질문 및 대답',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20listening/3.png',
    isReading: false,
    isImplemented: false,
  ),
  MockSectionItemConfig(
    id: 'conversation_quiz',
    title: 'Conversation Quiz',
    koreanSubtitle: '대화 듣기',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20listening/4.png',
    isReading: false,
    isImplemented: false,
  ),
  MockSectionItemConfig(
    id: 'passage_listening',
    title: 'Passage Listening',
    koreanSubtitle: '지문 듣기',
    iconUrl: '${_kMockBaseUrl}Mock%20test%20listening/5.png',
    isReading: false,
    isImplemented: false,
  ),
];

final List<MockQuestionGroup> kMockPictureQuizGroups = List.generate(15, (i) {
  final id = i + 1;
  final startQ = i * 20 + 1;
  final endQ = id * 20;
  return MockQuestionGroup(
    id: id,
    title: 'Questions $startQ–$endQ',
    startQ: startQ,
    endQ: endQ,
  );
});

const Map<String, String> _kSmallCategoryGroupMap = {
  'Household Items': 'Household & Everyday Items',
  'Everyday Objects': 'Household & Everyday Items',
  'Daily Life': 'Daily Routine',
  'Verb': 'Action',
  'Noun': 'People & Personal Info',
  'People': 'People & Personal Info',
  'Vocabulary': 'People & Personal Info',
  'Title / Honorific': 'People & Personal Info',
  'Pronoun': 'People & Personal Info',
  'Entertainment': 'Media, Language & Culture',
  'Media': 'Media, Language & Culture',
  'Language': 'Media, Language & Culture',
  'Celebration': 'Media, Language & Culture',
};

const List<String> _kParticles = [
  '은', '는', '이', '가', '을', '를', '에', '에서', '의', '로', '으로',
  '과', '와', '도', '만', '부터', '까지', '한테', '께', '에게', '처럼', '같이',
];

const List<List<String>> _kVerbStemRules = [
  ['ㅂ니다', '다'],
  ['습니다', '다'],
  ['ㅂ니까', '다'],
  ['습니까', '다'],
  ['았어요', '다'],
  ['었어요', '다'],
  ['았습니다', '다'],
  ['었습니다', '다'],
  ['으세요', '다'],
  ['세요', '다'],
  ['어요', '다'],
  ['아요', '다'],
  ['여요', '다'],
  ['고', '다'],
  ['어서', '다'],
  ['아서', '다'],
  ['으면', '다'],
  ['면', '다'],
  ['으려고', '다'],
  ['려고', '다'],
  ['으려면', '다'],
  ['려면', '다'],
  ['기로', '다'],
];

class MockTestTranslationResolver {
  final MockTestTranslationsDataset translations;
  final MockTestReadingDataset reading;
  final MockTestListeningDataset listening;
  final Map<String, DictionaryEntry> _dictByKorean = {};
  final Map<String, EpsVocabItem> _epsByKorean = {};
  final Map<String, Map<String, String>> _byEnglishLower = {};

  MockTestTranslationResolver({
    required this.translations,
    required this.reading,
    required this.listening,
    DictionaryDataset? dictionary,
    EpsVocabDataset? epsVocab,
  }) {
    if (dictionary != null) {
      for (final entry in dictionary.words) {
        final ko = entry.korean.trim();
        if (ko.isNotEmpty) {
          _dictByKorean.putIfAbsent(ko, () => entry);
        }
        final en = (entry.meanings['en'] ?? '').trim().toLowerCase();
        if (en.isNotEmpty) {
          _byEnglishLower.putIfAbsent(en, () => entry.meanings);
        }
      }
    }
    if (epsVocab != null) {
      for (final ch in epsVocab.chapters.values) {
        for (final item in [...ch.tab1, ...ch.tab2]) {
          final ko = item.korean.trim();
          if (ko.isNotEmpty) {
            _epsByKorean.putIfAbsent(ko, () => item);
          }
          final en = (item.meanings['en'] ?? '').trim().toLowerCase();
          if (en.isNotEmpty && !_byEnglishLower.containsKey(en)) {
            _byEnglishLower[en] = item.meanings;
          }
        }
      }
    }
  }

  String instructionTranslation(String instruction, String lang) {
    if (lang == 'ko') return '';
    final trimmed = instruction.trim();
    if (trimmed.isEmpty) return '';
    final direct = translations.instructions[trimmed];
    if (direct != null) {
      return direct[lang] ?? direct['ur'] ?? direct['en'] ?? '';
    }
    return '';
  }

  String _lookupExactKorean(String ko, String lang) {
    if (lang == 'ko' || ko.isEmpty) return '';
    final sw = listening.soundWordTranslations[ko];
    if (sw != null) {
      final hit = sw[lang];
      if (hit != null && hit.isNotEmpty) return hit;
    }
    final spec = translations.words[ko];
    if (spec != null) {
      final hit = spec[lang];
      if (hit != null && hit.isNotEmpty) return hit;
    }
    final fb = reading.fillBlankOptionTranslations[ko];
    if (fb != null) {
      final hit = fb[lang];
      if (hit != null && hit.isNotEmpty) return hit;
    }
    final eps = _epsByKorean[ko];
    if (eps != null) {
      final hit = eps.meanings[lang];
      if (hit != null && hit.isNotEmpty) return hit;
    }
    final dict = _dictByKorean[ko];
    if (dict != null) {
      final hit = dict.meanings[lang];
      if (hit != null && hit.isNotEmpty) return hit;
    }
    if (lang != 'en') {
      final enFallback = sw?['en'] ??
          spec?['en'] ??
          fb?['en'] ??
          eps?.meanings['en'] ??
          dict?.meanings['en'];
      if (enFallback != null && enFallback.isNotEmpty) {
        final byEn = _byEnglishLower[enFallback.trim().toLowerCase()];
        if (byEn != null && (byEn[lang] ?? '').isNotEmpty) {
          return byEn[lang]!;
        }
        return enFallback;
      }
    } else {
      return sw?['en'] ??
          spec?['en'] ??
          fb?['en'] ??
          eps?.meanings['en'] ??
          dict?.meanings['en'] ??
          '';
    }
    return '';
  }

  String wordTranslation(String koreanText, {String? englishHint, String lang = 'ur'}) {
    if (lang == 'ko') return '';
    final ko = koreanText.trim();
    if (ko.isNotEmpty) {
      final direct = _lookupExactKorean(ko, lang);
      if (direct.isNotEmpty) return direct;

      if (ko.length >= 2) {
        for (final p in _kParticles) {
          if (ko.endsWith(p) && ko.length > p.length) {
            final stem = ko.substring(0, ko.length - p.length);
            final hit = _lookupExactKorean(stem, lang);
            if (hit.isNotEmpty) return hit;
          }
        }
        for (final rule in _kVerbStemRules) {
          final end = rule[0];
          final add = rule[1];
          if (ko.endsWith(end) && ko.length > end.length) {
            final stem = ko.substring(0, ko.length - end.length) + add;
            final hit = _lookupExactKorean(stem, lang);
            if (hit.isNotEmpty) return hit;
          }
        }
      }
    }

    final en = (englishHint ?? '').trim();
    if (en.isNotEmpty) {
      return englishTranslation(en, lang: lang);
    }
    return '';
  }

  String englishTranslation(String englishText, {String lang = 'ur'}) {
    if (lang == 'ko' || lang == 'en') return '';
    final trimmed = englishText.trim();
    if (trimmed.isEmpty) return '';
    if (lang == 'ur') {
      final extra = translations.englishOptionExtrasUr[trimmed];
      if (extra != null && extra.isNotEmpty) return extra;
    }
    final fromMap = _byEnglishLower[trimmed.toLowerCase()];
    if (fromMap != null) {
      final hit = fromMap[lang];
      if (hit != null && hit.isNotEmpty) return hit;
    }
    return '';
  }

  String fillBlankQuestionSubtitle(MockFillBlankQuestion q, String lang) {
    if (lang == 'ko') return '';
    final direct = q.translations[lang];
    if (direct != null && direct.isNotEmpty) return direct;
    return q.translations['en'] ?? q.explanation ?? '';
  }
}

List<T> _runtimeShuffle<T>(List<T> items, [Random? rng]) {
  final r = rng ?? Random();
  final copy = List<T>.from(items);
  for (int i = copy.length - 1; i > 0; i--) {
    final j = r.nextInt(i + 1);
    final tmp = copy[i];
    copy[i] = copy[j];
    copy[j] = tmp;
  }
  return copy;
}

class MockTestEngine {
  MockTestEngine._();

  static List<MockPictureQuestion> randomizePictureQuestions(
    List<MockPictureQuestion> base,
  ) {
    final rng = Random();
    final shuffled = _runtimeShuffle(base, rng);
    return shuffled.map((q) {
      final correctText = q.options[q.correctIndex].text;
      final texts = _runtimeShuffle(q.options.map((o) => o.text).toList(), rng);
      final newOptions = List<MockOption>.generate(
        texts.length,
        (i) => MockOption(
          numSymbol: i < kMockCircleNums.length ? kMockCircleNums[i] : '(${i + 1})',
          text: texts[i],
        ),
        growable: false,
      );
      final newCorrect = newOptions.indexWhere((o) => o.text == correctText);
      return MockPictureQuestion(
        id: q.id,
        instruction: q.instruction,
        imageUrl: q.imageUrl,
        options: newOptions,
        correctIndex: newCorrect >= 0 ? newCorrect : 0,
      );
    }).toList(growable: false);
  }

  static List<MockFillBlankQuestion> sequentialBlankQuestions(
    List<MockFillBlankQuestion> base,
  ) {
    final sorted = List<MockFillBlankQuestion>.from(base)
      ..sort((a, b) => a.id.compareTo(b.id));
    return sorted;
  }

  static List<MockFillBlankQuestion> randomizeBlankQuestions(
    List<MockFillBlankQuestion> base,
  ) {
    final rng = Random();
    final shuffled = _runtimeShuffle(base, rng);
    return shuffled.map((q) {
      final correctText = q.options[q.correctIndex].text;
      final texts = _runtimeShuffle(q.options.map((o) => o.text).toList(), rng);
      final newOptions = List<MockOption>.generate(
        texts.length,
        (i) => MockOption(
          numSymbol: i < kMockCircleNums.length ? kMockCircleNums[i] : '(${i + 1})',
          text: texts[i],
        ),
        growable: false,
      );
      final newCorrect = newOptions.indexWhere((o) => o.text == correctText);
      return MockFillBlankQuestion(
        id: q.id,
        instruction: q.instruction,
        question: q.question,
        options: newOptions,
        correctIndex: newCorrect >= 0 ? newCorrect : 0,
        explanation: q.explanation,
        translations: q.translations,
      );
    }).toList(growable: false);
  }

  static List<MockQuestionGroup> buildPairGroups(List<MockPairQuestion> items) {
    const int perSet = 20;
    final total = items.length;
    if (total == 0) return const [];
    final numSets = (total / perSet).ceil();
    return List.generate(numSets, (s) {
      final startQ = s * perSet + 1;
      final endQ = min((s + 1) * perSet, total);
      return MockQuestionGroup(
        id: s + 1,
        title: 'Questions $startQ–$endQ',
        startQ: startQ,
        endQ: endQ,
      );
    }, growable: false);
  }

  static List<MockPairQuestion> randomizePairQuestions(List<MockPairQuestion> base) {
    final rng = Random();
    final shuffled = _runtimeShuffle(base, rng);
    return shuffled.map((q) {
      final correctText = (q.correctIndex >= 0 && q.correctIndex < q.options.length)
          ? q.options[q.correctIndex].text
          : q.pairWord;
      final texts = _runtimeShuffle(q.options.map((o) => o.text).toList(), rng);
      final newOptions = List<MockOption>.generate(
        texts.length,
        (i) => MockOption(
          numSymbol: i < kMockCircleNums.length ? kMockCircleNums[i] : '(${i + 1})',
          text: texts[i],
        ),
        growable: false,
      );
      final newCorrect = newOptions.indexWhere((o) => o.text == correctText);
      return MockPairQuestion(
        id: q.id,
        setNumber: q.setNumber,
        chapter: q.chapter,
        korean: q.korean,
        english: q.english,
        pairWord: q.pairWord,
        pairEnglish: q.pairEnglish,
        instruction: q.instruction,
        options: newOptions,
        correctIndex: newCorrect >= 0 ? newCorrect : 0,
      );
    }).toList(growable: false);
  }

  static ({
    List<MockQuestionGroup> groups,
    Map<int, List<MockVocabQuestion>> questionsBySet,
  }) buildMockVocabSets(EpsVocabDataset epsVocab) {
    const int perSet = 40;
    final seenKorean = <String>{};
    final allEnglishMeanings = <String>[];
    final seenMeanings = <String>{};
    final allChaptersWords = <List<({int chapter, String korean, String english, String phonetic})>>[];

    for (int ch = 1; ch <= 60; ch++) {
      final chData = epsVocab.chapters[ch];
      if (chData == null) continue;
      final uniqueForCh = <({int chapter, String korean, String english, String phonetic})>[];
      for (final item in [...chData.tab1, ...chData.tab2]) {
        final ko = item.korean.trim();
        final en = (item.meanings['en'] ?? '').trim();
        if (ko.isEmpty || en.isEmpty || seenKorean.contains(ko)) continue;
        seenKorean.add(ko);
        uniqueForCh.add((chapter: ch, korean: ko, english: en, phonetic: item.phonetic.trim()));
        final lowerEn = en.toLowerCase();
        if (!seenMeanings.contains(lowerEn)) {
          seenMeanings.add(lowerEn);
          allEnglishMeanings.add(en);
        }
      }
      if (uniqueForCh.isNotEmpty) {
        allChaptersWords.add(_runtimeShuffle(uniqueForCh, Random(0x13572468 + ch * 977)));
      }
    }

    final totalWords = seenKorean.length;
    if (totalWords == 0) {
      return (groups: const [], questionsBySet: const {});
    }
    final numSets = (totalWords / perSet).ceil();
    final groups = <MockQuestionGroup>[];
    final capacities = <int>[];
    final buckets = <List<({int chapter, String korean, String english, String phonetic})>>[];

    for (int s = 0; s < numSets; s++) {
      final startQ = s * perSet + 1;
      final endQ = min((s + 1) * perSet, totalWords);
      groups.add(MockQuestionGroup(
        id: s + 1,
        title: 'Questions $startQ–$endQ',
        startQ: startQ,
        endQ: endQ,
      ));
      capacities.add(endQ - startQ + 1);
      buckets.add([]);
    }

    int cursor = 0;
    for (final chWords in allChaptersWords) {
      for (final word in chWords) {
        bool placed = false;
        for (int attempt = 0; attempt < numSets; attempt++) {
          final idx = (cursor + attempt) % numSets;
          if (buckets[idx].length < capacities[idx]) {
            buckets[idx].add(word);
            cursor = (idx + 1) % numSets;
            placed = true;
            break;
          }
        }
        if (!placed) buckets[numSets - 1].add(word);
      }
    }

    final questionsBySet = <int, List<MockVocabQuestion>>{};
    int qId = 1;
    for (int s = 0; s < numSets; s++) {
      final setNum = s + 1;
      final setRng = Random(0x24681357 + setNum * 131);
      final mixedBucket = _runtimeShuffle(buckets[s], setRng);
      questionsBySet[setNum] = mixedBucket.map((w) {
        final correctLower = w.english.toLowerCase();
        final usedLower = <String>{correctLower};
        final distractors = <String>[];
        int guard = 0;
        while (distractors.length < 3 && guard < 200) {
          guard++;
          final cand = allEnglishMeanings[setRng.nextInt(allEnglishMeanings.length)];
          final candLower = cand.toLowerCase();
          if (!usedLower.contains(candLower)) {
            usedLower.add(candLower);
            distractors.add(cand);
          }
        }
        final rawTexts = _runtimeShuffle([w.english, ...distractors], setRng);
        final options = List<MockOption>.generate(
          rawTexts.length,
          (i) => MockOption(
            numSymbol: i < kMockCircleNums.length ? kMockCircleNums[i] : '(${i + 1})',
            text: rawTexts[i],
          ),
          growable: false,
        );
        final correctIdx = options.indexWhere((o) => o.text.toLowerCase() == correctLower);
        return MockVocabQuestion(
          id: qId++,
          setNumber: setNum,
          chapter: w.chapter,
          korean: w.korean,
          phonetic: w.phonetic.isEmpty ? null : w.phonetic,
          english: w.english,
          instruction: '다음 단어의 알맞은 뜻을 고르십시오.',
          options: options,
          correctIndex: correctIdx >= 0 ? correctIdx : 0,
        );
      }).toList(growable: false);
    }

    return (groups: groups, questionsBySet: questionsBySet);
  }

  static List<MockVocabQuestion> randomizeVocabQuestions(List<MockVocabQuestion> base) {
    final rng = Random();
    final shuffled = _runtimeShuffle(base, rng);
    return shuffled.map((q) {
      final correctText = (q.correctIndex >= 0 && q.correctIndex < q.options.length)
          ? q.options[q.correctIndex].text
          : q.english;
      final texts = _runtimeShuffle(q.options.map((o) => o.text).toList(), rng);
      final newOptions = List<MockOption>.generate(
        texts.length,
        (i) => MockOption(
          numSymbol: i < kMockCircleNums.length ? kMockCircleNums[i] : '(${i + 1})',
          text: texts[i],
        ),
        growable: false,
      );
      final newCorrect = newOptions.indexWhere((o) => o.text == correctText);
      return MockVocabQuestion(
        id: q.id,
        setNumber: q.setNumber,
        chapter: q.chapter,
        korean: q.korean,
        phonetic: q.phonetic,
        english: q.english,
        instruction: q.instruction,
        options: newOptions,
        correctIndex: newCorrect >= 0 ? newCorrect : 0,
      );
    }).toList(growable: false);
  }

  static ({
    List<MockListenPictureSet> sets,
    Map<int, List<MockListenPictureQuestion>> questionsBySet,
  }) buildListenChoosePictureData(EpsVocabDataset epsVocab) {
    const int maxPerSet = 20;
    const int totalSets = 20;
    final seenVisuals = <String>{};
    final seenKoreans = <String>{};
    final allEntries = <({
      int id,
      int chapter,
      String korean,
      String english,
      String? phonetic,
      String category,
      String optionGroup,
      String imageUrl,
      String? localAsset,
      String normVisual,
    })>[];

    for (int ch = 1; ch <= 60; ch++) {
      final chData = epsVocab.chapters[ch];
      if (chData == null) continue;
      for (final item in [...chData.tab1, ...chData.tab2]) {
        final ko = item.korean.trim();
        final imgUrl = (item.imageUrl ?? '').trim();
        final local = (item.localAsset ?? '').trim();
        if (ko.isEmpty || (imgUrl.isEmpty && local.isEmpty)) continue;
        final visualKey = imgUrl.isNotEmpty ? Uri.decodeFull(imgUrl).trim() : local;
        if (seenVisuals.contains(visualKey) || seenKoreans.contains(ko)) continue;
        seenVisuals.add(visualKey);
        seenKoreans.add(ko);
        final rawCat = item.category.trim().isEmpty ? 'General' : item.category.trim();
        final optGrp = _kSmallCategoryGroupMap[rawCat] ?? rawCat;
        allEntries.add((
          id: item.id,
          chapter: ch,
          korean: ko,
          english: (item.meanings['en'] ?? '').trim(),
          phonetic: item.phonetic.trim().isEmpty ? null : item.phonetic.trim(),
          category: rawCat,
          optionGroup: optGrp,
          imageUrl: imgUrl,
          localAsset: local.isEmpty ? null : local,
          normVisual: visualKey,
        ));
      }
    }

    if (allEntries.isEmpty) {
      return (sets: const [], questionsBySet: const {});
    }

    final byExactCategory = <String, List<int>>{};
    final byOptionGroup = <String, List<int>>{};
    for (int i = 0; i < allEntries.length; i++) {
      byExactCategory.putIfAbsent(allEntries[i].category, () => []).add(i);
      byOptionGroup.putIfAbsent(allEntries[i].optionGroup, () => []).add(i);
    }

    final numActiveSets = min(totalSets, (allEntries.length / maxPerSet).ceil());
    final groupKeys = _runtimeShuffle(byOptionGroup.keys.toList(), Random(0x4268a1c3 + 17));
    final shuffledGroups = <List<int>>[];
    for (int i = 0; i < groupKeys.length; i++) {
      shuffledGroups.add(_runtimeShuffle(byOptionGroup[groupKeys[i]]!, Random(0x4268a1c3 + 101 + i * 43)));
    }

    final interleaved = <int>[];
    bool remaining = true;
    int round = 0;
    while (remaining) {
      remaining = false;
      for (final grp in shuffledGroups) {
        if (round < grp.length) {
          interleaved.add(grp[round]);
          remaining = true;
        }
      }
      round++;
    }

    final baseSize = allEntries.length ~/ numActiveSets;
    final rem = allEntries.length % numActiveSets;
    final capacities = List<int>.generate(
      numActiveSets,
      (i) => baseSize + (i < rem ? 1 : 0),
    );
    final buckets = List<List<int>>.generate(numActiveSets, (_) => []);

    int cursor = 0;
    for (final entryIdx in interleaved) {
      for (int attempt = 0; attempt < numActiveSets; attempt++) {
        final idx = (cursor + attempt) % numActiveSets;
        if (buckets[idx].length < capacities[idx]) {
          buckets[idx].add(entryIdx);
          cursor = (idx + 1) % numActiveSets;
          break;
        }
      }
    }

    final sets = <MockListenPictureSet>[];
    final questionsBySet = <int, List<MockListenPictureQuestion>>{};
    int globalQId = 1;
    int runningQ = 1;

    for (int idx = 0; idx < totalSets; idx++) {
      final setNum = idx + 1;
      final bucketIndices = idx < numActiveSets
          ? _runtimeShuffle(buckets[idx], Random(0x4268a1c3 + 2000 + idx * 71))
          : const <int>[];
      final count = bucketIndices.length;
      final startQ = runningQ;
      final endQ = count > 0 ? startQ + count - 1 : startQ + maxPerSet - 1;
      runningQ = endQ + 1;

      if (count == 0) {
        sets.add(MockListenPictureSet(
          id: setNum,
          title: 'Set $setNum',
          subtitle: 'Coming Soon • Future Vocabulary Pictures',
          isComingSoon: true,
          startQ: startQ,
          endQ: endQ,
          questionsCount: 0,
        ));
        questionsBySet[setNum] = const [];
        continue;
      }

      sets.add(MockListenPictureSet(
        id: setNum,
        title: 'Set $setNum',
        subtitle: 'Questions $startQ–$endQ • $count Pictures',
        isComingSoon: false,
        startQ: startQ,
        endQ: endQ,
        questionsCount: count,
      ));

      final setRng = Random(0x9e3779b9 + setNum * 313);
      questionsBySet[setNum] = bucketIndices.map((targetIdx) {
        final target = allEntries[targetIdx];
        final exactPool = byExactCategory[target.category] ?? const [];
        final groupPool = byOptionGroup[target.optionGroup] ?? const [];
        final distractorPool = exactPool.length >= 4
            ? exactPool
            : (groupPool.length >= 4
                ? groupPool
                : List<int>.generate(allEntries.length, (i) => i));

        final candidates = _runtimeShuffle(
          distractorPool
              .where((ci) =>
                  allEntries[ci].normVisual != target.normVisual &&
                  allEntries[ci].korean != target.korean)
              .toList(),
          setRng,
        );

        final usedVisuals = <String>{target.normVisual};
        final usedKoreans = <String>{target.korean};
        final distractors = <int>[];
        for (final ci in candidates) {
          if (distractors.length >= 3) break;
          final c = allEntries[ci];
          if (usedVisuals.contains(c.normVisual) || usedKoreans.contains(c.korean)) {
            continue;
          }
          usedVisuals.add(c.normVisual);
          usedKoreans.add(c.korean);
          distractors.add(ci);
        }

        final rawChoices = _runtimeShuffle([targetIdx, ...distractors], setRng);
        final options = List<MockListenPictureOption>.generate(rawChoices.length, (optIdx) {
          final choice = allEntries[rawChoices[optIdx]];
          return MockListenPictureOption(
            numSymbol: optIdx < kMockCircleNums.length ? kMockCircleNums[optIdx] : '(${optIdx + 1})',
            id: choice.id,
            chapter: choice.chapter,
            korean: choice.korean,
            english: choice.english,
            phonetic: choice.phonetic,
            category: choice.category,
            optionGroup: choice.optionGroup,
            imageUrl: choice.imageUrl,
            localAsset: choice.localAsset,
          );
        }, growable: false);
        final correctIdx = options.indexWhere((o) => o.korean == target.korean);

        return MockListenPictureQuestion(
          id: globalQId++,
          setNumber: setNum,
          chapter: target.chapter,
          korean: target.korean,
          english: target.english,
          phonetic: target.phonetic,
          category: target.category,
          optionGroup: target.optionGroup,
          speechText: target.korean.replaceAll(RegExp(r'[/\\]'), ', '),
          instruction: '다음을 듣고 알맞은 그림을 고르십시오.',
          options: options,
          correctIndex: correctIdx >= 0 ? correctIdx : 0,
        );
      }).toList(growable: false);
    }

    return (sets: sets, questionsBySet: questionsBySet);
  }

  static List<MockListenPictureQuestion> randomizeListenChooseQuestions(
    List<MockListenPictureQuestion> base,
  ) {
    final rng = Random();
    final shuffled = _runtimeShuffle(base, rng);
    return shuffled.map((q) {
      final correctKorean = (q.correctIndex >= 0 && q.correctIndex < q.options.length)
          ? q.options[q.correctIndex].korean
          : q.korean;
      final shuffledOpts = _runtimeShuffle(q.options, rng);
      final renumbered = List<MockListenPictureOption>.generate(
        shuffledOpts.length,
        (i) => shuffledOpts[i].withNum(
          i < kMockCircleNums.length ? kMockCircleNums[i] : '(${i + 1})',
        ),
        growable: false,
      );
      final nextCorrect = renumbered.indexWhere((o) => o.korean == correctKorean);
      return MockListenPictureQuestion(
        id: q.id,
        setNumber: q.setNumber,
        chapter: q.chapter,
        korean: q.korean,
        english: q.english,
        phonetic: q.phonetic,
        category: q.category,
        optionGroup: q.optionGroup,
        speechText: q.speechText,
        instruction: q.instruction,
        options: renumbered,
        correctIndex: nextCorrect >= 0 ? nextCorrect : 0,
      );
    }).toList(growable: false);
  }

  static List<MockQuestionGroup> buildSoundWordGroups(
    List<MockSoundWordRawItem> rawItems,
  ) {
    const int groupSize = 20;
    if (rawItems.isEmpty) return const [];
    final count = (rawItems.length / groupSize).ceil();
    return List<MockQuestionGroup>.generate(count, (idx) {
      final startQ = idx * groupSize + 1;
      final endQ = min((idx + 1) * groupSize, rawItems.length);
      return MockQuestionGroup(
        id: idx + 1,
        title: 'Questions $startQ–$endQ',
        startQ: startQ,
        endQ: endQ,
      );
    }, growable: false);
  }

  static List<int> _assignUniqueRandomTargetIndices(List<MockSoundWordRawItem> items) {
    final rng = Random();
    final n = items.length;
    final result = List<int>.filled(n, -1);
    final usedWords = <String>{};
    final questionOrder = _runtimeShuffle(List<int>.generate(n, (i) => i), rng);
    final optionCandidates = List<List<int>>.generate(
      n,
      (_) => _runtimeShuffle([0, 1, 2, 3], rng),
    );

    int steps = 0;
    const int maxSteps = 8000;

    bool backtrack(int pos) {
      if (pos == n) return true;
      if (++steps > maxSteps) return false;
      final qIdx = questionOrder[pos];
      final item = items[qIdx];
      for (final optIdx in optionCandidates[qIdx]) {
        if (optIdx >= item.words.length) continue;
        final w = item.words[optIdx];
        if (!usedWords.contains(w)) {
          usedWords.add(w);
          result[qIdx] = optIdx;
          if (backtrack(pos + 1)) return true;
          usedWords.remove(w);
          result[qIdx] = -1;
        }
      }
      return false;
    }

    if (backtrack(0)) return result;

    usedWords.clear();
    for (final qIdx in questionOrder) {
      final choices = _runtimeShuffle([0, 1, 2, 3], rng);
      int picked = choices.first;
      for (final optIdx in choices) {
        if (optIdx < items[qIdx].words.length &&
            !usedWords.contains(items[qIdx].words[optIdx])) {
          picked = optIdx;
          break;
        }
      }
      result[qIdx] = picked;
      if (picked < items[qIdx].words.length) {
        usedWords.add(items[qIdx].words[picked]);
      }
    }
    return result;
  }

  static List<MockSoundWordQuestion> generateSoundWordQuestions(
    List<MockSoundWordRawItem> rawItems, {
    MockQuestionGroup? group,
    bool shuffleQuestions = false,
  }) {
    final sourceItems = group == null
        ? rawItems
        : rawItems
            .where((item) => item.id >= group.startQ && item.id <= group.endQ)
            .toList(growable: false);

    final pickedIndices = _assignUniqueRandomTargetIndices(sourceItems);
    final built = List<MockSoundWordQuestion>.generate(sourceItems.length, (idx) {
      final item = sourceItems[idx];
      final picked = (pickedIndices[idx] >= 0 && pickedIndices[idx] < item.words.length)
          ? pickedIndices[idx]
          : 0;
      return MockSoundWordQuestion(
        id: item.id,
        instruction: '들은 것을 고르십시오.',
        word: item.words[picked],
        options: List<MockOption>.generate(
          item.words.length,
          (optIdx) => MockOption(
            numSymbol: optIdx < kMockDigitNums.length ? kMockDigitNums[optIdx] : '${optIdx + 1}',
            text: item.words[optIdx],
          ),
          growable: false,
        ),
        correctIndex: picked,
        audioUrl: item.audioUrl,
      );
    }, growable: false);

    return shuffleQuestions ? shuffleSoundWordList(built) : built;
  }

  static List<MockSoundWordQuestion> shuffleSoundWordList(
    List<MockSoundWordQuestion> list,
  ) {
    return _runtimeShuffle(list);
  }

  static List<MockSoundWordQuestion> restoreSequentialSoundWordList(
    List<MockSoundWordQuestion> list,
  ) {
    final copy = List<MockSoundWordQuestion>.from(list);
    copy.sort((a, b) => a.id.compareTo(b.id));
    return copy;
  }
}
