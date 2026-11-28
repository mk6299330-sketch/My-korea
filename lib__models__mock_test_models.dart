const List<String> kMockCircleNums = ['①', '②', '③', '④'];
const List<String> kMockDigitNums = ['1', '2', '3', '4'];

enum MockTestReviewFilter { all, correct, wrong, skipped }

class MockSectionItemConfig {
  final String id;
  final String title;
  final String koreanSubtitle;
  final String iconUrl;
  final bool isReading;
  final bool isImplemented;

  const MockSectionItemConfig({
    required this.id,
    required this.title,
    required this.koreanSubtitle,
    required this.iconUrl,
    required this.isReading,
    required this.isImplemented,
  });
}

class MockQuestionGroup {
  final int id;
  final String title;
  final int startQ;
  final int endQ;

  const MockQuestionGroup({
    required this.id,
    required this.title,
    required this.startQ,
    required this.endQ,
  });
}

class MockOption {
  final String numSymbol;
  final String text;

  const MockOption({
    required this.numSymbol,
    required this.text,
  });

  factory MockOption.fromJson(Map<String, dynamic> json) {
    return MockOption(
      numSymbol: (json['num'] as String?) ?? '',
      text: (json['text'] as String?) ?? '',
    );
  }

  MockOption withNum(String nextNum) => MockOption(numSymbol: nextNum, text: text);
}

class MockPictureQuestion {
  final int id;
  final String instruction;
  final String imageUrl;
  final List<MockOption> options;
  final int correctIndex;

  const MockPictureQuestion({
    required this.id,
    required this.instruction,
    required this.imageUrl,
    required this.options,
    required this.correctIndex,
  });

  factory MockPictureQuestion.fromJson(Map<String, dynamic> json) {
    final rawOpts = (json['options'] as List<dynamic>?) ?? const [];
    return MockPictureQuestion(
      id: (json['id'] as num?)?.toInt() ?? 0,
      instruction: (json['instruction'] as String?) ?? '',
      imageUrl: (json['imageUrl'] as String?) ?? '',
      options: rawOpts
          .whereType<Map<String, dynamic>>()
          .map(MockOption.fromJson)
          .toList(growable: false),
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
    );
  }
}

class MockFillBlankQuestion {
  final int id;
  final String instruction;
  final String question;
  final List<MockOption> options;
  final int correctIndex;
  final String? explanation;
  final Map<String, String> translations;

  const MockFillBlankQuestion({
    required this.id,
    required this.instruction,
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
    this.translations = const {},
  });

  factory MockFillBlankQuestion.fromJson(Map<String, dynamic> json) {
    final rawOpts = (json['options'] as List<dynamic>?) ?? const [];
    final rawTrans = (json['translations'] as Map<String, dynamic>?) ?? const {};
    return MockFillBlankQuestion(
      id: (json['id'] as num?)?.toInt() ?? 0,
      instruction: (json['instruction'] as String?) ?? '',
      question: (json['question'] as String?) ?? '',
      options: rawOpts
          .whereType<Map<String, dynamic>>()
          .map(MockOption.fromJson)
          .toList(growable: false),
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
      explanation: json['explanation'] as String?,
      translations: rawTrans.map((k, v) => MapEntry(k, (v ?? '').toString())),
    );
  }
}

class MockVocabQuestion {
  final int id;
  final int setNumber;
  final int chapter;
  final String korean;
  final String? phonetic;
  final String english;
  final String instruction;
  final List<MockOption> options;
  final int correctIndex;

  const MockVocabQuestion({
    required this.id,
    required this.setNumber,
    required this.chapter,
    required this.korean,
    this.phonetic,
    required this.english,
    required this.instruction,
    required this.options,
    required this.correctIndex,
  });
}

class MockPairQuestion {
  final int id;
  final int setNumber;
  final int chapter;
  final String korean;
  final String english;
  final String pairWord;
  final String pairEnglish;
  final String instruction;
  final List<MockOption> options;
  final int correctIndex;

  const MockPairQuestion({
    required this.id,
    required this.setNumber,
    required this.chapter,
    required this.korean,
    required this.english,
    required this.pairWord,
    required this.pairEnglish,
    required this.instruction,
    required this.options,
    required this.correctIndex,
  });

  factory MockPairQuestion.fromJson(Map<String, dynamic> json) {
    final rawOpts = (json['options'] as List<dynamic>?) ?? const [];
    return MockPairQuestion(
      id: (json['id'] as num?)?.toInt() ?? 0,
      setNumber: (json['setNumber'] as num?)?.toInt() ?? 1,
      chapter: (json['chapter'] as num?)?.toInt() ?? 1,
      korean: (json['korean'] as String?) ?? '',
      english: (json['english'] as String?) ?? '',
      pairWord: (json['pairWord'] as String?) ?? '',
      pairEnglish: (json['pairEnglish'] as String?) ?? '',
      instruction: (json['instruction'] as String?) ?? '',
      options: rawOpts
          .whereType<Map<String, dynamic>>()
          .map(MockOption.fromJson)
          .toList(growable: false),
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
    );
  }
}

class MockListenPictureOption {
  final String numSymbol;
  final int id;
  final int chapter;
  final String korean;
  final String english;
  final String? phonetic;
  final String category;
  final String optionGroup;
  final String imageUrl;
  final String? localAsset;

  const MockListenPictureOption({
    required this.numSymbol,
    required this.id,
    required this.chapter,
    required this.korean,
    required this.english,
    this.phonetic,
    required this.category,
    required this.optionGroup,
    required this.imageUrl,
    this.localAsset,
  });

  MockListenPictureOption withNum(String nextNum) {
    return MockListenPictureOption(
      numSymbol: nextNum,
      id: id,
      chapter: chapter,
      korean: korean,
      english: english,
      phonetic: phonetic,
      category: category,
      optionGroup: optionGroup,
      imageUrl: imageUrl,
      localAsset: localAsset,
    );
  }
}

class MockListenPictureQuestion {
  final int id;
  final int setNumber;
  final int chapter;
  final String korean;
  final String english;
  final String? phonetic;
  final String category;
  final String optionGroup;
  final String speechText;
  final String instruction;
  final List<MockListenPictureOption> options;
  final int correctIndex;

  const MockListenPictureQuestion({
    required this.id,
    required this.setNumber,
    required this.chapter,
    required this.korean,
    required this.english,
    this.phonetic,
    required this.category,
    required this.optionGroup,
    required this.speechText,
    required this.instruction,
    required this.options,
    required this.correctIndex,
  });
}

class MockListenPictureSet {
  final int id;
  final String title;
  final String subtitle;
  final bool isComingSoon;
  final int startQ;
  final int endQ;
  final int questionsCount;

  const MockListenPictureSet({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.isComingSoon,
    required this.startQ,
    required this.endQ,
    required this.questionsCount,
  });
}

class MockSoundWordRawItem {
  final int id;
  final List<String> words;
  final String? audioUrl;

  const MockSoundWordRawItem({
    required this.id,
    required this.words,
    this.audioUrl,
  });

  factory MockSoundWordRawItem.fromJson(Map<String, dynamic> json) {
    final rawWords = (json['words'] as List<dynamic>?) ?? const [];
    return MockSoundWordRawItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      words: rawWords.map((e) => e.toString()).toList(growable: false),
      audioUrl: json['audioUrl'] as String?,
    );
  }
}

class MockSoundWordQuestion {
  final int id;
  final String instruction;
  final String word;
  final List<MockOption> options;
  final int correctIndex;
  final String? audioUrl;

  const MockSoundWordQuestion({
    required this.id,
    required this.instruction,
    required this.word,
    required this.options,
    required this.correctIndex,
    this.audioUrl,
  });
}

class MockTestReadingDataset {
  final List<MockPictureQuestion> pictureQuestions;
  final List<MockFillBlankQuestion> fillBlankQuestions;
  final Map<String, Map<String, String>> fillBlankOptionTranslations;
  final List<MockPairQuestion> synonymQuestions;
  final List<MockPairQuestion> antonymQuestions;

  const MockTestReadingDataset({
    required this.pictureQuestions,
    required this.fillBlankQuestions,
    required this.fillBlankOptionTranslations,
    required this.synonymQuestions,
    required this.antonymQuestions,
  });

  factory MockTestReadingDataset.fromJson(Map<String, dynamic> json) {
    final picRaw = (json['pictureQuestions'] as List<dynamic>?) ?? const [];
    final blankRaw = (json['fillBlankQuestions'] as List<dynamic>?) ?? const [];
    final blankOptTransRaw =
        (json['fillBlankOptionTranslations'] as Map<String, dynamic>?) ?? const {};
    final synRaw = (json['synonymQuestions'] as List<dynamic>?) ?? const [];
    final antRaw = (json['antonymQuestions'] as List<dynamic>?) ?? const [];

    return MockTestReadingDataset(
      pictureQuestions: picRaw
          .whereType<Map<String, dynamic>>()
          .map(MockPictureQuestion.fromJson)
          .toList(growable: false),
      fillBlankQuestions: blankRaw
          .whereType<Map<String, dynamic>>()
          .map(MockFillBlankQuestion.fromJson)
          .toList(growable: false),
      fillBlankOptionTranslations: blankOptTransRaw.map((k, v) {
        final inner = (v is Map<String, dynamic>) ? v : const <String, dynamic>{};
        return MapEntry(
          k,
          inner.map((ik, iv) => MapEntry(ik, (iv ?? '').toString())),
        );
      }),
      synonymQuestions: synRaw
          .whereType<Map<String, dynamic>>()
          .map(MockPairQuestion.fromJson)
          .toList(growable: false),
      antonymQuestions: antRaw
          .whereType<Map<String, dynamic>>()
          .map(MockPairQuestion.fromJson)
          .toList(growable: false),
    );
  }
}

class MockTestListeningDataset {
  final List<MockSoundWordRawItem> soundWordRawItems;
  final Map<String, Map<String, String>> soundWordTranslations;

  const MockTestListeningDataset({
    required this.soundWordRawItems,
    required this.soundWordTranslations,
  });

  factory MockTestListeningDataset.fromJson(Map<String, dynamic> json) {
    final itemsRaw = (json['soundWordRawItems'] as List<dynamic>?) ?? const [];
    final transRaw =
        (json['soundWordTranslations'] as Map<String, dynamic>?) ?? const {};
    return MockTestListeningDataset(
      soundWordRawItems: itemsRaw
          .whereType<Map<String, dynamic>>()
          .map(MockSoundWordRawItem.fromJson)
          .toList(growable: false),
      soundWordTranslations: transRaw.map((k, v) {
        final inner = (v is Map<String, dynamic>) ? v : const <String, dynamic>{};
        return MapEntry(
          k,
          inner.map((ik, iv) => MapEntry(ik, (iv ?? '').toString())),
        );
      }),
    );
  }
}

class MockTestTranslationsDataset {
  final Map<String, Map<String, String>> instructions;
  final Map<String, Map<String, String>> words;
  final Map<String, String> englishOptionExtrasUr;

  const MockTestTranslationsDataset({
    required this.instructions,
    required this.words,
    required this.englishOptionExtrasUr,
  });

  factory MockTestTranslationsDataset.fromJson(Map<String, dynamic> json) {
    Map<String, Map<String, String>> parseNested(dynamic raw) {
      if (raw is! Map<String, dynamic>) return const {};
      return raw.map((k, v) {
        final inner = (v is Map<String, dynamic>) ? v : const <String, dynamic>{};
        return MapEntry(
          k,
          inner.map((ik, iv) => MapEntry(ik, (iv ?? '').toString())),
        );
      });
    }

    final extrasRaw =
        (json['englishOptionExtrasUr'] as Map<String, dynamic>?) ?? const {};
    return MockTestTranslationsDataset(
      instructions: parseNested(json['instructions']),
      words: parseNested(json['words']),
      englishOptionExtrasUr:
          extrasRaw.map((k, v) => MapEntry(k, (v ?? '').toString())),
    );
  }
}
