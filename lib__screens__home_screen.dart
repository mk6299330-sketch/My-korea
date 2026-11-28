import 'package:flutter/material.dart';
import '../core/app_routes.dart';
import '../core/app_themes.dart';
import '../services/settings_service.dart';
import '../widgets/app_icon_image.dart';

class HomeButtonSpec {
  final String id;
  final String title;
  final String koreanSubtitle;
  final AppScreen target;
  final int colSpan;
  final String? localAsset;
  final String? remoteUrl;
  final IconData fallbackIcon;
  final Color accentColor;

  const HomeButtonSpec({
    required this.id,
    required this.title,
    required this.koreanSubtitle,
    required this.target,
    required this.colSpan,
    this.localAsset,
    this.remoteUrl,
    required this.fallbackIcon,
    required this.accentColor,
  });
}

const String _kSupabaseIconsBase =
    "https://rvyclvcttmywjconzxeh.supabase.co/storage/v1/object/public/mk6299330@gmail.com's%20Org";

const List<HomeButtonSpec> kHomeButtons = [
  HomeButtonSpec(
    id: 'basic_korean',
    title: 'Hangul',
    koreanSubtitle: '한글',
    target: AppScreen.basicKorean,
    colSpan: 2,
    remoteUrl: '$_kSupabaseIconsBase/Icons/Home%20screen/1.webp',
    fallbackIcon: Icons.translate_rounded,
    accentColor: Color(0xFF1D4ED8),
  ),
  HomeButtonSpec(
    id: 'books_library',
    title: 'EPS Library',
    koreanSubtitle: '교재 도서관',
    target: AppScreen.booksLibraryHome,
    colSpan: 1,
    remoteUrl: '$_kSupabaseIconsBase/Icons/Home%20screen/2.webp',
    fallbackIcon: Icons.local_library_rounded,
    accentColor: Color(0xFF7E22CE),
  ),
  HomeButtonSpec(
    id: 'numbers',
    title: 'Numbers',
    koreanSubtitle: '숫자',
    target: AppScreen.numbers,
    colSpan: 1,
    localAsset: 'assets/images/numbers_sino_icon_1795767287253.webp',
    fallbackIcon: Icons.looks_one_rounded,
    accentColor: Color(0xFF0F766E),
  ),
  HomeButtonSpec(
    id: 'counters',
    title: 'Counters & Units',
    koreanSubtitle: '단위 명사',
    target: AppScreen.counters,
    colSpan: 2,
    localAsset: 'assets/images/numbers_counters_icon_1795767288550.webp',
    fallbackIcon: Icons.calculate_rounded,
    accentColor: Color(0xFFB45309),
  ),
  HomeButtonSpec(
    id: 'daily_phrases',
    title: 'Daily Phrases',
    koreanSubtitle: '생활 한국어 표현',
    target: AppScreen.dailyPhrases,
    colSpan: 2,
    remoteUrl: '$_kSupabaseIconsBase/Icons/Home%20screen/3.webp',
    fallbackIcon: Icons.chat_bubble_rounded,
    accentColor: Color(0xFFBE123C),
  ),
  HomeButtonSpec(
    id: 'vocabulary_practice',
    title: 'Practice',
    koreanSubtitle: '단어 연습',
    target: AppScreen.vocabularyPractice,
    colSpan: 1,
    remoteUrl: '$_kSupabaseIconsBase/Icons/Home%20screen/4.webp',
    fallbackIcon: Icons.extension_rounded,
    accentColor: Color(0xFFB45309),
  ),
  HomeButtonSpec(
    id: 'mock_test',
    title: 'Mock Test',
    koreanSubtitle: 'EPS-TOPIK 모의시험',
    target: AppScreen.mockTest,
    colSpan: 1,
    remoteUrl: '$_kSupabaseIconsBase/Icons/Home%20screen/5.webp',
    fallbackIcon: Icons.fact_check_rounded,
    accentColor: Color(0xFF0369A1),
  ),
  HomeButtonSpec(
    id: 'dictionary',
    title: 'Dictionary',
    koreanSubtitle: '한국어 사전',
    target: AppScreen.dictionary,
    colSpan: 2,
    remoteUrl: '$_kSupabaseIconsBase/Icons/Home%20screen/6.webp',
    fallbackIcon: Icons.menu_book_rounded,
    accentColor: Color(0xFF047857),
  ),
];

class HomeScreen extends StatelessWidget {
  final AppThemeConfig theme;
  final AppSettingsState settings;
  final ValueChanged<AppScreen> onNavigate;
  final VoidCallback onContinueStudy;

  const HomeScreen({
    super.key,
    required this.theme,
    required this.settings,
    required this.onNavigate,
    required this.onContinueStudy,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final bodyBg = theme.isDark ? kDarkAppBg : kLightAppBg;
    final headerTextColor = theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white;

    return Container(
      color: bodyBg,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Dynamic Themed Top Bar
            Container(
              decoration: BoxDecoration(gradient: theme.headerGradient),
              padding: EdgeInsets.only(
                top: topInset + 18,
                left: 16,
                right: 16,
                bottom: 38,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, Friend 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: headerTextColor,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Let's Learn Korean 🇰🇷",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: headerTextColor,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: theme.isLightHeader
                        ? Colors.black.withValues(alpha: 0.1)
                        : theme.darkAccent.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: onContinueStudy,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.isLightHeader
                                ? Colors.black.withValues(alpha: 0.15)
                                : Colors.white.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Resume Study',
                              style: TextStyle(
                                color: headerTextColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: headerTextColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Rounded Body Sheet overlapping header
            Transform.translate(
              offset: const Offset(0, -24),
              child: Container(
                decoration: BoxDecoration(
                  color: bodyBg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 110),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Column(
                      children: [
                        // Hero Profile Banner (2352 / 1040 aspect ratio)
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(22),
                              bottom: Radius.circular(14),
                            ),
                            border: Border.all(
                              color: theme.isDark
                                  ? const Color(0xFF334155)
                                  : Colors.white,
                              width: 4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 24,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(18),
                              bottom: Radius.circular(10),
                            ),
                            child: AspectRatio(
                              aspectRatio: 2352 / 1040,
                              child: Image.asset(
                                'assets/images/hero_profile.webp',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 3. Alternating [2+1], [1+2], [2+1], [1+2] Grid Rows
                        for (int i = 0; i < kHomeButtons.length; i += 2) ...[
                          _HomeGridRow(
                            left: kHomeButtons[i],
                            right: kHomeButtons[i + 1],
                            showSubtitles: settings.isSubtitlesEnabled,
                            isDark: theme.isDark,
                            onTap: onNavigate,
                          ),
                          if (i + 2 < kHomeButtons.length) const SizedBox(height: 10),
                        ],
                      ],
                    ),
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

class _HomeGridRow extends StatelessWidget {
  final HomeButtonSpec left;
  final HomeButtonSpec right;
  final bool showSubtitles;
  final bool isDark;
  final ValueChanged<AppScreen> onTap;

  const _HomeGridRow({
    required this.left,
    required this.right,
    required this.showSubtitles,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: left.colSpan,
            child: _HomeCard(
              spec: left,
              showSubtitles: showSubtitles,
              isDark: isDark,
              onTap: () => onTap(left.target),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: right.colSpan,
            child: _HomeCard(
              spec: right,
              showSubtitles: showSubtitles,
              isDark: isDark,
              onTap: () => onTap(right.target),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  final HomeButtonSpec spec;
  final bool showSubtitles;
  final bool isDark;
  final VoidCallback onTap;

  const _HomeCard({
    required this.spec,
    required this.showSubtitles,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSpanTwo = spec.colSpan == 2;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          padding: isSpanTwo
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 14)
              : const EdgeInsets.fromLTRB(10, 12, 10, 10),
          child: isSpanTwo
              ? Row(
                  children: [
                    AppIconImage(
                      localAsset: spec.localAsset,
                      remoteUrl: spec.remoteUrl,
                      fallbackIcon: spec.fallbackIcon,
                      fallbackColor: spec.accentColor,
                      size: 84,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            spec.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          if (showSubtitles) ...[
                            const SizedBox(height: 4),
                            Text(
                              spec.koreanSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                      localAsset: spec.localAsset,
                      remoteUrl: spec.remoteUrl,
                      fallbackIcon: spec.fallbackIcon,
                      fallbackColor: spec.accentColor,
                      size: 68,
                    ),
                    const SizedBox(height: 8),
                    Column(
                      children: [
                        Text(
                          spec.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        if (showSubtitles) ...[
                          const SizedBox(height: 2),
                          Text(
                            spec.koreanSubtitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
