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
import '../../widgets/practice_summary_views.dart';
import '../../widgets/themed_header.dart';
import '../../widgets/vocab_control_bar.dart';

class _MemoryCardItem {
  final String id;
  final String pairKey;
  final bool isKorean;
  final PracticeWordItem word;

  const _MemoryCardItem({
    required this.id,
    required this.pairKey,
    required this.isKorean,
    required this.word,
  });
}

class MemoryMatchActivity extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;

  const MemoryMatchActivity({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
  });

  @override
  State<MemoryMatchActivity> createState() => _MemoryMatchActivityState();
}

class _MemoryMatchActivityState extends State<MemoryMatchActivity> {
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
  List<_MemoryCardItem> _cards = const [];
  final List<String> _flippedIds = [];
  final Set<String> _matchedKeys = {};
  bool _isEvaluating = false;
  Timer? _evalTimer;

  @override
  void initState() {
    super.initState();
    _translationLang = widget.settings.language;
    _isTranslationOn = widget.settings.language != 'ko';
    _vocabSettings = _progress.settingsFor(VocabActivityId.memoryMatch);
    _loadData();
  }

  @override
  void dispose() {
    _evalTimer?.cancel();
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
    _evalTimer?.cancel();
    if (_vocab == null) return;
    final pool = DataRepository.instance.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter);
    if (pool.isEmpty) {
      setState(() {
        _batch = const [];
        _cards = const [];
      });
      return;
    }

    final list = List<PracticeWordItem>.from(pool);
    if (_vocabSettings.orderMode == 'shuffle' && list.length > 1) {
      list.shuffle(_rng);
    }

    final startIdx = (_sessionRound * 4) % list.length;
    var slice = list.sublist(startIdx, min(startIdx + 4, list.length));
    if (slice.length < 2 && list.length >= 2) {
      slice = list.sublist(0, min(4, list.length));
    }

    final cards = <_MemoryCardItem>[];
    for (final w in slice) {
      cards.add(_MemoryCardItem(
        id: 'ko_${w.id}_${w.korean}',
        pairKey: w.korean,
        isKorean: true,
        word: w,
      ));
      cards.add(_MemoryCardItem(
        id: 'en_${w.id}_${w.korean}',
        pairKey: w.korean,
        isKorean: false,
        word: w,
      ));
    }
    cards.shuffle(_rng);

    setState(() {
      _batch = slice;
      _cards = cards;
      _flippedIds.clear();
      _matchedKeys.clear();
      _isEvaluating = false;
    });
  }

  void _onTapCard(_MemoryCardItem card) {
    if (_isEvaluating || _matchedKeys.contains(card.pairKey) || _flippedIds.contains(card.id)) {
      return;
    }

    if (card.isKorean) {
      TtsService.instance.speak(
        card.word.korean,
        speechSpeed: widget.settings.speechSpeed,
        pitch: widget.settings.voicePitch,
      );
    }

    setState(() => _flippedIds.add(card.id));

    if (_flippedIds.length == 2) {
      _isEvaluating = true;
      final firstId = _flippedIds[0];
      final first = _cards.firstWhere((c) => c.id == firstId);
      final second = card;

      if (first.pairKey == second.pairKey) {
        _evalTimer = Timer(const Duration(milliseconds: 420), () async {
          await _progress.recordWordCorrect(points: 10);
          if (!mounted) return;
          setState(() {
            _matchedKeys.add(card.pairKey);
            _score += 10;
            _flippedIds.clear();
            _isEvaluating = false;
          });
          if (_matchedKeys.length == _batch.length && _batch.isNotEmpty) {
            await _progress.recordSessionComplete();
          }
        });
      } else {
        _evalTimer = Timer(const Duration(milliseconds: 800), () async {
          await _progress.recordWordMistake();
          if (!mounted) return;
          setState(() {
            _flippedIds.clear();
            _isEvaluating = false;
          });
        });
      }
    }
  }

  Future<void> _selectChapter(int ch) async {
    final upd = await _progress.updateActivitySettings(
      VocabActivityId.memoryMatch,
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
              title: 'Memory Match',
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
                                  VocabActivityId.memoryMatch,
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
                              child: _cards.isEmpty
                                  ? const Center(child: Text('No words available'))
                                  : GridView.builder(
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 10,
                                        mainAxisSpacing: 10,
                                        childAspectRatio: 1.32,
                                      ),
                                      itemCount: _cards.length,
                                      itemBuilder: (_, idx) {
                                        final c = _cards[idx];
                                        final isMatched = _matchedKeys.contains(c.pairKey);
                                        final isFlipped = _flippedIds.contains(c.id);
                                        final faceUp = isMatched || isFlipped;

                                        return Material(
                                          color: isMatched
                                              ? const Color(0xFF10B981).withValues(alpha: 0.14)
                                              : faceUp
                                                  ? cardBg
                                                  : widget.theme.accentSolidColor,
                                          borderRadius: BorderRadius.circular(18),
                                          child: InkWell(
                                            onTap: () => _onTapCard(c),
                                            borderRadius: BorderRadius.circular(18),
                                            child: Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(18),
                                                border: Border.all(
                                                  color: isMatched
                                                      ? const Color(0xFF10B981)
                                                      : faceUp
                                                          ? widget.theme.accentSolidColor
                                                          : borderCol,
                                                  width: 1.6,
                                                ),
                                              ),
                                              child: faceUp
                                                  ? Column(
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      children: [
                                                        if (c.isKorean) ...[
                                                          Text(
                                                            c.word.korean,
                                                            textAlign: TextAlign.center,
                                                            maxLines: 2,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              color: titleCol,
                                                              fontSize: 17,
                                                              fontWeight: FontWeight.w900,
                                                            ),
                                                          ),
                                                          if (c.word.roman.isNotEmpty)
                                                            Text(
                                                              '(${c.word.roman})',
                                                              maxLines: 1,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: TextStyle(
                                                                color: subCol,
                                                                fontSize: 11,
                                                                fontWeight: FontWeight.w600,
                                                              ),
                                                            ),
                                                        ] else ...[
                                                          if (c.word.hasVisualMedia) ...[
                                                            WordMediaPreview(
                                                              word: c.word,
                                                              size: 46,
                                                              hideWhenMissing: true,
                                                            ),
                                                            const SizedBox(height: 4),
                                                          ],
                                                          Directionality(
                                                            textDirection: _translationLang == 'ur'
                                                                ? TextDirection.rtl
                                                                : TextDirection.ltr,
                                                            child: Text(
                                                              _isTranslationOn
                                                                  ? c.word.meaningFor(_translationLang)
                                                                  : c.word.roman,
                                                              textAlign: TextAlign.center,
                                                              maxLines: 2,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: TextStyle(
                                                                color: titleCol,
                                                                fontSize: 13.5,
                                                                fontWeight: FontWeight.w800,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    )
                                                  : const Center(
                                                      child: Icon(
                                                        Icons.help_outline_rounded,
                                                        color: Colors.white,
                                                        size: 32,
                                                      ),
                                                    ),
                                            ),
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
