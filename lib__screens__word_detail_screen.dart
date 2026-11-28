import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/dictionary_models.dart';
import '../services/saved_words_service.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/app_icon_image.dart';
import '../widgets/themed_header.dart';

class WordDetailScreen extends StatefulWidget {
  final DictionaryEntry entry;
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final String backLabel;
  final VoidCallback onBack;

  const WordDetailScreen({
    super.key,
    required this.entry,
    required this.theme,
    required this.settings,
    this.backLabel = 'Back to Dictionary',
    required this.onBack,
  });

  @override
  State<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends State<WordDetailScreen> {
  String _tenseTab = 'all'; // 'all' | 'present' | 'past' | 'future'

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  void _speak(String text) {
    TtsService.instance.speak(
      text,
      speechSpeed: widget.settings.speechSpeed,
      pitch: widget.settings.voicePitch,
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final lang = widget.settings.language;
    final isRtl = lang == 'ur';
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor = widget.theme.isDark ? Colors.white70 : const Color(0xFF475569);
    final meaning = entry.meaningFor(lang);
    final posLabel = entry.localizedPos(lang);
    final hasImage =
        (entry.localAsset != null && entry.localAsset!.isNotEmpty) ||
            (entry.imageUrl != null && entry.imageUrl!.isNotEmpty);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          TtsService.instance.stop();
          widget.onBack();
        }
      },
      child: Scaffold(
        backgroundColor: widget.theme.appBgColor,
        body: Column(
          children: [
            ThemedHeader(
              title: 'Word Details',
              theme: widget.theme,
              onBack: () {
                TtsService.instance.stop();
                widget.onBack();
              },
            ),
            Expanded(
              child: AnimatedBuilder(
                animation: SavedWordsService.instance,
                builder: (context, _) {
                  final isSaved = SavedWordsService.instance.isSaved(entry.id);
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                    children: [
                      if (hasImage) ...[
                        Container(
                          height: 176,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.black.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Center(
                            child: AppIconImage(
                              localAsset: entry.localAsset,
                              remoteUrl: entry.imageUrl,
                              fallbackIcon: Icons.book_rounded,
                              fallbackColor: widget.theme.accentSolidColor,
                              size: 136,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Main Word & Meaning Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.korean,
                                        style: TextStyle(
                                          color: textColor,
                                          fontSize: entry.korean.length <= 6 ? 30 : 24,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      if (entry.roman.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          '[${entry.roman}]',
                                          style: TextStyle(
                                            color: mutedColor,
                                            fontSize: 13.5,
                                            fontStyle: FontStyle.italic,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (posLabel.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: widget.theme.accentSolidColor
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: widget.theme.accentSolidColor
                                            .withValues(alpha: 0.25),
                                      ),
                                    ),
                                    child: Text(
                                      posLabel,
                                      style: TextStyle(
                                        color: widget.theme.isDark
                                            ? Colors.amber.shade200
                                            : widget.theme.darkAccent,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Directionality(
                                    textDirection:
                                        isRtl ? TextDirection.rtl : TextDirection.ltr,
                                    child: Text(
                                      meaning,
                                      style: TextStyle(
                                        color: textColor,
                                        fontSize: meaning.length <= 22 ? 20 : 17,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                  onPressed: () =>
                                      SavedWordsService.instance.toggleSave(entry.id),
                                  style: IconButton.styleFrom(
                                    backgroundColor: isSaved
                                        ? const Color(0xFFF59E0B)
                                        : widget.theme.accentSolidColor
                                            .withValues(alpha: 0.12),
                                  ),
                                  icon: Icon(
                                    isSaved
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    color: isSaved
                                        ? Colors.white
                                        : widget.theme.accentSolidColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton.filledTonal(
                                  onPressed: () => _speak(entry.korean),
                                  style: IconButton.styleFrom(
                                    backgroundColor: widget.theme.accentSolidColor
                                        .withValues(alpha: 0.14),
                                  ),
                                  icon: Icon(
                                    Icons.volume_up_rounded,
                                    color: widget.theme.accentSolidColor,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tense Conjugations OR Example Usage Card
                      if (entry.tenses != null)
                        _buildConjugationsCard(
                          tenses: entry.tenses!,
                          isDescriptive: entry.pos == 'Descriptive Verb',
                          isRtl: isRtl,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                        )
                      else
                        _buildExampleUsageCard(
                          entry: entry,
                          isRtl: isRtl,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                        ),

                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () {
                          TtsService.instance.stop();
                          widget.onBack();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: Text(
                          widget.backLabel,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConjugationsCard({
    required WordTenses tenses,
    required bool isDescriptive,
    required bool isRtl,
    required Color cardBg,
    required Color textColor,
    required Color mutedColor,
  }) {
    const tabs = [
      ('all', 'All'),
      ('present', 'Present'),
      ('past', 'Past'),
      ('future', 'Future'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule_rounded, color: widget.theme.accentSolidColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDescriptive ? 'State Conjugations' : 'Tense Conjugations',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Present, Past & Future',
                      style: TextStyle(color: mutedColor, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: tabs.map((tab) {
              final selected = _tenseTab == tab.$1;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    onTap: () => setState(() => _tenseTab = tab.$1),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: selected
                            ? widget.theme.accentSolidColor
                            : widget.theme.accentSolidColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        tab.$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected ? Colors.white : textColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (_tenseTab == 'all' || _tenseTab == 'present')
            _TenseCardTile(
              badge: isDescriptive ? 'Present State (현재)' : 'Present Tense (현재)',
              badgeColor: const Color(0xFF2563EB),
              form: tenses.present,
              showUrdu: isRtl,
              textColor: textColor,
              mutedColor: mutedColor,
              isDark: widget.theme.isDark,
              onSpeak: _speak,
            ),
          if (_tenseTab == 'all' || _tenseTab == 'past')
            _TenseCardTile(
              badge: isDescriptive ? 'Past State (과거)' : 'Past Tense (과거)',
              badgeColor: const Color(0xFF4F46E5),
              form: tenses.past,
              showUrdu: isRtl,
              textColor: textColor,
              mutedColor: mutedColor,
              isDark: widget.theme.isDark,
              onSpeak: _speak,
            ),
          if (_tenseTab == 'all' || _tenseTab == 'future')
            _TenseCardTile(
              badge: isDescriptive ? 'Future State (미래)' : 'Future Tense (미래)',
              badgeColor: const Color(0xFF0D9488),
              form: tenses.future,
              showUrdu: isRtl,
              textColor: textColor,
              mutedColor: mutedColor,
              isDark: widget.theme.isDark,
              onSpeak: _speak,
            ),
        ],
      ),
    );
  }

  Widget _buildExampleUsageCard({
    required DictionaryEntry entry,
    required bool isRtl,
    required Color cardBg,
    required Color textColor,
    required Color mutedColor,
  }) {
    final exKo = entry.exampleKo.isNotEmpty ? entry.exampleKo : entry.korean;
    final exEn = entry.exampleEn.isNotEmpty ? entry.exampleEn : entry.meaningFor('en');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, color: widget.theme.accentSolidColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'Example Usage (예문)',
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.theme.isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exKo,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (exEn.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          exEn,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (isRtl && entry.exampleUr.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: SizedBox(
                            width: double.infinity,
                            child: Text(
                              entry.exampleUr,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 14,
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
                  onPressed: () => _speak(exKo),
                  icon: Icon(Icons.volume_up_rounded, color: widget.theme.accentSolidColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TenseCardTile extends StatelessWidget {
  final String badge;
  final Color badgeColor;
  final WordTenseForm form;
  final bool showUrdu;
  final Color textColor;
  final Color mutedColor;
  final bool isDark;
  final ValueChanged<String> onSpeak;

  const _TenseCardTile({
    required this.badge,
    required this.badgeColor,
    required this.form,
    required this.showUrdu,
    required this.textColor,
    required this.mutedColor,
    required this.isDark,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      form.ko,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      form.en,
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => onSpeak(form.ko),
                icon: Icon(Icons.volume_up_rounded, color: badgeColor),
              ),
            ],
          ),
          if (form.sKo.isNotEmpty) ...[
            const Divider(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        form.sKo,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (form.sEn.isNotEmpty)
                        Text(
                          form.sEn,
                          style: TextStyle(color: mutedColor, fontSize: 12.5),
                        ),
                      if (showUrdu && form.sUr.isNotEmpty)
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: SizedBox(
                            width: double.infinity,
                            child: Text(
                              form.sUr,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => onSpeak(form.sKo),
                  icon: Icon(Icons.volume_up_rounded, color: badgeColor, size: 19),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
