import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/books_library_models.dart';
import '../services/data_repository.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/app_icon_image.dart';
import '../widgets/themed_header.dart';

class EpsVocabScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final int initialChapter;
  final VoidCallback onBack;

  const EpsVocabScreen({
    super.key,
    required this.theme,
    required this.settings,
    this.initialChapter = 1,
    required this.onBack,
  });

  @override
  State<EpsVocabScreen> createState() => _EpsVocabScreenState();
}

class _EpsVocabScreenState extends State<EpsVocabScreen> {
  static const List<Color> _pastelColors = [
    Color(0xFFE2F3E8),
    Color(0xFFE4EDFF),
    Color(0xFFFFF0D9),
    Color(0xFFF4E6FF),
    Color(0xFFFFE7E5),
    Color(0xFFDFF4F5),
    Color(0xFFE8EAFD),
    Color(0xFFFCE8F1),
    Color(0xFFE5F2DE),
    Color(0xFFFFE2E5),
  ];

  late Future<EpsVocabDataset> _vocabFuture;
  late Future<GrammarDataset> _metaFuture;

  late int _chapter;
  String _activeTab = 'tab1';
  late String _lang;
  bool _isTranslationOn = true;
  final Set<int> _openNoteIds = <int>{};
  final Set<int> _openExtraIndexes = <int>{};

  @override
  void initState() {
    super.initState();
    _chapter = widget.initialChapter.clamp(1, 60);
    _lang = widget.settings.language;
    _vocabFuture = DataRepository.instance.loadEpsVocab();
    _metaFuture = DataRepository.instance.loadGrammar();
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  int get _selectedBook => _chapter > 30 ? 2 : 1;

  void _selectChapter(int ch) {
    TtsService.instance.stop();
    setState(() {
      _chapter = ch.clamp(1, 60);
      _activeTab = 'tab1';
      _openNoteIds.clear();
      _openExtraIndexes.clear();
    });
  }

  void _speak(String korean) {
    TtsService.instance.speak(
      korean,
      speechSpeed: widget.settings.speechSpeed,
      pitch: widget.settings.voicePitch,
    );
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
    final mutedColor = widget.theme.isDark ? Colors.white70 : const Color(0xFF64748B);
    final effectiveLang = _isTranslationOn ? _lang : 'ko';
    final isRtl = effectiveLang == 'ur';

    return Scaffold(
      backgroundColor: widget.theme.appBgColor,
      body: Column(
        children: [
          ThemedHeader(
            title: 'Vocabulary',
            theme: widget.theme,
            onBack: () {
              TtsService.instance.stop();
              widget.onBack();
            },
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: Future.wait([_vocabFuture, _metaFuture]),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final vocabDataset = snapshot.data?[0] as EpsVocabDataset?;
                final meta = snapshot.data?[1] as GrammarDataset?;
                final chData = vocabDataset?.chapters[_chapter];
                final items = (_activeTab == 'tab1' ? chData?.tab1 : chData?.tab2) ??
                    const <EpsVocabItem>[];
                final extraGroup =
                    vocabDataset?.extraSentences['$_chapter-$_activeTab'];
                final chTitle = meta?.chapterBaseTitles[_chapter];

                return ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  children: [
                    // 2x2 Control Bar
                    Row(
                      children: [
                        Expanded(
                          child: _VocabChip(
                            icon: Icons.book_rounded,
                            label: 'Book-$_selectedBook',
                            cardBg: cardBg,
                            textColor: textColor,
                            accent: widget.theme.accentSolidColor,
                            onTap: _openBookPicker,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _VocabChip(
                            icon: Icons.format_list_numbered_rounded,
                            label: 'Chapter $_chapter',
                            cardBg: cardBg,
                            textColor: textColor,
                            accent: widget.theme.accentSolidColor,
                            onTap: () => _openChapterPicker(
                              meta?.chapterBaseTitles ?? const {},
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _VocabChip(
                            icon: Icons.style_rounded,
                            label: _activeTab == 'tab1' ? 'Vocabulary-1' : 'Vocabulary-2',
                            cardBg: cardBg,
                            textColor: textColor,
                            accent: widget.theme.accentSolidColor,
                            onTap: () {
                              TtsService.instance.stop();
                              setState(() {
                                _activeTab = _activeTab == 'tab1' ? 'tab2' : 'tab1';
                                _openNoteIds.clear();
                                _openExtraIndexes.clear();
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _VocabChip(
                            icon: Icons.translate_rounded,
                            label: !_isTranslationOn
                                ? 'Trans. Off'
                                : _lang.toUpperCase(),
                            cardBg: cardBg,
                            textColor: textColor,
                            accent: widget.theme.accentSolidColor,
                            onTap: _openLanguagePicker,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Chapter banner + Vocab 1/2 quick pills
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            chTitle != null
                                ? 'Chapter $_chapter • ${chTitle.ko} (${chTitle.en})'
                                : 'Chapter $_chapter',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final tab in ['tab1', 'tab2'])
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: tab == 'tab1' ? 4 : 0,
                                      left: tab == 'tab2' ? 4 : 0,
                                    ),
                                    child: InkWell(
                                      onTap: () {
                                        if (_activeTab != tab) {
                                          TtsService.instance.stop();
                                          setState(() => _activeTab = tab);
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: _activeTab == tab
                                              ? widget.theme.accentSolidColor
                                              : widget.theme.accentSolidColor
                                                  .withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          tab == 'tab1'
                                              ? '어휘 1 (Vocab 1)'
                                              : '어휘 2 (Vocab 2)',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: _activeTab == tab
                                                ? Colors.white
                                                : textColor,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Vocabulary Cards
                    ...List.generate(items.length, (index) {
                      final item = items[index];
                      final pastel = _pastelColors[index % _pastelColors.length];
                      final bg = widget.theme.isDark ? kDarkCardBg : pastel;
                      final meaning = item.meaningFor(effectiveLang);
                      final hasNote = item.toggleNote != null;
                      final isNoteOpen = _openNoteIds.contains(item.id);
                      final hasImage =
                          (item.localAsset != null && item.localAsset!.isNotEmpty) ||
                              (item.imageUrl != null && item.imageUrl!.isNotEmpty);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: bg,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: () => _speak(item.korean),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.black.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        if (hasImage) ...[
                                          AppIconImage(
                                            localAsset: item.localAsset,
                                            remoteUrl: item.imageUrl,
                                            fallbackIcon: Icons.book_rounded,
                                            fallbackColor: widget.theme.accentSolidColor,
                                            size: 84,
                                          ),
                                          const SizedBox(width: 12),
                                        ],
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Wrap(
                                                spacing: 4,
                                                runSpacing: 4,
                                                children: item.categoryTags
                                                    .map(
                                                      (tag) => Container(
                                                        padding: const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 2,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: widget.theme.isDark
                                                              ? Colors.white.withValues(alpha: 0.1)
                                                              : Colors.white.withValues(alpha: 0.85),
                                                          borderRadius: BorderRadius.circular(999),
                                                          border: Border.all(
                                                            color: Colors.black
                                                                .withValues(alpha: 0.08),
                                                          ),
                                                        ),
                                                        child: Text(
                                                          tag,
                                                          style: TextStyle(
                                                            color: widget.theme.isDark
                                                                ? Colors.white70
                                                                : const Color(0xFF334155),
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.w700,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                item.korean,
                                                style: TextStyle(
                                                  color: widget.theme.isDark
                                                      ? Colors.white
                                                      : const Color(0xFF0F172A),
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              if (item.phonetic.isNotEmpty) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  '(${item.phonetic})',
                                                  style: TextStyle(
                                                    color: widget.theme.isDark
                                                        ? Colors.white70
                                                        : const Color(0xFF475569),
                                                    fontSize: 13,
                                                    fontStyle: FontStyle.italic,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                              if (meaning.isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                Directionality(
                                                  textDirection: isRtl
                                                      ? TextDirection.rtl
                                                      : TextDirection.ltr,
                                                  child: SizedBox(
                                                    width: double.infinity,
                                                    child: Text(
                                                      meaning,
                                                      style: TextStyle(
                                                        color: widget.theme.isDark
                                                            ? Colors.amber.shade200
                                                            : const Color(0xFF1E293B),
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w800,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            IconButton(
                                              onPressed: () => _speak(item.korean),
                                              icon: Icon(
                                                Icons.volume_up_rounded,
                                                color: widget.theme.accentSolidColor,
                                              ),
                                            ),
                                            if (hasNote)
                                              IconButton(
                                                onPressed: () {
                                                  setState(() {
                                                    if (isNoteOpen) {
                                                      _openNoteIds.remove(item.id);
                                                    } else {
                                                      _openNoteIds.add(item.id);
                                                    }
                                                  });
                                                },
                                                icon: Icon(
                                                  isNoteOpen
                                                      ? Icons.expand_less_rounded
                                                      : Icons.expand_more_rounded,
                                                  color: const Color(0xFFD97706),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (hasNote && isNoteOpen)
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                                      decoration: BoxDecoration(
                                        border: Border(
                                          top: BorderSide(
                                            color: Colors.black.withValues(alpha: 0.08),
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.toggleNote!.korean,
                                                  style: TextStyle(
                                                    color: textColor,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                Text(
                                                  '(${item.toggleNote!.phonetic})',
                                                  style: TextStyle(
                                                    color: mutedColor,
                                                    fontSize: 12,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                                if (effectiveLang != 'ko') ...[
                                                  const SizedBox(height: 4),
                                                  Directionality(
                                                    textDirection: isRtl
                                                        ? TextDirection.rtl
                                                        : TextDirection.ltr,
                                                    child: SizedBox(
                                                      width: double.infinity,
                                                      child: Text(
                                                        item.toggleNote!.meaningFor(effectiveLang),
                                                        style: TextStyle(
                                                          color: textColor,
                                                          fontSize: 13.5,
                                                          fontWeight: FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () => _speak(item.toggleNote!.korean),
                                            icon: Icon(
                                              Icons.volume_up_rounded,
                                              color: widget.theme.accentSolidColor,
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
                      );
                    }),

                    // Extra Procedure Sentences (e.g. Chapters 46-tab2 & 57-tab2)
                    if (extraGroup != null && extraGroup.sentences.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          '${extraGroup.titleKo} (${extraGroup.titleEn})',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      ...List.generate(extraGroup.sentences.length, (idx) {
                        final sent = extraGroup.sentences[idx];
                        final isOpen = _openExtraIndexes.contains(idx);
                        final bg = widget.theme.isDark
                            ? kDarkCardBg
                            : _pastelColors[idx % _pastelColors.length];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: bg,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: () => _speak(
                                sent.headingSubKo != null
                                    ? '${sent.headingKo}. ${sent.headingSubKo}'
                                    : sent.headingKo,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (sent.num != null)
                                          CircleAvatar(
                                            radius: 13,
                                            backgroundColor: widget.theme.accentSolidColor,
                                            child: Text(
                                              '${sent.num}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            sent.headingKo,
                                            style: TextStyle(
                                              color: widget.theme.isDark
                                                  ? Colors.white
                                                  : const Color(0xFF0F172A),
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            setState(() {
                                              if (isOpen) {
                                                _openExtraIndexes.remove(idx);
                                              } else {
                                                _openExtraIndexes.add(idx);
                                              }
                                            });
                                          },
                                          icon: Icon(
                                            isOpen
                                                ? Icons.expand_less_rounded
                                                : Icons.expand_more_rounded,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (sent.headingSubKo != null)
                                      Text(
                                        sent.headingSubKo!,
                                        style: TextStyle(
                                          color: textColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    if (effectiveLang != 'ko' &&
                                        (sent.headingMeanings[effectiveLang] ??
                                                sent.headingMeanings['en']) !=
                                            null)
                                      Directionality(
                                        textDirection:
                                            isRtl ? TextDirection.rtl : TextDirection.ltr,
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: Text(
                                            sent.headingMeanings[effectiveLang] ??
                                                sent.headingMeanings['en'] ??
                                                '',
                                            style: TextStyle(
                                              color: mutedColor,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (isOpen) ...[
                                      const Divider(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  sent.korean,
                                                  style: TextStyle(
                                                    color: textColor,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                if (effectiveLang != 'ko')
                                                  Directionality(
                                                    textDirection: isRtl
                                                        ? TextDirection.rtl
                                                        : TextDirection.ltr,
                                                    child: SizedBox(
                                                      width: double.infinity,
                                                      child: Text(
                                                        sent.meanings[effectiveLang] ??
                                                            sent.meanings['en'] ??
                                                            '',
                                                        style: TextStyle(
                                                          color: mutedColor,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () => _speak(sent.korean),
                                            icon: Icon(
                                              Icons.volume_up_rounded,
                                              color: widget.theme.accentSolidColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],

                    const SizedBox(height: 12),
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

class _VocabChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color cardBg;
  final Color textColor;
  final Color accent;
  final VoidCallback onTap;

  const _VocabChip({
    required this.icon,
    required this.label,
    required this.cardBg,
    required this.textColor,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, size: 17, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
