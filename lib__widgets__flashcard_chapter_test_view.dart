import 'dart:math';
import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/books_library_models.dart';
import '../models/practice_models.dart';
import '../services/data_repository.dart';
import '../services/practice_progress_service.dart';
import 'practice_summary_views.dart';

class FlashcardTestResultData {
  final int score;
  final int total;
  final int percentage;
  final bool passed;
  final int durationSeconds;

  const FlashcardTestResultData({
    required this.score,
    required this.total,
    required this.percentage,
    required this.passed,
    required this.durationSeconds,
  });
}

class _TestOption {
  final String id;
  final String label;
  final String letter;
  final bool isCorrect;

  const _TestOption({
    required this.id,
    required this.label,
    required this.letter,
    required this.isCorrect,
  });
}

class _TestQuestion {
  final int index;
  final PracticeWordItem card;
  final List<_TestOption> options;

  const _TestQuestion({
    required this.index,
    required this.card,
    required this.options,
  });
}

class FlashcardChapterTestView extends StatefulWidget {
  final AppThemeConfig theme;
  final int chapter;
  final List<PracticeWordItem> cards;
  final EpsVocabDataset vocabDataset;
  final String selectedLang;
  final int attemptSeed;
  final ValueChanged<FlashcardTestResultData> onCompleteTest;

  const FlashcardChapterTestView({
    super.key,
    required this.theme,
    required this.chapter,
    required this.cards,
    required this.vocabDataset,
    required this.selectedLang,
    this.attemptSeed = 1,
    required this.onCompleteTest,
  });

  @override
  State<FlashcardChapterTestView> createState() => _FlashcardChapterTestViewState();
}

class _FlashcardChapterTestViewState extends State<FlashcardChapterTestView> {
  final Random _rng = Random();
  late List<_TestQuestion> _questions;
  final Map<int, String> _selectedAnswers = {};
  late DateTime _testStartedAt;

  @override
  void initState() {
    super.initState();
    _buildQuestions();
  }

  @override
  void didUpdateWidget(covariant FlashcardChapterTestView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chapter != widget.chapter || oldWidget.attemptSeed != widget.attemptSeed) {
      _selectedAnswers.clear();
      _buildQuestions();
    }
  }

  void _buildQuestions() {
    _testStartedAt = DateTime.now();
    final repo = DataRepository.instance;
    final cards = List<PracticeWordItem>.from(widget.cards)..shuffle(_rng);
    final fallbackPool = <PracticeWordItem>[
      ...repo.getPracticeWordsForChapter(widget.vocabDataset, widget.chapter == 1 ? 2 : 1),
      ...repo.getPracticeWordsForChapter(widget.vocabDataset, widget.chapter == 2 ? 3 : 2),
      ...repo.getPracticeWordsForChapter(widget.vocabDataset, widget.chapter == 3 ? 4 : 3),
    ];
    final allCandidates = [...widget.cards, ...fallbackPool];

    const letters = ['A', 'B', 'C', 'D'];
    final built = <_TestQuestion>[];

    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      final correctKo = card.korean.trim();
      final seenKo = <String>{correctKo};
      final pool = List<PracticeWordItem>.from(allCandidates)..shuffle(_rng);

      final distractors = <String>[];
      for (final cand in pool) {
        if (distractors.length >= 3) break;
        final cKo = cand.korean.trim();
        if (cKo.isEmpty || seenKo.contains(cKo)) continue;
        seenKo.add(cKo);
        distractors.add(cKo);
      }

      final rawOpts = [
        (id: 'c_$i', label: correctKo, isCorrect: true),
        for (int d = 0; d < distractors.length; d++)
          (id: 'd_${i}_$d', label: distractors[d], isCorrect: false),
      ]..shuffle(_rng);

      final opts = <_TestOption>[];
      for (int o = 0; o < rawOpts.length; o++) {
        opts.add(_TestOption(
          id: rawOpts[o].id,
          label: rawOpts[o].label,
          letter: o < letters.length ? letters[o] : 'A',
          isCorrect: rawOpts[o].isCorrect,
        ));
      }

      built.add(_TestQuestion(index: i, card: card, options: opts));
    }

    _questions = built;
  }

  String get _effectiveTargetLang {
    if (widget.selectedLang.isNotEmpty && widget.selectedLang != 'ko') {
      return widget.selectedLang;
    }
    return 'en';
  }

  void _selectOption(int qIndex, _TestOption opt) {
    if (_selectedAnswers.containsKey(qIndex)) return;
    setState(() {
      _selectedAnswers[qIndex] = opt.id;
    });
  }

  void _finishTest() {
    final total = _questions.length;
    if (total == 0 || _selectedAnswers.length < total) return;

    int correct = 0;
    for (final q in _questions) {
      final chosenId = _selectedAnswers[q.index];
      if (q.options.any((o) => o.id == chosenId && o.isCorrect)) {
        correct += 1;
      }
    }

    final pct = ((correct / total) * 100).round();
    final elapsed = DateTime.now().difference(_testStartedAt).inSeconds;
    widget.onCompleteTest(FlashcardTestResultData(
      score: correct,
      total: total,
      percentage: pct,
      passed: pct >= PracticeProgressService.kPassPercentage,
      durationSeconds: elapsed < 1 ? 1 : elapsed,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final cardBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final borderCol = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final total = _questions.length;
    final answered = _selectedAnswers.length;
    final allAnswered = total > 0 && answered >= total;
    final passRequired = total == 0
        ? 1
        : ((total * PracticeProgressService.kPassPercentage) / 100).ceil();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderCol),
            ),
            child: Row(
              children: [
                Icon(Icons.fact_check_rounded, size: 18, color: widget.theme.accentSolidColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Chapter ${widget.chapter} Test · Pass mark: $passRequired/$total (${PracticeProgressService.kPassPercentage}%)',
                    style: TextStyle(
                      color: titleCol,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '$answered/$total',
                  style: TextStyle(
                    color: widget.theme.accentSolidColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
            itemCount: _questions.length,
            itemBuilder: (_, idx) {
              final q = _questions[idx];
              final chosenId = _selectedAnswers[q.index];
              final isLocked = chosenId != null;
              final promptText = q.card.meaningFor(_effectiveTargetLang);
              final isRtl = _effectiveTargetLang == 'ur';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderCol),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: widget.theme.accentSolidColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Q${idx + 1}',
                            style: TextStyle(
                              color: widget.theme.accentSolidColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Directionality(
                            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                            child: Text(
                              promptText,
                              style: TextStyle(
                                color: titleCol,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (q.card.hasVisualMedia) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: WordMediaPreview(
                          word: q.card,
                          size: 96,
                          hideWhenMissing: true,
                          fallbackColor: widget.theme.accentSolidColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.6,
                      children: q.options.map((opt) {
                        final isChosen = chosenId == opt.id;
                        Color optBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
                        Color optBorder = borderCol;
                        Color optText = titleCol;
                        IconData? statusIcon;

                        if (isLocked) {
                          if (opt.isCorrect) {
                            optBg = const Color(0xFF10B981).withValues(alpha: 0.14);
                            optBorder = const Color(0xFF10B981);
                            optText = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46);
                            statusIcon = Icons.check_circle_rounded;
                          } else if (isChosen) {
                            optBg = const Color(0xFFEF4444).withValues(alpha: 0.14);
                            optBorder = const Color(0xFFEF4444);
                            optText = isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);
                            statusIcon = Icons.cancel_rounded;
                          } else {
                            optText = subCol.withValues(alpha: 0.55);
                          }
                        }

                        return Material(
                          color: optBg,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: isLocked ? null : () => _selectOption(q.index, opt),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: optBorder, width: 1.5),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: isLocked && opt.isCorrect
                                          ? const Color(0xFF10B981)
                                          : isLocked && isChosen
                                              ? const Color(0xFFEF4444)
                                              : widget.theme.accentSolidColor.withValues(alpha: 0.14),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        opt.letter,
                                        style: TextStyle(
                                          color: (isLocked && (opt.isCorrect || isChosen))
                                              ? Colors.white
                                              : widget.theme.accentSolidColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      opt.label,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: optText,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (statusIcon != null) ...[
                                    const SizedBox(width: 4),
                                    Icon(statusIcon, size: 16, color: optBorder),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: allAnswered ? _finishTest : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: allAnswered
                      ? widget.theme.accentSolidColor
                      : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  allAnswered ? 'View Test Result ($answered/$total)' : 'Answer All Questions ($answered/$total)',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
