import 'package:flutter/material.dart';
import '../core/app_themes.dart';

class ThemedHeader extends StatelessWidget {
  final String title;
  final AppThemeConfig theme;
  final VoidCallback? onBack;
  final Widget? trailing;

  const ThemedHeader({
    super.key,
    required this.title,
    required this.theme,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white;
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(gradient: theme.headerGradient),
      padding: EdgeInsets.only(
        top: topPadding + 10,
        left: 16,
        right: 16,
        bottom: 34,
      ),
      child: Row(
        children: [
          if (onBack != null)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: theme.isLightHeader
                        ? Colors.black.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: textColor,
                    size: 20,
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 38),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (trailing != null) trailing! else const SizedBox(width: 38),
        ],
      ),
    );
  }
}
