import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/daily_phrases_models.dart';
import '../services/data_repository.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';

class DailyPhrasesScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;

  const DailyPhrasesScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
  });

  @override
  State<DailyPhrasesScreen> createState() => _DailyPhrasesScreenState();
}

class _DailyPhrasesScreenState extends State<DailyPhrasesScreen> {
  late Future<List<DailyPhraseCategoryItem>> _categoriesFuture;
  int _selectedCategoryId = 1;
  int? _expandedPhraseId;
  late String _lang;
  bool _isTranslationOn = true;

  @override
  void initState() {
    super.initState();
    _lang = widget.settings.language;
    _categoriesFuture = DataRepository.instance.loadDailyPhrases();
  }

  void _openCategoryPicker(List<DailyPhraseCategoryItem> categories) {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Select Category (${categories.length})',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: controller,
                    itemCount: categories.length,
                    itemBuilder: (_, index) {
                      final cat = categories[index];
                      final selected = cat.id == _selectedCategoryId;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: selected
                              ? widget.theme.accentSolidColor
                              : widget.theme.lightAccent,
                          child: Text(
                            '${cat.id}',
                            style: TextStyle(
                              color: selected ? Colors.white : widget.theme.darkAccent,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          cat.titleForLang(_isTranslationOn ? _lang : 'ko'),
                          style: TextStyle(
                            color: textColor,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                        subtitle: Text('${cat.phrases.length} phrases'),
                        trailing: selected
                            ? Icon(Icons.check_circle_rounded,
                                color: widget.theme.accentSolidColor)
                            : null,
                        onTap: () {
                          setState(() {
                            _selectedCategoryId = cat.id;
                            _expandedPhraseId = null;
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bodyBg = widget.theme.isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final titleColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor =
        widget.theme.isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return Container(
      color: bodyBg,
      child: Column(
        children: [
          ThemedHeader(
            title: 'Daily Phrases',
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
                child: FutureBuilder<List<DailyPhraseCategoryItem>>(
                  future: _categoriesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(child: Text('Unable to load daily phrases.'));
                    }

                    final categories = snapshot.data!;
                    final currentIdx = categories.indexWhere((c) => c.id == _selectedCategoryId);
                    final activeCategory =
                        currentIdx >= 0 ? categories[currentIdx] : categories.first;
                    final effectiveLang = _isTranslationOn ? _lang : 'ko';
                    final isRtl = effectiveLang == 'ur';

                    return Column(
                      children: [
                        // Controls Bar: Language, Translation Toggle, Category Switcher
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: const [
                                          ('en', 'EN'),
                                          ('ur', 'اردو'),
                                          ('hi', 'हिन्दी'),
                                          ('ko', '한국어'),
                                        ].map((entry) {
                                          return Padding(
                                            padding: const EdgeInsets.only(right: 6),
                                            child: ChoiceChip(
                                              label: Text(entry.$2),
                                              selected: _lang == entry.$1,
                                              onSelected: (_) =>
                                                  setState(() => _lang = entry.$1),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ),
                                  Switch(
                                    value: _isTranslationOn,
                                    onChanged: (v) =>
                                        setState(() => _isTranslationOn = v),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: widget.theme.isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      onPressed: activeCategory.id > 1
                                          ? () => setState(() {
                                                _selectedCategoryId = activeCategory.id - 1;
                                                _expandedPhraseId = null;
                                              })
                                          : null,
                                      icon: const Icon(Icons.chevron_left_rounded),
                                    ),
                                    Expanded(
                                      child: InkWell(
                                        onTap: () => _openCategoryPicker(categories),
                                        child: Column(
                                          children: [
                                            Text(
                                              '${activeCategory.id}. ${activeCategory.titleForLang(effectiveLang)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: titleColor,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              '${activeCategory.phrases.length} phrases • Tap to change',
                                              style: TextStyle(
                                                color: subColor,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: activeCategory.id < categories.length
                                          ? () => setState(() {
                                                _selectedCategoryId = activeCategory.id + 1;
                                                _expandedPhraseId = null;
                                              })
                                          : null,
                                      icon: const Icon(Icons.chevron_right_rounded),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
                            itemCount: activeCategory.phrases.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final phrase = activeCategory.phrases[index];
                              final isExpanded = _expandedPhraseId == phrase.id;

                              return Material(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  onTap: () => setState(() {
                                    _expandedPhraseId =
                                        isExpanded ? null : phrase.id;
                                  }),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isExpanded
                                            ? widget.theme.accentSolidColor
                                            : (widget.theme.isDark
                                                ? Colors.white.withValues(alpha: 0.08)
                                                : const Color(0xFFE2E8F0)),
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
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    phrase.korean,
                                                    style: TextStyle(
                                                      color: titleColor,
                                                      fontSize: 16.5,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                  if (phrase.roman != null &&
                                                      phrase.roman!.isNotEmpty) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      phrase.roman!,
                                                      style: TextStyle(
                                                        color: subColor,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                  if (_isTranslationOn &&
                                                      _lang != 'ko') ...[
                                                    const SizedBox(height: 6),
                                                    Directionality(
                                                      textDirection: isRtl
                                                          ? TextDirection.rtl
                                                          : TextDirection.ltr,
                                                      child: Text(
                                                        phrase.translationForLang(_lang),
                                                        style: TextStyle(
                                                          color: widget.theme.iconColor,
                                                          fontSize: 14,
                                                          fontWeight: FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: () => TtsService.instance.speak(
                                                phrase.korean,
                                                speechSpeed: widget.settings.speechSpeed,
                                                pitch: widget.settings.voicePitch,
                                              ),
                                              icon: Icon(
                                                Icons.volume_up_rounded,
                                                color: widget.theme.iconColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (isExpanded && phrase.words.isNotEmpty) ...[
                                          const Divider(height: 18),
                                          Text(
                                            'Word Breakdown (Tap word for audio)',
                                            style: TextStyle(
                                              color: subColor,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: phrase.words.map((w) {
                                              return InkWell(
                                                onTap: () => TtsService.instance.speak(
                                                  w.used,
                                                  speechSpeed:
                                                      widget.settings.speechSpeed,
                                                  pitch: widget.settings.voicePitch,
                                                ),
                                                borderRadius: BorderRadius.circular(10),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 7,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: widget.theme.lightAccent
                                                        .withValues(alpha: 0.6),
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        w.used == w.basic
                                                            ? w.used
                                                            : '${w.used} (${w.basic})',
                                                        style: TextStyle(
                                                          color: widget.theme.darkAccent,
                                                          fontSize: 12.5,
                                                          fontWeight: FontWeight.w800,
                                                        ),
                                                      ),
                                                      if (_isTranslationOn)
                                                        Directionality(
                                                          textDirection: isRtl
                                                              ? TextDirection.rtl
                                                              : TextDirection.ltr,
                                                          child: Text(
                                                            w.meaningForLang(_lang),
                                                            style: TextStyle(
                                                              color: titleColor,
                                                              fontSize: 11.5,
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
