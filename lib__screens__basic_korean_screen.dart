import 'package:flutter/material.dart';
import '../core/app_routes.dart';
import '../core/app_themes.dart';
import '../services/settings_service.dart';
import '../widgets/app_icon_image.dart';
import '../widgets/themed_header.dart';

class _BasicKoreanBtn {
  final String title;
  final String subtitle;
  final AppScreen screen;
  final String remoteUrl;
  final IconData fallbackIcon;
  final int colSpan;

  const _BasicKoreanBtn({
    required this.title,
    required this.subtitle,
    required this.screen,
    required this.remoteUrl,
    required this.fallbackIcon,
    required this.colSpan,
  });
}

const String _kBasicIconsBase =
    "https://rvyclvcttmywjconzxeh.supabase.co/storage/v1/object/public/mk6299330@gmail.com's%20Org/Icons/Basic%20korean";

const List<_BasicKoreanBtn> _kBasicKoreanButtons = [
  _BasicKoreanBtn(
    title: 'Hangeul Introduction',
    subtitle: '한글 소개',
    screen: AppScreen.basicHangul,
    remoteUrl: '$_kBasicIconsBase/1.webp',
    fallbackIcon: Icons.history_edu_rounded,
    colSpan: 2,
  ),
  _BasicKoreanBtn(
    title: 'Consonant',
    subtitle: '기본 자음',
    screen: AppScreen.basicConsonant,
    remoteUrl: '$_kBasicIconsBase/2.webp',
    fallbackIcon: Icons.abc_rounded,
    colSpan: 1,
  ),
  _BasicKoreanBtn(
    title: 'Vowel',
    subtitle: '기본 모음',
    screen: AppScreen.basicVowel,
    remoteUrl: '$_kBasicIconsBase/3.webp',
    fallbackIcon: Icons.record_voice_over_rounded,
    colSpan: 2,
  ),
  _BasicKoreanBtn(
    title: 'Double Consonant',
    subtitle: '쌍자음',
    screen: AppScreen.basicDoubleConsonant,
    remoteUrl: '$_kBasicIconsBase/4.webp',
    fallbackIcon: Icons.format_bold_rounded,
    colSpan: 1,
  ),
  _BasicKoreanBtn(
    title: 'Compound Vowels',
    subtitle: '이중 모음',
    screen: AppScreen.basicCompoundVowel,
    remoteUrl: '$_kBasicIconsBase/5.webp',
    fallbackIcon: Icons.merge_type_rounded,
    colSpan: 1,
  ),
  _BasicKoreanBtn(
    title: 'Syllable & Batchim',
    subtitle: '음절 및 받침',
    screen: AppScreen.basicSyllableBatchim,
    remoteUrl: '$_kBasicIconsBase/7.webp',
    fallbackIcon: Icons.grid_view_rounded,
    colSpan: 2,
  ),
];

class BasicKoreanScreen extends StatelessWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final ValueChanged<AppScreen> onNavigate;
  final VoidCallback onBack;

  const BasicKoreanScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onNavigate,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final bodyBg = theme.isDark ? kDarkAppBg : kLightAppBg;

    return Container(
      color: bodyBg,
      child: Column(
        children: [
          ThemedHeader(
            title: 'Hangul',
            theme: theme,
            onBack: onBack,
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
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 100),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: Column(
                        children: [
                          for (int i = 0; i < _kBasicKoreanButtons.length; i += 2) ...[
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: _kBasicKoreanButtons[i].colSpan,
                                    child: _BasicCard(
                                      btn: _kBasicKoreanButtons[i],
                                      theme: theme,
                                      showSubtitles: settings.isSubtitlesEnabled,
                                      onTap: () => onNavigate(_kBasicKoreanButtons[i].screen),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: _kBasicKoreanButtons[i + 1].colSpan,
                                    child: _BasicCard(
                                      btn: _kBasicKoreanButtons[i + 1],
                                      theme: theme,
                                      showSubtitles: settings.isSubtitlesEnabled,
                                      onTap: () => onNavigate(_kBasicKoreanButtons[i + 1].screen),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i + 2 < _kBasicKoreanButtons.length)
                              const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BasicCard extends StatelessWidget {
  final _BasicKoreanBtn btn;
  final AppThemeConfig theme;
  final bool showSubtitles;
  final VoidCallback onTap;

  const _BasicCard({
    required this.btn,
    required this.theme,
    required this.showSubtitles,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSpanTwo = btn.colSpan == 2;
    final cardBg = theme.isDark ? kDarkCardBg : Colors.white;
    final titleColor = theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final subtitleColor = theme.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          padding: isSpanTwo
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 14)
              : const EdgeInsets.fromLTRB(10, 12, 10, 10),
          child: isSpanTwo
              ? Row(
                  children: [
                    AppIconImage(
                      remoteUrl: btn.remoteUrl,
                      fallbackIcon: btn.fallbackIcon,
                      fallbackColor: theme.iconColor,
                      size: 80,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            btn.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (showSubtitles) ...[
                            const SizedBox(height: 4),
                            Text(
                              btn.subtitle,
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppIconImage(
                      remoteUrl: btn.remoteUrl,
                      fallbackIcon: btn.fallbackIcon,
                      fallbackColor: theme.iconColor,
                      size: 64,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      btn.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
