import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/basic_korean_models.dart';
import '../models/books_library_models.dart';
import '../models/daily_phrases_models.dart';
import '../models/dictionary_models.dart';
import '../models/numbers_models.dart';
import '../models/mock_test_models.dart';
import '../models/practice_models.dart';

class DataRepository {
  DataRepository._internal();
  static final DataRepository instance = DataRepository._internal();

  BasicKoreanDataset? _basicKoreanCache;
  KoreanNumbersDataset? _numbersCache;
  List<DailyPhraseCategoryItem>? _dailyPhrasesCache;
  ReadingBooksDataset? _readingBooksCache;
  GrammarDataset? _grammarCache;
  Map<int, List<ConversationDialogue>>? _conversationsCache;
  EpsVocabDataset? _epsVocabCache;
  DictionaryDataset? _dictionaryCache;
  PracticeMetaDataset? _practiceMetaCache;
  MockTestReadingDataset? _mockReadingCache;
  MockTestListeningDataset? _mockListeningCache;
  MockTestTranslationsDataset? _mockTranslationsCache;
  Set<String>? _libraryWordsLowerCache;
  final Map<int, List<PracticeWordItem>> _chapterPracticeCache = {};

  Future<BasicKoreanDataset> loadBasicKorean() async {
    if (_basicKoreanCache != null) return _basicKoreanCache!;
    final raw = await rootBundle.loadString('assets/data/basic_korean.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _basicKoreanCache = BasicKoreanDataset.fromJson(decoded);
    return _basicKoreanCache!;
  }

  Future<KoreanNumbersDataset> loadKoreanNumbers() async {
    if (_numbersCache != null) return _numbersCache!;
    final raw = await rootBundle.loadString('assets/data/korean_numbers.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _numbersCache = KoreanNumbersDataset.fromJson(decoded);
    return _numbersCache!;
  }

  Future<List<DailyPhraseCategoryItem>> loadDailyPhrases() async {
    if (_dailyPhrasesCache != null) return _dailyPhrasesCache!;
    final raw = await rootBundle.loadString('assets/data/daily_phrases.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    _dailyPhrasesCache = decoded
        .whereType<Map<String, dynamic>>()
        .map(DailyPhraseCategoryItem.fromJson)
        .toList(growable: false);
    return _dailyPhrasesCache!;
  }

  Future<ReadingBooksDataset> loadReadingBooks() async {
    if (_readingBooksCache != null) return _readingBooksCache!;
    final raw = await rootBundle.loadString('assets/data/reading_books.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _readingBooksCache = ReadingBooksDataset.fromJson(decoded);
    return _readingBooksCache!;
  }

  Future<GrammarDataset> loadGrammar() async {
    if (_grammarCache != null) return _grammarCache!;
    final raw = await rootBundle.loadString('assets/data/grammar.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _grammarCache = GrammarDataset.fromJson(decoded);
    return _grammarCache!;
  }

  Future<Map<int, List<ConversationDialogue>>> loadConversations() async {
    if (_conversationsCache != null) return _conversationsCache!;
    final raw = await rootBundle.loadString('assets/data/conversations.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final result = <int, List<ConversationDialogue>>{};
    decoded.forEach((k, v) {
      final ch = int.tryParse(k);
      if (ch != null && v is List) {
        result[ch] = v
            .whereType<Map<String, dynamic>>()
            .map(ConversationDialogue.fromJson)
            .toList(growable: false);
      }
    });
    _conversationsCache = result;
    return _conversationsCache!;
  }

  Future<EpsVocabDataset> loadEpsVocab() async {
    if (_epsVocabCache != null) return _epsVocabCache!;
    final raw = await rootBundle.loadString('assets/data/eps_vocab.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _epsVocabCache = EpsVocabDataset.fromJson(decoded);
    return _epsVocabCache!;
  }

  Future<DictionaryDataset> loadDictionary() async {
    if (_dictionaryCache != null) return _dictionaryCache!;
    final raw = await rootBundle.loadString('assets/data/dictionary.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _dictionaryCache = DictionaryDataset.fromJson(decoded);
    return _dictionaryCache!;
  }

  Future<PracticeMetaDataset> loadPracticeMeta() async {
    if (_practiceMetaCache != null) return _practiceMetaCache!;
    final raw = await rootBundle.loadString('assets/data/practice_meta.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _practiceMetaCache = PracticeMetaDataset.fromJson(decoded);
    return _practiceMetaCache!;
  }

  List<PracticeWordItem> getPracticeWordsForChapter(EpsVocabDataset vocab, int chapter) {
    final cached = _chapterPracticeCache[chapter];
    if (cached != null) return cached;

    final chData = vocab.chapters[chapter];
    if (chData == null) return const [];

    final seen = <String>{};
    final items = <PracticeWordItem>[];

    void addAll(List<EpsVocabItem> source) {
      for (final raw in source) {
        final ko = raw.korean.trim();
        if (ko.isEmpty || seen.contains(ko)) continue;
        seen.add(ko);
        items.add(PracticeWordItem.fromEpsVocabItem(raw, chapter));
      }
    }

    addAll(chData.tab1);
    addAll(chData.tab2);

    final frozen = List<PracticeWordItem>.unmodifiable(items);
    _chapterPracticeCache[chapter] = frozen;
    return frozen;
  }

  bool isWordInBooksLibrary(EpsVocabDataset vocab, String word) {
    final clean = word.trim().toLowerCase();
    if (clean.isEmpty) return false;
    if (_libraryWordsLowerCache == null) {
      final set = <String>{};
      for (final ch in vocab.chapters.values) {
        for (final item in ch.tab1) {
          final ko = item.korean.trim().toLowerCase();
          if (ko.isNotEmpty) set.add(ko);
        }
        for (final item in ch.tab2) {
          final ko = item.korean.trim().toLowerCase();
          if (ko.isNotEmpty) set.add(ko);
        }
      }
      _libraryWordsLowerCache = set;
    }
    return _libraryWordsLowerCache!.contains(clean);
  }

  Future<MockTestReadingDataset> loadMockTestReading() async {
    if (_mockReadingCache != null) return _mockReadingCache!;
    final raw = await rootBundle.loadString('assets/data/mock_test_reading.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _mockReadingCache = MockTestReadingDataset.fromJson(decoded);
    return _mockReadingCache!;
  }

  Future<MockTestListeningDataset> loadMockTestListening() async {
    if (_mockListeningCache != null) return _mockListeningCache!;
    final raw = await rootBundle.loadString('assets/data/mock_test_listening.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _mockListeningCache = MockTestListeningDataset.fromJson(decoded);
    return _mockListeningCache!;
  }

  Future<MockTestTranslationsDataset> loadMockTestTranslations() async {
    if (_mockTranslationsCache != null) return _mockTranslationsCache!;
    final raw = await rootBundle.loadString('assets/data/mock_test_translations.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _mockTranslationsCache = MockTestTranslationsDataset.fromJson(decoded);
    return _mockTranslationsCache!;
  }

}
