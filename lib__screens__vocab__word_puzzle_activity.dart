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

class _PuzzleAnswerState {
  final List<int> placedTileIndices;
  final String assembled;
  final bool isCorrect;

  const _PuzzleAnswerState({
    required this.placedTileIndices,
    required this.assembled,
    required this.isCorrect,
  });
}

class WordPuzzleActivity extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;
  final VoidCallback? onGoHome;

  const WordPuzzleActivity({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
    this.onGoHome,
  });

  @override
  State<WordPuzzleActivity> createState() => _WordPuzzleActivityState();
}

class _WordPuzzleActivityState extends State<WordPuzzleActivity> {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  final Random _rng = Random();

  EpsVocabDataset? _vocab;
  PracticeMetaDataset? _meta;
  bool _loading = true;

  late VocabActivitySettings _vocabSettings;
  late String _translationLang;
  late bool _isTranslationOn;

  bool _showSummary = false;
  List<PracticeWordItem> _words = const [];
  List<List<String>> _tilesByIdx = const [];
  final Map<int, List<int>> _draftPlaced = {};
  final Map<int, _PuzzleAnswerState> _answers = {};
  int _currentIndex = 0;

  DateTime _startedAt = DateTime.now();
  int _durationSeconds = 1;
  int _completedSnapshot = 0;

  @override
  void initState() {
    super.initState();
    _translationLang = widget.settings.language;
    _isTranslationOn = widget.settings.language != 'ko';
    _vocabSettings = _progress.clampedSettingsFor(
      VocabActivityId.wordPuzzle,
      SequentialModuleId.wordPuzzle,
      focusModeEnabled: widget.settings.focusModeEnabled,
    );
    _loadData();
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
    _buildPuzzles();
  }

  String _cleanKoreanTarget(String raw) => raw.replaceAll(RegExp(r'\s+'), '').trim();

  void _buildPuzzles() {
    if (_vocab == null) return;
    final pool = DataRepository.instance.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter);
    final list = List<PracticeWordItem>.from(pool);
    if (_vocabSettings.orderMode == 'shuffle' && list.length > 1) {
      list.shuffle(_rng);
    }

    final tilesPerWord = <List<String>>[];
    for (final w in list) {
      final clean = _cleanKoreanTarget(w.korean);
      final chars = clean.runes.map((r) => String.fromCharCode(r)).toList();
      if (chars.length > 1) {
        final original = List<String>.from(chars);
        for (int tries = 0; tries < 10; tries++) {
          chars.shuffle(_rng);
          bool same = true;
          for (int i = 0; i < chars.length; i++) {
            if (chars[i] != original[i]) {
              same = false;
              break;
            }
          }
          if (!same) break;
        }
      }
      tilesPerWord.add(chars);
    }

    setState(() {
      _words = list;
      _tilesByIdx = tilesPerWord;
      _draftPlaced.clear();
      _answers.clear();
      _currentIndex = 0;
      _showSummary = false;
      _startedAt = DateTime.now();
    });
  }

  Future<void> _tapPoolTile(int tileIdx) async {
    if (_answers.containsKey(_currentIndex) || _currentIndex >= _words.length) return;
    final word = _words[_currentIndex];
    final tiles = _tilesByIdx[_currentIndex];
    final placed = List<int>.from(_draftPlaced[_currentIndex] ?? const []);
    if (placed.contains(tileIdx)) return;

    placed.add(tileIdx);
    setState(() {
      _draftPlaced[_currentIndex] = placed;
    });

    if (placed.length == tiles.length) {
      final assembled = placed.map((i) => tiles[i]).join();
      final target = _cleanKoreanTarget(word.korean);
      final isCorrect = assembled == target;

      if (isCorrect) {
        await _progress.recordWordCorrect(points: 15);
        TtsService.instance.speak(
          word.korean,
          speechSpeed: widget.settings.speechSpeed,
          pitch: widget.settings.voicePitch,
        );
      } else {
        await _progress.recordWordMistake();
        await _progress.recordMistake(
          activityType: MistakesBookActivityType.wordPuzzle,
          word: word.korean,
          question: 'Assemble Korean word for "${word.meaningFor(_translationLang)}"',
          userAnswer: assembled,
          correctAnswer: word.korean,
          chapter: _vocabSettings.chapter,
          roman: word.roman,
        );
      }

      if (!mounted) return;
      setState(() {
        _answers[_currentIndex] = _PuzzleAnswerState(
          placedTileIndices: placed,
          assembled: assembled,
          isCorrect: isCorrect,
        );
      });
    }
  }

  void _removePlacedAt(int slotIndex) {
    if (_answers.containsKey(_currentIndex)) return;
    final placed = List<int>.from(_draftPlaced[_currentIndex] ?? const []);
    if (slotIndex < 0 || slotIndex >= placed.length) return;
    placed.removeAt(slotIndex);
    setState(() => _draftPlaced[_currentIndex] = placed);
  }

  void _clearDraft() {
    if (_answers.containsKey(_currentIndex)) return;
    setState(() => _draftPlaced[_currentIndex] = []);
  }

  Future<void> _finishPuzzles() async {
    if (_words.isEmpty) return;
    final total = _words.length;
    final correct = _answers.values.where((a) => a.isCorrect).length;
    final pct = ((correct / total) * 100).round();
    final elapsed = DateTime.now().difference(_startedAt).inSeconds;
    await _progress.recordSessionComplete();
    await _progress.completeChapter(
      SequentialModuleId.wordPuzzle,
      _vocabSettings.chapter,
      pct,
    );
    final upd = _progress.progressFor(SequentialModuleId.wordPuzzle);
    if (!mounted) return;
    setState(() {
      _durationSeconds = elapsed < 1 ? 1 : elapsed;
      _completedSnapshot = upd.completedChapters.length;
      _showSummary = true;
    });
  }

  Future<void> _selectChapter(int ch) async {
    final upd = await _progress.updateActivitySettings(
      VocabActivityId.wordPuzzle,
      chapter: ch,
      book: ch > 30 ? 2 : 1,
    );
    if (!mounted) return;
    setState(() => _vocabSettings = upd);
    _buildPuzzles();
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

    final prog = _progress.progressFor(SequentialModuleId.wordPuzzle);
    final maxUnlocked = _progress.effectiveMaxUnlocked(
      SequentialModuleId.wordPuzzle,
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
              title: 'Word Puzzle',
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
                                    VocabActivityId.wordPuzzle,
                                    orderMode: next,
                                  );
                                  if (!mounted) return;
                                  setState(() => _vocabSettings = upd);
                                  _buildPuzzles();
                                },
                                onRestart: _buildPuzzles,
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
    final total = _words.length;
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
      onRetry: _buildPuzzles,
    );
  }

  Widget _buildBody(
    bool isDark,
    Color cardBg,
    Color borderCol,
    Color titleCol,
    Color subCol,
  ) {
    if (_words.isEmpty) {
      return const Center(child: Text('No words available'));
    }

    final current = _words[_currentIndex];
    final tiles = _tilesByIdx[_currentIndex];
    final ans = _answers[_currentIndex];
    final placed = ans?.placedTileIndices ?? (_draftPlaced[_currentIndex] ?? const []);
    final allAnswered = _answers.length >= _words.length;
    final isRtl = _translationLang == 'ur';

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
                    'Puzzle ${_currentIndex + 1} / ${_words.length}',
                    style: TextStyle(color: subCol, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Solved: ${_answers.length}/${_words.length}',
                    style: TextStyle(
                      color: widget.theme.accentSolidColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderCol),
                ),
                child: Column(
                  children: [
                    if (current.hasVisualMedia) ...[
                      WordMediaPreview(word: current, size: 112, hideWhenMissing: true),
                      const SizedBox(height: 10),
                    ],
                    if (_isTranslationOn)
                      Directionality(
                        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                        child: Text(
                          current.meaningFor(_translationLang),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: titleCol,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    if (current.roman.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '(${current.roman})',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: subCol,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Target Answer Assembly Slots
              Center(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: List.generate(tiles.length, (slotIdx) {
                    final hasTile = slotIdx < placed.length;
                    final ch = hasTile ? tiles[placed[slotIdx]] : '';
                    Color slotBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
                    Color slotBorder = borderCol;
                    Color slotText = titleCol;

                    if (ans != null) {
                      slotBg = ans.isCorrect
                          ? const Color(0xFF10B981).withValues(alpha: 0.16)
                          : const Color(0xFFEF4444).withValues(alpha: 0.16);
                      slotBorder = ans.isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444);
                      slotText = ans.isCorrect ? const Color(0xFF059669) : const Color(0xFFDC2626);
                    } else if (hasTile) {
                      slotBg = widget.theme.accentSolidColor.withValues(alpha: 0.14);
                      slotBorder = widget.theme.accentSolidColor;
                      slotText = widget.theme.accentSolidColor;
                    }

                    return InkWell(
                      onTap: (hasTile && ans == null) ? () => _removePlacedAt(slotIdx) : null,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 48,
                        height: 52,
                        decoration: BoxDecoration(
                          color: slotBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: slotBorder, width: 1.8),
                        ),
                        child: Center(
                          child: Text(
                            ch,
                            style: TextStyle(
                              color: slotText,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              if (ans != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: (ans.isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        ans.isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                        color: ans.isCorrect ? const Color(0xFF059669) : const Color(0xFFDC2626),
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        ans.isCorrect ? 'Correct! ${current.korean}' : 'Correct answer: ${current.korean}',
                        style: TextStyle(
                          color: ans.isCorrect ? const Color(0xFF059669) : const Color(0xFFDC2626),
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 16),
                // Scrambled Character Tiles Pool
                Center(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: List.generate(tiles.length, (tIdx) {
                      final used = placed.contains(tIdx);
                      return Material(
                        color: used
                            ? (isDark ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0))
                            : cardBg,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: used ? null : () => _tapPoolTile(tIdx),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: used ? Colors.transparent : widget.theme.accentSolidColor,
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                used ? '' : tiles[tIdx],
                                style: TextStyle(
                                  color: titleCol,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                if (placed.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton.icon(
                      onPressed: _clearDraft,
                      icon: const Icon(Icons.backspace_outlined, size: 17),
                      label: const Text('Clear Tiles', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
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
                    onPressed: _currentIndex > 0
                        ? () => setState(() => _currentIndex -= 1)
                        : null,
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
                  child: (_currentIndex >= _words.length - 1)
                      ? ElevatedButton.icon(
                          onPressed: allAnswered ? _finishPuzzles : null,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: widget.theme.accentSolidColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.check_circle_rounded, size: 18),
                          label: Text(
                            'Finish (${_answers.length}/${_words.length})',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () => setState(() => _currentIndex += 1),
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
