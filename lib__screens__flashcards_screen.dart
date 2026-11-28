import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/books_library_models.dart';
import '../models/practice_models.dart';
import '../services/data_repository.dart';
import '../services/practice_progress_service.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/flashcard_chapter_test_view.dart';
import '../widgets/practice_summary_views.dart';
import '../widgets/themed_header.dart';
import '../widgets/vocab_control_bar.dart';

enum _FlashcardStage { study, studyComplete, test, resultSummary }

class FlashcardsScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;
  final VoidCallback? onGoHome;

  const FlashcardsScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
    this.onGoHome,
  });

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> with TickerProviderStateMixin {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  final math.Random _rng = math.Random();

  EpsVocabDataset? _vocab;
  PracticeMetaDataset? _meta;
  bool _loading = true;

  late VocabActivitySettings _vocabSettings;
  late String _translationLang;
  late bool _isTranslationOn;

  _FlashcardStage _stage = _FlashcardStage.study;
  List<PracticeWordItem> _cards = const [];
  int _currentIndex = 0;
  final Set<int> _studiedIndices = {};
  bool _isFlipped = false;
  double _flipDirection = 1.0; // +1 right, -1 left
  double _dragOffset = 0.0;
  String? _playingWord;
  DateTime _studyStartedAt = DateTime.now();

  int _testAttemptSeed = 1;
  int _studyWordsCount = 0;
  int _studyDurationSeconds = 1;
  int _completedTotalSnapshot = 0;
  FlashcardTestResultData? _testResult;

  late AnimationController _flipController;
  late Animation<double> _flipAnim;

  @override
  void initState() {
    super.initState();
    _translationLang = widget.settings.language;
    _isTranslationOn = widget.settings.language != 'ko';
    _vocabSettings = _progress.clampedSettingsFor(
      VocabActivityId.flashCards,
      SequentialModuleId.flashcards,
      focusModeEnabled: widget.settings.focusModeEnabled,
    );

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _flipAnim = CurvedAnimation(parent: _flipController, curve: Curves.easeOutCubic);
    _loadData();
  }

  @override
  void dispose() {
    _flipController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _progress.init();
    final vocab = await DataRepository.instance.loadEpsVocab();
    final meta = await DataRepository.instance.loadPracticeMeta();
    if (!mounted) return;
    setState(() {
      _vocab = vocab;
      _meta = meta;
      _loading = false;
    });
    _rebuildCards();
  }

  void _rebuildCards() {
    if (_vocab == null) return;
    final pool = DataRepository.instance.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter);
    final list = List<PracticeWordItem>.from(pool);
    if (_vocabSettings.orderMode == 'shuffle' && list.length > 1) {
      list.shuffle(_rng);
    }
    setState(() {
      _cards = list;
      _currentIndex = 0;
      _studiedIndices
        ..clear()
        ..addAll(list.isNotEmpty ? [0] : []);
      _isFlipped = false;
      _dragOffset = 0;
      _flipController.value = 0;
      _studyStartedAt = DateTime.now();
    });
  }

  Future<void> _speakWord(String text) async {
    if (text.trim().isEmpty) return;
    setState(() => _playingWord = text);
    await TtsService.instance.speak(
      text,
      speechSpeed: (widget.settings.speechSpeed * 0.75).clamp(0.45, 1.2),
      pitch: widget.settings.voicePitch,
    );
    if (mounted) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted && _playingWord == text) {
          setState(() => _playingWord = null);
        }
      });
    }
  }

  void _goToIndex(int nextIdx) {
    if (_cards.isEmpty) return;
    final clamped = nextIdx.clamp(0, _cards.length - 1);
    TtsService.instance.stop();
    setState(() {
      _currentIndex = clamped;
      _studiedIndices.add(clamped);
      _isFlipped = false;
      _dragOffset = 0;
      _playingWord = null;
      _flipController.value = 0;
    });
  }

  void _flipCard({bool flipLeft = false}) {
    if (_cards.isEmpty) return;
    setState(() {
      _flipDirection = flipLeft ? -1.0 : 1.0;
      _isFlipped = !_isFlipped;
      if (_isFlipped) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    });
  }

  Future<void> _finishStudy() async {
    if (_cards.isEmpty) return;
    await TtsService.instance.stop();
    await _progress.markStudyCompleted(SequentialModuleId.flashcards, _vocabSettings.chapter);
    final elapsed = DateTime.now().difference(_studyStartedAt).inSeconds;
    if (!mounted) return;
    setState(() {
      _studyWordsCount = _cards.length;
      _studyDurationSeconds = elapsed < 1 ? 1 : elapsed;
      _stage = _FlashcardStage.studyComplete;
    });
  }

  Future<void> _handleTestComplete(FlashcardTestResultData result) async {
    await _progress.completeChapter(
      SequentialModuleId.flashcards,
      _vocabSettings.chapter,
      result.percentage,
    );
    final updated = _progress.progressFor(SequentialModuleId.flashcards);
    if (!mounted) return;
    setState(() {
      _testResult = result;
      _completedTotalSnapshot = updated.completedChapters.length;
      _stage = _FlashcardStage.resultSummary;
    });
  }

  Future<void> _selectChapter(int ch) async {
    final updated = await _progress.updateActivitySettings(
      VocabActivityId.flashCards,
      chapter: ch,
      book: ch > 30 ? 2 : 1,
    );
    if (!mounted) return;
    setState(() {
      _vocabSettings = updated;
      _stage = _FlashcardStage.study;
    });
    _rebuildCards();
  }

  void _handleInternalBack() {
    TtsService.instance.stop();
    if (_stage == _FlashcardStage.test) {
      setState(() => _stage = _FlashcardStage.studyComplete);
      return;
    }
    if (_stage == _FlashcardStage.studyComplete || _stage == _FlashcardStage.resultSummary) {
      setState(() => _stage = _FlashcardStage.study);
      return;
    }
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final bodyBg = widget.theme.isDark ? kDarkAppBg : kLightAppBg;
    final progressState = _progress.progressFor(SequentialModuleId.flashcards);
    final maxUnlocked = _progress.effectiveMaxUnlocked(
      SequentialModuleId.flashcards,
      focusModeEnabled: widget.settings.focusModeEnabled,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleInternalBack();
      },
      child: Container(
        color: bodyBg,
        child: Column(
          children: [
            ThemedHeader(
              title: _stage == _FlashcardStage.test
                  ? 'Chapter ${_vocabSettings.chapter} Test'
                  : 'Flash Cards',
              theme: widget.theme,
              onBack: _handleInternalBack,
            ),
            Expanded(
              child: Transform.translate(
                offset: const Offset(0, -24),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: bodyBg,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : Column(
                          children: [
                            const SizedBox(height: 6),
                            if (_stage == _FlashcardStage.study)
                              VocabControlBar(
                                theme: widget.theme,
                                settings: _vocabSettings,
                                meta: _meta,
                                translationLang: _translationLang,
                                isTranslationOn: _isTranslationOn,
                                hideReset: true,
                                maxUnlockedChapter: maxUnlocked,
                                completedChapters: progressState.completedChapters,
                                focusModeEnabled: widget.settings.focusModeEnabled,
                                onSelectChapter: _selectChapter,
                                onChangeTranslationLang: (code) {
                                  setState(() {
                                    _translationLang = code;
                                    _isTranslationOn = code != 'ko';
                                  });
                                },
                                onToggleTranslation: () {
                                  setState(() => _isTranslationOn = !_isTranslationOn);
                                },
                                onToggleOrderMode: () async {
                                  final next = _vocabSettings.orderMode == 'original'
                                      ? 'shuffle'
                                      : 'original';
                                  final upd = await _progress.updateActivitySettings(
                                    VocabActivityId.flashCards,
                                    orderMode: next,
                                  );
                                  if (!mounted) return;
                                  setState(() => _vocabSettings = upd);
                                  _rebuildCards();
                                },
                                onLockedChapterClick: (lockedCh) {
                                  showLockedChapterDialog(
                                    context,
                                    widget.theme,
                                    targetChapter: lockedCh,
                                    requiredChapter: lockedCh - 1,
                                  );
                                },
                              ),
                            Expanded(child: _buildStageContent()),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageContent() {
    if (_stage == _FlashcardStage.studyComplete) {
      return SingleChildScrollView(
        child: PracticeStudyCompleteCard(
          theme: widget.theme,
          chapter: _vocabSettings.chapter,
          metricLabel: 'Studied words',
          metricCount: _studyWordsCount,
          durationSeconds: _studyDurationSeconds,
          onStudyAgain: () {
            setState(() => _stage = _FlashcardStage.study);
            _rebuildCards();
          },
          onStartTest: () {
            setState(() {
              _testAttemptSeed += 1;
              _stage = _FlashcardStage.test;
            });
          },
        ),
      );
    }

    if (_stage == _FlashcardStage.test && _vocab != null) {
      return FlashcardChapterTestView(
        theme: widget.theme,
        chapter: _vocabSettings.chapter,
        cards: _cards,
        vocabDataset: _vocab!,
        selectedLang: _translationLang,
        attemptSeed: _testAttemptSeed,
        onCompleteTest: _handleTestComplete,
      );
    }

    if (_stage == _FlashcardStage.resultSummary && _testResult != null) {
      final res = _testResult!;
      final ch = _vocabSettings.chapter;
      return PracticeResultSummaryCard(
        theme: widget.theme,
        chapter: ch,
        koreanTitle: _meta?.koreanTitleFor(ch) ?? '',
        englishTitle: _meta?.englishTitleFor(ch) ?? 'Chapter $ch',
        showEnglishTitle: _isTranslationOn && _translationLang != 'ko',
        wordsStudied: _studyWordsCount,
        studyDurationSeconds: _studyDurationSeconds,
        totalCompletedChapters: _completedTotalSnapshot,
        score: res.score,
        total: res.total,
        percentage: res.percentage,
        passed: res.passed,
        motivationalMessage: _meta?.motivationalFor(ch) ?? '',
        onHome: widget.onGoHome ?? widget.onBack,
        onNextChapter: () {
          if (ch >= 60) {
            showCourseCompletedDialog(context, widget.theme);
          } else {
            _selectChapter(ch + 1);
          }
        },
        onStudyAgain: () {
          setState(() => _stage = _FlashcardStage.study);
          _rebuildCards();
        },
        onRetry: () {
          setState(() {
            _testAttemptSeed += 1;
            _stage = _FlashcardStage.test;
          });
        },
      );
    }

    if (_cards.isEmpty) {
      return const Center(
        child: Text('No flashcards available for this chapter.',
            style: TextStyle(fontWeight: FontWeight.w700)),
      );
    }

    final isDark = widget.theme.isDark;
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final titleCol = isDark ? Colors.white : const Color(0xFF1E293B);
    final allStudied = _studiedIndices.length >= _cards.length;
    final isLast = _currentIndex >= _cards.length - 1;
    final progressPct = (_currentIndex + 1) / _cards.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final cardW = math.min(286.0, maxW * 0.72);
        final cardH = math.min(370.0, math.max(290.0, constraints.maxHeight - 150));

        // Fan deck offsets: draw back cards first (-2, +2, -1, +1), center card (0) last
        final drawOffsets = _cards.length >= 5
            ? const [-2, 2, -1, 1, 0]
            : _cards.length >= 3
                ? const [-1, 1, 0]
                : const [0];

        return Column(
          children: [
            // Chapter Progress Pill
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Row(
                children: [
                  Text(
                    'Card ${_currentIndex + 1} / ${_cards.length}',
                    style: TextStyle(
                      color: titleCol,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progressPct,
                        minHeight: 7,
                        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(widget.theme.accentSolidColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Studied ${_studiedIndices.length}/${_cards.length}',
                    style: TextStyle(
                      color: subCol,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            // 5-Card Fanned Deck Stage
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    _dragOffset = (_dragOffset + details.delta.dx).clamp(-140.0, 140.0);
                  });
                },
                onHorizontalDragEnd: (details) {
                  final vx = details.velocity.pixelsPerSecond.dx;
                  if ((_dragOffset < -46 || vx < -320) && _currentIndex < _cards.length - 1) {
                    _goToIndex(_currentIndex + 1);
                  } else if ((_dragOffset > 46 || vx > 320) && _currentIndex > 0) {
                    _goToIndex(_currentIndex - 1);
                  } else {
                    setState(() => _dragOffset = 0);
                  }
                },
                child: Center(
                  child: SizedBox(
                    width: maxW,
                    height: cardH + 20,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        for (final rel in drawOffsets)
                          _buildDeckSlot(rel, cardW, cardH),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Navigation & Finish Study Bar
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _currentIndex > 0 ? () => _goToIndex(_currentIndex - 1) : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: const Text('Previous', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: (allStudied && isLast) ? 2 : 1,
                      child: (allStudied && isLast)
                          ? Container(
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: widget.theme.headerGradient,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _finishStudy,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 18,
                                        color: widget.theme.isLightHeader
                                            ? const Color(0xFF1E293B)
                                            : Colors.white,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Finish Study',
                                        style: TextStyle(
                                          color: widget.theme.isLightHeader
                                              ? const Color(0xFF1E293B)
                                              : Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : ElevatedButton.icon(
                              onPressed: !isLast
                                  ? () => _goToIndex(_currentIndex + 1)
                                  : _finishStudy,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                backgroundColor: widget.theme.accentSolidColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.chevron_right_rounded),
                              label: Text(
                                isLast ? 'Finish' : 'Next',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDeckSlot(int rel, double cardW, double cardH) {
    final len = _cards.length;
    final actualIdx = ((_currentIndex + rel) % len + len * 10) % len;
    final card = _cards[actualIdx];
    final colorIdx = len >= 5 ? actualIdx : (_currentIndex + rel);
    final deckTheme = getFlashcardDeckTheme(colorIdx, math.max(len, 5));

    final isCenter = rel == 0;
    final stepX = cardW * 0.24;
    final tx = rel * stepX + (isCenter ? _dragOffset : _dragOffset * 0.22);
    final scale = rel == 0
        ? 1.0
        : rel.abs() == 1
            ? 0.90
            : 0.80;
    final opacity = rel == 0
        ? 1.0
        : rel.abs() == 1
            ? 0.96
            : 0.90;

    return AnimatedPositioned(
      duration: _dragOffset != 0 ? Duration.zero : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      left: (MediaQuery.of(context).size.width - cardW) / 2 + tx,
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: opacity,
          child: SizedBox(
            width: cardW,
            height: cardH,
            child: isCenter
                ? GestureDetector(
                    onTapUp: (details) {
                      final flipLeft = details.localPosition.dx < cardW * 0.5;
                      _flipCard(flipLeft: flipLeft);
                    },
                    child: AnimatedBuilder(
                      animation: _flipAnim,
                      builder: (_, __) {
                        final angle = _flipAnim.value * math.pi * _flipDirection;
                        final showBack = angle.abs() > math.pi / 2;
                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0012)
                            ..rotateY(angle),
                          child: showBack
                              ? Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()..rotateY(math.pi),
                                  child: _FlashcardFace(
                                    card: card,
                                    deckTheme: deckTheme,
                                    isBack: true,
                                    isCenter: true,
                                    translationLang: _translationLang,
                                    isTranslationOn: _isTranslationOn,
                                    isPlayingAudio: _playingWord == card.korean,
                                    onPlayAudio: () => _speakWord(card.korean),
                                  ),
                                )
                              : _FlashcardFace(
                                  card: card,
                                  deckTheme: deckTheme,
                                  isBack: false,
                                  isCenter: true,
                                  translationLang: _translationLang,
                                  isTranslationOn: _isTranslationOn,
                                  isPlayingAudio: _playingWord == card.korean,
                                  onPlayAudio: () => _speakWord(card.korean),
                                ),
                        );
                      },
                    ),
                  )
                : GestureDetector(
                    onTap: () {
                      final target = _currentIndex + rel;
                      if (target >= 0 && target < _cards.length) {
                        _goToIndex(target);
                      } else {
                        _goToIndex(actualIdx);
                      }
                    },
                    child: _FlashcardFace(
                      card: card,
                      deckTheme: deckTheme,
                      isBack: false,
                      isCenter: false,
                      translationLang: _translationLang,
                      isTranslationOn: _isTranslationOn,
                      isPlayingAudio: false,
                      onPlayAudio: () {},
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _FlashcardFace extends StatelessWidget {
  final PracticeWordItem card;
  final FlashcardDeckTheme deckTheme;
  final bool isBack;
  final bool isCenter;
  final String translationLang;
  final bool isTranslationOn;
  final bool isPlayingAudio;
  final VoidCallback onPlayAudio;

  const _FlashcardFace({
    required this.card,
    required this.deckTheme,
    required this.isBack,
    required this.isCenter,
    required this.translationLang,
    required this.isTranslationOn,
    required this.isPlayingAudio,
    required this.onPlayAudio,
  });

  @override
  Widget build(BuildContext context) {
    final meaning = card.meaningFor(translationLang);
    final isRtl = translationLang == 'ur';
    final hasImage = card.hasVisualMedia;

    return Container(
      decoration: BoxDecoration(
        color: deckTheme.bg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Warm Cream Inner Border
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: deckTheme.innerBorder, width: 2),
                ),
              ),
            ),
          ),
          // Card Content
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              children: [
                if (hasImage)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      card.korean,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: hasImage
                        ? WordMediaPreview(
                            word: card,
                            size: isBack ? 120 : 144,
                            hideWhenMissing: true,
                          )
                        : Text(
                            card.korean,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: card.korean.length > 10 ? 25 : 34,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                            ),
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Column(
                    children: [
                      if (!isBack) ...[
                        if (card.roman.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              '(${card.roman})',
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ] else ...[
                        if (isTranslationOn && translationLang != 'ko') ...[
                          Directionality(
                            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                            child: Text(
                              meaning,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                height: 1.2,
                              ),
                            ),
                          ),
                          if (meaning != card.english && card.english.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                card.english,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                        ] else if (card.roman.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              '(${card.roman})',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.autorenew_rounded,
                            size: 12,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              isBack ? 'Tap to flip back' : 'Tap to reveal meaning',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Bottom-right circular speaker button
          if (isCenter)
            Positioned(
              right: 16,
              bottom: 16,
              child: Material(
                color: isPlayingAudio ? deckTheme.speakerActiveBg : deckTheme.speakerBg,
                shape: CircleBorder(
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: isPlayingAudio ? 1 : 0.6),
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  onTap: onPlayAudio,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 38,
                    height: 38,
                    child: Icon(Icons.volume_up_rounded, color: Colors.white, size: 19),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
