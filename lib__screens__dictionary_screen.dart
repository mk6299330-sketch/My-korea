import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/dictionary_models.dart';
import '../services/data_repository.dart';
import '../services/saved_words_service.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';
import 'word_detail_screen.dart';

class DictionaryScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;

  const DictionaryScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
  });

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  late Future<DictionaryDataset> _dictFuture;
  final TextEditingController _searchController = TextEditingController();
  int? _selectedCategoryNum; // null = 'All'
  bool _isSearchOpen = false;
  String _query = '';
  DictionaryEntry? _selectedWord;

  @override
  void initState() {
    super.initState();
    _dictFuture = DataRepository.instance.loadDictionary();
  }

  @override
  void dispose() {
    _searchController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  void _speak(String korean) {
    TtsService.instance.speak(
      korean,
      speechSpeed: widget.settings.speechSpeed,
      pitch: widget.settings.voicePitch,
    );
  }

  List<DictionaryEntry> _computeFiltered(DictionaryDataset dataset) {
    final trimmed = _query.trim().toLowerCase();
    Iterable<DictionaryEntry> base;
    if (trimmed.isNotEmpty) {
      base = dataset.entries.where((e) => e.matchesQuery(trimmed));
    } else if (_selectedCategoryNum == null) {
      base = dataset.entries;
    } else {
      DictionaryCategory? cat;
      for (final c in dataset.categories) {
        if (c.number == _selectedCategoryNum) {
          cat = c;
          break;
        }
      }
      if (cat == null) {
        base = dataset.entries;
      } else {
        base = cat.wordIds
            .map((id) => dataset.entryById[id])
            .whereType<DictionaryEntry>();
      }
    }
    final list = base.toList(growable: false);
    list.sort((a, b) => a.korean.compareTo(b.korean));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedWord != null) {
      return WordDetailScreen(
        entry: _selectedWord!,
        theme: widget.theme,
        settings: widget.settings,
        backLabel: 'Back to General Dictionary',
        onBack: () => setState(() => _selectedWord = null),
      );
    }

    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor = widget.theme.isDark ? Colors.white70 : const Color(0xFF475569);
    final lang = widget.settings.language;
    final isRtl = lang == 'ur';
    final headerTextColor =
        widget.theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isSearchOpen) {
          setState(() {
            _isSearchOpen = false;
            _query = '';
            _searchController.clear();
          });
        } else {
          TtsService.instance.stop();
          widget.onBack();
        }
      },
      child: Scaffold(
        backgroundColor: widget.theme.appBgColor,
        body: Column(
          children: [
            ThemedHeader(
              title: 'General Dictionary',
              theme: widget.theme,
              onBack: () {
                if (_isSearchOpen) {
                  setState(() {
                    _isSearchOpen = false;
                    _query = '';
                    _searchController.clear();
                  });
                } else {
                  TtsService.instance.stop();
                  widget.onBack();
                }
              },
              trailing: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _isSearchOpen = !_isSearchOpen;
                      if (!_isSearchOpen) {
                        _query = '';
                        _searchController.clear();
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: widget.theme.isLightHeader
                          ? Colors.black.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
                      color: headerTextColor,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            if (_isSearchOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Search Korean, romanization, English, Urdu...',
                    hintStyle: TextStyle(color: mutedColor, fontSize: 13),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.clear_rounded, size: 18),
                          )
                        : null,
                    filled: true,
                    fillColor: cardBg,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: Colors.black.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            Expanded(
              child: FutureBuilder<DictionaryDataset>(
                future: _dictFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final dataset = snapshot.data;
                  if (dataset == null) {
                    return Center(
                      child: Text(
                        'Dictionary data unavailable.',
                        style: TextStyle(color: textColor),
                      ),
                    );
                  }
                  final filtered = _computeFiltered(dataset);

                  return AnimatedBuilder(
                    animation: SavedWordsService.instance,
                    builder: (context, _) {
                      return Column(
                        children: [
                          // 100 Categories Horizontal Strip
                          SizedBox(
                            height: 50,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              itemCount: dataset.categories.length + 1,
                              itemBuilder: (_, idx) {
                                final isAll = idx == 0;
                                final cat = isAll ? null : dataset.categories[idx - 1];
                                final isSelected = isAll
                                    ? (_selectedCategoryNum == null && _query.trim().isEmpty)
                                    : (_selectedCategoryNum == cat!.number &&
                                        _query.trim().isEmpty);
                                final label = isAll
                                    ? 'All (${dataset.entries.length})'
                                    : (lang == 'ko' ? cat!.nameKo : cat!.nameEn);

                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _selectedCategoryNum =
                                            isAll ? null : cat!.number;
                                        if (_query.isNotEmpty) {
                                          _query = '';
                                          _searchController.clear();
                                        }
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 13,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? widget.theme.accentSolidColor
                                            : cardBg,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isSelected
                                              ? widget.theme.accentSolidColor
                                              : Colors.black.withValues(alpha: 0.08),
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          label,
                                          style: TextStyle(
                                            color: isSelected ? Colors.white : textColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: filtered.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.menu_book_rounded,
                                            size: 42,
                                            color: widget.theme.accentSolidColor,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            'No words matched your search',
                                            style: TextStyle(
                                              color: textColor,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Try another keyword or tap All',
                                            style: TextStyle(
                                              color: mutedColor,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
                                    itemCount: filtered.length,
                                    itemBuilder: (_, index) {
                                      final entry = filtered[index];
                                      final isSaved =
                                          SavedWordsService.instance.isSaved(entry.id);
                                      final meaning = entry.meaningFor(lang);

                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: Material(
                                          color: cardBg,
                                          borderRadius: BorderRadius.circular(16),
                                          child: InkWell(
                                            onTap: () =>
                                                setState(() => _selectedWord = entry),
                                            borderRadius: BorderRadius.circular(16),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.08),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          entry.korean,
                                                          style: TextStyle(
                                                            color: textColor,
                                                            fontSize: 18,
                                                            fontWeight: FontWeight.w900,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 3),
                                                        Directionality(
                                                          textDirection: isRtl
                                                              ? TextDirection.rtl
                                                              : TextDirection.ltr,
                                                          child: SizedBox(
                                                            width: double.infinity,
                                                            child: Text(
                                                              meaning,
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow.ellipsis,
                                                              style: TextStyle(
                                                                color: mutedColor,
                                                                fontSize: 13.5,
                                                                fontWeight: FontWeight.w700,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  IconButton(
                                                    onPressed: () =>
                                                        SavedWordsService.instance
                                                            .toggleSave(entry.id),
                                                    icon: Icon(
                                                      isSaved
                                                          ? Icons.bookmark_rounded
                                                          : Icons
                                                              .bookmark_border_rounded,
                                                      color: isSaved
                                                          ? const Color(0xFFF59E0B)
                                                          : mutedColor,
                                                      size: 20,
                                                    ),
                                                  ),
                                                  IconButton(
                                                    onPressed: () => _speak(entry.korean),
                                                    icon: Icon(
                                                      Icons.volume_up_rounded,
                                                      color:
                                                          widget.theme.accentSolidColor,
                                                      size: 20,
                                                    ),
                                                  ),
                                                  Icon(
                                                    Icons.chevron_right_rounded,
                                                    color: mutedColor,
                                                  ),
                                                ],
                                              ),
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
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
