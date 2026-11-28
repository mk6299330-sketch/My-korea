import 'package:flutter/material.dart';
import '../core/app_routes.dart';
import '../core/app_themes.dart';

class GlobalMenuOverlay extends StatelessWidget {
  final AppThemeConfig theme;
  final ValueChanged<AppScreen> onSelectScreen;
  final VoidCallback onClose;

  const GlobalMenuOverlay({
    super.key,
    required this.theme,
    required this.onSelectScreen,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final headerTextColor = theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white;
    final bodyBg = theme.isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = theme.isDark ? kDarkCardBg : Colors.white;
    final titleColor = theme.isDark ? Colors.white : const Color(0xFF1E293B);

    final items = [
      (Icons.settings_rounded, 'Settings', AppScreen.settings),
      (Icons.palette_rounded, 'Themes', AppScreen.themes),
      (Icons.language_rounded, 'Language', AppScreen.language),
      (Icons.notifications_rounded, 'Notifications', AppScreen.notifications),
      (Icons.info_outline_rounded, 'About My Korea', AppScreen.about),
    ];

    return Container(
      color: bodyBg,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(gradient: theme.headerGradient),
            padding: EdgeInsets.only(
              top: topInset + 12,
              left: 20,
              right: 20,
              bottom: 36,
            ),
            child: Row(
              children: [
                const SizedBox(width: 36),
                Expanded(
                  child: Text(
                    'Menu',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: headerTextColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                InkWell(
                  onTap: onClose,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: theme.isLightHeader
                          ? Colors.black.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded, color: headerTextColor, size: 20),
                  ),
                ),
              ],
            ),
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
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Material(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () => onSelectScreen(item.$3),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: theme.isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: theme.lightAccent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(item.$1, color: theme.iconColor, size: 21),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  item.$2,
                                  style: TextStyle(
                                    color: titleColor,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: theme.isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
