import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'core/app_routes.dart';
import 'core/app_themes.dart';
import 'screens/animation_settings_screen.dart';
import 'screens/basic_korean_detail_screen.dart';
import 'screens/basic_korean_screen.dart';
import 'screens/books_library_home_screen.dart';
import 'screens/daily_phrases_screen.dart';
import 'screens/dictionary_screen.dart';
import 'screens/flashcards_screen.dart';
import 'screens/home_screen.dart';
import 'screens/mock_test_screen.dart';
import 'screens/my_words_screen.dart';
import 'screens/numbers_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/vocabulary_practice_screen.dart';
import 'services/mock_test_progress_service.dart';
import 'services/practice_progress_service.dart';
import 'services/saved_words_service.dart';
import 'services/settings_service.dart';
import 'services/tts_service.dart';
import 'widgets/app_launch_screen.dart';
import 'widgets/bottom_nav_bar.dart';
import 'widgets/global_menu_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Graceful release error boundary
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return const Material(
      color: kLightAppBg,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Something went wrong rendering this screen.',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  };

  final settingsService = SettingsService();
  await settingsService.init();
  TtsService.instance.syncAudioPreferences(
    volume: settingsService.state.effectiveTtsVolume,
    pitchMultiplier: settingsService.state.effectiveVoicePitch,
  );
  await SavedWordsService.instance.init();
  await PracticeProgressService.instance.init();
  await MockTestProgressService.instance.init();

  runApp(MyKoreaApp(settingsService: settingsService));
}

class MyKoreaApp extends StatelessWidget {
  final SettingsService settingsService;

  const MyKoreaApp({super.key, required this.settingsService});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settingsService,
      builder: (context, _) {
        TtsService.instance.syncAudioPreferences(
          volume: settingsService.state.effectiveTtsVolume,
          pitchMultiplier: settingsService.state.effectiveVoicePitch,
        );
        final platformBrightness = MediaQuery.platformBrightnessOf(context);
        final activeTheme =
            resolveActiveTheme(settingsService.state.themeId, platformBrightness);

        return MaterialApp(
          title: 'My Korea',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: activeTheme.isDark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: activeTheme.appBgColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: activeTheme.accentSolidColor,
              brightness: activeTheme.isDark ? Brightness.dark : Brightness.light,
            ),
          ),
          home: AppShell(
            settingsService: settingsService,
            activeTheme: activeTheme,
          ),
        );
      },
    );
  }
}

class AppShell extends StatefulWidget {
  final SettingsService settingsService;
  final AppThemeConfig activeTheme;

  const AppShell({
    super.key,
    required this.settingsService,
    required this.activeTheme,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppScreen _currentScreen = AppScreen.home;
  bool _isMenuOpen = false;
  bool _openedFromMenu = false;
  bool _isLibrarySubScreenActive = false;
  bool _isMyWordsDetailActive = false;

  bool _showLaunchOverlay = true;
  bool _isLaunchFading = false;
  bool _isBottomBarHiddenByScroll = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 420), () {
      if (!mounted) return;
      setState(() => _isLaunchFading = true);
      Future<void>.delayed(const Duration(milliseconds: 230), () {
        if (mounted) {
          setState(() => _showLaunchOverlay = false);
        }
      });
    });
  }

  void _navigateTo(AppScreen screen, {bool fromMenu = false}) {
    setState(() {
      _currentScreen = screen;
      _isMenuOpen = false;
      _openedFromMenu = fromMenu;
      _isBottomBarHiddenByScroll = false;
      if (screen != AppScreen.booksLibraryHome) {
        _isLibrarySubScreenActive = false;
      }
      if (screen != AppScreen.myWords) {
        _isMyWordsDetailActive = false;
      }
    });
    widget.settingsService.recordStudyLocation(screen);
  }

  bool _handleBack() {
    if (_isMenuOpen) {
      setState(() {
        _isMenuOpen = false;
        _isBottomBarHiddenByScroll = false;
      });
      return true;
    }

    if (_openedFromMenu && kHamburgerMenuScreens.contains(_currentScreen)) {
      if (_currentScreen == AppScreen.settings) {
        setState(() {
          _openedFromMenu = false;
          _currentScreen = AppScreen.home;
          _isMenuOpen = true;
          _isBottomBarHiddenByScroll = false;
        });
      } else {
        setState(() => _currentScreen = AppScreen.settings);
      }
      return true;
    }

    if (_currentScreen != AppScreen.home) {
      final parent = kScreenParentMap[_currentScreen] ?? AppScreen.home;
      setState(() {
        _currentScreen = parent;
        _isLibrarySubScreenActive = false;
        _isMyWordsDetailActive = false;
        _isBottomBarHiddenByScroll = false;
      });
      return true;
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final showBottomNav = _isMenuOpen ||
        (kMainSectionsWithBottomBar.contains(_currentScreen) &&
            !_isLibrarySubScreenActive &&
            !_isMyWordsDetailActive);

    final isLightIcons = !widget.activeTheme.isLightHeader;
    final hasCustomNestedBack = !_isMenuOpen &&
        (_currentScreen == AppScreen.numbers ||
            _currentScreen == AppScreen.counters ||
            _currentScreen == AppScreen.booksLibraryHome ||
            _currentScreen == AppScreen.dictionary ||
            _currentScreen == AppScreen.myWords ||
            _currentScreen == AppScreen.flashcards ||
            _currentScreen == AppScreen.vocabularyPractice ||
            _currentScreen == AppScreen.mockTest);

    final settingsState = widget.settingsService.state;
    final bottomBarAnimEnabled = settingsState.isAllScreensBottomBarAnimEnabled && !_isMenuOpen;
    final hideBottomBar = bottomBarAnimEnabled && _isBottomBarHiddenByScroll;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isLightIcons ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: !_isMenuOpen && _currentScreen == AppScreen.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !hasCustomNestedBack) {
            _handleBack();
          }
        },
        child: Scaffold(
          backgroundColor: widget.activeTheme.appBgColor,
          body: Stack(
            children: [
              Positioned.fill(
                child: NotificationListener<UserScrollNotification>(
                  onNotification: (notification) {
                    if (!bottomBarAnimEnabled || !showBottomNav) return false;
                    if (notification.direction == ScrollDirection.reverse &&
                        !_isBottomBarHiddenByScroll) {
                      setState(() => _isBottomBarHiddenByScroll = true);
                    } else if (notification.direction == ScrollDirection.forward &&
                        _isBottomBarHiddenByScroll) {
                      setState(() => _isBottomBarHiddenByScroll = false);
                    }
                    return false;
                  },
                  child: AnimatedSwitcher(
                    duration: settingsState.isCenterExpandAnimEnabled
                        ? const Duration(milliseconds: 220)
                        : const Duration(milliseconds: 120),
                    transitionBuilder: (child, anim) {
                      if (settingsState.isCenterExpandAnimEnabled) {
                        return ScaleTransition(
                          scale: Tween<double>(begin: 0.94, end: 1.0).animate(
                            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                          ),
                          child: FadeTransition(opacity: anim, child: child),
                        );
                      }
                      return FadeTransition(opacity: anim, child: child);
                    },
                    child: KeyedSubtree(
                      key: ValueKey<AppScreen>(_currentScreen),
                      child: _buildActiveScreen(),
                    ),
                  ),
                ),
              ),
              if (_isMenuOpen)
                Positioned.fill(
                  child: GlobalMenuOverlay(
                    theme: widget.activeTheme,
                    onSelectScreen: (scr) => _navigateTo(scr, fromMenu: true),
                    onClose: () => setState(() {
                      _isMenuOpen = false;
                      _isBottomBarHiddenByScroll = false;
                    }),
                  ),
                ),
              if (showBottomNav)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.linear,
                    offset: hideBottomBar ? const Offset(0, 1.3) : Offset.zero,
                    child: BottomNavBar(
                      currentScreen: _currentScreen,
                      isMenuOpen: _isMenuOpen,
                      onSelectScreen: (scr) => _navigateTo(scr),
                      onOpenMenu: () => setState(() {
                        _isMenuOpen = true;
                        _isBottomBarHiddenByScroll = false;
                      }),
                    ),
                  ),
                ),
              if (_showLaunchOverlay)
                Positioned.fill(
                  child: AppLaunchScreen(isFadingOut: _isLaunchFading),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveScreen() {
    switch (_currentScreen) {
      case AppScreen.home:
        return HomeScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onNavigate: (scr) => _navigateTo(scr),
          onContinueStudy: () => _navigateTo(widget.settingsService.getResumeTarget()),
        );
      case AppScreen.basicKorean:
        return BasicKoreanScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onNavigate: (scr) => _navigateTo(scr),
          onBack: _handleBack,
        );
      case AppScreen.basicHangul:
      case AppScreen.basicConsonant:
      case AppScreen.basicVowel:
      case AppScreen.basicDoubleConsonant:
      case AppScreen.basicCompoundVowel:
      case AppScreen.basicSyllableBatchim:
        return BasicKoreanDetailScreen(
          screen: _currentScreen,
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onBack: _handleBack,
        );
      case AppScreen.numbers:
        return NumbersScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          initialSection: 'numbers',
          lockedSection: 'numbers',
          onBack: _handleBack,
        );
      case AppScreen.counters:
        return NumbersScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          initialSection: 'counters',
          lockedSection: 'counters',
          onBack: _handleBack,
        );
      case AppScreen.dailyPhrases:
        return DailyPhrasesScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onBack: _handleBack,
          onHome: () => _navigateTo(AppScreen.home),
        );
      case AppScreen.booksLibraryHome:
        return BooksLibraryHomeScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onBackToHome: _handleBack,
          onSubScreenChanged: (active) {
            if (_isLibrarySubScreenActive != active) {
              setState(() => _isLibrarySubScreenActive = active);
            }
          },
        );
      case AppScreen.settings:
      case AppScreen.themes:
      case AppScreen.language:
      case AppScreen.notifications:
      case AppScreen.about:
        return SettingsScreen(
          screen: _currentScreen,
          theme: widget.activeTheme,
          settingsService: widget.settingsService,
          onBack: _handleBack,
          onOpenSubScreen: (scr) => _navigateTo(scr, fromMenu: true),
        );
      case AppScreen.animation:
        return AnimationSettingsScreen(
          theme: widget.activeTheme,
          settingsService: widget.settingsService,
          onBack: _handleBack,
          onHome: () => _navigateTo(AppScreen.home),
        );
      case AppScreen.dictionary:
        return DictionaryScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onBack: _handleBack,
        );
      case AppScreen.myWords:
        return MyWordsScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onExitToHome: _handleBack,
          onOpenDictionary: () => _navigateTo(AppScreen.dictionary),
          onDetailActiveChanged: (active) {
            if (_isMyWordsDetailActive != active) {
              setState(() => _isMyWordsDetailActive = active);
            }
          },
        );
      case AppScreen.flashcards:
        return FlashcardsScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onBack: _handleBack,
          onGoHome: () => _navigateTo(AppScreen.home),
        );
      case AppScreen.vocabularyPractice:
        return VocabularyPracticeScreen(
          theme: widget.activeTheme,
          settings: widget.settingsService.state,
          onExitToHome: _handleBack,
        );
      case AppScreen.mockTest:
        return MockTestScreen(
          theme: widget.activeTheme,
          settingsService: widget.settingsService,
          onBack: _handleBack,
        );
    }
  }
}
