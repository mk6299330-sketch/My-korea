import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/books_library_models.dart';
import '../services/audio_player_service.dart';
import '../services/data_repository.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';

class ConversationScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final int initialChapter;
  final VoidCallback onBack;

  const ConversationScreen({
    super.key,
    required this.theme,
    required this.settings,
    this.initialChapter = 1,
    required this.onBack,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  late Future<Map<int, List<ConversationDialogue>>> _convFuture;
  late Future<GrammarDataset> _metaFuture;

  late int _selectedChapter;
  int _selectedConvIndex = 0; // 0 = Conversation-1, 1 = Conversation-2
  late String _lang;
  bool _isTranslationOn = true;

  @override
  void initState() {
    super.initState();
    _selectedChapter = widget.initialChapter.clamp(1, 60);
    _lang = widget.settings.language;
    _convFuture = DataRepository.instance.loadConversations();
    _metaFuture = DataRepository.instance.loadGrammar();
  }

  @override
  void dispose() {
    AudioPlayerService.instance.stop();
    super.dispose();
  }

  int get _selectedBook => _selectedChapter > 30 ? 2 : 1;

  void _selectChapter(int ch) {
    AudioPlayerService.instance.stop();
    setState(() {
      _selectedChapter = ch.clamp(1, 60);
      _selectedConvIndex = 0;
    });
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
                  final isSel = ch == _selectedChapter;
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
            title: 'Conversation',
            theme: widget.theme,
            onBack: () {
              AudioPlayerService.instance.stop();
              widget.onBack();
            },
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: Future.wait([_convFuture, _metaFuture]),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final convMap = (snapshot.data?[0] as Map<int, List<ConversationDialogue>>?) ?? {};
                final meta = snapshot.data?[1] as GrammarDataset?;
                final dialogues = convMap[_selectedChapter] ?? const <ConversationDialogue>[];
                final dlg = _selectedConvIndex < dialogues.length
                    ? dialogues[_selectedConvIndex]
                    : null;
                final chTitle = meta?.chapterBaseTitles[_selectedChapter];

                return ValueListenableBuilder<String?>(
                  valueListenable: AudioPlayerService.instance.activeTrackKey,
                  builder: (context, activeKey, _) {
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                      children: [
                        // 2x2 Controls Grid
                        Row(
                          children: [
                            Expanded(
                              child: _PickerChip(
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
                            const SizedBox(width: 8),
                            Expanded(
                              child: _PickerChip(
                                icon: Icons.book_rounded,
                                label: 'Book-$_selectedBook',
                                cardBg: cardBg,
                                textColor: textColor,
                                accent: widget.theme.accentSolidColor,
                                onTap: _openBookPicker,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _PickerChip(
                                icon: Icons.format_list_numbered_rounded,
                                label: 'Chapter $_selectedChapter',
                                cardBg: cardBg,
                                textColor: textColor,
                                accent: widget.theme.accentSolidColor,
                                onTap: () => _openChapterPicker(
                                  meta?.chapterBaseTitles ?? const {},
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _PickerChip(
                                icon: Icons.forum_rounded,
                                label: 'Conversation-${_selectedConvIndex + 1}',
                                cardBg: cardBg,
                                textColor: textColor,
                                accent: widget.theme.accentSolidColor,
                                onTap: () {
                                  if (dialogues.length > 1) {
                                    AudioPlayerService.instance.stop();
                                    setState(() {
                                      _selectedConvIndex = _selectedConvIndex == 0 ? 1 : 0;
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Chapter Heading + Play All
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Chapter $_selectedChapter • ${dlg?.title ?? '대화 ${_selectedConvIndex + 1}'}',
                                          style: TextStyle(
                                            color: widget.theme.accentSolidColor,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          chTitle != null
                                              ? '${chTitle.ko} (${chTitle.en})'
                                              : 'Chapter $_selectedChapter',
                                          style: TextStyle(
                                            color: textColor,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (dlg != null && dlg.lines.isNotEmpty)
                                    FilledButton.icon(
                                      onPressed: () {
                                        final isAnyPlaying = activeKey != null &&
                                            activeKey.startsWith('conv_${_selectedChapter}_$_selectedConvIndex');
                                        if (isAnyPlaying) {
                                          AudioPlayerService.instance.stop();
                                        } else {
                                          final tracks = [
                                            for (int i = 0; i < dlg.lines.length; i++)
                                              AudioPlayableLine(
                                                key: 'conv_${_selectedChapter}_${_selectedConvIndex}_$i',
                                                koreanText: dlg.lines[i].korean,
                                                audioUrl: dlg.lines[i].audioUrl,
                                              ),
                                          ];
                                          AudioPlayerService.instance.playSequence(
                                            lines: tracks,
                                            speechSpeed: widget.settings.speechSpeed,
                                            voicePitch: widget.settings.voicePitch,
                                          );
                                        }
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: widget.theme.accentSolidColor,
                                      ),
                                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                      label: const Text('Play All'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 14),
                              if (dlg == null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  child: Text(
                                    'Conversations for this chapter will be added soon.',
                                    style: TextStyle(color: mutedColor),
                                  ),
                                )
                              else
                                ...List.generate(dlg.lines.length, (i) {
                                  final line = dlg.lines[i];
                                  final trackKey =
                                      'conv_${_selectedChapter}_${_selectedConvIndex}_$i';
                                  final isPlaying = activeKey == trackKey;
                                  final speakerColor = (i % 2 == 0)
                                      ? const Color(0xFF14634B)
                                      : const Color(0xFFB06506);
                                  final translated = line.translationFor(effectiveLang);

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          line.speaker.isNotEmpty
                                              ? line.speaker
                                              : '화자 ${(i % 2) + 1}',
                                          style: TextStyle(
                                            color: widget.theme.isDark
                                                ? Colors.amber.shade300
                                                : speakerColor,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    line.korean,
                                                    style: TextStyle(
                                                      color: textColor,
                                                      fontSize: 17,
                                                      fontWeight: FontWeight.w600,
                                                      height: 1.4,
                                                    ),
                                                  ),
                                                  if (translated.isNotEmpty) ...[
                                                    const SizedBox(height: 4),
                                                    Directionality(
                                                      textDirection: isRtl
                                                          ? TextDirection.rtl
                                                          : TextDirection.ltr,
                                                      child: SizedBox(
                                                        width: double.infinity,
                                                        child: Text(
                                                          translated,
                                                          style: TextStyle(
                                                            color: mutedColor,
                                                            fontSize: 14.5,
                                                            height: 1.4,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              onPressed: () {
                                                AudioPlayerService.instance.playLine(
                                                  key: trackKey,
                                                  koreanText: line.korean,
                                                  audioUrl: line.audioUrl,
                                                  speechSpeed: widget.settings.speechSpeed,
                                                  voicePitch: widget.settings.voicePitch,
                                                );
                                              },
                                              icon: Icon(
                                                isPlaying
                                                    ? Icons.stop_circle_rounded
                                                    : Icons.volume_up_rounded,
                                                color: isPlaying
                                                    ? widget.theme.accentSolidColor
                                                    : mutedColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                            ],
                          ),
                        ),

                        // Questions & Answers
                        if (dlg != null && dlg.questions.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: widget.theme.isDark
                                  ? kDarkCardBg
                                  : const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '질문 및 정답 (Comprehension)',
                                  style: TextStyle(
                                    color: widget.theme.isDark
                                        ? Colors.amber.shade200
                                        : const Color(0xFF14634B),
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ...List.generate(dlg.questions.length, (qIdx) {
                                  final q = dlg.questions[qIdx];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${qIdx + 1}. 질문: ${q.question}',
                                                style: TextStyle(
                                                  color: textColor,
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.volume_up_rounded, size: 19),
                                              color: widget.theme.accentSolidColor,
                                              onPressed: () => TtsService.instance.speak(
                                                q.question,
                                                speechSpeed: widget.settings.speechSpeed,
                                                pitch: widget.settings.voicePitch,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '정답: ${q.answer}',
                                                style: TextStyle(
                                                  color: mutedColor,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.volume_up_rounded, size: 19),
                                              color: const Color(0xFFB06506),
                                              onPressed: () => TtsService.instance.speak(
                                                q.answer,
                                                speechSpeed: widget.settings.speechSpeed,
                                                pitch: widget.settings.voicePitch,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _selectedChapter > 1
                                    ? () => _selectChapter(_selectedChapter - 1)
                                    : null,
                                icon: const Icon(Icons.chevron_left_rounded),
                                label: const Text('Prev Chapter'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _selectedChapter < 60
                                    ? () => _selectChapter(_selectedChapter + 1)
                                    : null,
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color cardBg;
  final Color textColor;
  final Color accent;
  final VoidCallback onTap;

  const _PickerChip({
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
