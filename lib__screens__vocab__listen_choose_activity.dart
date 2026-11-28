import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/app_themes.dart';
import '../../models/books_library_models.dart';
import '../../models/practice_models.dart';
import '../../services/data_repository.dart';
import '../../services/practice_progress_service.dart';
import '../../services/settings_service.dart';
import '../../services/tts_service.dart';
import '../../widgets/practice_summary_views.dart';
import '../../widgets/themed_header.dart';
import '../../widgets/vocab_control_bar.dart';

class ListenChooseActivity extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;
  final VoidCallback? onGoHome;

  const ListenChooseActivity({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
    this.onGoHome,
  });

  @override
  State<ListenChooseActivity> createState() => _ListenChooseActivityState();
}

class _ListenChooseActivityState extends State<ListenChooseActivity>
    with SingleTickerProviderStateMixin {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  final Random _rng = Random();

  EpsVocabDataset? _vocab;
  PracticeMetaDataset? _meta;
  bool _loading = true;

  late VocabActivitySettings _vocabSettings;
  late String _translationLang;
  late bool _isTranslationOn;

  bool _showSummary = false;
  List<PracticeWordItem> _questions = const [];
  List<List<String>> _optionsByIdx = const [];
  final Map<int, ({String selected, bool isCorrect})> _answers = {};
  int _currentIndex = 0;

  DateTime _startedAt = DateTime.now();
  int _durationSeconds = 1;
  int _completedSnapshot = 0;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _translationLang = widget.settings.language;
    _isTranslationOn = widget.settings.language != 'ko';
    _vocabSettings = _progress.clampedSettingsFor(
      VocabActivityId.listenChoose,
      SequentialModuleId.listenChoose,
      focusModeEnabled: widget.settings.focusModeEnabled,
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _loadData();
  }

  @override
  void dispose() {
    _pulseController.dispose();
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
    _buildQuiz();
  }

  void _buildQuiz() {
    if (_vocab == null) return;
    final repo = DataRepository.instance;
    final pool = repo.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter);
    final list = List<PracticeWordItem>.from(pool);
    if (_vocabSettings.orderMode == 'shuffle' && list.length > 1) {
      list.shuffle(_rng);
    }

    final fallback = <PracticeWordItem>[
      ...repo.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter == 1 ? 2 : 1),
      ...repo.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter == 2 ? 3 : 2),
    ];
    final allCands = [...pool, ...fallback];

    final optLists = <List<String>>[];
    for (final word in list) {
      final seen = <String>{word.korean};
      final cands = List<PracticeWordItem>.from(allCands)..shuffle(_rng);
      final opts = <String>[word.korean];
      for (final c in cands) {
        if (opts.length >= 4) break;
        if (!seen.contains(c.korean) && c.korean.isNotEmpty) {
          seen.add(c.korean);
          opts.add(c.korean);
        }
      }
      opts.shuffle(_rng);
      optLists.add(opts);
    }

    setState(() {
      _questions = list;
      _optionsByIdx = optLists;
      _answers.clear();
      _currentIndex = 0;
      _showSummary = false;
      _startedAt = DateTime.now();
    });

    if (list.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 280), () {
        if (mounted && !_showSummary) _playCurrentAudio();
      });
    }
  }

  Future<void> _playCurrentAudio() async {
    if (_currentIndex >= _questions.length) return;
    final word = _questions[_currentIndex];
    await TtsService.instance.speak(
      word.korean,
      speechSpeed: (widget.settings.speechSpeed * 0.85).clamp(0.45, 1.3),
      pitch: widget.settings.voicePitch,
    );
  }

  Future<void> _selectOption(String opt) async {
    if (_answers.containsKey(_currentIndex) || _currentIndex >= _questions.length) return;
    final current = _questions[_currentIndex];
    final isCorrect = opt == current.korean;

    if (isCorrect) {
      await _progress.recordWordCorrect(points: 10);
    } else {
      await _progress.recordWordMistake();
      await _progress.recordMistake(
        activityType: MistakesBookActivityType.listenChoose,
        word: current.korean,
        question: 'Listen and choose Korean word',
        userAnswer: opt,
        correctAnswer: current.korean,
        chapter: _vocabSettings.chapter,
        roman: current.roman,
      );
    }

    if (!mounted) return;
    setState(() {
      _answers[_currentIndex] = (selected: opt, isCorrect: isCorrect);
    });
  }

  void _moveToIndex(int nextIdx) {
    setState(() => _currentIndex = nextIdx);
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted && !_showSummary) _playCurrentAudio();
    });
  }

  Future<void> _finishQuiz() async {
    if (_questions.isEmpty) return;
    await TtsService.instance.stop();
    final total = _questions.length;
    final correct = _answers.values.where((a) => a.isCorrect).length;
    final pct = ((correct / total) * 100).round();
    final elapsed = DateTime.now().difference(_startedAt).inSeconds;
    await _progress.recordSessionComplete();
    await _progress.completeChapter(
      SequentialModuleId.listenChoose,
      _vocabSettings.chapter,
      pct,
    );
    final upd = _progress.progressFor(SequentialModuleId.listenChoose);
    if (!mounted) return;
    setState(() {
      _durationSeconds = elapsed < 1 ? 1 : elapsed;
      _completedSnapshot = upd.completedChapters.length;
      _showSummary = true;
    });
  }

  Future<void> _selectChapter(int ch) async {
    final upd = await _progress.updateActivitySettings(
      VocabActivityId.listenChoose,
      chapter: ch,
      book: ch > 30 ? 2 : 1,
    );
    if (!mounted) return;
    setState(() => _vocabSettings = upd);
    _buildQuiz();
  }

  void _handleInternalBack() {
    TtsService.instance.stop();
    if (_showSummary) {
      setState(() => _showSummary = false);
      return;
    }
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final prog = _progress.progressFor(SequentialModuleId.listenChoose);
    final maxUnlocked = _progress.effectiveMaxUnlocked(
      SequentialModuleId.listenChoose,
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
              title: 'Listen & Choose',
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
                            if (!_showSummary)
                              VocabControlBar(
                                theme: widget.theme,
                                settings: _vocabSettings,
                                meta: _meta,
                                translationLang: _translationLang,
                                isTranslationOn: _isTranslationOn,
                                maxUnlockedChapter: maxUnlocked,
                                completedChapters: prog.completedChapters,
                                focusModeEnabled: widget.settings.focusModeEnabled,
                                onSelectChapter: _selectChapter,
                                onChangeTranslationLang: (c) {
                                  setState(() {
                                    _translationLang = c;
                                    _isTranslationOn = c != 'ko';
                                  });
                                },
                                onToggleTranslation: () =>
                                    setState(() => _isTranslationOn = !_isTranslationOn),
                                onToggleOrderMode: () async {
                                  final next = _vocabSettings.orderMode == 'original'
                                      ? 'shuffle'
                                      : 'original';
                                  final upd = await _progress.updateActivitySettings(
                                    VocabActivityId.listenChoose,
                                    orderMode: next,
                                  );
                                  if (!mounted) return;
                                  setState(() => _vocabSettings = upd);
                                  _buildQuiz();
                                },
                                onRestart: _buildQuiz,
                                onLockedChapterClick: (lockedCh) {
                                  showLockedChapterDialog(
                                    context,
                                    widget.theme,
                                    targetChapter: lockedCh,
                                    requiredChapter: lockedCh - 1,
                                  );
                                },
                              ),
                            Expanded(
                              child: _showSummary
                                  ? _buildSummary()
                                  : _buildBody(isDark, cardBg, borderCol, titleCol, subCol),
                            ),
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

  Widget _buildSummary() {
    final total = _questions.length;
    final correct = _answers.values.where((a) => a.isCorrect).length;
    final pct = total > 0 ? ((correct / total) * 100).round() : 0;
    final ch = _vocabSettings.chapter;

    return PracticeResultSummaryCard(
      theme: widget.theme,
      chapter: ch,
      koreanTitle: _meta?.koreanTitleFor(ch) ?? '',
      englishTitle: _meta?.englishTitleFor(ch) ?? 'Chapter $ch',
      showEnglishTitle: _isTranslationOn && _translationLang != 'ko',
      wordsStudied: total,
      studyDurationSeconds: _durationSeconds,
      totalCompletedChapters: _completedSnapshot,
      score: correct,
      total: total,
      percentage: pct,
      passed: pct >= PracticeProgressService.kPassPercentage,
      motivationalMessage: _meta?.motivationalFor(ch) ?? '',
      onHome: widget.onGoHome ?? widget.onBack,
      onNextChapter: () {
        if (ch >= 60) {
          showCourseCompletedDialog(context, widget.theme);
        } else {
          _selectChapter(ch + 1);
        }
      },
      onRetry: _buildQuiz,
    );
  }

  Widget _buildBody(
    bool isDark,
    Color cardBg,
    Color borderCol,
    Color titleCol,
    Color subCol,
  ) {
    if (_questions.isEmpty) {
      return const Center(child: Text('No words available'));
    }

    final current = _questions[_currentIndex];
    final options = _optionsByIdx[_currentIndex];
    final ans = _answers[_currentIndex];
    final allAnswered = _answers.length >= _questions.length;
    const letters = ['A', 'B', 'C', 'D'];

    return Column(
      children: [
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_currentIndex + 1} / ${_questions.length}',
                    style: TextStyle(color: subCol, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Answered: ${_answers.length}/${_questions.length}',
                    style: TextStyle(
                      color: widget.theme.accentSolidColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Animated Speaker Trigger Stage
              Container(
                padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderCol),
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _playCurrentAudio,
                      child: SizedBox(
                        width: 104,
                        height: 104,
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (_, __) {
                            final v1 = _pulseController.value;
                            final v2 = (v1 + 0.5) % 1.0;
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.scale(
                                  scale: 0.75 + v1 * 0.55,
                                  child: Container(
                                    width: 88,
                                    height: 88,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFF3B82F6)
                                            .withValues(alpha: (1 - v1) * 0.45),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                                Transform.scale(
                                  scale: 0.75 + v2 * 0.55,
                                  child: Container(
                                    width: 88,
                                    height: 88,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFF3B82F6)
                                            .withValues(alpha: (1 - v2) * 0.45),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.volume_up_rounded,
                                    size: 38,
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap speaker to listen again',
                      style: TextStyle(color: subCol, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    if (ans != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: (ans.isCorrect
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF3B82F6))
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _isTranslationOn && _translationLang != 'ko'
                              ? '${current.korean} (${current.roman}) — ${current.meaningFor(_translationLang)}'
                              : '${current.korean} (${current.roman})',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: titleCol,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (int i = 0; i < options.length; i++) ...[
                _ListenOptionTile(
                  letter: i < letters.length ? letters[i] : 'A',
                  label: options[i],
                  isLocked: ans != null,
                  isCorrect: options[i] == current.korean,
                  isChosen: ans?.selected == options[i],
                  isDark: isDark,
                  cardBg: cardBg,
                  borderCol: borderCol,
                  titleCol: titleCol,
                  accentColor: widget.theme.accentSolidColor,
                  onTap: () => _selectOption(options[i]),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _currentIndex > 0 ? () => _moveToIndex(_currentIndex - 1) : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('Previous', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: (_currentIndex >= _questions.length - 1)
                      ? ElevatedButton.icon(
                          onPressed: allAnswered ? _finishQuiz : null,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: widget.theme.accentSolidColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.check_circle_rounded, size: 18),
                          label: Text(
                            'Finish (${_answers.length}/${_questions.length})',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () => _moveToIndex(_currentIndex + 1),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: widget.theme.accentSolidColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.chevron_right_rounded),
                          label: const Text('Next', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ListenOptionTile extends StatelessWidget {
  final String letter;
  final String label;
  final bool isLocked;
  final bool isCorrect;
  final bool isChosen;
  final bool isDark;
  final Color cardBg;
  final Color borderCol;
  final Color titleCol;
  final Color accentColor;
  final VoidCallback onTap;

  const _ListenOptionTile({
    required this.letter,
    required this.label,
    required this.isLocked,
    required this.isCorrect,
    required this.isChosen,
    required this.isDark,
    required this.cardBg,
    required this.borderCol,
    required this.titleCol,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = cardBg;
    Color bCol = borderCol;
    Color tCol = titleCol;
    IconData? trailingIcon;

    if (isLocked) {
      if (isCorrect) {
        bg = const Color(0xFF10B981).withValues(alpha: 0.14);
        bCol = const Color(0xFF10B981);
        tCol = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46);
        trailingIcon = Icons.check_circle_rounded;
      } else if (isChosen) {
        bg = const Color(0xFFEF4444).withValues(alpha: 0.14);
        bCol = const Color(0xFFEF4444);
        tCol = isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);
        trailingIcon = Icons.cancel_rounded;
      }
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: isLocked ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: bCol, width: 1.6),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isLocked && isCorrect
                      ? const Color(0xFF10B981)
                      : isLocked && isChosen
                          ? const Color(0xFFEF4444)
                          : accentColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: (isLocked && (isCorrect || isChosen)) ? Colors.white : accentColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: tCol,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (trailingIcon != null) Icon(trailingIcon, color: bCol, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
