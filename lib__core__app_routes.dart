enum AppScreen {
  home,
  about,
  booksLibraryHome,
  basicKorean,
  basicHangul,
  basicConsonant,
  basicVowel,
  basicDoubleConsonant,
  basicCompoundVowel,
  basicSyllableBatchim,
  numbers,
  counters,
  dictionary,
  myWords,
  mockTest,
  settings,
  language,
  themes,
  animation,
  notifications,
  flashcards,
  vocabularyPractice,
  dailyPhrases,
}

const Set<AppScreen> kMainBottomNavScreens = {
  AppScreen.booksLibraryHome,
  AppScreen.home,
  AppScreen.myWords,
};

const Set<AppScreen> kMainSectionsWithBottomBar = {
  AppScreen.home,
  AppScreen.booksLibraryHome,
  AppScreen.myWords,
};

const Set<AppScreen> kHamburgerMenuScreens = {
  AppScreen.settings,
  AppScreen.themes,
  AppScreen.animation,
  AppScreen.about,
  AppScreen.language,
  AppScreen.notifications,
};

const Map<AppScreen, AppScreen> kScreenParentMap = {
  AppScreen.booksLibraryHome: AppScreen.home,
  AppScreen.basicKorean: AppScreen.home,
  AppScreen.basicHangul: AppScreen.basicKorean,
  AppScreen.basicConsonant: AppScreen.basicKorean,
  AppScreen.basicVowel: AppScreen.basicKorean,
  AppScreen.basicDoubleConsonant: AppScreen.basicKorean,
  AppScreen.basicCompoundVowel: AppScreen.basicKorean,
  AppScreen.basicSyllableBatchim: AppScreen.basicKorean,
  AppScreen.numbers: AppScreen.home,
  AppScreen.counters: AppScreen.home,
  AppScreen.dictionary: AppScreen.home,
  AppScreen.dailyPhrases: AppScreen.home,
  AppScreen.vocabularyPractice: AppScreen.home,
  AppScreen.flashcards: AppScreen.home,
  AppScreen.mockTest: AppScreen.home,
  AppScreen.myWords: AppScreen.home,
  AppScreen.settings: AppScreen.home,
  AppScreen.themes: AppScreen.settings,
  AppScreen.animation: AppScreen.settings,
  AppScreen.about: AppScreen.settings,
  AppScreen.language: AppScreen.settings,
  AppScreen.notifications: AppScreen.settings,
};

AppScreen? screenFromStorageKey(String? key) {
  if (key == null || key.isEmpty) return null;
  for (final value in AppScreen.values) {
    if (value.name == key) return value;
  }
  return null;
}
