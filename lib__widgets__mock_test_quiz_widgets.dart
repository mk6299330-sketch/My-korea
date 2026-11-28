import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_themes.dart';
import '../models/mock_test_models.dart';
import '../models/practice_models.dart';
import '../services/audio_player_service.dart';
import '../services/mock_test_progress_service.dart';

bool isSafeMockHttpsUrl(String? url) {
  if (url == null || url.isEmpty) return false;
  final uri = Uri.tryParse(url.trim());
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

class MockSafeImage extends StatelessWidget {
  final String? localAsset;
  final String? imageUrl;
  final BoxFit fit;
  final double? height;
  final double? width;
  final IconData fallbackIcon;
  final Color fallbackColor;

  const MockSafeImage({
    super.key,
    this.localAsset,
    this.imageUrl,
    this.fit = BoxFit.contain,
    this.height,
    this.width,
    this.fallbackIcon = Icons.image_outlined,
    this.fallbackColor = const Color(0xFF10B981),
  });

  @override
  Widget build(BuildContext context) {
    final local = localAsset?.trim() ?? '';
    if (local.isNotEmpty) {
      return Image.asset(
        local,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _remoteOrFallback(),
      );
    }
    return _remoteOrFallback();
  }

  Widget _remoteOrFallback() {
    if (isSafeMockHttpsUrl(imageUrl)) {
      return CachedNetworkImage(
        imageUrl: imageUrl!.trim(),
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, __) => Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: fallbackColor.withValues(alpha: 0.6),
            ),
          ),
        ),
        errorWidget: (_, __, ___) => _fallbackWidget(),
      );
    }
    return _fallbackWidget();
  }

  Widget _fallbackWidget() {
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fallbackColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        fallbackIcon,
        size: 36,
        color: fallbackColor.withValues(alpha: 0.75),
      ),
    );
  }
}

class MockQuestionSetCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final MockSetProgress? progress;
  final bool isDark;
  final VoidCallback onTap;

  const MockQuestionSetCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.accentColor,
    this.progress,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final badgeBg =
        isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: borderColor.withValues(alpha: 0.8),
                  ),
                ),
                child: Icon(icon, color: accentColor, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (progress != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: progress!.bestPercent >= 60
                        ? const Color(0xFF10B981).withValues(alpha: 0.14)
                        : accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${progress!.bestPercent}%',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: progress!.bestPercent >= 60
                          ? const Color(0xFF047857)
                          : accentColor,
                    ),
                  ),
                ),
              ],
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: subtitleColor,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showMockTranslationSheet({
  required BuildContext context,
  required bool isDark,
  required bool isTranslationOn,
  required String selectedLang,
  required VoidCallback onToggleTranslation,
  required ValueChanged<String> onSelectLang,
}) {
  final targetLangs = kPracticeTranslationLanguages
      .where((l) => l.code != 'ko')
      .toList(growable: false);
  final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
  final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
  final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: sheetBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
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
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.translate_rounded,
                          color: Color(0xFF4F46E5),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Translations',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          value: isTranslationOn,
                          onChanged: (_) {
                            onToggleTranslation();
                            Navigator.of(ctx).pop();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...targetLangs.map((lang) {
                    final selected = lang.code == selectedLang;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: selected
                          ? const Color(0xFF4F46E5).withValues(alpha: 0.1)
                          : null,
                      leading: Text(lang.flag, style: const TextStyle(fontSize: 22)),
                      title: Text(
                        lang.name,
                        style: TextStyle(
                          color: selected ? const Color(0xFF4F46E5) : textColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      subtitle: Text(
                        lang.nativeName,
                        style: TextStyle(color: mutedColor, fontSize: 12),
                      ),
                      trailing: selected
                          ? const Icon(Icons.check_circle_rounded,
                              color: Color(0xFF4F46E5))
                          : null,
                      onTap: () {
                        onSelectLang(lang.code);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

void showMockModeSheet({
  required BuildContext context,
  required bool isDark,
  required bool isPracticeMode,
  required ValueChanged<bool> onSelectPracticeMode,
}) {
  final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
  final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
  final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: sheetBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: mutedColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'Quiz Mode',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: isPracticeMode
                    ? const Color(0xFF10B981).withValues(alpha: 0.12)
                    : null,
                leading: const Icon(
                  Icons.school_rounded,
                  color: Color(0xFF059669),
                ),
                title: Text(
                  'Practice mode',
                  style: TextStyle(
                    color: isPracticeMode ? const Color(0xFF047857) : textColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  'Instant right/wrong check & feedback',
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
                trailing: Icon(
                  isPracticeMode
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isPracticeMode ? const Color(0xFF059669) : mutedColor,
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onSelectPracticeMode(true);
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: !isPracticeMode
                    ? const Color(0xFF4F46E5).withValues(alpha: 0.12)
                    : null,
                leading: const Icon(
                  Icons.assignment_turned_in_rounded,
                  color: Color(0xFF4F46E5),
                ),
                title: Text(
                  'Test mode',
                  style: TextStyle(
                    color: !isPracticeMode ? const Color(0xFF4338CA) : textColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  'Result shown after Finish',
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
                trailing: Icon(
                  !isPracticeMode
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: !isPracticeMode ? const Color(0xFF4F46E5) : mutedColor,
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onSelectPracticeMode(false);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class MockControlPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badgeText;
  final bool isActive;
  final bool isDisabled;
  final Color activeColor;
  final Color iconColor;
  final bool isDark;
  final VoidCallback? onTap;

  const MockControlPill({
    super.key,
    required this.icon,
    required this.label,
    this.badgeText,
    required this.isActive,
    this.isDisabled = false,
    this.activeColor = const Color(0xFF4F46E5),
    required this.iconColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDisabled
        ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9))
        : (isActive
            ? activeColor
            : (isDark ? const Color(0xFF1E293B) : Colors.white));
    final fg = isDisabled
        ? (isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8))
        : (isActive
            ? Colors.white
            : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155)));
    final border = isDisabled
        ? (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
        : (isActive
            ? activeColor
            : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)));

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13,
                color: isActive ? Colors.white : (isDisabled ? fg : iconColor),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
              if (badgeText != null && badgeText!.isNotEmpty) ...[
                const SizedBox(width: 3),
                Text(
                  badgeText!,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isActive ? Colors.white : fg.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MockSoundWordAudioBar extends StatelessWidget {
  final AppThemeConfig theme;
  final String? activeTrackKey;
  final String trackKey;
  final double speed;
  final double volume;
  final bool isMuted;
  final VoidCallback onTogglePlay;
  final VoidCallback onCycleSpeed;
  final VoidCallback onToggleMute;
  final ValueChanged<double> onChangeVolume;
  final ValueChanged<Duration> onSeek;

  const MockSoundWordAudioBar({
    super.key,
    required this.theme,
    required this.activeTrackKey,
    required this.trackKey,
    required this.speed,
    required this.volume,
    required this.isMuted,
    required this.onTogglePlay,
    required this.onCycleSpeed,
    required this.onToggleMute,
    required this.onChangeVolume,
    required this.onSeek,
  });

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds;
    if (totalSecs <= 0) return '00:00';
    final mins = totalSecs ~/ 60;
    final secs = totalSecs % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final audio = AudioPlayerService.instance;
    final fgColor = theme.isLightHeader ? const Color(0xFF0F172A) : Colors.white;
    final trackBg = theme.isLightHeader
        ? const Color(0xFF94A3B8).withValues(alpha: 0.4)
        : Colors.white.withValues(alpha: 0.35);

    return ValueListenableBuilder<bool>(
      valueListenable: audio.isPlaying,
      builder: (_, playingAny, __) {
        final isThisPlaying = playingAny && audio.activeTrackKey.value == trackKey;
        return ValueListenableBuilder<Duration>(
          valueListenable: audio.duration,
          builder: (_, totalDur, __) {
            return ValueListenableBuilder<Duration>(
              valueListenable: audio.position,
              builder: (_, posDur, __) {
                final maxMs = totalDur.inMilliseconds > 0
                    ? totalDur.inMilliseconds.toDouble()
                    : 1.0;
                final posMs = posDur.inMilliseconds
                    .toDouble()
                    .clamp(0.0, maxMs);

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: theme.headerGradient,
                    borderRadius: BorderRadius.circular(999),
                    border: theme.isLightHeader
                        ? Border.all(color: const Color(0xFFCBD5E1))
                        : null,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onTogglePlay,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            isThisPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 18,
                            color: fgColor,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: onCycleSpeed,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                          child: Text(
                            '${speed}x',
                            style: TextStyle(
                              color: fgColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        _formatDuration(posDur),
                        style: TextStyle(
                          color: fgColor,
                          fontSize: 11,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 2.5,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 4.5,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 10,
                            ),
                            activeTrackColor: fgColor,
                            inactiveTrackColor: trackBg,
                            thumbColor: theme.isLightHeader
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFFDE68A),
                          ),
                          child: Slider(
                            min: 0,
                            max: maxMs,
                            value: totalDur.inMilliseconds > 0 ? posMs : 0,
                            onChanged: totalDur.inMilliseconds > 0
                                ? (v) => onSeek(Duration(milliseconds: v.round()))
                                : null,
                          ),
                        ),
                      ),
                      Text(
                        _formatDuration(totalDur),
                        style: TextStyle(
                          color: fgColor,
                          fontSize: 11,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: onToggleMute,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            (isMuted || volume == 0)
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            size: 16,
                            color: fgColor,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 56,
                        child: SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 2.5,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 5,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 10,
                            ),
                            activeTrackColor: fgColor,
                            inactiveTrackColor: trackBg,
                            thumbColor: fgColor,
                          ),
                          child: Slider(
                            min: 0,
                            max: 1,
                            value: isMuted ? 0 : volume,
                            onChanged: onChangeVolume,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class MockNavFooterRow extends StatelessWidget {
  final bool canGoPrevious;
  final bool isLastQuestion;
  final Color finishColor;
  final bool isDark;
  final VoidCallback onPrevious;
  final VoidCallback onSkip;
  final VoidCallback onNextOrFinish;

  const MockNavFooterRow({
    super.key,
    required this.canGoPrevious,
    required this.isLastQuestion,
    required this.finishColor,
    required this.isDark,
    required this.onPrevious,
    required this.onSkip,
    required this.onNextOrFinish,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final disabledBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final borderColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF334155);
    final disabledText =
        isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8);

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: canGoPrevious ? onPrevious : null,
            style: OutlinedButton.styleFrom(
              backgroundColor: canGoPrevious ? cardBg : disabledBg,
              foregroundColor: canGoPrevious ? textColor : disabledText,
              side: BorderSide(color: borderColor),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.chevron_left_rounded, size: 20),
            label: const Text(
              'Previous',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: onSkip,
            style: OutlinedButton.styleFrom(
              backgroundColor:
                  isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
              foregroundColor: isDark ? Colors.white : const Color(0xFF1E293B),
              side: BorderSide(color: borderColor),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Skip',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton(
            onPressed: onNextOrFinish,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: isLastQuestion ? finishColor : cardBg,
              foregroundColor: isLastQuestion ? Colors.white : textColor,
              side: BorderSide(
                color: isLastQuestion ? finishColor : borderColor,
              ),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isLastQuestion ? 'Finish' : 'Next',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class MockResultSummaryView extends StatelessWidget {
  final String setTitle;
  final int correctCount;
  final int wrongCount;
  final int skippedCount;
  final int totalQuestions;
  final int scorePercent;
  final Color accentColor;
  final bool isDark;
  final String? backSectionLabel;
  final ValueChanged<MockTestReviewFilter> onOpenReview;
  final VoidCallback onRetake;
  final VoidCallback onNextTest;
  final VoidCallback? onBackSection;

  const MockResultSummaryView({
    super.key,
    required this.setTitle,
    required this.correctCount,
    required this.wrongCount,
    required this.skippedCount,
    required this.totalQuestions,
    required this.scorePercent,
    required this.accentColor,
    required this.isDark,
    this.backSectionLabel,
    required this.onOpenReview,
    required this.onRetake,
    required this.onNextTest,
    this.onBackSection,
  });

  @override
  Widget build(BuildContext context) {
    final isPassed = scorePercent >= 60;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 48),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isPassed
                  ? accentColor.withValues(alpha: isDark ? 0.16 : 0.08)
                  : cardBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isPassed
                    ? accentColor.withValues(alpha: 0.4)
                    : borderColor,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isPassed
                        ? accentColor
                        : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                  ),
                  child: Icon(
                    isPassed ? Icons.emoji_events_rounded : Icons.workspace_premium_rounded,
                    size: 32,
                    color: isPassed ? Colors.white : mutedColor,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$setTitle Completed',
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isPassed ? 'Congratulations!' : 'Result Summary',
                  style: TextStyle(
                    color: isPassed ? accentColor : titleColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (!isPassed) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Score 60% or above to pass',
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$scorePercent%',
                      style: TextStyle(
                        color: isPassed ? accentColor : titleColor,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '($correctCount / $totalQuestions)',
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ResultStatButton(
                  count: correctCount,
                  label: 'Correct',
                  icon: Icons.check_circle_rounded,
                  bg: const Color(0xFF10B981).withValues(alpha: 0.12),
                  border: const Color(0xFF10B981).withValues(alpha: 0.35),
                  fg: const Color(0xFF047857),
                  onTap: () => onOpenReview(MockTestReviewFilter.correct),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ResultStatButton(
                  count: wrongCount,
                  label: 'Wrong',
                  icon: Icons.cancel_rounded,
                  bg: const Color(0xFFF43F5E).withValues(alpha: 0.12),
                  border: const Color(0xFFF43F5E).withValues(alpha: 0.35),
                  fg: const Color(0xFFBE123C),
                  onTap: () => onOpenReview(MockTestReviewFilter.wrong),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ResultStatButton(
                  count: skippedCount,
                  label: 'Skipped',
                  icon: Icons.help_rounded,
                  bg: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                  border: borderColor,
                  fg: mutedColor,
                  onTap: () => onOpenReview(MockTestReviewFilter.skipped),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => onOpenReview(MockTestReviewFilter.all),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Test Review',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onRetake,
              style: OutlinedButton.styleFrom(
                backgroundColor: cardBg,
                foregroundColor: titleColor,
                side: BorderSide(color: borderColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: const Text(
                'Retake test',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onNextTest,
              style: OutlinedButton.styleFrom(
                backgroundColor: cardBg,
                foregroundColor: titleColor,
                side: BorderSide(color: borderColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Next test',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ),
          ),
          if (onBackSection != null && backSectionLabel != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onBackSection,
                style: OutlinedButton.styleFrom(
                  backgroundColor: cardBg,
                  foregroundColor: titleColor,
                  side: BorderSide(color: borderColor),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.home_outlined, size: 19),
                label: Text(
                  backSectionLabel!,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultStatButton extends StatelessWidget {
  final int count;
  final String label;
  final IconData icon;
  final Color bg;
  final Color border;
  final Color fg;
  final VoidCallback onTap;

  const _ResultStatButton({
    required this.count,
    required this.label,
    required this.icon,
    required this.bg,
    required this.border,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Text(
                '$count',
                style: TextStyle(
                  color: fg,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 13, color: fg),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MockReviewHeaderCard extends StatelessWidget {
  final String subtitle;
  final int correctCount;
  final int totalQuestions;
  final int scorePercent;
  final Color accentColor;
  final bool isDark;

  const MockReviewHeaderCard({
    super.key,
    required this.subtitle,
    required this.correctCount,
    required this.totalQuestions,
    required this.scorePercent,
    required this.accentColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Test Review',
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            ),
            child: Text(
              'Score: $correctCount/$totalQuestions ($scorePercent%)',
              style: TextStyle(
                color: accentColor,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
