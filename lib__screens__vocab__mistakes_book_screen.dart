import 'package:flutter/material.dart';
import '../../core/app_themes.dart';
import '../../models/practice_models.dart';
import '../../services/practice_progress_service.dart';
import '../../services/settings_service.dart';
import '../../services/tts_service.dart';
import '../../widgets/themed_header.dart';

class MistakesBookScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final VoidCallback onBack;

  const MistakesBookScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onBack,
  });

  @override
  State<MistakesBookScreen> createState() => _MistakesBookScreenState();
}

class _MistakesBookScreenState extends State<MistakesBookScreen> {
  final PracticeProgressService _progress = PracticeProgressService.instance;
  MistakesBookActivityType _activeSection = MistakesBookActivityType.wordMatch;
  String? _playingWord;

  @override
  void initState() {
    super.initState();
    _progress.addListener(_onUpdate);
    _progress.init();
  }

  @override
  void dispose() {
    _progress.removeListener(_onUpdate);
    TtsService.instance.stop();
    super.dispose();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  Future<void> _playWord(String word) async {
    if (word.trim().isEmpty) return;
    setState(() => _playingWord = word);
    await TtsService.instance.speak(
      word,
      speechSpeed: widget.settings.speechSpeed,
      pitch: widget.settings.voicePitch,
    );
    if (mounted) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted && _playingWord == word) {
          setState(() => _playingWord = null);
        }
      });
    }
  }

  Future<void> _confirmClearSection(MistakesBookSectionInfo info) async {
    final isDark = widget.theme.isDark;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? kDarkCardBg : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Clear ${info.shortTitle}?',
          style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
        ),
        content: Text(
          'Remove all saved mistakes from ${info.title}?',
          style: TextStyle(color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _progress.clearSectionMistakes(info.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final totalMistakes = _progress.totalMistakesCount;
    final activeInfo = kMistakesBookSections.firstWhere((s) => s.id == _activeSection);
    final sectionRecords = _progress.mistakesForSection(_activeSection);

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
              title: 'Mistakes Book',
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
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 32),
                    children: [
                      // Total Summary Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderCol),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF43F5E).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.menu_book_rounded,
                                color: Color(0xFFE11D48),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Review Saved Mistakes',
                                    style: TextStyle(
                                      color: titleCol,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$totalMistakes total mistake${totalMistakes == 1 ? '' : 's'} across 7 activities',
                                    style: TextStyle(
                                      color: subCol,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: totalMistakes > 0
                                    ? const Color(0xFFFFE4E6)
                                    : const Color(0xFFD1FAE5),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$totalMistakes',
                                style: TextStyle(
                                  color: totalMistakes > 0
                                      ? const Color(0xFFBE123C)
                                      : const Color(0xFF047857),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 7 Activity Section Selector Chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kMistakesBookSections.map((sec) {
                          final selected = sec.id == _activeSection;
                          final cnt = _progress.countForSection(sec.id);
                          return Material(
                            color: selected ? sec.accentColor : cardBg,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              onTap: () => setState(() => _activeSection = sec.id),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected ? sec.accentColor : borderCol,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      sec.shortTitle,
                                      style: TextStyle(
                                        color: selected ? Colors.white : titleCol,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (cnt > 0) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? Colors.white.withValues(alpha: 0.25)
                                              : sec.badgeColor,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '$cnt',
                                          style: TextStyle(
                                            color: selected ? Colors.white : sec.accentColor,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Active Section Header & Clear Action
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${activeInfo.title} (${sectionRecords.length})',
                              style: TextStyle(
                                color: titleCol,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (sectionRecords.isNotEmpty)
                            TextButton.icon(
                              onPressed: () => _confirmClearSection(activeInfo),
                              icon: const Icon(Icons.delete_sweep_rounded, size: 17, color: Colors.redAccent),
                              label: const Text(
                                'Clear Section',
                                style: TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      if (sectionRecords.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: borderCol),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.check_circle_outline_rounded,
                                  size: 46, color: Color(0xFF10B981)),
                              const SizedBox(height: 10),
                              Text(
                                'No mistakes in ${activeInfo.shortTitle}!',
                                style: TextStyle(
                                  color: titleCol,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Any incorrect answers during ${activeInfo.shortTitle} practice will appear here automatically for quick review.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: subCol, fontSize: 12.5, height: 1.4),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final rec in sectionRecords)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: borderCol),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            rec.word,
                                            style: TextStyle(
                                              color: titleCol,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          if (rec.chapter != null)
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: activeInfo.badgeColor,
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                'Ch.${rec.chapter}',
                                                style: TextStyle(
                                                  color: activeInfo.accentColor,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _playWord(rec.word),
                                      icon: Icon(
                                        Icons.volume_up_rounded,
                                        color: _playingWord == rec.word
                                            ? widget.theme.accentSolidColor
                                            : subCol,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _progress.deleteMistake(rec.id),
                                      icon: const Icon(Icons.delete_outline_rounded,
                                          color: Colors.redAccent, size: 20),
                                    ),
                                  ],
                                ),
                                if (rec.roman != null && rec.roman!.isNotEmpty)
                                  Text(
                                    '(${rec.roman})',
                                    style: TextStyle(
                                      color: subCol,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  rec.question,
                                  style: TextStyle(
                                    color: subCol,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'YOUR ANSWER',
                                              style: TextStyle(
                                                color: Color(0xFFDC2626),
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              rec.userAnswer,
                                              style: TextStyle(
                                                color: isDark
                                                    ? const Color(0xFFFCA5A5)
                                                    : const Color(0xFF991B1B),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF10B981).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'CORRECT ANSWER',
                                              style: TextStyle(
                                                color: Color(0xFF059669),
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              rec.correctAnswer,
                                              style: TextStyle(
                                                color: isDark
                                                    ? const Color(0xFF6EE7B7)
                                                    : const Color(0xFF065F46),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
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
