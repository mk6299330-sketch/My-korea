import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/app_themes.dart';
import '../../models/books_library_models.dart';
import '../../models/practice_models.dart';
import '../../services/data_repository.dart';
import '../../services/practice_progress_service.dart';
import '../../services/settings_service.dart';
import '../../services/tts_service.dart';
import '../../widgets/flashcard_chapter_test_view.dart';
import '../../widgets/practice_summary_views.dart';
import '../../widgets/themed_header.dart';
import '../../widgets/vocab_control_bar.dart';

enum _PicMatchStage { study, studyComplete, test, resultSummary }

class PictureMatchActivity extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;
  final VoidCallback? onGoHome;

  const PictureMatchActivity({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
    this.onGoHome,
  });

  @override
  State<PictureMatchActivity> createState() => _PictureMatchActivityState();
}

class _PictureMatchActivityState extends State<PictureMatchActivity> {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  final Random _rng = Random();

  EpsVocabDataset? _vocab;
  PracticeMetaDataset? _meta;
  bool _loading = true;

  late VocabActivitySettings _vocabSettings;
  late String _translationLang;
  late bool _isTranslationOn;

  _PicMatchStage _stage = _PicMatchStage.study;
  List<PracticeWordItem> _poolWords = const [];
  List<List<PracticeWordItem>> _pages = const [];
  int _pageIndex = 0;

  List<PracticeWordItem> _leftPictures = const [];
  List<PracticeWordItem> _rightWords = const [];

  String? _selectedPicKo;
  String? _selectedWordKo;
  final Set<String> _matchedWords = {};
  (String pic, String word)? _wrongPair;
  Timer? _wrongTimer;
  Timer? _advanceTimer;

  int _score = 0;
  DateTime _studyStartedAt = DateTime.now();
  int _studyWordsCount = 0;
  int _studyDurationSeconds = 1;
  int _completedTotalSnapshot = 0;
  int _testAttemptSeed = 1;
  FlashcardTestResultData? _testResult;

  @override
  void initState() {
    super.initState();
    _translationLang = widget.settings.language;
    _isTranslationOn = widget.settings.language != 'ko';
    _vocabSettings = _progress.clampedSettingsFor(
      VocabActivityId.pictureMatch,
      SequentialModuleId.pictureMatch,
      focusModeEnabled: widget.settings.focusModeEnabled,
    );
    _loadData();
  }

  @override
  void dispose() {
    _wrongTimer?.cancel();
    _advanceTimer?.cancel();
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
    _buildPages();
  }

  void _buildPages() {
    if (_vocab == null) return;
    final pool = DataRepository.instance.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter);
    final isShuffle = _vocabSettings.orderMode == 'shuffle';

    final pages = <List<PracticeWordItem>>[];
    if (_vocabSettings.chapter == 1 && pool.isNotEmpty) {
      bool isCountry(PracticeWordItem item) =>
          item.category.toLowerCase() == 'country' || (item.id >= 201 && item.id <= 218);

      final countries = pool.where(isCountry).toList();
      final characters = pool.where((it) => !isCountry(it)).toList();
      if (isShuffle) {
        countries.shuffle(_rng);
        characters.shuffle(_rng);
      }

      if (countries.length == 18) {
        pages.addAll([
          countries.sublist(0, 5),
          countries.sublist(5, 10),
          countries.sublist(10, 14),
          countries.sublist(14, 18),
        ]);
      } else {
        for (int i = 0; i < countries.length; i += 5) {
          pages.add(countries.sublist(i, min(i + 5, countries.length)));
        }
      }
      for (int i = 0; i < characters.length; i += 5) {
        pages.add(characters.sublist(i, min(i + 5, characters.length)));
      }
      if (isShuffle) pages.shuffle(_rng);
    } else {
      final list = List<PracticeWordItem>.from(pool);
      if (isShuffle) list.shuffle(_rng);
      for (int i = 0; i < list.length; i += 5) {
        pages.add(list.sublist(i, min(i + 5, list.length)));
      }
    }

    setState(() {
      _poolWords = pool;
      _pages = pages;
      _pageIndex = 0;
      _score = 0;
      _studyStartedAt = DateTime.now();
    });
    _setupCurrentPage();
  }

  void _setupCurrentPage() {
    _wrongTimer?.cancel();
    _advanceTimer?.cancel();
    if (_pages.isEmpty || _pageIndex >= _pages.length) {
      setState(() {
        _leftPictures = const [];
        _rightWords = const [];
      });
      return;
    }

    final batch = _pages[_pageIndex];
    final pics = List<PracticeWordItem>.from(batch)..shuffle(_rng);
    var words = List<PracticeWordItem>.from(batch)..shuffle(_rng);

    // Derangement check so row 0 isn't directly opposite its match
    if (batch.length > 1) {
      for (int tries = 0; tries < 25; tries++) {
        if (words[0].korean != pics[0].korean &&
            !List.generate(batch.length, (i) => words[i].korean == pics[i].korean).any((e) => e)) {
          break;
        }
        words.shuffle(_rng);
      }
      if (words[0].korean == pics[0].korean && words.length > 1) {
        final swap = words[1];
        words[1] = words[0];
        words[0] = swap;
      }
    }

    setState(() {
      _leftPictures = pics;
      _rightWords = words;
      _selectedPicKo = null;
      _selectedWordKo = null;
      _matchedWords.clear();
      _wrongPair = null;
    });
  }

  void _onTapPicture(PracticeWordItem picItem) {
    if (_matchedWords.contains(picItem.korean)) return;
    setState(() => _selectedPicKo = picItem.korean);
    if (_selectedWordKo != null) {
      _checkMatch(picItem.korean, _selectedWordKo!);
    }
  }

  void _onTapWord(PracticeWordItem wordItem) {
    if (_matchedWords.contains(wordItem.korean)) return;
    TtsService.instance.speak(
      wordItem.korean,
      speechSpeed: widget.settings.speechSpeed,
      pitch: widget.settings.voicePitch,
    );
    setState(() => _selectedWordKo = wordItem.korean);
    if (_selectedPicKo != null) {
      _checkMatch(_selectedPicKo!, wordItem.korean);
    }
  }

  Future<void> _checkMatch(String picKo, String wordKo) async {
    if (picKo == wordKo) {
      await _progress.recordWordCorrect(points: 10);
      if (!mounted) return;
      final batchLen = _leftPictures.length;
      setState(() {
        _matchedWords.add(picKo);
        _score += 10;
        _selectedPicKo = null;
        _selectedWordKo = null;
        _wrongPair = null;
      });

      if (_matchedWords.length >= batchLen && batchLen > 0) {
        await _progress.recordSessionComplete();
        _advanceTimer?.cancel();
        _advanceTimer = Timer(const Duration(milliseconds: 520), () {
          if (!mounted) return;
          if (_pageIndex + 1 < _pages.length) {
            setState(() => _pageIndex += 1);
            _setupCurrentPage();
          } else {
            _finishAllSets();
          }
        });
      }
    } else {
      await _progress.recordWordMistake();
      PracticeWordItem? target;
      for (final item in _leftPictures) {
        if (item.korean == picKo) {
          target = item;
          break;
        }
      }
      if (target != null) {
        await _progress.recordMistake(
          activityType: MistakesBookActivityType.pictureMatch,
          word: target.korean,
          question: 'Match picture for "${target.korean}" (${target.meaningFor(_translationLang)})',
          userAnswer: wordKo,
          correctAnswer: target.korean,
          chapter: _vocabSettings.chapter,
          roman: target.roman,
        );
      }
      if (!mounted) return;
      setState(() {
        _wrongPair = (picKo, wordKo);
        _selectedPicKo = null;
        _selectedWordKo = null;
      });
      _wrongTimer?.cancel();
      _wrongTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) setState(() => _wrongPair = null);
      });
    }
  }

  Future<void> _finishAllSets() async {
    await _progress.markStudyCompleted(SequentialModuleId.pictureMatch, _vocabSettings.chapter);
    final elapsed = DateTime.now().difference(_studyStartedAt).inSeconds;
    if (!mounted) return;
    setState(() {
      _studyWordsCount = _poolWords.length;
      _studyDurationSeconds = elapsed < 1 ? 1 : elapsed;
      _stage = _PicMatchStage.studyComplete;
    });
  }

  Future<void> _handleTestComplete(FlashcardTestResultData result) async {
    await _progress.completeChapter(
      SequentialModuleId.pictureMatch,
      _vocabSettings.chapter,
      result.percentage,
    );
    final upd = _progress.progressFor(SequentialModuleId.pictureMatch);
    if (!mounted) return;
    setState(() {
      _testResult = result;
      _completedTotalSnapshot = upd.completedChapters.length;
      _stage = _PicMatchStage.resultSummary;
    });
  }

  Future<void> _selectChapter(int ch) async {
    final upd = await _progress.updateActivitySettings(
      VocabActivityId.pictureMatch,
      chapter: ch,
      book: ch > 30 ? 2 : 1,
    );
    if (!mounted) return;
    setState(() {
      _vocabSettings = upd;
      _stage = _PicMatchStage.study;
    });
    _buildPages();
  }

  void _handleInternalBack() {
    TtsService.instance.stop();
    if (_stage == _PicMatchStage.test) {
      setState(() => _stage = _PicMatchStage.studyComplete);
      return;
    }
    if (_stage == _PicMatchStage.studyComplete || _stage == _PicMatchStage.resultSummary) {
      setState(() => _stage = _PicMatchStage.study);
      return;
    }
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final bodyBg = widget.theme.isDark ? kDarkAppBg : kLightAppBg;
    final progressState = _progress.progressFor(SequentialModuleId.pictureMatch);
    final maxUnlocked = _progress.effectiveMaxUnlocked(
      SequentialModuleId.pictureMatch,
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
              title: _stage == _PicMatchStage.test
                  ? 'Chapter ${_vocabSettings.chapter} Test'
                  : 'Picture Match',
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
                            if (_stage == _PicMatchStage.study)
                              VocabControlBar(
                                theme: widget.theme,
                                settings: _vocabSettings,
                                meta: _meta,
                                translationLang: _translationLang,
                                isTranslationOn: _isTranslationOn,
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
                                onToggleTranslation: () =>
                                    setState(() => _isTranslationOn = !_isTranslationOn),
                                onToggleOrderMode: () async {
                                  final next = _vocabSettings.orderMode == 'original'
                                      ? 'shuffle'
                                      : 'original';
                                  final upd = await _progress.updateActivitySettings(
                                    VocabActivityId.pictureMatch,
                                    orderMode: next,
                                  );
                                  if (!mounted) return;
                                  setState(() => _vocabSettings = upd);
                                  _buildPages();
                                },
                                onRestart: _buildPages,
                                onLockedChapterClick: (lockedCh) {
                                  showLockedChapterDialog(
                                    context,
                                    widget.theme,
                                    targetChapter: lockedCh,
                                    requiredChapter: lockedCh - 1,
                                  );
                                },
                              ),
                            Expanded(child: _buildBody()),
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

  Widget _buildBody() {
    if (_stage == _PicMatchStage.studyComplete) {
      return SingleChildScrollView(
        child: PracticeStudyCompleteCard(
          theme: widget.theme,
          chapter: _vocabSettings.chapter,
          metricLabel: 'Matched words',
          metricCount: _studyWordsCount,
          durationSeconds: _studyDurationSeconds,
          onStudyAgain: () {
            setState(() => _stage = _PicMatchStage.study);
            _buildPages();
          },
          onStartTest: () {
            setState(() {
              _testAttemptSeed += 1;
              _stage = _PicMatchStage.test;
            });
          },
        ),
      );
    }

    if (_stage == _PicMatchStage.test && _vocab != null) {
      return FlashcardChapterTestView(
        theme: widget.theme,
        chapter: _vocabSettings.chapter,
        cards: _poolWords,
        vocabDataset: _vocab!,
        selectedLang: _translationLang,
        attemptSeed: _testAttemptSeed,
        onCompleteTest: _handleTestComplete,
      );
    }

    if (_stage == _PicMatchStage.resultSummary && _testResult != null) {
      final res = _testResult!;
      final ch = _vocabSettings.chapter;
      return PracticeResultSummaryCard(
        theme: widget.theme,
        chapter: ch,
        koreanTitle: _meta?.koreanTitleFor(ch) ?? '',
        englishTitle: _meta?.englishTitleFor(ch) ?? 'Chapter $ch',
        showEnglishTitle: _isTranslationOn && _translationLang != 'ko',
        studyCountLabel: 'Matched Words',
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
          setState(() => _stage = _PicMatchStage.study);
          _buildPages();
        },
        onRetry: () {
          setState(() {
            _testAttemptSeed += 1;
            _stage = _PicMatchStage.test;
          });
        },
      );
    }

    if (_leftPictures.isEmpty) {
      return const Center(
        child: Text('No words available', style: TextStyle(fontWeight: FontWeight.w700)),
      );
    }

    final isDark = widget.theme.isDark;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(
            children: [
              Text(
                'Set ${_pageIndex + 1} / ${_pages.length}',
                style: TextStyle(color: subCol, fontSize: 12, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (_pageIndex + 1) / _pages.length,
                    minHeight: 6,
                    backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                    valueColor: AlwaysStoppedAnimation<Color>(widget.theme.accentSolidColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Score: $_score',
                style: TextStyle(
                  color: widget.theme.accentSolidColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < _leftPictures.length; i++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left Picture Tile
                Expanded(
                  child: _MatchTile(
                    bgColor: _matchedWords.contains(_leftPictures[i].korean)
                        ? const Color(0xFF10B981).withValues(alpha: 0.14)
                        : (_wrongPair?.$1 == _leftPictures[i].korean)
                            ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                            : (_selectedPicKo == _leftPictures[i].korean)
                                ? widget.theme.accentSolidColor.withValues(alpha: 0.15)
                                : cardBg,
                    borderColor: _matchedWords.contains(_leftPictures[i].korean)
                        ? const Color(0xFF10B981)
                        : (_wrongPair?.$1 == _leftPictures[i].korean)
                            ? const Color(0xFFEF4444)
                            : (_selectedPicKo == _leftPictures[i].korean)
                                ? widget.theme.accentSolidColor
                                : borderCol,
                    onTap: () => _onTapPicture(_leftPictures[i]),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_leftPictures[i].hasVisualMedia)
                          WordMediaPreview(
                            word: _leftPictures[i],
                            size: 72,
                            hideWhenMissing: true,
                          )
                        else
                          Text(
                            _isTranslationOn
                                ? _leftPictures[i].meaningFor(_translationLang)
                                : _leftPictures[i].roman,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleCol,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Right Word Tile
                Expanded(
                  child: _MatchTile(
                    bgColor: _matchedWords.contains(_rightWords[i].korean)
                        ? const Color(0xFF10B981).withValues(alpha: 0.14)
                        : (_wrongPair?.$2 == _rightWords[i].korean)
                            ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                            : (_selectedWordKo == _rightWords[i].korean)
                                ? widget.theme.accentSolidColor.withValues(alpha: 0.15)
                                : cardBg,
                    borderColor: _matchedWords.contains(_rightWords[i].korean)
                        ? const Color(0xFF10B981)
                        : (_wrongPair?.$2 == _rightWords[i].korean)
                            ? const Color(0xFFEF4444)
                            : (_selectedWordKo == _rightWords[i].korean)
                                ? widget.theme.accentSolidColor
                                : borderCol,
                    onTap: () => _onTapWord(_rightWords[i]),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _rightWords[i].korean,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titleCol,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (_rightWords[i].roman.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            '(${_rightWords[i].roman})',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subCol,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _MatchTile extends StatelessWidget {
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget child;

  const _MatchTile({
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 1.6),
          ),
          child: child,
        ),
      ),
    );
  }
}
