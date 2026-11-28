import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/numbers_models.dart';
import '../services/data_repository.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';

const Map<String, String> _kSectionAssets = {
  'sino': 'assets/images/numbers_sino_icon_1795767287253.webp',
  'native': 'assets/images/numbers_native_icon_1795767288284.webp',
  'counters': 'assets/images/numbers_counters_icon_1795767288550.webp',
  'large': 'assets/images/numbers_large_icon_1795767289072.webp',
  'currency': 'assets/images/numbers_currency_icon_1795767290299.webp',
};

const Map<String, String> _kCounterGroupAssets = {
  'people-animals': 'assets/images/counter_people_animals_icon_1795773723527.webp',
  'objects-machines': 'assets/images/counter_objects_machines_icon_1795773722739.webp',
  'food-drinks-containers': 'assets/images/counter_food_drinks_icon_1795773723466.webp',
  'paper-books-flowers': 'assets/images/counter_paper_books_flowers_icon_1795773722805.webp',
  'clothes-footwear': 'assets/images/counter_clothes_footwear_icon_1795773723689.webp',
  'clock-time-duration': 'assets/images/counter_clock_time_icon_1795773724647.webp',
  'days-weeks-months-years': 'assets/images/counter_days_months_years_icon_1795773726185.webp',
  'order-rooms-floors': 'assets/images/counter_order_floors_icon_1795773725748.webp',
};

const Map<String, String> _kCounterSubAssets = {
  'people': 'assets/images/sub_people_icon_1795774596013.webp',
  'people-hon': 'assets/images/sub_people_hon_icon_1795774594653.webp',
  'animals': 'assets/images/sub_animals_icon_1795774595660.webp',
  'age': 'assets/images/sub_age_icon_1795774596729.webp',
  'things': 'assets/images/sub_things_icon_1795774596601.webp',
  'vehicles': 'assets/images/sub_vehicles_icon_1795774598533.webp',
  'tools': 'assets/images/sub_tools_icon_1795774598947.webp',
  'buildings': 'assets/images/sub_buildings_icon_1795774601283.webp',
  'bottles': 'assets/images/sub_bottles_icon_1795774601978.webp',
  'cups': 'assets/images/sub_cups_icon_1795774601947.webp',
  'bowls': 'assets/images/sub_bowls_icon_1795774687589.webp',
  'servings': 'assets/images/sub_servings_icon_1795774635549.webp',
  'boxes': 'assets/images/sub_boxes_icon_1795774686553.webp',
  'bags': 'assets/images/sub_bags_icon_1795774686519.webp',
  'books': 'assets/images/sub_books_icon_1795774638387.webp',
  'sheets': 'assets/images/sub_sheets_icon_1795774638748.webp',
  'flowers': 'assets/images/sub_flowers_icon_1795774640096.webp',
  'clothes': 'assets/images/sub_clothes_icon_1795774687506.webp',
  'pairs': 'assets/images/sub_pairs_icon_1795774687716.webp',
  'clock-hour': 'assets/images/sub_clock_hour_icon_1795774687456.webp',
  'minutes': 'assets/images/sub_minutes_icon_1795774720130.webp',
  'seconds': 'assets/images/sub_seconds_icon_1795774721172.webp',
  'hours': 'assets/images/sub_hours_icon_1795774721436.webp',
  'days': 'assets/images/sub_days_icon_1795774724037.webp',
  'weeks': 'assets/images/sub_weeks_icon_1795774725214.webp',
  'months': 'assets/images/sub_months_icon_1795774725768.webp',
  'years': 'assets/images/sub_years_icon_1795774727068.webp',
  'order-no': 'assets/images/sub_order_no_icon_1795774728074.webp',
  'room-no': 'assets/images/sub_room_no_icon_1795774728775.webp',
  'floors': 'assets/images/sub_floors_icon_1795774728871.webp',
};

const List<Color> _kNumeralColors = [
  Color(0xFF0D9488),
  Color(0xFF2563EB),
  Color(0xFFEA580C),
  Color(0xFF7C3AED),
  Color(0xFFE11D48),
];

class NumbersScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final bool countersOnly;
  final VoidCallback onExitToHome;

  const NumbersScreen({
    super.key,
    required this.theme,
    required this.settings,
    this.countersOnly = false,
    required this.onExitToHome,
  });

  @override
  State<NumbersScreen> createState() => _NumbersScreenState();
}

class _NumbersScreenState extends State<NumbersScreen> {
  late Future<KoreanNumbersDataset> _datasetFuture;
  String? _selectedSectionId;
  CounterGroupItem? _selectedGroup;
  CounterCategoryItem? _selectedCategory;

  late String _lang;
  bool _isTranslationOn = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _lang = widget.settings.language;
    if (widget.countersOnly) {
      _selectedSectionId = 'counters';
    }
    _datasetFuture = DataRepository.instance.loadKoreanNumbers();
  }

  void _handleInternalBack() {
    if (_selectedCategory != null) {
      setState(() {
        _selectedCategory = null;
        _searchQuery = '';
      });
      return;
    }
    if (_selectedGroup != null) {
      setState(() {
        _selectedGroup = null;
        _searchQuery = '';
      });
      return;
    }
    if (_selectedSectionId != null && !widget.countersOnly) {
      setState(() {
        _selectedSectionId = null;
        _searchQuery = '';
      });
      return;
    }
    widget.onExitToHome();
  }

  String get _headerTitle {
    if (_selectedCategory != null) return _selectedCategory!.englishTitle;
    if (_selectedGroup != null) return _selectedGroup!.englishTitle;
    if (_selectedSectionId == 'counters') return 'Counters & Units';
    if (_selectedSectionId == 'sino') return 'Sino-Korean Numbers';
    if (_selectedSectionId == 'native') return 'Native Korean Numbers';
    if (_selectedSectionId == 'large') return 'Large Numbers';
    if (_selectedSectionId == 'currency') return 'Korean Currency';
    return 'Numbers';
  }

  @override
  Widget build(BuildContext context) {
    final bodyBg = widget.theme.isDark ? kDarkAppBg : kLightAppBg;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleInternalBack();
        }
      },
      child: Container(
        color: bodyBg,
        child: Column(
          children: [
            ThemedHeader(
              title: _headerTitle,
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
                  child: FutureBuilder<KoreanNumbersDataset>(
                    future: _datasetFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError || !snapshot.hasData) {
                        return const Center(child: Text('Unable to load numbers data.'));
                      }

                      final data = snapshot.data!;
                      if (_selectedCategory != null) {
                        return _buildItemsList(_selectedCategory!.items);
                      }
                      if (_selectedGroup != null) {
                        return _buildCounterCategoriesGrid(_selectedGroup!);
                      }
                      if (_selectedSectionId == 'counters') {
                        return _buildCounterGroupsGrid(data.counterGroups);
                      }
                      if (_selectedSectionId != null) {
                        final section = data.sections.firstWhere(
                          (s) => s.id == _selectedSectionId,
                          orElse: () => data.sections.first,
                        );
                        return _buildNumberSectionDetail(section);
                      }
                      return _buildNumbersHomeGrid(data.sections);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumbersHomeGrid(List<NumberSectionItem> sections) {
    final visibleSections =
        sections.where((s) => s.id != 'counters').toList(growable: false);
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final titleColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor =
        widget.theme.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 96),
      children: [
        for (final section in visibleSections) ...[
          Material(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => setState(() => _selectedSectionId = section.id),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: widget.theme.isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      _kSectionAssets[section.id] ??
                          'assets/images/numbers_sino_icon_1795767287253.webp',
                      width: 64,
                      height: 64,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            section.englishTitle,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            section.koreanSubtitle,
                            style: TextStyle(
                              color: subColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: subColor),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildCounterGroupsGrid(List<CounterGroupItem> groups) {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final titleColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor =
        widget.theme.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.96,
      ),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        final assetPath = _kCounterGroupAssets[group.id] ??
            'assets/images/numbers_counters_icon_1795767288550.webp';
        return Material(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => setState(() => _selectedGroup = group),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: widget.theme.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(assetPath, width: 72, height: 72, fit: BoxFit.contain),
                  const SizedBox(height: 10),
                  Text(
                    group.englishTitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${group.counters.length} counters',
                    style: TextStyle(
                      color: subColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCounterCategoriesGrid(CounterGroupItem group) {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final titleColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor =
        widget.theme.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 96),
      itemCount: group.counters.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final cat = group.counters[index];
        final assetPath = _kCounterSubAssets[cat.id] ??
            _kCounterGroupAssets[group.id] ??
            'assets/images/numbers_counters_icon_1795767288550.webp';
        return Material(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => setState(() => _selectedCategory = cat),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: widget.theme.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                children: [
                  Image.asset(assetPath, width: 58, height: 58, fit: BoxFit.contain),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              cat.counterHangul,
                              style: TextStyle(
                                color: widget.theme.iconColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: widget.theme.lightAccent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                cat.system.toUpperCase(),
                                style: TextStyle(
                                  color: widget.theme.darkAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          cat.englishTitle,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${cat.koreanSubtitle} (${cat.counterPhonetic})',
                          style: TextStyle(color: subColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: subColor),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNumberSectionDetail(NumberSectionItem section) {
    final guides = section.guidePoints[_lang] ?? section.guidePoints['en'] ?? const [];
    final whenToUse = section.whenToUse.forLang(_lang);
    return _buildItemsList(
      section.items,
      bannerText: whenToUse,
      guides: guides,
    );
  }

  Widget _buildItemsList(
    List<KoreanNumberItem> items, {
    String? bannerText,
    List<GuidePointItem> guides = const [],
  }) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? items
        : items.where((item) {
            return item.numeral.toLowerCase().contains(query) ||
                item.korean.toLowerCase().contains(query) ||
                item.phonetic.toLowerCase().contains(query) ||
                item.meanings.forLang(_lang).toLowerCase().contains(query);
          }).toList(growable: false);

    final isRtl = _isTranslationOn && _lang == 'ur';
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final titleColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor =
        widget.theme.isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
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
                          final selected = _lang == entry.$1;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(entry.$2),
                              selected: selected,
                              onSelected: (_) => setState(() => _lang = entry.$1),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  Switch(
                    value: _isTranslationOn,
                    onChanged: (v) => setState(() => _isTranslationOn = v),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search number, Hangul, or meaning...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  isDense: true,
                  filled: true,
                  fillColor: cardBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: widget.theme.isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
            itemCount: filtered.length + (bannerText != null && bannerText.isNotEmpty ? 1 : 0) + guides.length,
            itemBuilder: (context, idx) {
              int cursor = idx;
              if (bannerText != null && bannerText.isNotEmpty) {
                if (cursor == 0) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: widget.theme.lightAccent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Directionality(
                      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                      child: Text(
                        bannerText,
                        style: TextStyle(
                          color: widget.theme.darkAccent,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                }
                cursor -= 1;
              }
              if (cursor < guides.length) {
                final g = guides[cursor];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: widget.theme.isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Directionality(
                    textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.title,
                          style: TextStyle(
                            color: titleColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(g.body, style: TextStyle(color: subColor, height: 1.4)),
                      ],
                    ),
                  ),
                );
              }
              cursor -= guides.length;
              final item = filtered[cursor];
              final accent = _kNumeralColors[cursor % _kNumeralColors.length];
              final exampleList = item.examples.isNotEmpty
                  ? item.examples
                  : (item.example != null ? [item.example!] : const <CounterExampleItem>[]);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: widget.theme.isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          constraints: const BoxConstraints(minWidth: 56),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              item.numeral,
                              style: TextStyle(
                                color: accent,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.shortForm != null && item.shortForm!.isNotEmpty
                                    ? '${item.korean} (${item.shortForm})'
                                    : item.korean,
                                style: TextStyle(
                                  color: titleColor,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                item.phonetic,
                                style: TextStyle(color: subColor, fontSize: 12.5),
                              ),
                              if (_isTranslationOn) ...[
                                const SizedBox(height: 3),
                                Directionality(
                                  textDirection:
                                      isRtl ? TextDirection.rtl : TextDirection.ltr,
                                  child: Text(
                                    item.meanings.forLang(_lang),
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 13.5,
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
                            item.korean,
                            speechSpeed: widget.settings.speechSpeed,
                            pitch: widget.settings.voicePitch,
                          ),
                          icon: Icon(Icons.volume_up_rounded, color: accent),
                        ),
                      ],
                    ),
                    if (_isTranslationOn && item.note != null) ...[
                      const SizedBox(height: 8),
                      Directionality(
                        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                        child: Text(
                          item.note!.forLang(_lang),
                          style: TextStyle(color: subColor, fontSize: 12, height: 1.35),
                        ),
                      ),
                    ],
                    for (final ex in exampleList) ...[
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => TtsService.instance.speak(
                          ex.korean,
                          speechSpeed: widget.settings.speechSpeed,
                          pitch: widget.settings.voicePitch,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: widget.theme.isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${ex.korean} (${ex.phonetic})',
                                      style: TextStyle(
                                        color: titleColor,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (_isTranslationOn) ...[
                                      const SizedBox(height: 2),
                                      Directionality(
                                        textDirection: isRtl
                                            ? TextDirection.rtl
                                            : TextDirection.ltr,
                                        child: Text(
                                          ex.meanings.forLang(_lang),
                                          style: TextStyle(
                                            color: subColor,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.volume_up_rounded,
                                size: 17,
                                color: accent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
