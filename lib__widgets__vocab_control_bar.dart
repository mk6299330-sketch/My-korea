import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/practice_models.dart';

class VocabControlBar extends StatelessWidget {
  final AppThemeConfig theme;
  final VocabActivitySettings settings;
  final PracticeMetaDataset? meta;
  final String translationLang;
  final bool isTranslationOn;
  final bool hideReset;
  final int? maxUnlockedChapter;
  final List<int> completedChapters;
  final bool focusModeEnabled;
  final ValueChanged<int> onSelectChapter;
  final ValueChanged<String> onChangeTranslationLang;
  final VoidCallback onToggleTranslation;
  final VoidCallback onToggleOrderMode;
  final VoidCallback? onRestart;
  final ValueChanged<int>? onLockedChapterClick;

  const VocabControlBar({
    super.key,
    required this.theme,
    required this.settings,
    required this.meta,
    required this.translationLang,
    required this.isTranslationOn,
    this.hideReset = false,
    this.maxUnlockedChapter,
    this.completedChapters = const [],
    this.focusModeEnabled = true,
    required this.onSelectChapter,
    required this.onChangeTranslationLang,
    required this.onToggleTranslation,
    required this.onToggleOrderMode,
    this.onRestart,
    this.onLockedChapterClick,
  });

  int? get _effectiveMaxUnlocked => focusModeEnabled ? maxUnlockedChapter : null;

  PracticeLanguageOption get _currentLangOption {
    return kPracticeTranslationLanguages.firstWhere(
      (l) => l.code == translationLang,
      orElse: () => kPracticeTranslationLanguages.first,
    );
  }

  void _openChapterSheet(BuildContext context) {
    final isDark = theme.isDark;
    final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final effectiveMax = _effectiveMaxUnlocked;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: mutedColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Row(
                    children: [
                      Icon(Icons.menu_book_rounded, color: theme.accentSolidColor, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Select chapter to study',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        'Ch. ${settings.chapter}/60',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: mutedColor.withValues(alpha: 0.2)),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    itemCount: 60,
                    itemBuilder: (_, idx) {
                      final ch = idx + 1;
                      final isSelected = settings.chapter == ch;
                      final isLocked = effectiveMax != null && ch > effectiveMax;
                      final isCompleted = completedChapters.contains(ch);
                      final koTitle = meta?.koreanTitleFor(ch) ?? '';
                      final enTitle = meta?.englishTitleFor(ch) ?? 'Chapter $ch';
                      final titleLine = koTitle.isNotEmpty
                          ? (isTranslationOn && translationLang != 'ko'
                              ? '$koTitle ($enTitle)'
                              : koTitle)
                          : enTitle;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Material(
                          color: isLocked
                              ? (isDark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : const Color(0xFFF8FAFC))
                              : (isSelected
                                  ? theme.accentSolidColor.withValues(alpha: 0.14)
                                  : Colors.transparent),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: () {
                              Navigator.pop(ctx);
                              if (isLocked) {
                                onLockedChapterClick?.call(ch);
                              } else {
                                onSelectChapter(ch);
                              }
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              child: Row(
                                children: [
                                  Text(
                                    '$ch.',
                                    style: TextStyle(
                                      color: isLocked
                                          ? mutedColor.withValues(alpha: 0.65)
                                          : (isSelected ? theme.accentSolidColor : textColor),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      titleLine,
                                      style: TextStyle(
                                        color: isLocked
                                            ? mutedColor.withValues(alpha: 0.75)
                                            : (isSelected ? theme.accentSolidColor : textColor),
                                        fontSize: 13.5,
                                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isLocked)
                                    Icon(Icons.lock_rounded, size: 16, color: mutedColor)
                                  else if (isCompleted)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: Color(0xFF10B981),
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
    );
  }

  void _openLanguageSheet(BuildContext context) {
    final isDark = theme.isDark;
    final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: mutedColor.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.accentSolidColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Show Translations',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        value: isTranslationOn,
                        onChanged: (_) {
                          onToggleTranslation();
                          Navigator.pop(ctx);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final lang in kPracticeTranslationLanguages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          selected: translationLang == lang.code,
                          selectedTileColor: theme.accentSolidColor.withValues(alpha: 0.12),
                          leading: Text(lang.flag, style: const TextStyle(fontSize: 22)),
                          title: Text(
                            lang.name,
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${lang.nativeName} (${lang.code.toUpperCase()})',
                            style: TextStyle(color: mutedColor, fontSize: 11.5),
                          ),
                          trailing: translationLang == lang.code
                              ? Icon(Icons.check_rounded, color: theme.accentSolidColor)
                              : null,
                          onTap: () {
                            onChangeTranslationLang(lang.code);
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderCol = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
    final isShuffle = settings.orderMode == 'shuffle';
    final langOpt = _currentLangOption;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Row(
        children: [
          // 1. Chapter selector
          Expanded(
            child: _ControlPillButton(
              bgColor: cardBg,
              borderColor: borderCol,
              onTap: () => _openChapterSheet(context),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.menu_book_rounded, size: 13, color: theme.accentSolidColor),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Ch.${settings.chapter}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: textColor.withValues(alpha: 0.6)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          // 2. Language selector
          Expanded(
            child: _ControlPillButton(
              bgColor: isTranslationOn
                  ? cardBg
                  : (isDark ? const Color(0xFF1E293B).withValues(alpha: 0.6) : const Color(0xFFF1F5F9)),
              borderColor: borderCol,
              onTap: () => _openLanguageSheet(context),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    langOpt.flag,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isTranslationOn ? null : Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      isTranslationOn ? langOpt.code.toUpperCase() : 'OFF',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isTranslationOn ? textColor : textColor.withValues(alpha: 0.55),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: textColor.withValues(alpha: 0.6)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          // 3. Original / Shuffle toggle
          Expanded(
            child: _ControlPillButton(
              bgColor: isShuffle ? const Color(0xFFF59E0B) : cardBg,
              borderColor: isShuffle ? const Color(0xFFD97706) : borderCol,
              onTap: onToggleOrderMode,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shuffle_rounded,
                    size: 13,
                    color: isShuffle ? Colors.white : textColor,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      isShuffle ? 'Shuffle' : 'Original',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isShuffle ? Colors.white : textColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!hideReset && onRestart != null) ...[
            const SizedBox(width: 6),
            Expanded(
              child: _ControlPillButton(
                bgColor: cardBg,
                borderColor: borderCol,
                onTap: onRestart!,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.refresh_rounded, size: 13, color: textColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Reset',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ControlPillButton extends StatelessWidget {
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget child;

  const _ControlPillButton({
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: child,
        ),
      ),
    );
  }
}
