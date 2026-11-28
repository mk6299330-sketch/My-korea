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

class TypeTheWordActivity extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;

  const TypeTheWordActivity({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
  });

  @override
  State<TypeTheWordActivity> createState() => _TypeTheWordActivityState();
}

class _TypeTheWordActivityState extends State<TypeTheWordActivity> {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  final Random _rng = Random();
  final TextEditingController _textController = TextEditingController();

  EpsVocabDataset? _vocab;
  PracticeMetaDataset? _meta;
  bool _loading = true;

  late VocabActivitySettings _vocabSettings;
  late String _translationLang;
  late bool _isTranslationOn;

  List<PracticeWordItem> _words = const [];
  int _currentIndex = 0;
  bool _isAnswered = false;
  bool _isCorrect = false;
  int _score = 0;

  @override
  void initState() {
    super.initState();
    _translationLang = widget.settings.language;
    _isTranslationOn = widget.settings.language != 'ko';
    _vocabSettings = _progress.settingsFor(VocabActivityId.typeWord);
    _loadData();
  }

  @override
  void dispose() {
    _textController.dispose();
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
    _buildList();
  }

  void _buildList() {
    if (_vocab == null) return;
    final pool = DataRepository.instance.getPracticeWordsForChapter(_vocab!, _vocabSettings.chapter);
    final list = List<PracticeWordItem>.from(pool);
    if (_vocabSettings.orderMode == 'shuffle' && list.length > 1) {
      list.shuffle(_rng);
    }
    _textController.clear();
    setState(() {
      _words = list;
      _currentIndex = 0;
      _isAnswered = false;
      _isCorrect = false;
    });
  }

  Future<void> _submitAnswer() async {
    if (_isAnswered || _currentIndex >= _words.length) return;
    final typed = _textController.text.trim();
    if (typed.isEmpty) return;

    final current = _words[_currentIndex];
    final normInput = typed.replaceAll(RegExp(r'\s+'), '');
    final target = current.korean.trim().replaceAll(RegExp(r'\s+'), '');
    final ok = normInput == target;

    if (ok) {
      await _progress.recordWordCorrect(points: 10);
      TtsService.instance.speak(
        current.korean,
        speechSpeed: widget.settings.speechSpeed,
        pitch: widget.settings.voicePitch,
      );
    } else {
      await _progress.recordWordMistake();
      await _progress.recordMistake(
        activityType: MistakesBookActivityType.typeWord,
        word: current.korean,
        question: 'Type Korean for "${current.meaningFor(_translationLang)}"',
        userAnswer: typed,
        correctAnswer: current.korean,
        chapter: _vocabSettings.chapter,
        roman: current.roman,
      );
    }

    if (!mounted) return;
    setState(() {
      _isAnswered = true;
      _isCorrect = ok;
      if (ok) _score += 10;
    });
  }

  Future<void> _nextWord() async {
    if (_words.isEmpty) return;
    if (_currentIndex + 1 >= _words.length) {
      await _progress.recordSessionComplete();
      if (!mounted) return;
      setState(() => _currentIndex = 0);
    } else {
      setState(() => _currentIndex += 1);
    }
    _textController.clear();
    setState(() {
      _isAnswered = false;
      _isCorrect = false;
    });
  }

  Future<void> _selectChapter(int ch) async {
    final upd = await _progress.updateActivitySettings(
      VocabActivityId.typeWord,
      chapter: ch,
      book: ch > 30 ? 2 : 1,
    );
    if (!mounted) return;
    setState(() => _vocabSettings = upd);
    _buildList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final current = _currentIndex < _words.length ? _words[_currentIndex] : null;
    final isRtl = _translationLang == 'ur';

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
              title: 'Type the Word',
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
                                  VocabActivityId.typeWord,
                                  orderMode: next,
                                );
                                if (!mounted) return;
                                setState(() => _vocabSettings = upd);
                                _buildList();
                              },
                              onRestart: _buildList,
                            ),
                            Expanded(
                              child: current == null
                                  ? const Center(child: Text('No words available'))
                                  : ListView(
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Word ${_currentIndex + 1} / ${_words.length}',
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
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.all(20),
                                          decoration: BoxDecoration(
                                            color: cardBg,
                                            borderRadius: BorderRadius.circular(24),
                                            border: Border.all(color: borderCol),
                                          ),
                                          child: Column(
                                            children: [
                                              if (current.hasVisualMedia) ...[
                                                WordMediaPreview(
                                                    word: current, size: 128, hideWhenMissing: true),
                                                const SizedBox(height: 12),
                                              ],
                                              if (_isTranslationOn)
                                                Directionality(
                                                  textDirection:
                                                      isRtl ? TextDirection.rtl : TextDirection.ltr,
                                                  child: Text(
                                                    current.meaningFor(_translationLang),
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color: titleCol,
                                                      fontSize: 21,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                              if (current.roman.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Text(
                                                  '(${current.roman})',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: subCol,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        TextField(
                                          controller: _textController,
                                          enabled: !_isAnswered,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: titleCol,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                          ),
                                          onSubmitted: (_) => _submitAnswer(),
                                          decoration: InputDecoration(
                                            hintText: 'Type Korean word...',
                                            hintStyle: TextStyle(
                                              color: subCol.withValues(alpha: 0.6),
                                              fontWeight: FontWeight.w600,
                                            ),
                                            filled: true,
                                            fillColor: cardBg,
                                            contentPadding: const EdgeInsets.symmetric(
                                                horizontal: 16, vertical: 16),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(18),
                                              borderSide: BorderSide(color: borderCol),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(18),
                                              borderSide: BorderSide(color: borderCol),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(18),
                                              borderSide: BorderSide(
                                                color: widget.theme.accentSolidColor,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        if (_isAnswered) ...[
                                          Container(
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: (_isCorrect
                                                      ? const Color(0xFF10B981)
                                                      : const Color(0xFFEF4444))
                                                  .withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(
                                                color: _isCorrect
                                                    ? const Color(0xFF10B981)
                                                    : const Color(0xFFEF4444),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  _isCorrect
                                                      ? Icons.check_circle_rounded
                                                      : Icons.cancel_rounded,
                                                  color: _isCorrect
                                                      ? const Color(0xFF059669)
                                                      : const Color(0xFFDC2626),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    _isCorrect
                                                        ? 'Correct! ${current.korean}'
                                                        : 'Correct answer: ${current.korean}',
                                                    style: TextStyle(
                                                      color: _isCorrect
                                                          ? const Color(0xFF059669)
                                                          : const Color(0xFFDC2626),
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                                IconButton(
                                                  onPressed: () => TtsService.instance.speak(
                                                    current.korean,
                                                    speechSpeed: widget.settings.speechSpeed,
                                                    pitch: widget.settings.voicePitch,
                                                  ),
                                                  icon: Icon(
                                                    Icons.volume_up_rounded,
                                                    color: widget.theme.accentSolidColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          SizedBox(
                                            height: 48,
                                            child: ElevatedButton.icon(
                                              onPressed: _nextWord,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: widget.theme.accentSolidColor,
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(14)),
                                              ),
                                              icon: const Icon(Icons.arrow_forward_rounded),
                                              label: const Text(
                                                'Next Word',
                                                style: TextStyle(
                                                    fontSize: 15, fontWeight: FontWeight.w900),
                                              ),
                                            ),
                                          ),
                                        ] else
                                          SizedBox(
                                            height: 48,
                                            child: ElevatedButton(
                                              onPressed: _submitAnswer,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: widget.theme.accentSolidColor,
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(14)),
                                              ),
                                              child: const Text(
                                                'Check Answer',
                                                style: TextStyle(
                                                    fontSize: 15, fontWeight: FontWeight.w900),
                                              ),
                                            ),
                                          ),
                                      ],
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
