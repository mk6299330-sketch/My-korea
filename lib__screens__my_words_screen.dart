import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/dictionary_models.dart';
import '../services/data_repository.dart';
import '../services/saved_words_service.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';
import 'word_detail_screen.dart';

class MyWordsScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onExitToHome;
  final VoidCallback onOpenDictionary;
  final ValueChanged<bool>? onDetailActiveChanged;

  const MyWordsScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onExitToHome,
    required this.onOpenDictionary,
    this.onDetailActiveChanged,
  });

  @override
  State<MyWordsScreen> createState() => _MyWordsScreenState();
}

class _MyWordsScreenState extends State<MyWordsScreen> {
  static const List<List<Color>> _cardGradients = [
    [Color(0xFF0EA5E9), Color(0xFF2563EB)],
    [Color(0xFF10B981), Color(0xFF059669)],
    [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
    [Color(0xFFF59E0B), Color(0xFFD97706)],
    [Color(0xFFEC4899), Color(0xFFDB2777)],
    [Color(0xFF14B8A6), Color(0xFF0F766E)],
  ];

  late Future<DictionaryDataset> _dictFuture;
  DictionaryEntry? _selectedWord;

  @override
  void initState() {
    super.initState();
    _dictFuture = DataRepository.instance.loadDictionary();
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  void _openWord(DictionaryEntry entry) {
    setState(() => _selectedWord = entry);
    widget.onDetailActiveChanged?.(true);
  }

  void _closeWord() {
    setState(() => _selectedWord = null);
    widget.onDetailActiveChanged?.(false);
  }

  void _speak(String korean) {
    TtsService.instance.speak(
      korean,
      speechSpeed: widget.settings.speechSpeed,
      pitch: widget.settings.voicePitch,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedWord != null) {
      return WordDetailScreen(
        entry: _selectedWord!,
        theme: widget.theme,
        settings: widget.settings,
        backLabel: 'Back to My Words',
        onBack: _closeWord,
      );
    }

    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor = widget.theme.isDark ? Colors.white70 : const Color(0xFF475569);
    final lang = widget.settings.language;
    final isRtl = lang == 'ur';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          TtsService.instance.stop();
          widget.onExitToHome();
        }
      },
      child: Scaffold(
        backgroundColor: widget.theme.appBgColor,
        body: Column(
          children: [
            ThemedHeader(
              title: 'My Words',
              theme: widget.theme,
              onBack: () {
                TtsService.instance.stop();
                widget.onExitToHome();
              },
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
                      child: Text('Dictionary unavailable.', style: TextStyle(color: textColor)),
                    );
                  }

                  return AnimatedBuilder(
                    animation: SavedWordsService.instance,
                    builder: (context, _) {
                      final savedEntries = SavedWordsService.instance.savedIds
                          .map((id) => dataset.entryById[id])
                          .whereType<DictionaryEntry>()
                          .toList(growable: false);

                      if (savedEntries.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 16, 24, 110),
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: widget.theme.isDark ? kDarkCardBg : Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.black.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircleAvatar(
                                    radius: 30,
                                    backgroundColor: Color(0xFFFFE4E6),
                                    child: Icon(
                                      Icons.bookmark_rounded,
                                      size: 32,
                                      color: Color(0xFFE11D48),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'No Saved Words Yet',
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tap the bookmark icon on any word in the Dictionary to save it here for fast review!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: mutedColor,
                                      fontSize: 13,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  ElevatedButton.icon(
                                    onPressed: widget.onOpenDictionary,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: widget.theme.accentSolidColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                                    label: const Text(
                                      'Open Dictionary',
                                      style: TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 110),
                        itemCount: savedEntries.length + 1,
                        itemBuilder: (_, index) {
                          if (index == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10, left: 4),
                              child: Text(
                                '${savedEntries.length} saved words',
                                style: TextStyle(
                                  color: mutedColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            );
                          }

                          final entry = savedEntries[index - 1];
                          final colors =
                              _cardGradients[(index - 1) % _cardGradients.length];
                          final meaning = entry.meaningFor(lang);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                              child: InkWell(
                                onTap: () => _openWord(entry),
                                borderRadius: BorderRadius.circular(18),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: colors,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.korean,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 21,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Directionality(
                                              textDirection: isRtl
                                                  ? TextDirection.rtl
                                                  : TextDirection.ltr,
                                              child: SizedBox(
                                                width: double.infinity,
                                                child: Text(
                                                  meaning,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.92),
                                                    fontSize: 14,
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
                                        icon: const Icon(
                                          Icons.bookmark_remove_rounded,
                                          color: Colors.white,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _speak(entry.korean),
                                        icon: const Icon(
                                          Icons.volume_up_rounded,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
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
