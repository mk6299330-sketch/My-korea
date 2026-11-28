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
import '../../widgets/themed_header.dart';
import '../../widgets/vocab_control_bar.dart';

class WordMatchActivity extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;

  const WordMatchActivity({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
  });

  @override
  State<WordMatchActivity> createState() => _WordMatchActivityState();
}

class _WordMatchActivityState extends State<WordMatchActivity> {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  final Random _rng = Random();

  EpsVocabDataset? _vocab;
  PracticeMetaDataset? _meta;
  bool _loading = true;

  late VocabActivitySettings _vocabSettings;
  late String _translationLang;
  late bool _isTranslationOn;

  int _sessionRound = 0;
  int _score = 0;

  List<PracticeWordItem> _batch = const [];
  List<PracticeWordItem> _leftWords = const [];
  List<PracticeWordItem> _rightMeanings = const [];

  String? _selectedKo;
  String? _selectedMeaningKo;
  final Set<String> _matchedKeys = {};
  (String ko, String mKo)? _wrongPair;
  Timer? _wrongTimer;

  @override
  void initState() {
    super.initState();
    _translationLang = widget.settings.language;
    _isTranslationOn = widget.settings.language != 'ko';
    _vocabSettings = _progress.settingsFor(VocabActivityId.wordMatch);
    _loadData();
  }

  @override
  void dispose() {
    _wrongTimer?.cancel();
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
    _buildRound();
  }

  void _buildRound() {
    _wrongTimer?.cancel();
    if (_vocab == null) return;
    final pool = DataRepository.instance.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter);
    if (pool.isEmpty) {
      setState(() {
        _batch = const [];
        _leftWords = const [];
        _rightMeanings = const [];
      });
      return;
    }

    final list = List<PracticeWordItem>.from(pool);
    if (_vocabSettings.orderMode == 'shuffle' && list.length > 1) {
      list.shuffle(_rng);
    }

    final startIdx = (_sessionRound * 5) % list.length;
    var slice = list.sublist(startIdx, min(startIdx + 5, list.length));
    if (slice.length < 3 && list.length >= 3) {
      slice = list.sublist(0, min(5, list.length));
    }

    final left = List<PracticeWordItem>.from(slice)..shuffle(_rng);
    final right = List<PracticeWordItem>.from(slice)..shuffle(_rng);
    if (slice.length > 1) {
      for (int tries = 0; tries < 25; tries++) {
        if (right[0].korean != left[0].korean &&
            !List.generate(slice.length, (i) => right[i].korean == left[i].korean).any((e) => e)) {
          break;
        }
        right.shuffle(_rng);
      }
      if (right[0].korean == left[0].korean && right.length > 1) {
        final swap = right[1];
        right[1] = right[0];
        right[0] = swap;
      }
    }

    setState(() {
      _batch = slice;
      _leftWords = left;
      _rightMeanings = right;
      _selectedKo = null;
      _selectedMeaningKo = null;
      _matchedKeys.clear();
      _wrongPair = null;
    });
  }

  void _onTapKorean(PracticeWordItem item) {
    if (_matchedKeys.contains(item.korean)) return;
    TtsService.instance.speak(
      item.korean,
      speechSpeed: widget.settings.speechSpeed,
      pitch: widget.settings.voicePitch,
    );
    setState(() => _selectedKo = item.korean);
    if (_selectedMeaningKo != null) {
      _checkMatch(item.korean, _selectedMeaningKo!);
    }
  }

  void _onTapMeaning(PracticeWordItem item) {
    if (_matchedKeys.contains(item.korean)) return;
    setState(() => _selectedMeaningKo = item.korean);
    if (_selectedKo != null) {
      _checkMatch(_selectedKo!, item.korean);
    }
  }

  Future<void> _checkMatch(String ko, String meaningOwnerKo) async {
    if (ko == meaningOwnerKo) {
      await _progress.recordWordCorrect(points: 10);
      if (!mounted) return;
      setState(() {
        _matchedKeys.add(ko);
        _score += 10;
        _selectedKo = null;
        _selectedMeaningKo = null;
        _wrongPair = null;
      });
      if (_matchedKeys.length >= _batch.length && _batch.isNotEmpty) {
        await _progress.recordSessionComplete();
      }
    } else {
      await _progress.recordWordMistake();
      final target = _batch.firstWhere((b) => b.korean == ko);
      final chosen = _batch.firstWhere((b) => b.korean == meaningOwnerKo);
      await _progress.recordMistake(
        activityType: MistakesBookActivityType.wordMatch,
        word: target.korean,
        question: 'Match definition for "${target.korean}"',
        userAnswer: chosen.meaningFor(_translationLang),
        correctAnswer: target.meaningFor(_translationLang),
        chapter: _vocabSettings.chapter,
        roman: target.roman,
      );
      if (!mounted) return;
      setState(() {
        _wrongPair = (ko, meaningOwnerKo);
        _selectedKo = null;
        _selectedMeaningKo = null;
      });
      _wrongTimer?.cancel();
      _wrongTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) setState(() => _wrongPair = null);
      });
    }
  }

  Future<void> _selectChapter(int ch) async {
    final upd = await _progress.updateActivitySettings(
      VocabActivityId.wordMatch,
      chapter: ch,
      book: ch > 30 ? 2 : 1,
    );
    if (!mounted) return;
    setState(() {
      _vocabSettings = upd;
      _sessionRound = 0;
    });
    _buildRound();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final isComplete = _batch.isNotEmpty && _matchedKeys.length >= _batch.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: Container(
        color: bodyBg,
        child: Column(
          children: [
            ThemedHeader(
              title: 'Word Match',
              theme: widget.theme,
              onBack: widget.onBack,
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
                            VocabControlBar(
                              theme: widget.theme,
                              settings: _vocabSettings,
                              meta: _meta,
                              translationLang: _translationLang,
                              isTranslationOn: _isTranslationOn,
                              focusModeEnabled: false,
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
                                  VocabActivityId.wordMatch,
                                  orderMode: next,
                                );
                                if (!mounted) return;
                                setState(() {
                                  _vocabSettings = upd;
                                  _sessionRound = 0;
                                });
                                _buildRound();
                              },
                              onRestart: _buildRound,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Round ${_sessionRound + 1} · Matched ${_matchedKeys.length}/${_batch.length}',
                                    style: TextStyle(
                                      color: subCol,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Score: $_score',
                                    style: TextStyle(
                                      color: widget.theme.accentSolidColor,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: _leftWords.isEmpty
                                  ? const Center(child: Text('No words available'))
                                  : ListView.separated(
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                                      itemCount: _leftWords.length,
                                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                                      itemBuilder: (_, i) {
                                        final leftItem = _leftWords[i];
                                        final rightItem = _rightMeanings[i];
                                        final leftMatched = _matchedKeys.contains(leftItem.korean);
                                        final rightMatched = _matchedKeys.contains(rightItem.korean);
                                        final isRtl = _translationLang == 'ur';

                                        return IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(
                                                child: Material(
                                                  color: leftMatched
                                                      ? const Color(0xFF10B981).withValues(alpha: 0.14)
                                                      : (_wrongPair?.$1 == leftItem.korean)
                                                          ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                                                          : (_selectedKo == leftItem.korean)
                                                              ? widget.theme.accentSolidColor
                                                                  .withValues(alpha: 0.15)
                                                              : cardBg,
                                                  borderRadius: BorderRadius.circular(16),
                                                  child: InkWell(
                                                    onTap: () => _onTapKorean(leftItem),
                                                    borderRadius: BorderRadius.circular(16),
                                                    child: Container(
                                                      constraints: const BoxConstraints(minHeight: 72),
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 12, vertical: 10),
                                                      decoration: BoxDecoration(
                                                        borderRadius: BorderRadius.circular(16),
                                                        border: Border.all(
                                                          color: leftMatched
                                                              ? const Color(0xFF10B981)
                                                              : (_wrongPair?.$1 == leftItem.korean)
                                                                  ? const Color(0xFFEF4444)
                                                                  : (_selectedKo == leftItem.korean)
                                                                      ? widget.theme.accentSolidColor
                                                                      : borderCol,
                                                          width: 1.6,
                                                        ),
                                                      ),
                                                      child: Column(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        children: [
                                                          Text(
                                                            leftItem.korean,
                                                            textAlign: TextAlign.center,
                                                            style: TextStyle(
                                                              color: titleCol,
                                                              fontSize: 16,
                                                              fontWeight: FontWeight.w900,
                                                            ),
                                                          ),
                                                          if (leftItem.roman.isNotEmpty)
                                                            Text(
                                                              '(${leftItem.roman})',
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
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Material(
                                                  color: rightMatched
                                                      ? const Color(0xFF10B981).withValues(alpha: 0.14)
                                                      : (_wrongPair?.$2 == rightItem.korean)
                                                          ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                                                          : (_selectedMeaningKo == rightItem.korean)
                                                              ? widget.theme.accentSolidColor
                                                                  .withValues(alpha: 0.15)
                                                              : cardBg,
                                                  borderRadius: BorderRadius.circular(16),
                                                  child: InkWell(
                                                    onTap: () => _onTapMeaning(rightItem),
                                                    borderRadius: BorderRadius.circular(16),
                                                    child: Container(
                                                      constraints: const BoxConstraints(minHeight: 72),
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 12, vertical: 10),
                                                      decoration: BoxDecoration(
                                                        borderRadius: BorderRadius.circular(16),
                                                        border: Border.all(
                                                          color: rightMatched
                                                              ? const Color(0xFF10B981)
                                                              : (_wrongPair?.$2 == rightItem.korean)
                                                                  ? const Color(0xFFEF4444)
                                                                  : (_selectedMeaningKo ==
                                                                          rightItem.korean)
                                                                      ? widget.theme.accentSolidColor
                                                                      : borderCol,
                                                          width: 1.6,
                                                        ),
                                                      ),
                                                      child: Center(
                                                        child: Directionality(
                                                          textDirection: isRtl
                                                              ? TextDirection.rtl
                                                              : TextDirection.ltr,
                                                          child: Text(
                                                            _isTranslationOn
                                                                ? rightItem.meaningFor(_translationLang)
                                                                : rightItem.roman,
                                                            textAlign: TextAlign.center,
                                                            maxLines: 3,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              color: titleCol,
                                                              fontSize: 13.5,
                                                              fontWeight: FontWeight.w800,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            if (isComplete)
                              SafeArea(
                                top: false,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                                  child: SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        setState(() => _sessionRound += 1);
                                        _buildRound();
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF10B981),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                      ),
                                      icon: const Icon(Icons.arrow_forward_rounded),
                                      label: const Text(
                                        'Next Set',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                  ),
                                ),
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
}
