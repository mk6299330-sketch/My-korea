import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../models/practice_models.dart';
import '../services/practice_progress_service.dart';
import 'app_icon_image.dart';

String formatStudyDuration(int totalSeconds) {
  final safe = totalSeconds < 1 ? 1 : totalSeconds;
  final mins = safe ~/ 60;
  final secs = safe % 60;
  if (mins == 0) return '${secs}s';
  return '${mins}m ${secs}s';
}

class WordMediaPreview extends StatelessWidget {
  final PracticeWordItem word;
  final double size;
  final bool hideWhenMissing;
  final Color fallbackColor;

  const WordMediaPreview({
    super.key,
    required this.word,
    this.size = 112,
    this.hideWhenMissing = false,
    this.fallbackColor = const Color(0xFF4F46E5),
  });

  @override
  Widget build(BuildContext context) {
    if (!word.hasVisualMedia) {
      if (hideWhenMissing) return const SizedBox.shrink();
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fallbackColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: fallbackColor.withValues(alpha: 0.18)),
        ),
        padding: const EdgeInsets.all(8),
        child: Center(
          child: Text(
            word.korean,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fallbackColor,
              fontSize: size * 0.2,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: AppIconImage(
        localAsset: word.localAsset,
        remoteUrl: word.imageUrl,
        fallbackIcon: Icons.image_rounded,
        fallbackColor: fallbackColor,
        size: size,
      ),
    );
  }
}

Future<void> showLockedChapterDialog(
  BuildContext context,
  AppThemeConfig theme, {
  required int targetChapter,
  required int requiredChapter,
}) {
  final isDark = theme.isDark;
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: isDark ? kDarkCardBg : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.lock_rounded, color: Color(0xFFD97706), size: 28),
        ),
        title: Text(
          'Chapter $targetChapter Locked',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Please complete your previous study and pass its test first.\n\nUnlock Chapter $targetChapter by passing Chapter $requiredChapter with at least ${PracticeProgressService.kPassPercentage}%.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accentSolidColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text(
                'OK, Got It',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      );
    },
  );
}

Future<void> showCourseCompletedDialog(BuildContext context, AppThemeConfig theme) {
  final isDark = theme.isDark;
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: isDark ? kDarkCardBg : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFF59E0B), size: 36),
        title: Text(
          'All 60 Chapters Completed!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          'You have reached the final chapter (Chapter 60). Feel free to review any chapter anytime!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            fontSize: 13.5,
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accentSolidColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Awesome!'),
            ),
          ),
        ],
      );
    },
  );
}

class PracticeStudyCompleteCard extends StatelessWidget {
  final AppThemeConfig theme;
  final int chapter;
  final String metricLabel;
  final int metricCount;
  final int durationSeconds;
  final VoidCallback onStudyAgain;
  final VoidCallback onStartTest;

  const PracticeStudyCompleteCard({
    super.key,
    required this.theme,
    required this.chapter,
    required this.metricLabel,
    required this.metricCount,
    required this.durationSeconds,
    required this.onStudyAgain,
    required this.onStartTest,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final cardBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final borderCol = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: borderCol),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: theme.headerGradient,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_outline_rounded,
                  size: 32,
                  color: theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Chapter $chapter study complete.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleCol,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                chapter < 60
                    ? 'You have completed studying chapter $chapter.\nPass the test to unlock chapter ${chapter + 1}.'
                    : 'You have completed studying chapter $chapter.\nPass the test to complete your final chapter.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: subCol,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: borderCol),
                  ),
                ),
                child: Column(
                  children: [
                    _MetricRow(label: metricLabel, value: '$metricCount', textColor: titleCol, mutedColor: subCol),
                    Divider(height: 1, color: borderCol),
                    _MetricRow(
                      label: 'Study time',
                      value: formatStudyDuration(durationSeconds),
                      textColor: titleCol,
                      mutedColor: subCol,
                    ),
                    Divider(height: 1, color: borderCol),
                    _MetricRow(
                      label: 'Test Passing Score',
                      value: '${PracticeProgressService.kPassPercentage}%',
                      textColor: const Color(0xFF10B981),
                      mutedColor: subCol,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onStudyAgain,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        side: BorderSide(color: borderCol),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: Icon(Icons.rotate_left_rounded, size: 18, color: titleCol),
                      label: Text(
                        'Study again',
                        style: TextStyle(color: titleCol, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: theme.headerGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onStartTest,
                          borderRadius: BorderRadius.circular(14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.fact_check_rounded,
                                size: 18,
                                color: theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Test',
                                style: TextStyle(
                                  color: theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ],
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
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  final Color mutedColor;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.textColor,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: mutedColor, fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          Text(
            value,
            style: TextStyle(color: textColor, fontSize: 14.5, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class PracticeResultSummaryCard extends StatelessWidget {
  final AppThemeConfig theme;
  final int chapter;
  final String koreanTitle;
  final String englishTitle;
  final bool showEnglishTitle;
  final String studyCountLabel;
  final int wordsStudied;
  final int studyDurationSeconds;
  final int totalCompletedChapters;
  final int score;
  final int total;
  final int percentage;
  final bool passed;
  final String motivationalMessage;
  final String retryLabel;
  final VoidCallback onHome;
  final VoidCallback onNextChapter;
  final VoidCallback onRetry;
  final VoidCallback? onStudyAgain;

  const PracticeResultSummaryCard({
    super.key,
    required this.theme,
    required this.chapter,
    required this.koreanTitle,
    required this.englishTitle,
    required this.showEnglishTitle,
    this.studyCountLabel = 'Words Studied',
    required this.wordsStudied,
    required this.studyDurationSeconds,
    required this.totalCompletedChapters,
    required this.score,
    required this.total,
    required this.percentage,
    required this.passed,
    required this.motivationalMessage,
    this.retryLabel = 'Try Again',
    required this.onHome,
    required this.onNextChapter,
    required this.onRetry,
    this.onStudyAgain,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final cardBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final innerBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final tileBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final borderCol = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleCol = isDark ? Colors.white : const Color(0xFF0F172A);
    final subCol = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: borderCol),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    gradient: passed
                        ? theme.headerGradient
                        : const LinearGradient(
                            colors: [Color(0xFFFBBF24), Color(0xFFF97316)],
                          ),
                    shape: BoxShape.circle,
                    border: Border.all(color: cardBg, width: 4),
                  ),
                  child: Icon(
                    passed ? Icons.emoji_events_rounded : Icons.sentiment_satisfied_alt_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  passed ? 'Congratulations!' : 'Good Try!',
                  style: TextStyle(
                    color: titleCol,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  passed
                      ? 'You have successfully completed studying and testing Chapter $chapter.'
                      : 'You completed Chapter $chapter and gave the quiz a great effort!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: theme.accentSolidColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: passed
                        ? (chapter == 60
                            ? const Color(0xFFFEF3C7)
                            : const Color(0xFFD1FAE5))
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        passed
                            ? (chapter == 60 ? Icons.auto_awesome_rounded : Icons.lock_open_rounded)
                            : Icons.track_changes_rounded,
                        size: 15,
                        color: passed
                            ? (chapter == 60
                                ? const Color(0xFFB45309)
                                : const Color(0xFF047857))
                            : const Color(0xFFB45309),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        passed
                            ? (chapter == 60
                                ? 'All 60 Chapters Completed!'
                                : 'Chapter ${chapter + 1} Unlocked!')
                            : 'Score: $percentage% · ${PracticeProgressService.kPassPercentage}% needed to unlock ${chapter < 60 ? "Chapter ${chapter + 1}" : "completion"}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: passed
                              ? (chapter == 60
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF047857))
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: passed
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.1)
                        : const Color(0xFF0EA5E9).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: passed
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                          : const Color(0xFF0EA5E9).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: passed ? const Color(0xFFF59E0B) : const Color(0xFF0EA5E9),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          passed
                              ? motivationalMessage
                              : 'You scored $score/$total ($percentage%). Review this chapter again—you are just one step away from unlocking the next chapter!',
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF334155),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: innerBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Chapter $chapter',
                            style: TextStyle(
                              color: titleCol,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              showEnglishTitle && englishTitle.isNotEmpty
                                  ? '$koreanTitle ($englishTitle)'
                                  : koreanTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: subCol,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: borderCol),
                      const SizedBox(height: 8),
                      Text(
                        'STUDY SUMMARY',
                        style: TextStyle(
                          color: subCol,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              bg: tileBg,
                              borderCol: borderCol,
                              icon: Icons.menu_book_rounded,
                              iconColor: const Color(0xFF6366F1),
                              value: '$wordsStudied',
                              label: studyCountLabel,
                              titleCol: titleCol,
                              subCol: subCol,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatTile(
                              bg: tileBg,
                              borderCol: borderCol,
                              icon: Icons.schedule_rounded,
                              iconColor: const Color(0xFFF59E0B),
                              value: formatStudyDuration(studyDurationSeconds),
                              label: 'Study Time',
                              titleCol: titleCol,
                              subCol: subCol,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatTile(
                              bg: tileBg,
                              borderCol: borderCol,
                              icon: Icons.check_circle_rounded,
                              iconColor: const Color(0xFF10B981),
                              value: '$totalCompletedChapters/60',
                              label: 'Completed',
                              titleCol: titleCol,
                              subCol: subCol,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'TEST SUMMARY',
                        style: TextStyle(
                          color: subCol,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              bg: tileBg,
                              borderCol: borderCol,
                              icon: Icons.fact_check_rounded,
                              iconColor: theme.accentSolidColor,
                              value: '$score/$total',
                              label: 'Score',
                              titleCol: titleCol,
                              subCol: subCol,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatTile(
                              bg: tileBg,
                              borderCol: borderCol,
                              icon: Icons.percent_rounded,
                              iconColor: passed ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                              value: '$percentage%',
                              label: 'Accuracy',
                              titleCol: titleCol,
                              subCol: subCol,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatTile(
                              bg: tileBg,
                              borderCol: borderCol,
                              icon: Icons.verified_rounded,
                              iconColor: const Color(0xFF10B981),
                              value: '${PracticeProgressService.kPassPercentage}%',
                              label: 'Pass Mark',
                              titleCol: titleCol,
                              subCol: subCol,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onHome,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          side: BorderSide(color: borderCol),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: Icon(Icons.home_rounded, size: 18, color: titleCol),
                        label: Text(
                          'Home',
                          style: TextStyle(color: titleCol, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (passed)
                      Expanded(
                        flex: 2,
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: theme.headerGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: onNextChapter,
                              borderRadius: BorderRadius.circular(14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    chapter < 60 ? 'Next Chapter' : 'Review Ch. 60',
                                    style: TextStyle(
                                      color: theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    else ...[
                      if (onStudyAgain != null) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onStudyAgain,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              side: BorderSide(color: borderCol),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: Icon(Icons.book_rounded, size: 16, color: titleCol),
                            label: Text(
                              'Study',
                              style: TextStyle(color: titleCol, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onRetry,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            backgroundColor: const Color(0xFFF59E0B),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: Text(
                            retryLabel,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final Color bg;
  final Color borderCol;
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final Color titleCol;
  final Color subCol;

  const _StatTile({
    required this.bg,
    required this.borderCol,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.titleCol,
    required this.subCol,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: titleCol,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: subCol,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
