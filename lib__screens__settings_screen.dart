import 'package:flutter/material.dart';
import '../core/app_routes.dart';
import '../core/app_themes.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';
import '../widgets/themed_header.dart';

class SettingsScreen extends StatefulWidget {
  final AppScreen screen;
  final AppThemeConfig theme;
  final SettingsService settingsService;
  final VoidCallback onBack;
  final ValueChanged<AppScreen> onOpenSubScreen;

  const SettingsScreen({
    super.key,
    required this.screen,
    required this.theme,
    required this.settingsService,
    required this.onBack,
    required this.onOpenSubScreen,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isVolumeExpanded = false;
  bool _confirmAboutReset = false;
  bool _aboutResetSuccess = false;
  String? _testBannerMsg;

  String get _headerTitle {
    switch (widget.screen) {
      case AppScreen.themes:
        return 'Themes';
      case AppScreen.language:
        return 'Language';
      case AppScreen.notifications:
        return 'Notifications';
      case AppScreen.about:
        return 'About My Korea';
      default:
        return 'Settings';
    }
  }

  void _triggerTestReminder() {
    setState(() {
      _testBannerMsg = "Time for today's 5-minute Korean vocabulary practice!";
    });
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _testBannerMsg = null);
      }
    });
  }

  void _showLegalModal(String title) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: const Text(
          'My Korea respects user privacy. All chapter PDF downloads, bookmarks, practice scores, and audio preferences are stored locally on your device. Audio playback uses native offline Korean synthesis.',
          style: TextStyle(height: 1.5, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final bodyBg = isDark ? kDarkAppBg : kLightAppBg;

    return AnimatedBuilder(
      animation: widget.settingsService,
      builder: (context, _) {
        final state = widget.settingsService.state;

        return Stack(
          children: [
            Container(
              color: bodyBg,
              child: Column(
                children: [
                  ThemedHeader(
                    title: _headerTitle,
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
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 90),
                          children: [
                            if (widget.screen == AppScreen.themes) ..._buildThemesView(state),
                            if (widget.screen == AppScreen.language) ..._buildLanguageView(state),
                            if (widget.screen == AppScreen.notifications)
                              ..._buildNotificationsView(state),
                            if (widget.screen == AppScreen.about) ..._buildAboutView(),
                            if (widget.screen == AppScreen.settings)
                              ..._buildMainSettings(context, state),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_testBannerMsg != null)
              Positioned(
                top: MediaQuery.of(context).padding.top + 14,
                left: 16,
                right: 16,
                child: Material(
                  color: const Color(0xFF0F172A),
                  elevation: 10,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFBBF24),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_active_rounded,
                            color: Color(0xFF0F172A),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _testBannerMsg!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _buildMainSettings(BuildContext context, AppSettingsState state) {
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedColor = widget.theme.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor =
        widget.theme.isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);

    return [
      // Expandable Volume & Audio Card
      Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _isVolumeExpanded = !_isVolumeExpanded),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: widget.theme.lightAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        state.isMuted || state.masterVolume == 0
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: widget.theme.iconColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Volume & Speaker Voice',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isVolumeExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: mutedColor),
                    ),
                  ],
                ),
              ),
            ),
            if (_isVolumeExpanded) ...[
              Divider(height: 1, color: borderColor),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: widget.theme.headerGradient,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                state.isMuted || state.masterVolume == 0
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                                color: widget.theme.isLightHeader
                                    ? const Color(0xFF1E293B)
                                    : Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Master Volume',
                                  style: TextStyle(
                                    color: widget.theme.isLightHeader
                                        ? const Color(0xFF1E293B)
                                        : Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  state.isMuted
                                      ? 'Muted'
                                      : '${(state.masterVolume * 100).round()}%',
                                  style: TextStyle(
                                    color: widget.theme.iconColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            min: 0.0,
                            max: 1.0,
                            divisions: 20,
                            activeColor: Colors.white,
                            inactiveColor: Colors.black26,
                            value: state.isMuted ? 0.0 : state.masterVolume,
                            onChanged: widget.settingsService.setMasterVolume,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Speaker Voice (Offline TTS)',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _SpeakerOptionCard(
                            label: 'Male Voice',
                            sublabel: '민준 (Minjun)',
                            selected: state.speakerVoice == 'male',
                            theme: widget.theme,
                            textColor: textColor,
                            mutedColor: mutedColor,
                            onTap: () async {
                              await widget.settingsService.setSpeakerVoice('male');
                              TtsService.instance.syncAudioPreferences(
                                volume: widget.settingsService.state.effectiveTtsVolume,
                                pitchMultiplier: widget.settingsService.state.effectiveVoicePitch,
                              );
                              await TtsService.instance.speak(
                                '안녕하세요! 한국어 공부를 환영합니다.',
                                speechSpeed: widget.settingsService.state.speechSpeed,
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SpeakerOptionCard(
                            label: 'Female Voice',
                            sublabel: '지영 (Jiyoung)',
                            selected: state.speakerVoice == 'female',
                            theme: widget.theme,
                            textColor: textColor,
                            mutedColor: mutedColor,
                            onTap: () async {
                              await widget.settingsService.setSpeakerVoice('female');
                              TtsService.instance.syncAudioPreferences(
                                volume: widget.settingsService.state.effectiveTtsVolume,
                                pitchMultiplier: widget.settingsService.state.effectiveVoicePitch,
                              );
                              await TtsService.instance.speak(
                                '안녕하세요! 한국어 공부를 환영합니다.',
                                speechSpeed: widget.settingsService.state.speechSpeed,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Speech Speed: ${state.speechSpeed.toStringAsFixed(2)}x',
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
                    ),
                    Slider(
                      min: 0.6,
                      max: 1.4,
                      divisions: 8,
                      activeColor: widget.theme.accentSolidColor,
                      value: state.speechSpeed.clamp(0.6, 1.4),
                      onChanged: widget.settingsService.setSpeechSpeed,
                    ),
                    Text(
                      'Voice Pitch: ${state.voicePitch.toStringAsFixed(2)}x',
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
                    ),
                    Slider(
                      min: 0.7,
                      max: 1.3,
                      divisions: 6,
                      activeColor: widget.theme.accentSolidColor,
                      value: state.voicePitch.clamp(0.7, 1.3),
                      onChanged: widget.settingsService.setVoicePitch,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),

      _SettingsCard(
        theme: widget.theme,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Study & Interface Preferences',
              style: TextStyle(color: textColor, fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Sound Effects', style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
              value: state.soundEffects,
              activeThumbColor: widget.theme.accentSolidColor,
              onChanged: widget.settingsService.setSoundEffects,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Korean Subtitles on Home Cards',
                style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
              ),
              value: state.isSubtitlesEnabled,
              activeThumbColor: widget.theme.accentSolidColor,
              onChanged: widget.settingsService.setSubtitlesEnabled,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Focus Mode (Step-by-Step Unlock)',
                style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Pass each chapter with 60%+ to unlock the next chapter.',
                style: TextStyle(color: mutedColor, fontSize: 12),
              ),
              value: state.focusModeEnabled,
              activeThumbColor: widget.theme.accentSolidColor,
              onChanged: widget.settingsService.setFocusModeEnabled,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      _NavSettingsTile(
        theme: widget.theme,
        icon: Icons.palette_rounded,
        label: 'Themes (10 Presets)',
        onTap: () => widget.onOpenSubScreen(AppScreen.themes),
      ),
      const SizedBox(height: 10),
      _NavSettingsTile(
        theme: widget.theme,
        icon: Icons.auto_awesome_motion_rounded,
        label: 'Animation',
        onTap: () => widget.onOpenSubScreen(AppScreen.animation),
      ),
      const SizedBox(height: 10),
      _NavSettingsTile(
        theme: widget.theme,
        icon: Icons.language_rounded,
        label: 'Language (${state.language.toUpperCase()})',
        onTap: () => widget.onOpenSubScreen(AppScreen.language),
      ),
      const SizedBox(height: 10),
      _NavSettingsTile(
        theme: widget.theme,
        icon: Icons.notifications_rounded,
        label: 'Notifications',
        onTap: () => widget.onOpenSubScreen(AppScreen.notifications),
      ),
      const SizedBox(height: 16),

      Material(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Reset Settings?'),
                content: const Text(
                  'Are you sure you want to reset all theme, audio, animation, and language preferences?',
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
                ],
              ),
            );
            if (confirm == true) {
              await widget.settingsService.resetToDefaults();
            }
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
            ),
            child: const Center(
              child: Text(
                'Reset to Default Settings',
                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildThemesView(AppSettingsState state) {
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    return kAppThemes.map((t) {
      final selected = state.themeId == t.id;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: widget.theme.isDark ? kDarkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => widget.settingsService.setTheme(t.id),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? t.accentSolidColor
                      : (widget.theme.isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFE2E8F0)),
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: t.headerGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(t.icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      t.title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected) Icon(Icons.check_circle_rounded, color: t.accentSolidColor),
                ],
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildLanguageView(AppSettingsState state) {
    const langs = [
      ('en', 'English', '🇺🇸'),
      ('ur', 'اردو (Urdu)', '🇵🇰'),
      ('hi', 'हिन्दी (Hindi)', '🇮🇳'),
      ('ko', '한국어 (Korean)', '🇰🇷'),
    ];
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    return langs.map((item) {
      final selected = state.language == item.$1;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: widget.theme.isDark ? kDarkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: Text(item.$3, style: const TextStyle(fontSize: 22)),
            title: Text(item.$2, style: TextStyle(color: textColor, fontWeight: FontWeight.w700)),
            trailing: selected ? Icon(Icons.check_rounded, color: widget.theme.iconColor) : null,
            onTap: () => widget.settingsService.setLanguage(item.$1),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildNotificationsView(AppSettingsState state) {
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;
    const times = ['08:00 AM', '12:30 PM', '06:00 PM', '09:00 PM'];

    return [
      _SettingsCard(
        theme: widget.theme,
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Daily Study Reminders', style: TextStyle(color: textColor, fontWeight: FontWeight.w700)),
              value: state.dailyReminders,
              activeThumbColor: widget.theme.accentSolidColor,
              onChanged: widget.settingsService.setDailyReminders,
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Word of the Day Alert', style: TextStyle(color: textColor, fontWeight: FontWeight.w700)),
              value: state.wordOfTheDay,
              activeThumbColor: widget.theme.accentSolidColor,
              onChanged: widget.settingsService.setWordOfTheDay,
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Quiz Practice Reminder', style: TextStyle(color: textColor, fontWeight: FontWeight.w700)),
              value: state.quizReminders,
              activeThumbColor: widget.theme.accentSolidColor,
              onChanged: widget.settingsService.setQuizReminders,
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Weekend Review', style: TextStyle(color: textColor, fontWeight: FontWeight.w700)),
              value: state.weekendReview,
              activeThumbColor: widget.theme.accentSolidColor,
              onChanged: widget.settingsService.setWeekendReview,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsCard(
        theme: widget.theme,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reminder Time', style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.8,
              children: times.map((t) {
                final selected = state.reminderTime == t;
                return OutlinedButton.icon(
                  onPressed: () => widget.settingsService.setReminderTime(t),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: selected ? widget.theme.accentSolidColor : textColor,
                    side: BorderSide(
                      color: selected
                          ? widget.theme.accentSolidColor
                          : (widget.theme.isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : const Color(0xFFCBD5E1)),
                      width: selected ? 1.8 : 1,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: Icon(
                    selected ? Icons.check_circle_rounded : Icons.access_time_rounded,
                    size: 16,
                  ),
                  label: Text(t, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Material(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: _triggerTestReminder,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.theme.isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_active_rounded, color: widget.theme.iconColor, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Send Test Reminder',
                  style: TextStyle(color: textColor, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildAboutView() {
    final textColor = widget.theme.isDark ? Colors.white : const Color(0xFF1E293B);
    final cardBg = widget.theme.isDark ? kDarkCardBg : Colors.white;

    return [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8EE2C6), Color(0xFF7ED8BA), Color(0xFF5CB89A)],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x1F0F172A), blurRadius: 16, offset: Offset(0, 6)),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: const Text('🇰🇷', style: TextStyle(fontSize: 32)),
            ),
            const SizedBox(height: 12),
            const Text(
              'My Korea',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            const Text(
              '한국어 공부 • EPS-TOPIK Curriculum',
              style: TextStyle(color: Color(0xFFF0FDFA), fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Version 2.4.0 (Build 2026.9)',
                style: TextStyle(color: Color(0xFF0D9488), fontSize: 12, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsCard(
        theme: widget.theme,
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.verified_user_rounded, color: Color(0xFF0D9488)),
              title: Text('Privacy Policy', style: TextStyle(color: textColor, fontWeight: FontWeight.w800)),
              trailing: const Icon(Icons.open_in_new_rounded, size: 17),
              onTap: () => _showLegalModal('Privacy Policy'),
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.description_rounded, color: Color(0xFF0D9488)),
              title: Text('Terms of Service', style: TextStyle(color: textColor, fontWeight: FontWeight.w800)),
              trailing: const Icon(Icons.open_in_new_rounded, size: 17),
              onTap: () => _showLegalModal('Terms of Service'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (_confirmAboutReset)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              Text(
                'Reset visual & audio settings to default? (Your saved words & books stay safe.)',
                textAlign: TextAlign.center,
                style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _confirmAboutReset = false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await widget.settingsService.resetToDefaults();
                        if (!mounted) return;
                        setState(() {
                          _confirmAboutReset = false;
                          _aboutResetSuccess = true;
                        });
                        Future<void>.delayed(const Duration(seconds: 3), () {
                          if (mounted) setState(() => _aboutResetSuccess = false);
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Reset Now'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        )
      else
        Material(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () {
              if (!_aboutResetSuccess) {
                setState(() => _confirmAboutReset = true);
              }
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.theme.isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Center(
                child: Text(
                  _aboutResetSuccess ? 'Settings Reset to Default ✓' : 'Reset Settings to Default',
                  style: TextStyle(
                    color: _aboutResetSuccess ? const Color(0xFF10B981) : textColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }
}

class _SpeakerOptionCard extends StatelessWidget {
  final String label;
  final String sublabel;
  final bool selected;
  final AppThemeConfig theme;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback onTap;

  const _SpeakerOptionCard({
    required this.label,
    required this.sublabel,
    required this.selected,
    required this.theme,
    required this.textColor,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? theme.accentSolidColor.withValues(alpha: 0.08)
          : (theme.isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC)),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? theme.accentSolidColor
                  : (theme.isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0)),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.person_rounded,
                    size: 18,
                    color: selected ? theme.accentSolidColor : mutedColor,
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 18, color: theme.accentSolidColor),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: mutedColor, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final AppThemeConfig theme;
  final Widget child;
  const _SettingsCard({required this.theme, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.isDark ? kDarkCardBg : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: child,
    );
  }
}

class _NavSettingsTile extends StatelessWidget {
  final AppThemeConfig theme;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _NavSettingsTile({
    required this.theme,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = theme.isDark ? Colors.white : const Color(0xFF1E293B);
    return Material(
      color: theme.isDark ? kDarkCardBg : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(icon, color: theme.iconColor),
        title: Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.w700)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
