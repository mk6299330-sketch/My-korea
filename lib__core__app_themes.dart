import 'package:flutter/material.dart';

class AppThemeConfig {
  final String id;
  final String title;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentSolidColor;
  final Color iconColor;
  final Color arrowColor;
  final Color darkAccent;
  final Color lightAccent;
  final Color appBgColor;
  final bool isDark;
  final bool isLightHeader;
  final bool isSystem;

  const AppThemeConfig({
    required this.id,
    required this.title,
    required this.icon,
    required this.gradientColors,
    required this.accentSolidColor,
    required this.iconColor,
    required this.arrowColor,
    required this.darkAccent,
    required this.lightAccent,
    required this.appBgColor,
    this.isDark = false,
    this.isLightHeader = false,
    this.isSystem = false,
  });

  LinearGradient get headerGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradientColors,
      );
}

const Color kLightAppBg = Color(0xFFFAF6EE);
const Color kDarkAppBg = Color(0xFF0F172A);
const Color kDarkCardBg = Color(0xFF1E293B);

const List<AppThemeConfig> kAppThemes = [
  AppThemeConfig(
    id: 'system',
    title: 'System Theme',
    icon: Icons.brightness_6_rounded,
    gradientColors: [Color(0xFF64748B), Color(0xFF475569), Color(0xFF334155)],
    accentSolidColor: Color(0xFF475569),
    iconColor: Color(0xFF334155),
    arrowColor: Color(0xFF94A3B8),
    darkAccent: Color(0xFF1E293B),
    lightAccent: Color(0xFFE2E8F0),
    appBgColor: kLightAppBg,
    isSystem: true,
  ),
  AppThemeConfig(
    id: 'app_default',
    title: 'App Default',
    icon: Icons.auto_awesome_rounded,
    gradientColors: [Color(0xFF2DD4BF), Color(0xFF14B8A6), Color(0xFF0D9488)],
    accentSolidColor: Color(0xFF0D9488),
    iconColor: Color(0xFF0D9488),
    arrowColor: Color(0xFF115E59),
    darkAccent: Color(0xFF0F766E),
    lightAccent: Color(0xFFCCFBF1),
    appBgColor: kLightAppBg,
  ),
  AppThemeConfig(
    id: 'light',
    title: 'Light',
    icon: Icons.wb_sunny_rounded,
    gradientColors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1), Color(0xFF94A3B8)],
    accentSolidColor: Color(0xFFCBD5E1),
    iconColor: Color(0xFFD97706),
    arrowColor: Color(0xFF334155),
    darkAccent: Color(0xFF475569),
    lightAccent: Color(0xFFF8FAFC),
    appBgColor: kLightAppBg,
    isLightHeader: true,
  ),
  AppThemeConfig(
    id: 'dark',
    title: 'Dark',
    icon: Icons.nights_stay_rounded,
    gradientColors: [Color(0xFF4A5D78), Color(0xFF36475D), Color(0xFF27374D)],
    accentSolidColor: Color(0xFF36475D),
    iconColor: Color(0xFF60A5FA),
    arrowColor: Color(0xFF94A3B8),
    darkAccent: Color(0xFF0F172A),
    lightAccent: Color(0xFFBAE6FD),
    appBgColor: kDarkAppBg,
    isDark: true,
  ),
  AppThemeConfig(
    id: 'teal_breeze',
    title: 'Teal Breeze',
    icon: Icons.menu_book_rounded,
    gradientColors: [Color(0xFF2DD4BF), Color(0xFF14B8A6), Color(0xFF0D9488)],
    accentSolidColor: Color(0xFF0D9488),
    iconColor: Color(0xFF0D9488),
    arrowColor: Color(0xFF115E59),
    darkAccent: Color(0xFF0F766E),
    lightAccent: Color(0xFFCCFBF1),
    appBgColor: kLightAppBg,
  ),
  AppThemeConfig(
    id: 'ocean_blue',
    title: 'Ocean Blue',
    icon: Icons.auto_stories_rounded,
    gradientColors: [Color(0xFF72B4FA), Color(0xFF5BA4F8), Color(0xFF3B82F6)],
    accentSolidColor: Color(0xFF3B82F6),
    iconColor: Color(0xFF2563EB),
    arrowColor: Color(0xFF1D4ED8),
    darkAccent: Color(0xFF1D4ED8),
    lightAccent: Color(0xFFDBEAFE),
    appBgColor: kLightAppBg,
  ),
  AppThemeConfig(
    id: 'warm_orange',
    title: 'Warm Orange',
    icon: Icons.local_library_rounded,
    gradientColors: [Color(0xFFFFBA69), Color(0xFFFFA347), Color(0xFFF2843A)],
    accentSolidColor: Color(0xFFF2843A),
    iconColor: Color(0xFFEA580C),
    arrowColor: Color(0xFF9A3412),
    darkAccent: Color(0xFF9A3412),
    lightAccent: Color(0xFFFFEDD5),
    appBgColor: kLightAppBg,
  ),
  AppThemeConfig(
    id: 'royal_purple',
    title: 'Royal Purple',
    icon: Icons.headphones_rounded,
    gradientColors: [Color(0xFFB782F8), Color(0xFF9F60F3), Color(0xFF8039E8)],
    accentSolidColor: Color(0xFF8039E8),
    iconColor: Color(0xFF7E22CE),
    arrowColor: Color(0xFF581C87),
    darkAccent: Color(0xFF581C87),
    lightAccent: Color(0xFFF3E8FF),
    appBgColor: kLightAppBg,
  ),
  AppThemeConfig(
    id: 'coral_pink',
    title: 'Coral Pink',
    icon: Icons.auto_awesome_motion_rounded,
    gradientColors: [Color(0xFFFF7F96), Color(0xFFF85F80), Color(0xFFEA4269)],
    accentSolidColor: Color(0xFFEA4269),
    iconColor: Color(0xFFE11D48),
    arrowColor: Color(0xFF9F1239),
    darkAccent: Color(0xFF9F1239),
    lightAccent: Color(0xFFFFE4E6),
    appBgColor: kLightAppBg,
  ),
  AppThemeConfig(
    id: 'deep_indigo',
    title: 'Deep Indigo',
    icon: Icons.school_rounded,
    gradientColors: [Color(0xFF818CF8), Color(0xFF6366F1), Color(0xFF4F46E5)],
    accentSolidColor: Color(0xFF4F46E5),
    iconColor: Color(0xFF4338CA),
    arrowColor: Color(0xFF312E81),
    darkAccent: Color(0xFF312E81),
    lightAccent: Color(0xFFE0E7FF),
    appBgColor: kLightAppBg,
  ),
];

AppThemeConfig resolveActiveTheme(String themeId, Brightness platformBrightness) {
  final raw = kAppThemes.firstWhere(
    (t) => t.id == themeId,
    orElse: () => kAppThemes.last, // deep_indigo default
  );

  if (raw.isSystem) {
    final sysDark = platformBrightness == Brightness.dark;
    return AppThemeConfig(
      id: raw.id,
      title: raw.title,
      icon: raw.icon,
      gradientColors: sysDark
          ? const [Color(0xFF4A5D78), Color(0xFF36475D), Color(0xFF27374D)]
          : const [Color(0xFF64748B), Color(0xFF475569), Color(0xFF334155)],
      accentSolidColor: sysDark ? const Color(0xFF36475D) : const Color(0xFF475569),
      iconColor: sysDark ? const Color(0xFF38BDF8) : const Color(0xFF334155),
      arrowColor: sysDark ? const Color(0xFF60A5FA) : const Color(0xFF94A3B8),
      darkAccent: sysDark ? const Color(0xFF0F172A) : const Color(0xFF1E293B),
      lightAccent: const Color(0xFFE2E8F0),
      appBgColor: sysDark ? kDarkAppBg : kLightAppBg,
      isDark: sysDark,
      isSystem: true,
    );
  }
  return raw;
}
