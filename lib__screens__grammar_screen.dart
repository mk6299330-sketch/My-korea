import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/books_library_models.dart';
import '../services/data_repository.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';

class GrammarScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final int initialChapter;
  final VoidCallback onBack;

  const GrammarScreen({
    super.key,
    required this.theme,
    required this.settings,
    this.initialChapter = 1,
    required this.onBack,
  });

  @override
  State<GrammarScreen> createState() => _GrammarScreenState();
}

class _GrammarScreenState extends State<GrammarScreen> {
  late Future<GrammarDataset> _grammarFuture;
  late int _chapter;
  late String _lang;
  bool _isTranslationOn = true;

  @override
  void initState() {
    super.initState();
    _chapter = widget.initialChapter.clamp(1, 60);
    _lang = widget.settings.language;
    _grammarFuture = DataRepository.instance.loadGrammar();
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  int get _selectedBook => _chapter > 30 ? 2 : 1;

  void _selectChapter(int ch) {
    TtsService.instance.stop();
    setState(() => _chapter = ch.clamp(1, 60));
  }

  String _extractKoreanToSpeak(String rawExample) {
    final idx = rawExample.indexOf('(');
    if (idx > 0) {
      return rawExample.substring(0, idx).trim();
    }
    return rawExample.trim();
  }

  void _openBookPicker() {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Select Book',
              style: TextStyle(color: textColor, fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (final bookNum in [1, 2])
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: _selectedBook == bookNum ? widget.theme.accentSolidColor : null,
                title: Text(
                  'Book-$bookNum (Chapters ${bookNum == 1 ? '1–30' : '31–60'})',
                  style: TextStyle(
                    color: _selectedBook == bookNum ? Colors.white : textColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _selectChapter(bookNum == 1 ? 1 : 31);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openChapterPicker(Map<int, ChapterBaseTitle> baseTitles) {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Select Chapter (1–60)',
                style: TextStyle(color: textColor, fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                itemCount: 60,
                itemBuilder: (_, idx) {
                  final ch = idx + 1;
                  final isSel = ch == _chapter;
                  final title = baseTitles[ch];
                  return ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    tileColor: isSel ? widget.theme.accentSolidColor : null,
                    leading: Text(
                      '$ch.',
                      style: TextStyle(
                        color: isSel ? Colors.white : widget.theme.accentSolidColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    title: Text(
                      title != null ? '${title.ko} (${title.en})' : 'Chapter $ch',
                      style: TextStyle(
                        color: isSel ? Colors.white : textColor,
                        fontSize: 13.5,
                        fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _selectChapter(ch);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openLanguagePicker() {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    const langs = [
      ('en', 'English'),
      ('ur', 'اردو (Urdu)'),
      ('hi', 'हिन्दी (Hindi)'),
      ('ko', '한국어 (Korean Only)'),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: Text(
                  'Show Translations',
                  style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
                ),
                value: _isTranslationOn,
                activeThumbColor: widget.theme.accentSolidColor,
                onChanged: (v) {
                  setModalState(() => _isTranslationOn = v);
                  setState(() => _isTranslationOn = v);
                },
              ),
              const Divider(),
              ...langs.map((item) {
                final sel = _lang == item.$1;
                return ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  tileColor: sel ? widget.theme.accentSolidColor : null,
                  title: Text(
                    item.$2,
                    style: TextStyle(
                      color: sel ? Colors.white : textColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _lang = item.$1);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = widget.theme.isDark ? Colors.white70 : const Color(0xFF475569);
    final effectiveLang = _isTranslationOn ? _lang : 'ko';
    final isRtl = effectiveLang == 'ur';

    return Scaffold(
      backgroundColor: widget.theme.appBgColor,
      body: Column(
        children: [
          ThemedHeader(
            title: 'Grammar',
            theme: widget.theme,
            onBack: () {
              TtsService.instance.stop();
              widget.onBack();
            },
          ),
          Expanded(
            child: FutureBuilder<GrammarDataset>(
              future: _grammarFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final dataset = snapshot.data;
                if (dataset == null) {
                  return Center(
                    child: Text('Grammar data unavailable.', style: TextStyle(color: textColor)),
                  );
                }

                final list = dataset.chaptersByLang[effectiveLang] ??
                    dataset.chaptersByLang['en'] ??
                    const <GrammarChapter>[];
                GrammarChapter? current;
                for (final item in list) {
                  if (item.chapterNumber == _chapter) {
                    current = item;
                    break;
                  }
                }
                final baseTitle = dataset.chapterBaseTitles[_chapter];
                final pageTitle =
                    dataset.titles[effectiveLang] ?? dataset.titles['en'] ?? 'Korean Grammar';
                final g1Label = dataset.grammar1Labels[effectiveLang] ??
                    dataset.grammar1Labels['en'] ??
                    'Grammar 1';
                final g2Label = dataset.grammar2Labels[effectiveLang] ??
                    dataset.grammar2Labels['en'] ??
                    'Grammar 2';
                final explLabel = dataset.explanationLabels[effectiveLang] ??
                    dataset.explanationLabels['en'] ??
                    'Explanation';
                final exLabel = dataset.exampleLabels[effectiveLang] ??
                    dataset.exampleLabels['en'] ??
                    'Examples';
                final comingSoon = dataset.chapterComingSoonLabels[effectiveLang] ??
                    dataset.chapterComingSoonLabels['en'] ??
                    'Grammar lessons for this chapter will be added soon.';

                return ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  children: [
                    // Intro Banner + Controls
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: widget.theme.isDark ? kDarkCardBg : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        children: [
                          Directionality(
                            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                            child: Text(
                              pageTitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: widget.theme.isDark
                                    ? Colors.amber.shade200
                                    : const Color(0xFF14634B),
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (effectiveLang != 'ko') ...[
                            const SizedBox(height: 2),
                            Text(
                              dataset.koreanTitle,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _GrammarChip(
                                  label: 'Book-$_selectedBook',
                                  accent: widget.theme.accentSolidColor,
                                  cardBg: cardBg,
                                  textColor: textColor,
                                  onTap: _openBookPicker,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _GrammarChip(
                                  label: 'Ch $_chapter',
                                  accent: widget.theme.accentSolidColor,
                                  cardBg: cardBg,
                                  textColor: textColor,
                                  onTap: () => _openChapterPicker(dataset.chapterBaseTitles),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _GrammarChip(
                                  label: _isTranslationOn ? _lang.toUpperCase() : 'Off',
                                  accent: widget.theme.accentSolidColor,
                                  cardBg: cardBg,
                                  textColor: textColor,
                                  onTap: _openLanguagePicker,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Chapter Grammar Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            baseTitle != null
                                ? 'Chapter $_chapter: ${baseTitle.ko} (${baseTitle.en})'
                                : current?.title ?? 'Chapter $_chapter',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 14),
                          if (current == null ||
                              (current.grammar1 == null && current.grammar2 == null))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Directionality(
                                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    comingSoon,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: mutedColor, fontSize: 15),
                                  ),
                                ),
                              ),
                            )
                          else ...[
                            if (current.grammar1 != null)
                              _GrammarPointCard(
                                label: g1Label,
                                point: current.grammar1!,
                                explLabel: explLabel,
                                exLabel: exLabel,
                                isRtl: isRtl,
                                theme: widget.theme,
                                textColor: textColor,
                                mutedColor: mutedColor,
                                onSpeak: (raw) => TtsService.instance.speak(
                                  _extractKoreanToSpeak(raw),
                                  speechSpeed: widget.settings.speechSpeed,
                                  pitch: widget.settings.voicePitch,
                                ),
                              ),
                            if (current.grammar1 != null && current.grammar2 != null)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Divider(height: 1),
                              ),
                            if (current.grammar2 != null)
                              _GrammarPointCard(
                                label: g2Label,
                                point: current.grammar2!,
                                explLabel: explLabel,
                                exLabel: exLabel,
                                isRtl: isRtl,
                                theme: widget.theme,
                                textColor: textColor,
                                mutedColor: mutedColor,
                                onSpeak: (raw) => TtsService.instance.speak(
                                  _extractKoreanToSpeak(raw),
                                  speechSpeed: widget.settings.speechSpeed,
                                  pitch: widget.settings.voicePitch,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _chapter > 1 ? () => _selectChapter(_chapter - 1) : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                            label: const Text('Prev Chapter'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _chapter < 60 ? () => _selectChapter(_chapter + 1) : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: widget.theme.accentSolidColor,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.chevron_right_rounded),
                            label: const Text('Next Chapter'),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GrammarPointCard extends StatelessWidget {
  final String label;
  final GrammarPoint point;
  final String explLabel;
  final String exLabel;
  final bool isRtl;
  final AppThemeConfig theme;
  final Color textColor;
  final Color mutedColor;
  final void Function(String rawExample) onSpeak;

  const _GrammarPointCard({
    required this.label,
    required this.point,
    required this.explLabel,
    required this.exLabel,
    required this.isRtl,
    required this.theme,
    required this.textColor,
    required this.mutedColor,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final examples = point.examplesList;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: SizedBox(
            width: double.infinity,
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  color: theme.isDark ? Colors.amber.shade200 : const Color(0xFF14634B),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(color: Color(0xFFD97706)),
                  ),
                  TextSpan(text: point.pattern),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: SizedBox(
            width: double.infinity,
            child: RichText(
              text: TextSpan(
                style: TextStyle(color: textColor, fontSize: 15, height: 1.6),
                children: [
                  TextSpan(
                    text: '$explLabel: ',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: theme.isDark ? Colors.white : const Color(0xFF14634B),
                    ),
                  ),
                  TextSpan(text: point.explanation),
                ],
              ),
            ),
          ),
        ),
        if (point.bullets.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...point.bullets.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Directionality(
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    '• $b',
                    style: TextStyle(color: mutedColor, fontSize: 14, height: 1.5),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.isDark
                ? Colors.white.withValues(alpha: 0.05)
                : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Directionality(
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    '$exLabel:',
                    style: TextStyle(
                      color: theme.isDark ? Colors.amber.shade200 : const Color(0xFF14634B),
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ...List.generate(examples.length, (i) {
                final ex = examples[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '${i + 1}.',
                        style: const TextStyle(
                          color: Color(0xFFD97706),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ex,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => onSpeak(ex),
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 19,
                          color: theme.accentSolidColor,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _GrammarChip extends StatelessWidget {
  final String label;
  final Color accent;
  final Color cardBg;
  final Color textColor;
  final VoidCallback onTap;

  const _GrammarChip({
    required this.label,
    required this.accent,
    required this.cardBg,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
