import 'package:flutter/material.dart';
import '../core/app_themes.dart';
import '../services/settings_service.dart';
import '../widgets/themed_header.dart';

class AnimationSettingsScreen extends StatefulWidget {
  final AppThemeConfig theme;
  final SettingsService settingsService;
  final VoidCallback onBack;
  final VoidCallback onHome;

  const AnimationSettingsScreen({
    super.key,
    required this.theme,
    required this.settingsService,
    required this.onBack,
    required this.onHome,
  });

  @override
  State<AnimationSettingsScreen> createState() => _AnimationSettingsScreenState();
}

class _AnimationSettingsScreenState extends State<AnimationSettingsScreen> {
  bool _isScrollWindowOpen = false;
  bool _isScreensWindowOpen = false;

  static const List<(String, int, String)> _scrollPresets = [
    ('anim-1', 1, 'Spring Scale & Pop'),
    ('anim-2', 2, 'Elastic Bounce & 3D Tilt Flip'),
    ('anim-3', 3, 'Smooth Fade & Slide Up Cascade'),
    ('anim-4', 4, 'Magnetic Ripple & Zoom Pulse'),
    ('anim-5', 5, 'Liquid Wave & Floating Glow'),
    ('anim-6', 6, 'Neon Cyber Snap & Elastic Overshoot'),
  ];

  static const List<(String, int, String)> _screenPresets = [
    ('screen-anim-1', 1, 'Staggered Smooth Reveal & Micro-Lift'),
    ('screen-anim-2', 2, 'Hero Cover Soft Parallax & Breathing Ring'),
    ('screen-anim-3', 3, 'Interactive Card Micro-Spring'),
    ('screen-anim-4', 4, 'Live Counter & Animated Progress Fill'),
    ('screen-anim-5', 5, 'Soft Shimmer & Specular Light Sweep'),
    ('screen-anim-6', 6, 'Combined Reveal + Micro-Spring + Counter'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;
    final cardBg = isDark ? kDarkCardBg : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);

    return AnimatedBuilder(
      animation: widget.settingsService,
      builder: (context, _) {
        final s = widget.settingsService.state;

        return Container(
          color: bodyBg,
          child: Column(
            children: [
              ThemedHeader(
                title: 'Animation',
                theme: widget.theme,
                onBack: widget.onBack,
                trailing: IconButton(
                  tooltip: 'Home',
                  onPressed: widget.onHome,
                  icon: Icon(
                    Icons.home_rounded,
                    color: widget.theme.isLightHeader ? const Color(0xFF1E293B) : Colors.white,
                  ),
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
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 90),
                      children: [
                        // Default Preset Card
                        _AnimToggleCard(
                          title: 'Default Animation Mode',
                          subtitle: 'Balanced native smooth transitions & feedback',
                          icon: Icons.auto_awesome_rounded,
                          enabled: s.isDefaultAnimation,
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onToggle: () => widget.settingsService.setDefaultAnimation(!s.isDefaultAnimation),
                        ),
                        const SizedBox(height: 16),

                        _sectionLabel('Navigation', mutedColor),
                        _AnimToggleCard(
                          title: 'Center Out, Expand & Center In',
                          subtitle: 'Smooth center scale transition from Home grid',
                          icon: Icons.open_in_full_rounded,
                          enabled: s.isCenterExpandAnimEnabled,
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onToggle: () => widget.settingsService
                              .setCenterExpandAnimEnabled(!s.isCenterExpandAnimEnabled),
                        ),
                        const SizedBox(height: 10),
                        _AnimToggleCard(
                          title: 'Settings Sub-Screen Transition',
                          subtitle: 'Animate opening & closing nested settings pages',
                          icon: Icons.layers_rounded,
                          enabled: s.isSettingsSubScreenAnimEnabled,
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onToggle: () => widget.settingsService
                              .setSettingsSubScreenAnimEnabled(!s.isSettingsSubScreenAnimEnabled),
                        ),
                        const SizedBox(height: 16),

                        _sectionLabel('Scroll Animation', mutedColor),
                        _ExpandablePresetCard(
                          title: 'Scroll Animation',
                          subtitle: s.isScrollAnimationEnabled
                              ? '${s.selectedScrollAnimationIds.length} style(s) active'
                              : 'Choose scroll entrance styles (1–6)',
                          icon: Icons.animation_rounded,
                          isOpen: _isScrollWindowOpen,
                          onToggleOpen: () {
                            setState(() {
                              _isScrollWindowOpen = !_isScrollWindowOpen;
                              if (_isScrollWindowOpen) _isScreensWindowOpen = false;
                            });
                          },
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          presets: _scrollPresets,
                          activeIds: s.isScrollAnimationEnabled ? s.selectedScrollAnimationIds : const [],
                          onTogglePreset: (id) {
                            final cur = List<String>.from(
                              s.isScrollAnimationEnabled ? s.selectedScrollAnimationIds : const [],
                            );
                            if (cur.contains(id)) {
                              cur.remove(id);
                            } else {
                              cur.add(id);
                            }
                            widget.settingsService.setScrollAnimationIds(cur);
                          },
                        ),
                        const SizedBox(height: 16),

                        _sectionLabel('Pull & Overscroll Effects', mutedColor),
                        _AnimToggleCard(
                          title: 'Same Scroll Over / Scroll Pull',
                          icon: Icons.swipe_vertical_rounded,
                          enabled: s.isAllScreensScrollPullEnabled,
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onToggle: () => widget.settingsService
                              .setScrollPullEnabled(!s.isAllScreensScrollPullEnabled),
                        ),
                        const SizedBox(height: 10),
                        _AnimToggleCard(
                          title: 'Fast Return Animation',
                          icon: Icons.speed_rounded,
                          enabled: s.isAllScreensFastReturnEnabled,
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onToggle: () => widget.settingsService
                              .setFastReturnEnabled(!s.isAllScreensFastReturnEnabled),
                        ),
                        const SizedBox(height: 16),

                        _sectionLabel('Buttons & UI Controls', mutedColor),
                        _AnimToggleCard(
                          title: 'Button Press & Bounce Animation',
                          icon: Icons.touch_app_rounded,
                          enabled: s.isAllScreensBounceEnabled,
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onToggle: () => widget.settingsService
                              .setBounceEnabled(!s.isAllScreensBounceEnabled),
                        ),
                        const SizedBox(height: 10),
                        _AnimToggleCard(
                          title: 'Bottom Bar Hide & Return Animation',
                          subtitle: 'Automatically hide bottom bar on scroll down',
                          icon: Icons.view_agenda_rounded,
                          enabled: s.isAllScreensBottomBarAnimEnabled,
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onToggle: () => widget.settingsService
                              .setBottomBarAnimEnabled(!s.isAllScreensBottomBarAnimEnabled),
                        ),
                        const SizedBox(height: 16),

                        _sectionLabel('Screens Animation', mutedColor),
                        _ExpandablePresetCard(
                          title: 'Screens Animation',
                          subtitle: s.isScreensAnimationEnabled
                              ? '${s.selectedScreensAnimationIds.length} style(s) active'
                              : 'Select screen motion effects (1–6)',
                          icon: Icons.devices_rounded,
                          isOpen: _isScreensWindowOpen,
                          onToggleOpen: () {
                            setState(() {
                              _isScreensWindowOpen = !_isScreensWindowOpen;
                              if (_isScreensWindowOpen) _isScrollWindowOpen = false;
                            });
                          },
                          theme: widget.theme,
                          cardBg: cardBg,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          presets: _screenPresets,
                          activeIds: s.isScreensAnimationEnabled ? s.selectedScreensAnimationIds : const [],
                          onTogglePreset: (id) {
                            final cur = List<String>.from(
                              s.isScreensAnimationEnabled ? s.selectedScreensAnimationIds : const [],
                            );
                            if (cur.contains(id)) {
                              cur.remove(id);
                            } else {
                              cur.add(id);
                            }
                            widget.settingsService.setScreensAnimationIds(cur);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String text, Color mutedColor) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: mutedColor,
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _AnimToggleCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool enabled;
  final AppThemeConfig theme;
  final Color cardBg;
  final Color textColor;
  final Color mutedColor;
  final Color borderColor;
  final VoidCallback onToggle;

  const _AnimToggleCard({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.enabled,
    required this.theme,
    required this.cardBg,
    required this.textColor,
    required this.mutedColor,
    required this.borderColor,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.lightAccent,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: theme.iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Switch(
                value: enabled,
                activeThumbColor: theme.accentSolidColor,
                onChanged: (_) => onToggle(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandablePresetCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isOpen;
  final VoidCallback onToggleOpen;
  final AppThemeConfig theme;
  final Color cardBg;
  final Color textColor;
  final Color mutedColor;
  final Color borderColor;
  final List<(String, int, String)> presets;
  final List<String> activeIds;
  final ValueChanged<String> onTogglePreset;

  const _ExpandablePresetCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isOpen,
    required this.onToggleOpen,
    required this.theme,
    required this.cardBg,
    required this.textColor,
    required this.mutedColor,
    required this.borderColor,
    required this.presets,
    required this.activeIds,
    required this.onTogglePreset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggleOpen,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: theme.lightAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: theme.iconColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down_rounded, color: mutedColor),
                  ),
                ],
              ),
            ),
          ),
          if (isOpen) ...[
            Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                children: presets.map((item) {
                  final isOn = activeIds.contains(item.$1);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: theme.isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () => onTogglePreset(item.$1),
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: isOn
                                    ? theme.accentSolidColor
                                    : theme.lightAccent,
                                child: Text(
                                  '${item.$2}',
                                  style: TextStyle(
                                    color: isOn ? Colors.white : theme.iconColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.$3,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Switch(
                                value: isOn,
                                activeThumbColor: theme.accentSolidColor,
                                onChanged: (_) => onTogglePreset(item.$1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
