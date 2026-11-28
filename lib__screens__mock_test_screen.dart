import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/mock_test_models.dart';
import '../services/audio_player_service.dart';
import '../services/data_repository.dart';
import '../services/mock_test_engine.dart';
import '../services/mock_test_progress_service.dart';
import '../services/settings_service.dart';
import '../widgets/mock_test_quiz_widgets.dart';
import '../widgets/themed_header.dart';

const String _kMainReadingsIconUrl =
    "https://rvyclvcttmywjconzxeh.supabase.co/storage/v1/object/public/mk6299330@gmail.com's%20Org/Icons/Mock%20test%20main/1.png";
const String _kMainListeningIconUrl =
    "https://rvyclvcttmywjconzxeh.supabase.co/storage/v1/object/public/mk6299330@gmail.com's%20Org/Icons/Mock%20test%20main/2.png";

enum _MockView {
  main,
  readingMenu,
  listeningMenu,
  sectionDetail,
  pictureSets,
  pictureQuiz,
  emptySet,
  fillBlanksSets,
  fillBlanksQuiz,
  vocabSets,
  vocabQuiz,
  synonymsSets,
  antonymsSets,
  pairQuiz,
  listenChooseSets,
  listenChooseEmpty,
  listenChooseQuiz,
  soundWordSets,
  soundWordQuiz,
  passageListeningSets,
}

class MockTestScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final SettingsService settingsService;
  final VoidCallback onBack;

  const MockTestScreen({
    super.key,
    required this.theme,
    required this.settingsService,
    required this.onBack,
  });

  @override
  State<MockTestScreen> createState() => _MockTestScreenState();
}

class _MockTestScreenState extends State<MockTestScreen> {
  final DataRepository _repo = DataRepository.instance;

  bool _loading = true;
  String? _loadError;

  late MockTestReadingDataset _readingData;
  late MockTestListeningDataset _listeningData;
  late MockTestTranslationResolver _resolver;

  List<MockQuestionGroup> _vocabGroups = const [];
  Map<int, List<MockVocabQuestion>> _vocabSetsMap = const {};
  List<MockQuestionGroup> _synonymGroups = const [];
  List<MockQuestionGroup> _antonymGroups = const [];
  List<MockListenPictureSet> _listenChooseSets = const [];
  Map<int, List<MockListenPictureQuestion>> _listenChooseSetsMap = const {};
  List<MockQuestionGroup> _soundWordGroups = const [];

  _MockView _view = _MockView.main;
  MockSectionItemConfig? _selectedSection;
  MockQuestionGroup? _selectedGroup;

  // Shared quiz session state
  int _currentIndex = 0;
  final Map<int, int> _answers = {};
  bool _isCompleted = false;
  bool _isReviewOpen = false;
  MockTestReviewFilter _reviewFilter = MockTestReviewFilter.all;

  // Global translation / subtitles preferences for Mock Test
  late bool _isTranslationOn;
  late String _transLang;
  late bool _isSubtitlesOn;

  // Per-quiz question pools & toggles
  List<MockPictureQuestion> _pictureQuestions = const [];

  List<MockFillBlankQuestion> _blankQuestions = const [];
  bool _blankShuffled = false;

  List<MockVocabQuestion> _vocabQuestions = const [];
  bool _vocabShuffled = true;

  bool _pairIsSynonym = true;
  List<MockPairQuestion> _pairQuestions = const [];
  bool _pairShuffled = true;

  MockListenPictureSet? _selectedListenSet;
  List<MockListenPictureQuestion> _listenQuestions = const [];
  bool _listenShuffled = false;
  bool _listenPracticeMode = true;
  double _listenSpeed = 0.95;

  List<MockSoundWordQuestion> _soundWordQuestions = const [];
  bool _soundWordShuffled = false;
  bool _soundWordPracticeMode = true;
  double _soundWordSpeed = 1.0;
  double _soundWordVolume = 1.0;
  bool _soundWordMuted = false;

  int _audioVisitNonce = 0;

  @override
  void initState() {
    super.initState();
    final st = widget.settingsService.state;
    _transLang = st.language == 'ko' ? 'en' : st.language;
    _isTranslationOn = _transLang != 'en';
    _isSubtitlesOn = st.isSubtitlesEnabled;
    _loadAllData();
  }

  @override
  void dispose() {
    unawaited(AudioPlayerService.instance.stop());
    super.dispose();
  }

  Future<void> _loadAllData() async {
    try {
      final reading = await _repo.loadMockTestReading();
      final listening = await _repo.loadMockTestListening();
      final translations = await _repo.loadMockTestTranslations();
      final epsVocab = await _repo.loadEpsVocab();
      final dictionary = await _repo.loadDictionary();

      final resolver = MockTestTranslationResolver(
        translations: translations,
        reading: reading,
        listening: listening,
        dictionaryEntries: dictionary.entries,
        epsVocabItems: epsVocab.items,
      );

      final vocabBuilt = MockTestEngine.buildMockVocabSets(epsVocab.items);
      final synGroups = MockTestEngine.buildPairGroups(reading.synonymQuestions);
      final antGroups = MockTestEngine.buildPairGroups(reading.antonymQuestions);
      final lcBuilt = MockTestEngine.buildListenChoosePictureData(epsVocab.items);
      final swGroups =
          MockTestEngine.buildSoundWordGroups(listening.soundWordRawItems);

      if (!mounted) return;
      setState(() {
        _readingData = reading;
        _listeningData = listening;
        _resolver = resolver;
        _vocabGroups = vocabBuilt.groups;
        _vocabSetsMap = vocabBuilt.sets;
        _synonymGroups = synGroups;
        _antonymGroups = antGroups;
        _listenChooseSets = lcBuilt.sets;
        _listenChooseSetsMap = lcBuilt.questionsBySet;
        _soundWordGroups = swGroups;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  void _stopAudio() {
    _audioVisitNonce += 1;
    unawaited(AudioPlayerService.instance.stop());
  }

  void _resetSessionState() {
    _currentIndex = 0;
    _answers.clear();
    _isCompleted = false;
    _isReviewOpen = false;
    _reviewFilter = MockTestReviewFilter.all;
  }

  void _handleBack() {
    _stopAudio();
    if (_isReviewOpen) {
      setState(() => _isReviewOpen = false);
      return;
    }

    switch (_view) {
      case _MockView.main:
        widget.onBack();
        break;
      case _MockView.readingMenu:
      case _MockView.listeningMenu:
        setState(() => _view = _MockView.main);
        break;
      case _MockView.sectionDetail:
        final isReading = _selectedSection?.isReading ?? true;
        setState(() =>
            _view = isReading ? _MockView.readingMenu : _MockView.listeningMenu);
        break;
      case _MockView.pictureSets:
      case _MockView.fillBlanksSets:
      case _MockView.vocabSets:
      case _MockView.synonymsSets:
      case _MockView.antonymsSets:
        setState(() => _view = _MockView.readingMenu);
        break;
      case _MockView.listenChooseSets:
      case _MockView.soundWordSets:
      case _MockView.passageListeningSets:
        setState(() => _view = _MockView.listeningMenu);
        break;
      case _MockView.pictureQuiz:
      case _MockView.emptySet:
        setState(() {
          _resetSessionState();
          _view = _MockView.pictureSets;
        });
        break;
      case _MockView.fillBlanksQuiz:
        setState(() {
          _resetSessionState();
          _view = _MockView.fillBlanksSets;
        });
        break;
      case _MockView.vocabQuiz:
        setState(() {
          _resetSessionState();
          _view = _MockView.vocabSets;
        });
        break;
      case _MockView.pairQuiz:
        setState(() {
          _resetSessionState();
          _view = _pairIsSynonym
              ? _MockView.synonymsSets
              : _MockView.antonymsSets;
        });
        break;
      case _MockView.listenChooseQuiz:
      case _MockView.listenChooseEmpty:
        setState(() {
          _resetSessionState();
          _view = _MockView.listenChooseSets;
        });
        break;
      case _MockView.soundWordQuiz:
        setState(() {
          _resetSessionState();
          _view = _MockView.soundWordSets;
        });
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // SECTION LAUNCHERS
  // ---------------------------------------------------------------------------

  void _openPictureGroup(MockQuestionGroup group) {
    final matching = _readingData.pictureQuestions
        .where((q) => q.id >= group.startQ && q.id <= group.endQ)
        .toList();
    setState(() {
      _selectedGroup = group;
      _resetSessionState();
      if (matching.isEmpty) {
        _pictureQuestions = const [];
        _view = _MockView.emptySet;
      } else {
        _pictureQuestions = MockTestEngine.randomizePictureQuestions(matching);
        _view = _MockView.pictureQuiz;
      }
    });
  }

  void _openBlankGroup(MockQuestionGroup group) {
    final matching = _readingData.fillBlankQuestions
        .where((q) => q.id >= group.startQ && q.id <= group.endQ)
        .toList();
    setState(() {
      _selectedGroup = group;
      _resetSessionState();
      _blankQuestions = _blankShuffled
          ? MockTestEngine.randomizeBlankQuestions(matching)
          : MockTestEngine.sequentialBlankQuestions(matching);
      _view = _MockView.fillBlanksQuiz;
    });
  }

  void _openVocabGroup(MockQuestionGroup group) {
    final base = _vocabSetsMap[group.id] ?? const <MockVocabQuestion>[];
    setState(() {
      _selectedGroup = group;
      _resetSessionState();
      _vocabQuestions = _vocabShuffled
          ? MockTestEngine.randomizeVocabQuestions(base)
          : List<MockVocabQuestion>.from(base);
      _view = _MockView.vocabQuiz;
    });
  }

  void _openPairGroup(MockQuestionGroup group, {required bool isSynonym}) {
    final pool = isSynonym
        ? _readingData.synonymQuestions
        : _readingData.antonymQuestions;
    final matching =
        pool.where((q) => q.id >= group.startQ && q.id <= group.endQ).toList();
    setState(() {
      _pairIsSynonym = isSynonym;
      _selectedGroup = group;
      _resetSessionState();
      _pairQuestions = _pairShuffled
          ? MockTestEngine.randomizePairQuestions(matching)
          : List<MockPairQuestion>.from(matching);
      _view = _MockView.pairQuiz;
    });
  }

  void _openListenChooseSet(MockListenPictureSet setInfo) {
    _stopAudio();
    final qs = _listenChooseSetsMap[setInfo.id] ?? const [];
    if (setInfo.isComingSoon || qs.isEmpty) {
      setState(() {
        _selectedListenSet = setInfo;
        _listenQuestions = const [];
        _resetSessionState();
        _view = _MockView.listenChooseEmpty;
      });
      return;
    }
    setState(() {
      _selectedListenSet = setInfo;
      _resetSessionState();
      _listenQuestions = _listenShuffled
          ? MockTestEngine.randomizeListenChooseQuestions(qs)
          : List<MockListenPictureQuestion>.from(qs);
      _view = _MockView.listenChooseQuiz;
    });
    _scheduleListenChooseAutoPlay();
  }

  void _openSoundWordGroup(MockQuestionGroup group) {
    _stopAudio();
    final generated = MockTestEngine.generateSoundWordQuestions(
      _listeningData.soundWordRawItems,
      group: group,
    );
    setState(() {
      _selectedGroup = group;
      _resetSessionState();
      _soundWordQuestions = _soundWordShuffled
          ? MockTestEngine.shuffleSoundWordList(generated)
          : generated;
      _view = _MockView.soundWordQuiz;
    });
    _scheduleSoundWordAutoPlay();
  }

  void _scheduleListenChooseAutoPlay() {
    final visit = ++_audioVisitNonce;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || visit != _audioVisitNonce) return;
      if (_view != _MockView.listenChooseQuiz ||
          _isCompleted ||
          _isReviewOpen ||
          _listenQuestions.isEmpty) {
        return;
      }
      final q = _listenQuestions[_currentIndex];
      final text = q.speechText.isNotEmpty ? q.speechText : q.korean;
      unawaited(AudioPlayerService.instance.playLine(
        key: 'lc_${q.id}',
        koreanText: text,
        speechSpeed: _listenSpeed,
        voicePitch: widget.settingsService.state.voicePitch,
        forceReplay: true,
      ));
    });
  }

  void _scheduleSoundWordAutoPlay() {
    final visit = ++_audioVisitNonce;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || visit != _audioVisitNonce) return;
      if (_view != _MockView.soundWordQuiz ||
          _isCompleted ||
          _isReviewOpen ||
          _soundWordQuestions.isEmpty) {
        return;
      }
      final q = _soundWordQuestions[_currentIndex];
      unawaited(AudioPlayerService.instance.playLine(
        key: 'sw_${q.id}',
        koreanText: q.word,
        audioUrl: q.audioUrl,
        speechSpeed: _soundWordSpeed,
        voicePitch: widget.settingsService.state.voicePitch,
        volume: _soundWordVolume,
        muted: _soundWordMuted,
        forceReplay: true,
      ));
    });
  }

  Future<bool> _confirmRestartIfNeeded(String actionTitle, String message) async {
    if (_answers.isEmpty || _isCompleted) return true;
    final isDark = widget.theme.isDark;
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          actionTitle,
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Restart',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return res == true;
  }

  String _headerTitle() {
    switch (_view) {
      case _MockView.main:
        return 'EPS-TOPIK Mock Test';
      case _MockView.readingMenu:
        return 'Readings (읽기)';
      case _MockView.listeningMenu:
        return 'Listening (듣기)';
      case _MockView.sectionDetail:
        return _selectedSection?.title ?? 'Mock Test Section';
      case _MockView.pictureSets:
        return 'Picture Quiz';
      case _MockView.pictureQuiz:
      case _MockView.emptySet:
        return _isReviewOpen
            ? 'Test Review'
            : (_selectedGroup?.title ?? 'Picture Quiz');
      case _MockView.fillBlanksSets:
        return 'Fill in the Blanks';
      case _MockView.fillBlanksQuiz:
        return _isReviewOpen
            ? 'Test Review'
            : (_selectedGroup?.title ?? 'Fill in the Blanks');
      case _MockView.vocabSets:
        return 'Vocabulary';
      case _MockView.vocabQuiz:
        return _isReviewOpen
            ? 'Test Review'
            : (_selectedGroup?.title ?? 'Vocabulary');
      case _MockView.synonymsSets:
        return 'Similar Meanings (비슷한 말)';
      case _MockView.antonymsSets:
        return 'Opposite Meanings (반대말)';
      case _MockView.pairQuiz:
        if (_isReviewOpen) return 'Test Review';
        return _selectedGroup?.title ??
            (_pairIsSynonym ? 'Synonyms' : 'Antonyms');
      case _MockView.listenChooseSets:
        return 'Listen & Choose Picture';
      case _MockView.listenChooseEmpty:
      case _MockView.listenChooseQuiz:
        return _isReviewOpen
            ? 'Test Review'
            : (_selectedListenSet?.title ?? 'Listen & Choose');
      case _MockView.soundWordSets:
        return 'Word Listening';
      case _MockView.soundWordQuiz:
        return _isReviewOpen
            ? 'Test Review'
            : (_selectedGroup?.title ?? 'Word Listening');
      case _MockView.passageListeningSets:
        return 'Passage Listening';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: theme.appBgColor,
        body: Column(
          children: [
            ThemedHeader(
              title: _headerTitle(),
              theme: theme,
              onBack: _handleBack,
            ),
            Expanded(
              child: Transform.translate(
                offset: const Offset(0, -18),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.appBgColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(26),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(26),
                    ),
                    child: _buildBody(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: widget.theme.accentSolidColor),
            const SizedBox(height: 12),
            Text(
              'Loading Mock Test Bank...',
              style: TextStyle(
                color: widget.theme.isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF64748B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Unable to load Mock Test data: $_loadError',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: widget.theme.isDark ? Colors.white : const Color(0xFF0F172A),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    switch (_view) {
      case _MockView.main:
        return _buildMainHub();
      case _MockView.readingMenu:
        return _buildSectionGrid(kMockReadingSections, isReading: true);
      case _MockView.listeningMenu:
        return _buildSectionGrid(kMockListeningSections, isReading: false);
      case _MockView.sectionDetail:
        return _buildComingSoonSectionDetail();
      case _MockView.pictureSets:
        return _buildSetList(
          sectionId: 'picture_quiz',
          groups: kMockPictureQuizGroups,
          accent: const Color(0xFF059669),
          icon: Icons.photo_camera_rounded,
          subtitleBuilder: (g) {
            final count = _readingData.pictureQuestions
                .where((q) => q.id >= g.startQ && q.id <= g.endQ)
                .length;
            return count > 0 ? '$count Questions' : 'Coming Soon';
          },
          onTapGroup: _openPictureGroup,
        );
      case _MockView.emptySet:
        return _buildEmptyStateCard(
          title: _selectedGroup?.title ?? 'Question Set',
          message: 'No questions added in this set yet.',
          primaryLabel: 'Try Questions 1–20',
          onPrimary: () => _openPictureGroup(kMockPictureQuizGroups.first),
          backLabel: 'Back to Picture Quiz',
          onBackTap: () => setState(() => _view = _MockView.pictureSets),
        );
      case _MockView.pictureQuiz:
        return _buildPictureQuizView();
      case _MockView.fillBlanksSets:
        return _buildSetList(
          sectionId: 'fill_blanks',
          groups: kMockPictureQuizGroups,
          accent: const Color(0xFF4F46E5),
          icon: Icons.edit_note_rounded,
          subtitleBuilder: (_) => '20 Questions',
          onTapGroup: _openBlankGroup,
        );
      case _MockView.fillBlanksQuiz:
        return _buildFillBlanksQuizView();
      case _MockView.vocabSets:
        return _buildSetList(
          sectionId: 'mock_vocab',
          groups: _vocabGroups,
          accent: const Color(0xFF0284C7),
          icon: Icons.menu_book_rounded,
          subtitleBuilder: (g) =>
              '${_vocabSetsMap[g.id]?.length ?? 40} Questions',
          onTapGroup: _openVocabGroup,
        );
      case _MockView.vocabQuiz:
        return _buildVocabQuizView();
      case _MockView.synonymsSets:
        return _buildSetList(
          sectionId: 'synonyms',
          groups: _synonymGroups,
          accent: const Color(0xFF7C3AED),
          icon: Icons.sync_alt_rounded,
          subtitleBuilder: (_) => '20 Questions',
          onTapGroup: (g) => _openPairGroup(g, isSynonym: true),
        );
      case _MockView.antonymsSets:
        return _buildSetList(
          sectionId: 'antonyms',
          groups: _antonymGroups,
          accent: const Color(0xFFD97706),
          icon: Icons.compare_arrows_rounded,
          subtitleBuilder: (_) => '20 Questions',
          onTapGroup: (g) => _openPairGroup(g, isSynonym: false),
        );
      case _MockView.pairQuiz:
        return _buildPairQuizView();
      case _MockView.listenChooseSets:
        return _buildListenChooseSetList();
      case _MockView.listenChooseEmpty:
        return _buildEmptyStateCard(
          title: _selectedListenSet?.title ?? 'Coming Soon',
          message: 'No picture items are assigned to this listening set yet.',
          primaryLabel: 'Try Set 1',
          onPrimary: () {
            if (_listenChooseSets.isNotEmpty) {
              _openListenChooseSet(_listenChooseSets.first);
            }
          },
          backLabel: 'Back to Sets',
          onBackTap: () => setState(() => _view = _MockView.listenChooseSets),
        );
      case _MockView.listenChooseQuiz:
        return _buildListenChooseQuizView();
      case _MockView.soundWordSets:
        return _buildSetList(
          sectionId: 'sound_word',
          groups: _soundWordGroups,
          accent: const Color(0xFF059669),
          icon: Icons.graphic_eq_rounded,
          subtitleBuilder: (_) => '20 Listening Items',
          onTapGroup: _openSoundWordGroup,
        );
      case _MockView.soundWordQuiz:
        return _buildSoundWordQuizView();
      case _MockView.passageListeningSets:
        return _buildEmptyStateCard(
          title: 'Passage Listening',
          message:
              'Full EPS-TOPIK Passage Listening dialogues will be available soon. Try Word Listening or Listen & Choose Picture meanwhile!',
          primaryLabel: 'Open Word Listening',
          onPrimary: () => setState(() => _view = _MockView.soundWordSets),
          backLabel: 'Back to Listening',
          onBackTap: () => setState(() => _view = _MockView.listeningMenu),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // VIEW 1: MAIN HUB (READINGS & LISTENING)
  // ---------------------------------------------------------------------------

  Widget _buildMainHub() {
    final isDark = widget.theme.isDark;
    final sub = widget.settingsService.state.isSubtitlesEnabled;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    Widget buildMainCard({
      required String title,
      required String korean,
      required String desc,
      required String iconUrl,
      required IconData fallbackIcon,
      required Color accent,
      required VoidCallback onTap,
    }) {
      return Material(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: accent.withValues(alpha: 0.25)),
                  ),
                  child: MockSafeImage(
                    imageUrl: iconUrl,
                    fallbackIcon: fallbackIcon,
                    fallbackColor: accent,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (sub) ...[
                        const SizedBox(height: 2),
                        Text(
                          korean,
                          style: TextStyle(
                            color: accent,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        desc,
                        style: TextStyle(
                          color: muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: accent, size: 26),
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
      children: [
        buildMainCard(
          title: 'Readings',
          korean: '읽기',
          desc: 'Picture Quiz, Fill in the Blanks, Vocabulary, Synonyms & Antonyms',
          iconUrl: _kMainReadingsIconUrl,
          fallbackIcon: Icons.menu_book_rounded,
          accent: const Color(0xFF2563EB),
          onTap: () => setState(() => _view = _MockView.readingMenu),
        ),
        const SizedBox(height: 14),
        buildMainCard(
          title: 'Listening',
          korean: '듣기',
          desc: 'Listen & Choose Picture, Word Listening & Audio Practice',
          iconUrl: _kMainListeningIconUrl,
          fallbackIcon: Icons.headphones_rounded,
          accent: const Color(0xFF059669),
          onTap: () => setState(() => _view = _MockView.listeningMenu),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW 2: READING & LISTENING SECTION GRIDS
  // ---------------------------------------------------------------------------

  Widget _buildSectionGrid(
    List<MockSectionItemConfig> items, {
    required bool isReading,
  }) {
    final isDark = widget.theme.isDark;
    final showKo = widget.settingsService.state.isSubtitlesEnabled;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final accent = isReading ? const Color(0xFF2563EB) : const Color(0xFF059669);

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 40),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.12,
      ),
      itemCount: items.length,
      itemBuilder: (context, idx) {
        final item = items[idx];
        return Material(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _handleSectionTap(item),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: item.isImplemented
                      ? border
                      : border.withValues(alpha: 0.6),
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 52,
                          height: 52,
                          child: MockSafeImage(
                            imageUrl: item.iconUrl,
                            fallbackIcon: isReading
                                ? Icons.quiz_rounded
                                : Icons.volume_up_rounded,
                            fallbackColor: accent,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        if (showKo && item.koreanSubtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.koreanSubtitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!item.isImplemented)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Soon',
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleSectionTap(MockSectionItemConfig item) {
    setState(() {
      _selectedSection = item;
      _resetSessionState();
      switch (item.id) {
        case 'picture_quiz':
          _view = _MockView.pictureSets;
          break;
        case 'fill_blanks':
          _view = _MockView.fillBlanksSets;
          break;
        case 'vocab':
          _view = _MockView.vocabSets;
          break;
        case 'synonyms':
          _view = _MockView.synonymsSets;
          break;
        case 'antonyms':
          _view = _MockView.antonymsSets;
          break;
        case 'listen_choose_picture':
          _view = _MockView.listenChooseSets;
          break;
        case 'sound_word':
          _view = _MockView.soundWordSets;
          break;
        case 'passage_listening':
          _view = _MockView.passageListeningSets;
          break;
        default:
          _view = _MockView.sectionDetail;
          break;
      }
    });
  }

  Widget _buildComingSoonSectionDetail() {
    final sec = _selectedSection;
    final isReading = sec?.isReading ?? true;
    return _buildEmptyStateCard(
      title: sec?.title ?? 'Section',
      message:
          'Questions for "${sec?.title ?? 'this section'}" are being curated. Practice Picture Quiz or Listen & Choose meanwhile!',
      primaryLabel: isReading ? 'Open Picture Quiz' : 'Listen & Choose Picture',
      onPrimary: () => setState(() {
        _view =
            isReading ? _MockView.pictureSets : _MockView.listenChooseSets;
      }),
      backLabel: isReading ? 'Back to Readings' : 'Back to Listening',
      onBackTap: () => setState(() {
        _view = isReading ? _MockView.readingMenu : _MockView.listeningMenu;
      }),
    );
  }

  Widget _buildEmptyStateCard({
    required String title,
    required String message,
    required String primaryLabel,
    required VoidCallback onPrimary,
    required String backLabel,
    required VoidCallback onBackTap,
  }) {
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: const Color(0xFF059669).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF059669),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: muted,
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onPrimary,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    primaryLabel,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onBackTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: titleColor,
                    side: BorderSide(color: border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    backLabel,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED QUESTION SET LISTS
  // ---------------------------------------------------------------------------

  Widget _buildSetList({
    required String sectionId,
    required List<MockQuestionGroup> groups,
    required Color accent,
    required IconData icon,
    required String Function(MockQuestionGroup) subtitleBuilder,
    required ValueChanged<MockQuestionGroup> onTapGroup,
  }) {
    final isDark = widget.theme.isDark;
    return ListenableBuilder(
      listenable: MockTestProgressService.instance,
      builder: (context, _) {
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 42),
          itemCount: groups.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, idx) {
            final g = groups[idx];
            final prog = MockTestProgressService.instance.getProgress(sectionId, g.id);
            return MockQuestionSetCard(
              title: g.title,
              subtitle: subtitleBuilder(g),
              icon: icon,
              accentColor: accent,
              progress: prog,
              isDark: isDark,
              onTap: () => onTapGroup(g),
            );
          },
        );
      },
    );
  }

  Widget _buildListenChooseSetList() {
    final isDark = widget.theme.isDark;
    return ListenableBuilder(
      listenable: MockTestProgressService.instance,
      builder: (context, _) {
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 42),
          itemCount: _listenChooseSets.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, idx) {
            final s = _listenChooseSets[idx];
            final prog = MockTestProgressService.instance
                .getProgress('listen_choose_picture', s.id);
            return MockQuestionSetCard(
              title: s.title,
              subtitle: s.isComingSoon
                  ? 'Coming Soon'
                  : '${s.questionsCount} Audio Picture Questions',
              icon: s.isComingSoon
                  ? Icons.hourglass_empty_rounded
                  : Icons.headphones_rounded,
              accentColor: s.isComingSoon
                  ? const Color(0xFF64748B)
                  : const Color(0xFF059669),
              progress: prog,
              isDark: isDark,
              onTap: () => _openListenChooseSet(s),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED HELPERS FOR SCORE & RESULT WRAPPERS
  // ---------------------------------------------------------------------------

  ({int correct, int wrong, int skipped, int percent}) _computeScores(
    int total,
    int? Function(int idx) correctIndexAt,
  ) {
    int correct = 0;
    int wrong = 0;
    int skipped = 0;
    for (int i = 0; i < total; i++) {
      final ans = _answers[i];
      if (ans == null) {
        skipped++;
      } else if (correctIndexAt(i) == ans) {
        correct++;
      } else {
        wrong++;
      }
    }
    final pct = total > 0 ? ((correct / total) * 100).round() : 0;
    return (correct: correct, wrong: wrong, skipped: skipped, percent: pct);
  }

  void _finishQuiz({
    required String sectionId,
    required int setId,
    required int total,
    required int? Function(int idx) correctIndexAt,
  }) {
    _stopAudio();
    final stats = _computeScores(total, correctIndexAt);
    MockTestProgressService.instance.recordResult(
      sectionId: sectionId,
      setId: setId,
      correct: stats.correct,
      total: total,
    );
    setState(() {
      _isCompleted = true;
      _isReviewOpen = false;
    });
  }

  void _openTranslationSettings() {
    showMockTranslationSheet(
      context: context,
      isDark: widget.theme.isDark,
      isTranslationOn: _isTranslationOn,
      selectedLang: _transLang,
      onToggleTranslation: () {
        setState(() => _isTranslationOn = !_isTranslationOn);
      },
      onSelectLang: (code) {
        setState(() {
          _transLang = code;
          _isTranslationOn = true;
        });
        unawaited(widget.settingsService.setLanguage(code));
      },
    );
  }

  // ---------------------------------------------------------------------------
  // QUIZ 1: PICTURE QUIZ (READING)
  // ---------------------------------------------------------------------------

  Widget _buildPictureQuizView() {
    if (_pictureQuestions.isEmpty) {
      return const SizedBox.shrink();
    }
    final stats = _computeScores(
      _pictureQuestions.length,
      (i) => _pictureQuestions[i].correctIndex,
    );

    if (_isReviewOpen) {
      return _buildTextReviewList<MockPictureQuestion>(
        questions: _pictureQuestions,
        setTitle: _selectedGroup?.title ?? 'Picture Quiz',
        stats: stats,
        accent: const Color(0xFF059669),
        backSectionLabel: 'Back to Picture Quiz',
        onBackSection: () => setState(() => _view = _MockView.pictureSets),
        itemBuilder: (q, qIdx, userAns, isCorrect, isWrong, isSkipped) {
          return _buildStandardReviewCard(
            index: qIdx,
            instruction: q.instruction,
            imageUrl: q.imageUrl,
            options: q.options,
            correctIndex: q.correctIndex,
            userAns: userAns,
            isCorrect: isCorrect,
            isWrong: isWrong,
            isSkipped: isSkipped,
            accent: const Color(0xFF059669),
            optionTransLookup: (opt) =>
                _resolver.wordTranslation(opt.text, lang: _transLang),
          );
        },
      );
    }

    if (_isCompleted) {
      return MockResultSummaryView(
        setTitle: _selectedGroup?.title ?? 'Picture Quiz',
        correctCount: stats.correct,
        wrongCount: stats.wrong,
        skippedCount: stats.skipped,
        totalQuestions: _pictureQuestions.length,
        scorePercent: stats.percent,
        accentColor: const Color(0xFF059669),
        isDark: widget.theme.isDark,
        backSectionLabel: 'Back to Picture Quiz',
        onOpenReview: (f) => setState(() {
          _reviewFilter = f;
          _isReviewOpen = true;
        }),
        onRetake: () {
          if (_selectedGroup != null) _openPictureGroup(_selectedGroup!);
        },
        onNextTest: () {
          final nextIdx = kMockPictureQuizGroups
                  .indexWhere((g) => g.id == _selectedGroup?.id) +
              1;
          final target = nextIdx < kMockPictureQuizGroups.length
              ? kMockPictureQuizGroups[nextIdx]
              : kMockPictureQuizGroups.first;
          _openPictureGroup(target);
        },
        onBackSection: () => setState(() => _view = _MockView.pictureSets),
      );
    }

    final q = _pictureQuestions[_currentIndex];
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final selectedOpt = _answers[_currentIndex];

    return Column(
      children: [
        _buildQuizTopProgressBar(
          label: 'Q.${_currentIndex + 1} / ${_pictureQuestions.length}',
          current: _currentIndex + 1,
          total: _pictureQuestions.length,
          accent: const Color(0xFF059669),
          trailingPills: [
            MockControlPill(
              icon: Icons.translate_rounded,
              label: _isTranslationOn ? _transLang.toUpperCase() : 'Trans',
              isActive: _isTranslationOn,
              activeColor: const Color(0xFF4F46E5),
              iconColor: const Color(0xFF4F46E5),
              isDark: isDark,
              onTap: _openTranslationSettings,
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInstructionCard(q.instruction, accent: const Color(0xFF059669)),
                const SizedBox(height: 12),
                Container(
                  height: 195,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: MockSafeImage(
                    imageUrl: q.imageUrl,
                    fit: BoxFit.contain,
                    fallbackIcon: Icons.image_rounded,
                    fallbackColor: const Color(0xFF059669),
                  ),
                ),
                const SizedBox(height: 14),
                ...List.generate(q.options.length, (optIdx) {
                  final opt = q.options[optIdx];
                  final isSelected = selectedOpt == optIdx;
                  final trans = _isTranslationOn
                      ? _resolver.wordTranslation(opt.text, lang: _transLang)
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOptionTile(
                      numSymbol: opt.numSymbol,
                      mainText: opt.text,
                      subText: trans,
                      isSelected: isSelected,
                      accent: const Color(0xFF059669),
                      cardBg: cardBg,
                      border: border,
                      onTap: () => setState(() => _answers[_currentIndex] = optIdx),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
          child: MockNavFooterRow(
            isFirstQuestion: _currentIndex == 0,
            isLastQuestion: _currentIndex == _pictureQuestions.length - 1,
            finishColor: const Color(0xFF059669),
            isDark: isDark,
            onPrevious: () => setState(() => _currentIndex--),
            onSkip: () {
              if (_currentIndex < _pictureQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: 'picture_quiz',
                  setId: _selectedGroup?.id ?? 1,
                  total: _pictureQuestions.length,
                  correctIndexAt: (i) => _pictureQuestions[i].correctIndex,
                );
              }
            },
            onNextOrFinish: () {
              if (_currentIndex < _pictureQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: 'picture_quiz',
                  setId: _selectedGroup?.id ?? 1,
                  total: _pictureQuestions.length,
                  correctIndexAt: (i) => _pictureQuestions[i].correctIndex,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // QUIZ 2: FILL IN THE BLANKS (READING)
  // ---------------------------------------------------------------------------

  Widget _buildFillBlanksQuizView() {
    if (_blankQuestions.isEmpty) return const SizedBox.shrink();
    final stats = _computeScores(
      _blankQuestions.length,
      (i) => _blankQuestions[i].correctIndex,
    );

    if (_isReviewOpen) {
      return _buildTextReviewList<MockFillBlankQuestion>(
        questions: _blankQuestions,
        setTitle: _selectedGroup?.title ?? 'Fill in the Blanks',
        stats: stats,
        accent: const Color(0xFF4F46E5),
        backSectionLabel: 'Back to Fill in the Blanks',
        onBackSection: () => setState(() => _view = _MockView.fillBlanksSets),
        itemBuilder: (q, qIdx, userAns, isCorrect, isWrong, isSkipped) {
          final sub = _resolver.fillBlankQuestionSubtitle(q, _transLang);
          return _buildStandardReviewCard(
            index: qIdx,
            instruction: q.instruction,
            promptText: q.question,
            promptSubtitle: sub.isNotEmpty ? sub : q.explanation,
            options: q.options,
            correctIndex: q.correctIndex,
            userAns: userAns,
            isCorrect: isCorrect,
            isWrong: isWrong,
            isSkipped: isSkipped,
            accent: const Color(0xFF4F46E5),
            optionTransLookup: (opt) =>
                _resolver.wordTranslation(opt.text, lang: _transLang),
          );
        },
      );
    }

    if (_isCompleted) {
      return MockResultSummaryView(
        setTitle: _selectedGroup?.title ?? 'Fill in the Blanks',
        correctCount: stats.correct,
        wrongCount: stats.wrong,
        skippedCount: stats.skipped,
        totalQuestions: _blankQuestions.length,
        scorePercent: stats.percent,
        accentColor: const Color(0xFF4F46E5),
        isDark: widget.theme.isDark,
        backSectionLabel: 'Back to Fill in the Blanks',
        onOpenReview: (f) => setState(() {
          _reviewFilter = f;
          _isReviewOpen = true;
        }),
        onRetake: () {
          if (_selectedGroup != null) _openBlankGroup(_selectedGroup!);
        },
        onNextTest: () {
          final nextIdx = kMockPictureQuizGroups
                  .indexWhere((g) => g.id == _selectedGroup?.id) +
              1;
          final target = nextIdx < kMockPictureQuizGroups.length
              ? kMockPictureQuizGroups[nextIdx]
              : kMockPictureQuizGroups.first;
          _openBlankGroup(target);
        },
        onBackSection: () => setState(() => _view = _MockView.fillBlanksSets),
      );
    }

    final q = _blankQuestions[_currentIndex];
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final selectedOpt = _answers[_currentIndex];
    final promptSub =
        _isSubtitlesOn ? _resolver.fillBlankQuestionSubtitle(q, _transLang) : '';

    return Column(
      children: [
        _buildQuizTopProgressBar(
          label: 'Q.${_currentIndex + 1} / ${_blankQuestions.length}',
          current: _currentIndex + 1,
          total: _blankQuestions.length,
          accent: const Color(0xFF4F46E5),
          trailingPills: [
            MockControlPill(
              icon: Icons.subtitles_rounded,
              label: 'Subtitles',
              isActive: _isSubtitlesOn,
              activeColor: const Color(0xFF0284C7),
              iconColor: const Color(0xFF0284C7),
              isDark: isDark,
              onTap: () => setState(() => _isSubtitlesOn = !_isSubtitlesOn),
            ),
            MockControlPill(
              icon: Icons.translate_rounded,
              label: _isTranslationOn ? _transLang.toUpperCase() : 'Trans',
              isActive: _isTranslationOn,
              activeColor: const Color(0xFF4F46E5),
              iconColor: const Color(0xFF4F46E5),
              isDark: isDark,
              onTap: _openTranslationSettings,
            ),
            MockControlPill(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              isActive: _blankShuffled,
              activeColor: const Color(0xFF7C3AED),
              iconColor: const Color(0xFF7C3AED),
              isDark: isDark,
              onTap: () async {
                final ok = await _confirmRestartIfNeeded(
                  'Toggle Shuffle?',
                  'Changing Shuffle restarts the current set from Q.1.',
                );
                if (!ok || !mounted || _selectedGroup == null) return;
                _blankShuffled = !_blankShuffled;
                _openBlankGroup(_selectedGroup!);
              },
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInstructionCard(q.instruction, accent: const Color(0xFF4F46E5)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.question,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16.5,
                          height: 1.55,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (promptSub.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4F46E5).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            promptSub,
                            textDirection: _transLang == 'ur'
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFC7D2FE)
                                  : const Color(0xFF3730A3),
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...List.generate(q.options.length, (optIdx) {
                  final opt = q.options[optIdx];
                  final trans = _isTranslationOn
                      ? _resolver.wordTranslation(opt.text, lang: _transLang)
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOptionTile(
                      numSymbol: opt.numSymbol,
                      mainText: opt.text,
                      subText: trans,
                      isSelected: selectedOpt == optIdx,
                      accent: const Color(0xFF4F46E5),
                      cardBg: cardBg,
                      border: border,
                      onTap: () => setState(() => _answers[_currentIndex] = optIdx),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
          child: MockNavFooterRow(
            isFirstQuestion: _currentIndex == 0,
            isLastQuestion: _currentIndex == _blankQuestions.length - 1,
            finishColor: const Color(0xFF4F46E5),
            isDark: isDark,
            onPrevious: () => setState(() => _currentIndex--),
            onSkip: () {
              if (_currentIndex < _blankQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: 'fill_blanks',
                  setId: _selectedGroup?.id ?? 1,
                  total: _blankQuestions.length,
                  correctIndexAt: (i) => _blankQuestions[i].correctIndex,
                );
              }
            },
            onNextOrFinish: () {
              if (_currentIndex < _blankQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: 'fill_blanks',
                  setId: _selectedGroup?.id ?? 1,
                  total: _blankQuestions.length,
                  correctIndexAt: (i) => _blankQuestions[i].correctIndex,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // QUIZ 3: MOCK TEST VOCABULARY (READING)
  // ---------------------------------------------------------------------------

  Widget _buildVocabQuizView() {
    if (_vocabQuestions.isEmpty) return const SizedBox.shrink();
    final stats = _computeScores(
      _vocabQuestions.length,
      (i) => _vocabQuestions[i].correctIndex,
    );

    if (_isReviewOpen) {
      return _buildTextReviewList<MockVocabQuestion>(
        questions: _vocabQuestions,
        setTitle: _selectedGroup?.title ?? 'Vocabulary',
        stats: stats,
        accent: const Color(0xFF0284C7),
        backSectionLabel: 'Back to Vocabulary',
        onBackSection: () => setState(() => _view = _MockView.vocabSets),
        itemBuilder: (q, qIdx, userAns, isCorrect, isWrong, isSkipped) {
          return _buildStandardReviewCard(
            index: qIdx,
            instruction: q.instruction,
            promptText: q.korean,
            promptSubtitle: q.phonetic,
            options: q.options,
            correctIndex: q.correctIndex,
            userAns: userAns,
            isCorrect: isCorrect,
            isWrong: isWrong,
            isSkipped: isSkipped,
            accent: const Color(0xFF0284C7),
            optionTransLookup: (opt) =>
                _resolver.englishTranslation(opt.text, lang: _transLang),
          );
        },
      );
    }

    if (_isCompleted) {
      return MockResultSummaryView(
        setTitle: _selectedGroup?.title ?? 'Vocabulary',
        correctCount: stats.correct,
        wrongCount: stats.wrong,
        skippedCount: stats.skipped,
        totalQuestions: _vocabQuestions.length,
        scorePercent: stats.percent,
        accentColor: const Color(0xFF0284C7),
        isDark: widget.theme.isDark,
        backSectionLabel: 'Back to Vocabulary',
        onOpenReview: (f) => setState(() {
          _reviewFilter = f;
          _isReviewOpen = true;
        }),
        onRetake: () {
          if (_selectedGroup != null) _openVocabGroup(_selectedGroup!);
        },
        onNextTest: () {
          if (_vocabGroups.isEmpty) return;
          final nextIdx =
              _vocabGroups.indexWhere((g) => g.id == _selectedGroup?.id) + 1;
          final target = nextIdx < _vocabGroups.length
              ? _vocabGroups[nextIdx]
              : _vocabGroups.first;
          _openVocabGroup(target);
        },
        onBackSection: () => setState(() => _view = _MockView.vocabSets),
      );
    }

    final q = _vocabQuestions[_currentIndex];
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final selectedOpt = _answers[_currentIndex];

    return Column(
      children: [
        _buildQuizTopProgressBar(
          label: 'Q.${_currentIndex + 1} / ${_vocabQuestions.length}',
          current: _currentIndex + 1,
          total: _vocabQuestions.length,
          accent: const Color(0xFF0284C7),
          trailingPills: [
            MockControlPill(
              icon: Icons.subtitles_rounded,
              label: 'Phonetic',
              isActive: _isSubtitlesOn,
              activeColor: const Color(0xFF0284C7),
              iconColor: const Color(0xFF0284C7),
              isDark: isDark,
              onTap: () => setState(() => _isSubtitlesOn = !_isSubtitlesOn),
            ),
            MockControlPill(
              icon: Icons.translate_rounded,
              label: _isTranslationOn ? _transLang.toUpperCase() : 'Trans',
              isActive: _isTranslationOn,
              activeColor: const Color(0xFF4F46E5),
              iconColor: const Color(0xFF4F46E5),
              isDark: isDark,
              onTap: _openTranslationSettings,
            ),
            MockControlPill(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              isActive: _vocabShuffled,
              activeColor: const Color(0xFF7C3AED),
              iconColor: const Color(0xFF7C3AED),
              isDark: isDark,
              onTap: () async {
                final ok = await _confirmRestartIfNeeded(
                  'Toggle Shuffle?',
                  'Changing Shuffle restarts the vocabulary test from Q.1.',
                );
                if (!ok || !mounted || _selectedGroup == null) return;
                _vocabShuffled = !_vocabShuffled;
                _openVocabGroup(_selectedGroup!);
              },
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInstructionCard(q.instruction, accent: const Color(0xFF0284C7)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Ch. ${q.chapter}',
                        style: const TextStyle(
                          color: Color(0xFF0284C7),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        q.korean,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (_isSubtitlesOn &&
                          q.phonetic != null &&
                          q.phonetic!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '[${q.phonetic}]',
                          style: TextStyle(
                            color: muted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...List.generate(q.options.length, (optIdx) {
                  final opt = q.options[optIdx];
                  final trans = _isTranslationOn
                      ? _resolver.englishTranslation(opt.text, lang: _transLang)
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOptionTile(
                      numSymbol: opt.numSymbol,
                      mainText: opt.text,
                      subText: trans,
                      isSelected: selectedOpt == optIdx,
                      accent: const Color(0xFF0284C7),
                      cardBg: cardBg,
                      border: border,
                      onTap: () => setState(() => _answers[_currentIndex] = optIdx),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
          child: MockNavFooterRow(
            isFirstQuestion: _currentIndex == 0,
            isLastQuestion: _currentIndex == _vocabQuestions.length - 1,
            finishColor: const Color(0xFF0284C7),
            isDark: isDark,
            onPrevious: () => setState(() => _currentIndex--),
            onSkip: () {
              if (_currentIndex < _vocabQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: 'mock_vocab',
                  setId: _selectedGroup?.id ?? 1,
                  total: _vocabQuestions.length,
                  correctIndexAt: (i) => _vocabQuestions[i].correctIndex,
                );
              }
            },
            onNextOrFinish: () {
              if (_currentIndex < _vocabQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: 'mock_vocab',
                  setId: _selectedGroup?.id ?? 1,
                  total: _vocabQuestions.length,
                  correctIndexAt: (i) => _vocabQuestions[i].correctIndex,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // QUIZ 4: SYNONYMS & ANTONYMS (READING)
  // ---------------------------------------------------------------------------

  Widget _buildPairQuizView() {
    if (_pairQuestions.isEmpty) return const SizedBox.shrink();
    final accent =
        _pairIsSynonym ? const Color(0xFF7C3AED) : const Color(0xFFD97706);
    final sectionId = _pairIsSynonym ? 'synonyms' : 'antonyms';
    final backLabel = _pairIsSynonym ? 'Back to Synonyms' : 'Back to Antonyms';
    final groups = _pairIsSynonym ? _synonymGroups : _antonymGroups;

    final stats = _computeScores(
      _pairQuestions.length,
      (i) => _pairQuestions[i].correctIndex,
    );

    if (_isReviewOpen) {
      return _buildTextReviewList<MockPairQuestion>(
        questions: _pairQuestions,
        setTitle: _selectedGroup?.title ?? (_pairIsSynonym ? 'Synonyms' : 'Antonyms'),
        stats: stats,
        accent: accent,
        backSectionLabel: backLabel,
        onBackSection: () => setState(() {
          _view =
              _pairIsSynonym ? _MockView.synonymsSets : _MockView.antonymsSets;
        }),
        itemBuilder: (q, qIdx, userAns, isCorrect, isWrong, isSkipped) {
          final targetMeaning = _resolver.wordTranslation(
            q.korean,
            englishHint: q.english,
            lang: _transLang,
          );
          return _buildStandardReviewCard(
            index: qIdx,
            instruction: q.instruction,
            promptText: q.korean,
            promptSubtitle:
                targetMeaning.isNotEmpty ? targetMeaning : q.english,
            options: q.options,
            correctIndex: q.correctIndex,
            userAns: userAns,
            isCorrect: isCorrect,
            isWrong: isWrong,
            isSkipped: isSkipped,
            accent: accent,
            optionTransLookup: (opt) =>
                _resolver.wordTranslation(opt.text, lang: _transLang),
          );
        },
      );
    }

    if (_isCompleted) {
      return MockResultSummaryView(
        setTitle: _selectedGroup?.title ?? (_pairIsSynonym ? 'Synonyms' : 'Antonyms'),
        correctCount: stats.correct,
        wrongCount: stats.wrong,
        skippedCount: stats.skipped,
        totalQuestions: _pairQuestions.length,
        scorePercent: stats.percent,
        accentColor: accent,
        isDark: widget.theme.isDark,
        backSectionLabel: backLabel,
        onOpenReview: (f) => setState(() {
          _reviewFilter = f;
          _isReviewOpen = true;
        }),
        onRetake: () {
          if (_selectedGroup != null) {
            _openPairGroup(_selectedGroup!, isSynonym: _pairIsSynonym);
          }
        },
        onNextTest: () {
          if (groups.isEmpty) return;
          final nextIdx =
              groups.indexWhere((g) => g.id == _selectedGroup?.id) + 1;
          final target = nextIdx < groups.length ? groups[nextIdx] : groups.first;
          _openPairGroup(target, isSynonym: _pairIsSynonym);
        },
        onBackSection: () => setState(() {
          _view =
              _pairIsSynonym ? _MockView.synonymsSets : _MockView.antonymsSets;
        }),
      );
    }

    final q = _pairQuestions[_currentIndex];
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final selectedOpt = _answers[_currentIndex];
    final targetTrans = (_isTranslationOn || _isSubtitlesOn)
        ? _resolver.wordTranslation(
            q.korean,
            englishHint: q.english,
            lang: _transLang,
          )
        : '';

    return Column(
      children: [
        _buildQuizTopProgressBar(
          label: 'Q.${_currentIndex + 1} / ${_pairQuestions.length}',
          current: _currentIndex + 1,
          total: _pairQuestions.length,
          accent: accent,
          trailingPills: [
            MockControlPill(
              icon: Icons.subtitles_rounded,
              label: 'Meaning',
              isActive: _isSubtitlesOn,
              activeColor: const Color(0xFF0284C7),
              iconColor: const Color(0xFF0284C7),
              isDark: isDark,
              onTap: () => setState(() => _isSubtitlesOn = !_isSubtitlesOn),
            ),
            MockControlPill(
              icon: Icons.translate_rounded,
              label: _isTranslationOn ? _transLang.toUpperCase() : 'Trans',
              isActive: _isTranslationOn,
              activeColor: const Color(0xFF4F46E5),
              iconColor: const Color(0xFF4F46E5),
              isDark: isDark,
              onTap: _openTranslationSettings,
            ),
            MockControlPill(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              isActive: _pairShuffled,
              activeColor: accent,
              iconColor: accent,
              isDark: isDark,
              onTap: () async {
                final ok = await _confirmRestartIfNeeded(
                  'Toggle Shuffle?',
                  'Changing Shuffle restarts this set from Q.1.',
                );
                if (!ok || !mounted || _selectedGroup == null) return;
                _pairShuffled = !_pairShuffled;
                _openPairGroup(_selectedGroup!, isSynonym: _pairIsSynonym);
              },
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInstructionCard(q.instruction, accent: accent),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _pairIsSynonym
                              ? '비슷한 말 • Find Synonym'
                              : '반대말 • Find Antonym',
                          style: TextStyle(
                            color: accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        q.korean,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (targetTrans.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          targetTrans,
                          textDirection: _transLang == 'ur'
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: accent,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...List.generate(q.options.length, (optIdx) {
                  final opt = q.options[optIdx];
                  final trans = _isTranslationOn
                      ? _resolver.wordTranslation(opt.text, lang: _transLang)
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOptionTile(
                      numSymbol: opt.numSymbol,
                      mainText: opt.text,
                      subText: trans,
                      isSelected: selectedOpt == optIdx,
                      accent: accent,
                      cardBg: cardBg,
                      border: border,
                      onTap: () => setState(() => _answers[_currentIndex] = optIdx),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
          child: MockNavFooterRow(
            isFirstQuestion: _currentIndex == 0,
            isLastQuestion: _currentIndex == _pairQuestions.length - 1,
            finishColor: accent,
            isDark: isDark,
            onPrevious: () => setState(() => _currentIndex--),
            onSkip: () {
              if (_currentIndex < _pairQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: sectionId,
                  setId: _selectedGroup?.id ?? 1,
                  total: _pairQuestions.length,
                  correctIndexAt: (i) => _pairQuestions[i].correctIndex,
                );
              }
            },
            onNextOrFinish: () {
              if (_currentIndex < _pairQuestions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _finishQuiz(
                  sectionId: sectionId,
                  setId: _selectedGroup?.id ?? 1,
                  total: _pairQuestions.length,
                  correctIndexAt: (i) => _pairQuestions[i].correctIndex,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // QUIZ 5: LISTEN & CHOOSE PICTURE (LISTENING)
  // ---------------------------------------------------------------------------

  Widget _buildListenChooseQuizView() {
    if (_listenQuestions.isEmpty) return const SizedBox.shrink();
    final stats = _computeScores(
      _listenQuestions.length,
      (i) => _listenQuestions[i].correctIndex,
    );

    if (_isReviewOpen) {
      return _buildListenChooseReview(stats);
    }

    if (_isCompleted) {
      return MockResultSummaryView(
        setTitle: _selectedListenSet?.title ?? 'Listen & Choose Picture',
        correctCount: stats.correct,
        wrongCount: stats.wrong,
        skippedCount: stats.skipped,
        totalQuestions: _listenQuestions.length,
        scorePercent: stats.percent,
        accentColor: const Color(0xFF059669),
        isDark: widget.theme.isDark,
        backSectionLabel: 'Back to Sets',
        onOpenReview: (f) => setState(() {
          _reviewFilter = f;
          _isReviewOpen = true;
        }),
        onRetake: () {
          if (_selectedListenSet != null) {
            _openListenChooseSet(_selectedListenSet!);
          }
        },
        onNextTest: () {
          final activeSets =
              _listenChooseSets.where((s) => !s.isComingSoon).toList();
          if (activeSets.isEmpty) return;
          final nextIdx =
              activeSets.indexWhere((s) => s.id == _selectedListenSet?.id) + 1;
          final target =
              nextIdx < activeSets.length ? activeSets[nextIdx] : activeSets.first;
          _openListenChooseSet(target);
        },
        onBackSection: () => setState(() => _view = _MockView.listenChooseSets),
      );
    }

    final q = _listenQuestions[_currentIndex];
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final selectedOpt = _answers[_currentIndex];
    final hasAnswered = selectedOpt != null;
    final showWordReveal = _isSubtitlesOn || (_listenPracticeMode && hasAnswered);

    final speedLabel = _listenSpeed == 0.8
        ? '0.8x'
        : (_listenSpeed == 1.1 ? '1.1x' : '0.95x');

    return Column(
      children: [
        _buildQuizTopProgressBar(
          label: 'Q.${_currentIndex + 1} / ${_listenQuestions.length}',
          current: _currentIndex + 1,
          total: _listenQuestions.length,
          accent: const Color(0xFF059669),
          trailingPills: [
            MockControlPill(
              icon: _listenPracticeMode
                  ? Icons.school_rounded
                  : Icons.assignment_turned_in_rounded,
              label: _listenPracticeMode ? 'Practice' : 'Test',
              isActive: true,
              activeColor: _listenPracticeMode
                  ? const Color(0xFF059669)
                  : const Color(0xFF4F46E5),
              iconColor: Colors.white,
              isDark: isDark,
              onTap: () {
                showMockModeSheet(
                  context: context,
                  isDark: isDark,
                  isPracticeMode: _listenPracticeMode,
                  onSelectPracticeMode: (nextPractice) async {
                    if (nextPractice == _listenPracticeMode) return;
                    final ok = await _confirmRestartIfNeeded(
                      'Switch Quiz Mode?',
                      'Switching mode restarts the current set from Q.1.',
                    );
                    if (!ok || !mounted || _selectedListenSet == null) return;
                    _listenPracticeMode = nextPractice;
                    _openListenChooseSet(_selectedListenSet!);
                  },
                );
              },
            ),
            MockControlPill(
              icon: Icons.subtitles_rounded,
              label: 'Subtitles',
              isActive: _isSubtitlesOn,
              activeColor: const Color(0xFF0284C7),
              iconColor: const Color(0xFF0284C7),
              isDark: isDark,
              onTap: () => setState(() => _isSubtitlesOn = !_isSubtitlesOn),
            ),
            MockControlPill(
              icon: Icons.translate_rounded,
              label: _isTranslationOn ? _transLang.toUpperCase() : 'Trans',
              isActive: _isTranslationOn,
              activeColor: const Color(0xFF4F46E5),
              iconColor: const Color(0xFF4F46E5),
              isDark: isDark,
              onTap: _openTranslationSettings,
            ),
            MockControlPill(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              isActive: _listenShuffled,
              activeColor: const Color(0xFF7C3AED),
              iconColor: const Color(0xFF7C3AED),
              isDark: isDark,
              onTap: () async {
                final ok = await _confirmRestartIfNeeded(
                  'Toggle Shuffle?',
                  'Changing Shuffle restarts this set from Q.1.',
                );
                if (!ok || !mounted || _selectedListenSet == null) return;
                _listenShuffled = !_listenShuffled;
                _openListenChooseSet(_selectedListenSet!);
              },
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInstructionCard(q.instruction, accent: const Color(0xFF059669)),
                const SizedBox(height: 10),
                // Audio player card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: widget.theme.headerGradient,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      ValueListenableBuilder<bool>(
                        valueListenable: AudioPlayerService.instance.isPlaying,
                        builder: (_, playingAny, __) {
                          final isThisPlaying = playingAny &&
                              AudioPlayerService.instance.activeTrackKey.value ==
                                  'lc_${q.id}';
                          return InkWell(
                            onTap: () {
                              final txt = q.speechText.isNotEmpty
                                  ? q.speechText
                                  : q.korean;
                              unawaited(AudioPlayerService.instance.playLine(
                                key: 'lc_${q.id}',
                                koreanText: txt,
                                speechSpeed: _listenSpeed,
                                voicePitch:
                                    widget.settingsService.state.voicePitch,
                                forceReplay: true,
                              ));
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isThisPlaying
                                    ? Icons.graphic_eq_rounded
                                    : Icons.volume_up_rounded,
                                color: widget.theme.isLightHeader
                                    ? const Color(0xFF0F172A)
                                    : Colors.white,
                                size: 26,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              showWordReveal ? q.korean : 'Listen & Choose Picture',
                              style: TextStyle(
                                color: widget.theme.isLightHeader
                                    ? const Color(0xFF0F172A)
                                    : Colors.white,
                                fontSize: showWordReveal ? 18 : 14.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (showWordReveal && _isTranslationOn) ...[
                              const SizedBox(height: 2),
                              Text(
                                _resolver.wordTranslation(
                                  q.korean,
                                  englishHint: q.english,
                                  lang: _transLang,
                                ),
                                textDirection: _transLang == 'ur'
                                    ? TextDirection.rtl
                                    : TextDirection.ltr,
                                style: TextStyle(
                                  color: widget.theme.isLightHeader
                                      ? const Color(0xFF334155)
                                      : Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ] else
                              Text(
                                'Tap speaker icon to replay Korean audio',
                                style: TextStyle(
                                  color: widget.theme.isLightHeader
                                      ? const Color(0xFF475569)
                                      : Colors.white.withValues(alpha: 0.8),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          setState(() {
                            if (_listenSpeed == 0.8) {
                              _listenSpeed = 0.95;
                            } else if (_listenSpeed == 0.95) {
                              _listenSpeed = 1.1;
                            } else {
                              _listenSpeed = 0.8;
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            speedLabel,
                            style: TextStyle(
                              color: widget.theme.isLightHeader
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // 2x2 Picture Grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: q.options.length,
                  itemBuilder: (context, optIdx) {
                    final opt = q.options[optIdx];
                    final isSelected = selectedOpt == optIdx;
                    final isCorrectOpt = optIdx == q.correctIndex;
                    Color tileBorder = border;
                    Color tileBg = cardBg;
                    if (_listenPracticeMode && hasAnswered) {
                      if (isCorrectOpt) {
                        tileBorder = const Color(0xFF059669);
                        tileBg = const Color(0xFF059669).withValues(alpha: 0.12);
                      } else if (isSelected) {
                        tileBorder = const Color(0xFFE11D48);
                        tileBg = const Color(0xFFE11D48).withValues(alpha: 0.12);
                      }
                    } else if (isSelected) {
                      tileBorder = const Color(0xFF4F46E5);
                      tileBg = const Color(0xFF4F46E5).withValues(alpha: 0.10);
                    }

                    return Material(
                      color: tileBg,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          if (_listenPracticeMode && hasAnswered) return;
                          setState(() => _answers[_currentIndex] = optIdx);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: tileBorder,
                              width: (isSelected ||
                                      (_listenPracticeMode &&
                                          hasAnswered &&
                                          isCorrectOpt))
                                  ? 2.4
                                  : 1.2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: tileBorder == border
                                          ? (isDark
                                              ? const Color(0xFF334155)
                                              : const Color(0xFFF1F5F9))
                                          : tileBorder,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      opt.numSymbol,
                                      style: TextStyle(
                                        color: tileBorder == border
                                            ? (isDark
                                                ? Colors.white
                                                : const Color(0xFF0F172A))
                                            : Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  if (_listenPracticeMode && hasAnswered)
                                    Icon(
                                      isCorrectOpt
                                          ? Icons.check_circle_rounded
                                          : (isSelected
                                              ? Icons.cancel_rounded
                                              : null),
                                      size: 20,
                                      color: isCorrectOpt
                                          ? const Color(0xFF059669)
                                          : const Color(0xFFE11D48),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    width: double.infinity,
                                    color: Colors.white,
                                    padding: const EdgeInsets.all(6),
                                    child: MockSafeImage(
                                      localAsset: opt.localAsset,
                                      imageUrl: opt.imageUrl,
                                      fit: BoxFit.contain,
                                      fallbackIcon: Icons.image_rounded,
                                      fallbackColor: const Color(0xFF059669),
                                    ),
                                  ),
                                ),
                              ),
                              if (showWordReveal) ...[
                                const SizedBox(height: 4),
                                Text(
                                  opt.korean,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                if (_listenPracticeMode && hasAnswered) ...[
                  const SizedBox(height: 10),
                  _buildPracticeFeedbackBanner(
                    isCorrect: selectedOpt == q.correctIndex,
                    answerLabel:
                        '${q.options[q.correctIndex].numSymbol}. ${q.korean} (${q.english})',
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
          child: MockNavFooterRow(
            isFirstQuestion: _currentIndex == 0,
            isLastQuestion: _currentIndex == _listenQuestions.length - 1,
            finishColor: const Color(0xFF059669),
            isDark: isDark,
            onPrevious: () {
              setState(() => _currentIndex--);
              _scheduleListenChooseAutoPlay();
            },
            onSkip: () {
              if (_currentIndex < _listenQuestions.length - 1) {
                setState(() => _currentIndex++);
                _scheduleListenChooseAutoPlay();
              } else {
                _finishQuiz(
                  sectionId: 'listen_choose_picture',
                  setId: _selectedListenSet?.id ?? 1,
                  total: _listenQuestions.length,
                  correctIndexAt: (i) => _listenQuestions[i].correctIndex,
                );
              }
            },
            onNextOrFinish: () {
              if (_currentIndex < _listenQuestions.length - 1) {
                setState(() => _currentIndex++);
                _scheduleListenChooseAutoPlay();
              } else {
                _finishQuiz(
                  sectionId: 'listen_choose_picture',
                  setId: _selectedListenSet?.id ?? 1,
                  total: _listenQuestions.length,
                  correctIndexAt: (i) => _listenQuestions[i].correctIndex,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildListenChooseReview(
    ({int correct, int wrong, int skipped, int percent}) stats,
  ) {
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);

    final filtered = <int>[];
    for (int i = 0; i < _listenQuestions.length; i++) {
      final ans = _answers[i];
      final ok = ans == _listenQuestions[i].correctIndex;
      if (_reviewFilter == MockTestReviewFilter.correct && !ok) continue;
      if (_reviewFilter == MockTestReviewFilter.wrong && (ans == null || ok)) {
        continue;
      }
      if (_reviewFilter == MockTestReviewFilter.skipped && ans != null) {
        continue;
      }
      filtered.add(i);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: MockReviewHeaderCard(
            subtitle: _selectedListenSet?.title ?? 'Listen & Choose Picture',
            correctCount: stats.correct,
            totalQuestions: _listenQuestions.length,
            scorePercent: stats.percent,
            accentColor: const Color(0xFF059669),
            isDark: isDark,
          ),
        ),
        _buildReviewFilterStrip(stats, accent: const Color(0xFF059669)),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final qIdx = filtered[idx];
              final q = _listenQuestions[qIdx];
              final userAns = _answers[qIdx];
              final correctOpt = q.options[q.correctIndex];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Q.${qIdx + 1}  ${q.korean}',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.volume_up_rounded,
                              color: Color(0xFF059669)),
                          onPressed: () {
                            final txt = q.speechText.isNotEmpty
                                ? q.speechText
                                : q.korean;
                            unawaited(AudioPlayerService.instance.playLine(
                              key: 'lc_rev_${q.id}',
                              koreanText: txt,
                              speechSpeed: _listenSpeed,
                              forceReplay: true,
                            ));
                          },
                        ),
                      ],
                    ),
                    Text(
                      _resolver.wordTranslation(
                        q.korean,
                        englishHint: q.english,
                        lang: _transLang,
                      ),
                      textDirection: _transLang == 'ur'
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: const TextStyle(
                        color: Color(0xFF059669),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF059669)),
                          ),
                          child: MockSafeImage(
                            localAsset: correctOpt.localAsset,
                            imageUrl: correctOpt.imageUrl,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Correct: ${correctOpt.numSymbol}. ${correctOpt.korean}',
                                style: const TextStyle(
                                  color: Color(0xFF059669),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                userAns == null
                                    ? 'Your Answer: Skipped'
                                    : 'Your Answer: ${q.options[userAns].numSymbol}. ${q.options[userAns].korean}',
                                style: TextStyle(
                                  color: userAns == q.correctIndex
                                      ? const Color(0xFF059669)
                                      : (userAns == null
                                          ? const Color(0xFF64748B)
                                          : const Color(0xFFE11D48)),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        _buildReviewBottomBar(
          backSectionLabel: 'Back to Sets',
          onBackSection: () => setState(() => _view = _MockView.listenChooseSets),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // QUIZ 6: SOUND / WORD LISTENING (LISTENING)
  // ---------------------------------------------------------------------------

  Widget _buildSoundWordQuizView() {
    if (_soundWordQuestions.isEmpty) return const SizedBox.shrink();
    final stats = _computeScores(
      _soundWordQuestions.length,
      (i) => _soundWordQuestions[i].correctIndex,
    );

    if (_isReviewOpen) {
      return _buildTextReviewList<MockSoundWordQuestion>(
        questions: _soundWordQuestions,
        setTitle: _selectedGroup?.title ?? 'Word Listening',
        stats: stats,
        accent: const Color(0xFF059669),
        backSectionLabel: 'Back to Word Listening',
        onBackSection: () => setState(() => _view = _MockView.soundWordSets),
        itemBuilder: (q, qIdx, userAns, isCorrect, isWrong, isSkipped) {
          return _buildStandardReviewCard(
            index: qIdx,
            instruction: q.instruction,
            promptText: q.word,
            promptSubtitle: _resolver.wordTranslation(q.word, lang: _transLang),
            options: q.options,
            correctIndex: q.correctIndex,
            userAns: userAns,
            isCorrect: isCorrect,
            isWrong: isWrong,
            isSkipped: isSkipped,
            accent: const Color(0xFF059669),
            onReplayAudio: () {
              unawaited(AudioPlayerService.instance.playLine(
                key: 'sw_rev_${q.id}',
                koreanText: q.word,
                audioUrl: q.audioUrl,
                speechSpeed: _soundWordSpeed,
                voicePitch: widget.settingsService.state.voicePitch,
                volume: _soundWordVolume,
                muted: _soundWordMuted,
                forceReplay: true,
              ));
            },
            optionTransLookup: (opt) =>
                _resolver.wordTranslation(opt.text, lang: _transLang),
          );
        },
      );
    }

    if (_isCompleted) {
      return MockResultSummaryView(
        setTitle: _selectedGroup?.title ?? 'Word Listening',
        correctCount: stats.correct,
        wrongCount: stats.wrong,
        skippedCount: stats.skipped,
        totalQuestions: _soundWordQuestions.length,
        scorePercent: stats.percent,
        accentColor: const Color(0xFF059669),
        isDark: widget.theme.isDark,
        backSectionLabel: 'Back to Word Listening',
        onOpenReview: (f) => setState(() {
          _reviewFilter = f;
          _isReviewOpen = true;
        }),
        onRetake: () {
          if (_selectedGroup != null) _openSoundWordGroup(_selectedGroup!);
        },
        onNextTest: () {
          if (_soundWordGroups.isEmpty) return;
          final nextIdx =
              _soundWordGroups.indexWhere((g) => g.id == _selectedGroup?.id) +
                  1;
          final target = nextIdx < _soundWordGroups.length
              ? _soundWordGroups[nextIdx]
              : _soundWordGroups.first;
          _openSoundWordGroup(target);
        },
        onBackSection: () => setState(() => _view = _MockView.soundWordSets),
      );
    }

    final q = _soundWordQuestions[_currentIndex];
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final selectedOpt = _answers[_currentIndex];
    final hasAnswered = selectedOpt != null;
    final showWordReveal =
        _isSubtitlesOn || (_soundWordPracticeMode && hasAnswered);

    return Column(
      children: [
        _buildQuizTopProgressBar(
          label: 'Q.${_currentIndex + 1} / ${_soundWordQuestions.length}',
          current: _currentIndex + 1,
          total: _soundWordQuestions.length,
          accent: const Color(0xFF059669),
          trailingPills: [
            MockControlPill(
              icon: _soundWordPracticeMode
                  ? Icons.school_rounded
                  : Icons.assignment_turned_in_rounded,
              label: _soundWordPracticeMode ? 'Practice' : 'Test',
              isActive: true,
              activeColor: _soundWordPracticeMode
                  ? const Color(0xFF059669)
                  : const Color(0xFF4F46E5),
              iconColor: Colors.white,
              isDark: isDark,
              onTap: () {
                showMockModeSheet(
                  context: context,
                  isDark: isDark,
                  isPracticeMode: _soundWordPracticeMode,
                  onSelectPracticeMode: (nextPractice) async {
                    if (nextPractice == _soundWordPracticeMode) return;
                    final ok = await _confirmRestartIfNeeded(
                      'Switch Quiz Mode?',
                      'Switching mode restarts the current listening set.',
                    );
                    if (!ok || !mounted || _selectedGroup == null) return;
                    _soundWordPracticeMode = nextPractice;
                    _openSoundWordGroup(_selectedGroup!);
                  },
                );
              },
            ),
            MockControlPill(
              icon: Icons.subtitles_rounded,
              label: 'Subtitles',
              isActive: _isSubtitlesOn,
              activeColor: const Color(0xFF0284C7),
              iconColor: const Color(0xFF0284C7),
              isDark: isDark,
              onTap: () => setState(() => _isSubtitlesOn = !_isSubtitlesOn),
            ),
            MockControlPill(
              icon: Icons.translate_rounded,
              label: _isTranslationOn ? _transLang.toUpperCase() : 'Trans',
              isActive: _isTranslationOn,
              activeColor: const Color(0xFF4F46E5),
              iconColor: const Color(0xFF4F46E5),
              isDark: isDark,
              onTap: _openTranslationSettings,
            ),
            MockControlPill(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              isActive: _soundWordShuffled,
              activeColor: const Color(0xFF7C3AED),
              iconColor: const Color(0xFF7C3AED),
              isDark: isDark,
              onTap: () async {
                final ok = await _confirmRestartIfNeeded(
                  'Toggle Shuffle?',
                  'Changing Shuffle restarts the set from Q.1.',
                );
                if (!ok || !mounted) return;
                setState(() {
                  _soundWordShuffled = !_soundWordShuffled;
                  _resetSessionState();
                  _soundWordQuestions = _soundWordShuffled
                      ? MockTestEngine.shuffleSoundWordList(_soundWordQuestions)
                      : MockTestEngine.restoreSequentialSoundWordList(
                          _soundWordQuestions);
                });
                _scheduleSoundWordAutoPlay();
              },
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInstructionCard(q.instruction, accent: const Color(0xFF059669)),
                const SizedBox(height: 10),
                MockSoundWordAudioBar(
                  theme: widget.theme,
                  activeTrackKey: AudioPlayerService.instance.activeTrackKey.value,
                  trackKey: 'sw_${q.id}',
                  speed: _soundWordSpeed,
                  volume: _soundWordVolume,
                  isMuted: _soundWordMuted,
                  onTogglePlay: () {
                    unawaited(AudioPlayerService.instance.playLine(
                      key: 'sw_${q.id}',
                      koreanText: q.word,
                      audioUrl: q.audioUrl,
                      speechSpeed: _soundWordSpeed,
                      voicePitch: widget.settingsService.state.voicePitch,
                      volume: _soundWordVolume,
                      muted: _soundWordMuted,
                    ));
                  },
                  onCycleSpeed: () {
                    setState(() {
                      if (_soundWordSpeed == 1.0) {
                        _soundWordSpeed = 1.2;
                      } else if (_soundWordSpeed == 1.2) {
                        _soundWordSpeed = 0.8;
                      } else {
                        _soundWordSpeed = 1.0;
                      }
                    });
                    unawaited(
                        AudioPlayerService.instance.setPlaybackRate(_soundWordSpeed));
                  },
                  onToggleMute: () {
                    setState(() => _soundWordMuted = !_soundWordMuted);
                    unawaited(AudioPlayerService.instance
                        .setVolume(_soundWordVolume, muted: _soundWordMuted));
                  },
                  onChangeVolume: (v) {
                    setState(() {
                      _soundWordVolume = v;
                      if (v > 0) _soundWordMuted = false;
                    });
                    unawaited(AudioPlayerService.instance
                        .setVolume(_soundWordVolume, muted: _soundWordMuted));
                  },
                  onSeek: (d) =>
                      unawaited(AudioPlayerService.instance.seek(d)),
                ),
                if (showWordReveal) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF059669).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          q.word,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF065F46),
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (_isTranslationOn) ...[
                          const SizedBox(height: 2),
                          Text(
                            _resolver.wordTranslation(q.word, lang: _transLang),
                            textDirection: _transLang == 'ur'
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            style: const TextStyle(
                              color: Color(0xFF059669),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                ...List.generate(q.options.length, (optIdx) {
                  final opt = q.options[optIdx];
                  final isSelected = selectedOpt == optIdx;
                  final isCorrectOpt = optIdx == q.correctIndex;
                  final trans = _isTranslationOn
                      ? _resolver.wordTranslation(opt.text, lang: _transLang)
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildOptionTile(
                      numSymbol: opt.numSymbol,
                      mainText: opt.text,
                      subText: trans,
                      isSelected: isSelected,
                      practiceState: _soundWordPracticeMode && hasAnswered
                          ? (isCorrectOpt
                              ? _OptionFeedback.correct
                              : (isSelected
                                  ? _OptionFeedback.wrong
                                  : _OptionFeedback.neutral))
                          : _OptionFeedback.neutral,
                      accent: const Color(0xFF059669),
                      cardBg: cardBg,
                      border: border,
                      onTap: () {
                        if (_soundWordPracticeMode && hasAnswered) return;
                        setState(() => _answers[_currentIndex] = optIdx);
                      },
                    ),
                  );
                }),
                if (_soundWordPracticeMode && hasAnswered) ...[
                  const SizedBox(height: 6),
                  _buildPracticeFeedbackBanner(
                    isCorrect: selectedOpt == q.correctIndex,
                    answerLabel:
                        '${q.options[q.correctIndex].numSymbol}. ${q.word}',
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
          child: MockNavFooterRow(
            isFirstQuestion: _currentIndex == 0,
            isLastQuestion: _currentIndex == _soundWordQuestions.length - 1,
            finishColor: const Color(0xFF059669),
            isDark: isDark,
            onPrevious: () {
              setState(() => _currentIndex--);
              _scheduleSoundWordAutoPlay();
            },
            onSkip: () {
              if (_currentIndex < _soundWordQuestions.length - 1) {
                setState(() => _currentIndex++);
                _scheduleSoundWordAutoPlay();
              } else {
                _finishQuiz(
                  sectionId: 'sound_word',
                  setId: _selectedGroup?.id ?? 1,
                  total: _soundWordQuestions.length,
                  correctIndexAt: (i) => _soundWordQuestions[i].correctIndex,
                );
              }
            },
            onNextOrFinish: () {
              if (_currentIndex < _soundWordQuestions.length - 1) {
                setState(() => _currentIndex++);
                _scheduleSoundWordAutoPlay();
              } else {
                _finishQuiz(
                  sectionId: 'sound_word',
                  setId: _selectedGroup?.id ?? 1,
                  total: _soundWordQuestions.length,
                  correctIndexAt: (i) => _soundWordQuestions[i].correctIndex,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // REUSABLE UI HELPERS
  // ---------------------------------------------------------------------------

  Widget _buildQuizTopProgressBar({
    required String label,
    required int current,
    required int total,
    required Color accent,
    List<Widget> trailingPills = const [],
  }) {
    final isDark = widget.theme.isDark;
    final frac = total > 0 ? (current / total).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: accent,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Row(
                    children: trailingPills
                        .map((w) => Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: w,
                            ))
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 6,
              backgroundColor:
                  isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionCard(String instruction, {required Color accent}) {
    final isDark = widget.theme.isDark;
    final bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final trans = _isTranslationOn
        ? _resolver.instructionTranslation(instruction, _transLang)
        : '';

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            instruction,
            style: TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              height: 1.35,
            ),
          ),
          if (trans.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              trans,
              textDirection:
                  _transLang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
              style: TextStyle(
                color: accent,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required String numSymbol,
    required String mainText,
    required String subText,
    required bool isSelected,
    required Color accent,
    required Color cardBg,
    required Color border,
    required VoidCallback onTap,
    _OptionFeedback practiceState = _OptionFeedback.neutral,
  }) {
    final isDark = widget.theme.isDark;
    Color effectiveBorder = border;
    Color effectiveBg = cardBg;
    Color badgeBg = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    Color badgeFg = isDark ? Colors.white : const Color(0xFF0F172A);

    if (practiceState == _OptionFeedback.correct) {
      effectiveBorder = const Color(0xFF059669);
      effectiveBg = const Color(0xFF059669).withValues(alpha: 0.12);
      badgeBg = const Color(0xFF059669);
      badgeFg = Colors.white;
    } else if (practiceState == _OptionFeedback.wrong) {
      effectiveBorder = const Color(0xFFE11D48);
      effectiveBg = const Color(0xFFE11D48).withValues(alpha: 0.12);
      badgeBg = const Color(0xFFE11D48);
      badgeFg = Colors.white;
    } else if (isSelected) {
      effectiveBorder = accent;
      effectiveBg = accent.withValues(alpha: 0.10);
      badgeBg = accent;
      badgeFg = Colors.white;
    }

    return Material(
      color: effectiveBg,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: effectiveBorder,
              width: (isSelected || practiceState != _OptionFeedback.neutral)
                  ? 2
                  : 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  numSymbol,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mainText,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subText,
                        textDirection: _transLang == 'ur'
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFA5B4FC)
                              : const Color(0xFF4F46E5),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPracticeFeedbackBanner({
    required bool isCorrect,
    required String answerLabel,
  }) {
    final bg = isCorrect
        ? const Color(0xFF059669).withValues(alpha: 0.14)
        : const Color(0xFFE11D48).withValues(alpha: 0.14);
    final fg = isCorrect ? const Color(0xFF059669) : const Color(0xFFE11D48);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isCorrect ? 'Correct! $answerLabel' : 'Answer: $answerLabel',
              style: TextStyle(
                color: fg,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewFilterStrip(
    ({int correct, int wrong, int skipped, int percent}) stats, {
    required Color accent,
  }) {
    final isDark = widget.theme.isDark;
    final total = stats.correct + stats.wrong + stats.skipped;
    final items = [
      (MockTestReviewFilter.all, 'All ($total)'),
      (MockTestReviewFilter.correct, 'Correct (${stats.correct})'),
      (MockTestReviewFilter.wrong, 'Wrong (${stats.wrong})'),
      (MockTestReviewFilter.skipped, 'Skipped (${stats.skipped})'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: items.map((entry) {
          final selected = _reviewFilter == entry.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(
                entry.$2,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? Colors.white
                      : (isDark ? Colors.white : const Color(0xFF334155)),
                ),
              ),
              selected: selected,
              selectedColor: accent,
              backgroundColor:
                  isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              side: BorderSide.none,
              onSelected: (_) => setState(() => _reviewFilter = entry.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReviewBottomBar({
    required String backSectionLabel,
    required VoidCallback onBackSection,
  }) {
    final isDark = widget.theme.isDark;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => setState(() => _isReviewOpen = false),
              icon: const Icon(Icons.assessment_rounded, size: 18),
              label: const Text('Back to Result',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: onBackSection,
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                side: BorderSide(color: border),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                backSectionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextReviewList<T>({
    required List<T> questions,
    required String setTitle,
    required ({int correct, int wrong, int skipped, int percent}) stats,
    required Color accent,
    required String backSectionLabel,
    required VoidCallback onBackSection,
    required Widget Function(
      T q,
      int qIdx,
      int? userAns,
      bool isCorrect,
      bool isWrong,
      bool isSkipped,
    ) itemBuilder,
  }) {
    final isDark = widget.theme.isDark;
    final filtered = <int>[];
    for (int i = 0; i < questions.length; i++) {
      final userAns = _answers[i];
      int correctIdx = -1;
      final q = questions[i];
      if (q is MockPictureQuestion) correctIdx = q.correctIndex;
      if (q is MockFillBlankQuestion) correctIdx = q.correctIndex;
      if (q is MockVocabQuestion) correctIdx = q.correctIndex;
      if (q is MockPairQuestion) correctIdx = q.correctIndex;
      if (q is MockSoundWordQuestion) correctIdx = q.correctIndex;

      final isCorrect = userAns != null && userAns == correctIdx;
      final isSkipped = userAns == null;
      final isWrong = !isSkipped && !isCorrect;
      if (_reviewFilter == MockTestReviewFilter.correct && !isCorrect) continue;
      if (_reviewFilter == MockTestReviewFilter.wrong && !isWrong) continue;
      if (_reviewFilter == MockTestReviewFilter.skipped && !isSkipped) continue;
      filtered.add(i);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: MockReviewHeaderCard(
            subtitle: setTitle,
            correctCount: stats.correct,
            totalQuestions: questions.length,
            scorePercent: stats.percent,
            accentColor: accent,
            isDark: isDark,
          ),
        ),
        _buildReviewFilterStrip(stats, accent: accent),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No questions in this filter.',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final qIdx = filtered[idx];
                    final q = questions[qIdx];
                    final userAns = _answers[qIdx];
                    int correctIdx = -1;
                    if (q is MockPictureQuestion) correctIdx = q.correctIndex;
                    if (q is MockFillBlankQuestion) correctIdx = q.correctIndex;
                    if (q is MockVocabQuestion) correctIdx = q.correctIndex;
                    if (q is MockPairQuestion) correctIdx = q.correctIndex;
                    if (q is MockSoundWordQuestion) correctIdx = q.correctIndex;

                    final isCorrect = userAns != null && userAns == correctIdx;
                    final isSkipped = userAns == null;
                    final isWrong = !isSkipped && !isCorrect;
                    return itemBuilder(
                        q, qIdx, userAns, isCorrect, isWrong, isSkipped);
                  },
                ),
        ),
        _buildReviewBottomBar(
          backSectionLabel: backSectionLabel,
          onBackSection: onBackSection,
        ),
      ],
    );
  }

  Widget _buildStandardReviewCard({
    required int index,
    required String instruction,
    String? promptText,
    String? promptSubtitle,
    String? imageUrl,
    required List<MockOption> options,
    required int correctIndex,
    required int? userAns,
    required bool isCorrect,
    required bool isWrong,
    required bool isSkipped,
    required Color accent,
    required String Function(MockOption) optionTransLookup,
    VoidCallback? onReplayAudio,
  }) {
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final statusColor = isCorrect
        ? const Color(0xFF059669)
        : (isWrong ? const Color(0xFFE11D48) : const Color(0xFF64748B));
    final statusLabel = isCorrect ? 'Correct' : (isWrong ? 'Wrong' : 'Skipped');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Q.${index + 1} • $statusLabel',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Spacer(),
              if (onReplayAudio != null)
                IconButton(
                  onPressed: onReplayAudio,
                  icon: Icon(Icons.volume_up_rounded, color: accent),
                  tooltip: 'Play audio',
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            instruction,
            style: TextStyle(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (imageUrl != null && imageUrl.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              height: 110,
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              child: MockSafeImage(imageUrl: imageUrl, fit: BoxFit.contain),
            ),
          ],
          if (promptText != null && promptText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              promptText,
              style: TextStyle(
                color: textColor,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (promptSubtitle != null && promptSubtitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              promptSubtitle,
              textDirection:
                  _transLang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
              style: TextStyle(
                color: accent,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          ...List.generate(options.length, (optIdx) {
            final opt = options[optIdx];
            final optIsCorrect = optIdx == correctIndex;
            final optIsChosen = optIdx == userAns;
            Color rowColor = Colors.transparent;
            if (optIsCorrect) {
              rowColor = const Color(0xFF059669).withValues(alpha: 0.14);
            } else if (optIsChosen) {
              rowColor = const Color(0xFFE11D48).withValues(alpha: 0.14);
            }
            final optTrans = optionTransLookup(opt);
            return Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: rowColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(
                    '${opt.numSymbol} ${opt.text}',
                    style: TextStyle(
                      color: optIsCorrect
                          ? const Color(0xFF059669)
                          : (optIsChosen
                              ? const Color(0xFFE11D48)
                              : textColor),
                      fontSize: 13.5,
                      fontWeight: optIsCorrect || optIsChosen
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                  if (optTrans.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        optTrans,
                        textAlign: TextAlign.end,
                        textDirection: _transLang == 'ur'
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

enum _OptionFeedback { neutral, correct, wrong }
