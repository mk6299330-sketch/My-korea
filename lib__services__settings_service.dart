import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_routes.dart';

class AppSettingsState {
  final String themeId;
  final String language;
  final bool isSubtitlesEnabled;
  final bool soundEffects;
  final double masterVolume;
  final bool isMuted;
  final double speechSpeed;
  final double voicePitch;
  final String speakerVoice;
  final bool dailyReminders;
  final bool wordOfTheDay;
  final bool quizReminders;
  final bool weekendReview;
  final String reminderTime;
  final bool focusModeEnabled;
  final String lastStudyScreenName;

  // Animation Settings (100% parity with AnimationSettingsView.tsx)
  final bool isDefaultAnimation;
  final bool isCenterExpandAnimEnabled;
  final bool isSettingsSubScreenAnimEnabled;
  final bool isScrollAnimationEnabled;
  final List<String> selectedScrollAnimationIds;
  final bool isScreensAnimationEnabled;
  final List<String> selectedScreensAnimationIds;
  final bool isAllScreensScrollPullEnabled;
  final bool isAllScreensSpringPopEnabled;
  final bool isAllScreensFastReturnEnabled;
  final bool isAllScreensBounceEnabled;
  final bool isAllScreensBottomBarAnimEnabled;

  const AppSettingsState({
    this.themeId = 'deep_indigo',
    this.language = 'en',
    this.isSubtitlesEnabled = false,
    this.soundEffects = true,
    this.masterVolume = 1.0,
    this.isMuted = false,
    this.speechSpeed = 1.0,
    this.voicePitch = 1.0,
    this.speakerVoice = 'male',
    this.dailyReminders = true,
    this.wordOfTheDay = true,
    this.quizReminders = true,
    this.weekendReview = false,
    this.reminderTime = '08:00 AM',
    this.focusModeEnabled = true,
    this.lastStudyScreenName = '',
    this.isDefaultAnimation = true,
    this.isCenterExpandAnimEnabled = false,
    this.isSettingsSubScreenAnimEnabled = false,
    this.isScrollAnimationEnabled = false,
    this.selectedScrollAnimationIds = const ['anim-1'],
    this.isScreensAnimationEnabled = false,
    this.selectedScreensAnimationIds = const ['screen-anim-6'],
    this.isAllScreensScrollPullEnabled = true,
    this.isAllScreensSpringPopEnabled = true,
    this.isAllScreensFastReturnEnabled = true,
    this.isAllScreensBounceEnabled = true,
    this.isAllScreensBottomBarAnimEnabled = true,
  });

  double get effectiveTtsVolume => isMuted ? 0.0 : masterVolume.clamp(0.0, 1.0);

  double get effectiveVoicePitch {
    final base = speakerVoice == 'female' ? 1.12 : 0.94;
    return (base * voicePitch).clamp(0.7, 1.35);
  }

  AppSettingsState copyWith({
    String? themeId,
    String? language,
    bool? isSubtitlesEnabled,
    bool? soundEffects,
    double? masterVolume,
    bool? isMuted,
    double? speechSpeed,
    double? voicePitch,
    String? speakerVoice,
    bool? dailyReminders,
    bool? wordOfTheDay,
    bool? quizReminders,
    bool? weekendReview,
    String? reminderTime,
    bool? focusModeEnabled,
    String? lastStudyScreenName,
    bool? isDefaultAnimation,
    bool? isCenterExpandAnimEnabled,
    bool? isSettingsSubScreenAnimEnabled,
    bool? isScrollAnimationEnabled,
    List<String>? selectedScrollAnimationIds,
    bool? isScreensAnimationEnabled,
    List<String>? selectedScreensAnimationIds,
    bool? isAllScreensScrollPullEnabled,
    bool? isAllScreensSpringPopEnabled,
    bool? isAllScreensFastReturnEnabled,
    bool? isAllScreensBounceEnabled,
    bool? isAllScreensBottomBarAnimEnabled,
  }) {
    return AppSettingsState(
      themeId: themeId ?? this.themeId,
      language: language ?? this.language,
      isSubtitlesEnabled: isSubtitlesEnabled ?? this.isSubtitlesEnabled,
      soundEffects: soundEffects ?? this.soundEffects,
      masterVolume: masterVolume ?? this.masterVolume,
      isMuted: isMuted ?? this.isMuted,
      speechSpeed: speechSpeed ?? this.speechSpeed,
      voicePitch: voicePitch ?? this.voicePitch,
      speakerVoice: speakerVoice ?? this.speakerVoice,
      dailyReminders: dailyReminders ?? this.dailyReminders,
      wordOfTheDay: wordOfTheDay ?? this.wordOfTheDay,
      quizReminders: quizReminders ?? this.quizReminders,
      weekendReview: weekendReview ?? this.weekendReview,
      reminderTime: reminderTime ?? this.reminderTime,
      focusModeEnabled: focusModeEnabled ?? this.focusModeEnabled,
      lastStudyScreenName: lastStudyScreenName ?? this.lastStudyScreenName,
      isDefaultAnimation: isDefaultAnimation ?? this.isDefaultAnimation,
      isCenterExpandAnimEnabled: isCenterExpandAnimEnabled ?? this.isCenterExpandAnimEnabled,
      isSettingsSubScreenAnimEnabled: isSettingsSubScreenAnimEnabled ?? this.isSettingsSubScreenAnimEnabled,
      isScrollAnimationEnabled: isScrollAnimationEnabled ?? this.isScrollAnimationEnabled,
      selectedScrollAnimationIds: selectedScrollAnimationIds ?? this.selectedScrollAnimationIds,
      isScreensAnimationEnabled: isScreensAnimationEnabled ?? this.isScreensAnimationEnabled,
      selectedScreensAnimationIds: selectedScreensAnimationIds ?? this.selectedScreensAnimationIds,
      isAllScreensScrollPullEnabled: isAllScreensScrollPullEnabled ?? this.isAllScreensScrollPullEnabled,
      isAllScreensSpringPopEnabled: isAllScreensSpringPopEnabled ?? this.isAllScreensSpringPopEnabled,
      isAllScreensFastReturnEnabled: isAllScreensFastReturnEnabled ?? this.isAllScreensFastReturnEnabled,
      isAllScreensBounceEnabled: isAllScreensBounceEnabled ?? this.isAllScreensBounceEnabled,
      isAllScreensBottomBarAnimEnabled: isAllScreensBottomBarAnimEnabled ?? this.isAllScreensBottomBarAnimEnabled,
    );
  }
}

class SettingsService extends ChangeNotifier {
  static const _kThemeId = 'my_korea_theme_id';
  static const _kLanguage = 'my_korea_language';
  static const _kSubtitles = 'my_korea_subtitles';
  static const _kSoundEffects = 'my_korea_sound_effects';
  static const _kMasterVolume = 'my_korea_master_volume';
  static const _kIsMuted = 'my_korea_is_muted';
  static const _kSpeechSpeed = 'my_korea_speech_speed';
  static const _kVoicePitch = 'my_korea_voice_pitch';
  static const _kSpeakerVoice = 'my_korea_speaker_voice';
  static const _kDailyReminders = 'my_korea_daily_reminders';
  static const _kWordOfTheDay = 'my_korea_word_of_the_day';
  static const _kQuizReminders = 'my_korea_quiz_reminders';
  static const _kWeekendReview = 'my_korea_weekend_review';
  static const _kReminderTime = 'my_korea_reminder_time';
  static const _kFocusMode = 'my_korea_focus_mood_master_enabled';
  static const _kLastStudy = 'my_korea_last_study_screen';

  static const _kDefaultAnim = 'my_korea_anim_default';
  static const _kCenterExpandAnim = 'my_korea_anim_center_expand';
  static const _kSettingsSubAnim = 'my_korea_anim_settings_sub';
  static const _kScrollAnim = 'my_korea_anim_scroll_enabled';
  static const _kScrollAnimIds = 'my_korea_anim_scroll_ids';
  static const _kScreensAnim = 'my_korea_anim_screens_enabled';
  static const _kScreensAnimIds = 'my_korea_anim_screens_ids';
  static const _kScrollPull = 'my_korea_anim_scroll_pull';
  static const _kSpringPop = 'my_korea_anim_spring_pop';
  static const _kFastReturn = 'my_korea_anim_fast_return';
  static const _kBounce = 'my_korea_anim_bounce';
  static const _kBottomBarAnim = 'my_korea_anim_bottom_bar';

  static const Set<String> _allowedLanguages = {'en', 'ur', 'hi', 'ko'};

  AppSettingsState _state = const AppSettingsState();
  SharedPreferences? _prefs;

  AppSettingsState get state => _state;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final prefs = _prefs!;
    final rawLang = prefs.getString(_kLanguage) ?? 'en';
    final safeLang = _allowedLanguages.contains(rawLang) ? rawLang : 'en';
    final rawSpeed = (prefs.getDouble(_kSpeechSpeed) ?? 1.0).clamp(0.5, 1.5);
    final rawPitch = (prefs.getDouble(_kVoicePitch) ?? 1.0).clamp(0.7, 1.3);
    final rawVolume = (prefs.getDouble(_kMasterVolume) ?? 1.0).clamp(0.0, 1.0);

    _state = AppSettingsState(
      themeId: prefs.getString(_kThemeId) ?? 'deep_indigo',
      language: safeLang,
      isSubtitlesEnabled: prefs.getBool(_kSubtitles) ?? false,
      soundEffects: prefs.getBool(_kSoundEffects) ?? true,
      masterVolume: rawVolume,
      isMuted: prefs.getBool(_kIsMuted) ?? false,
      speechSpeed: rawSpeed,
      voicePitch: rawPitch,
      speakerVoice: prefs.getString(_kSpeakerVoice) ?? 'male',
      dailyReminders: prefs.getBool(_kDailyReminders) ?? true,
      wordOfTheDay: prefs.getBool(_kWordOfTheDay) ?? true,
      quizReminders: prefs.getBool(_kQuizReminders) ?? true,
      weekendReview: prefs.getBool(_kWeekendReview) ?? false,
      reminderTime: prefs.getString(_kReminderTime) ?? '08:00 AM',
      focusModeEnabled: prefs.getBool(_kFocusMode) ?? true,
      lastStudyScreenName: prefs.getString(_kLastStudy) ?? '',
      isDefaultAnimation: prefs.getBool(_kDefaultAnim) ?? true,
      isCenterExpandAnimEnabled: prefs.getBool(_kCenterExpandAnim) ?? false,
      isSettingsSubScreenAnimEnabled: prefs.getBool(_kSettingsSubAnim) ?? false,
      isScrollAnimationEnabled: prefs.getBool(_kScrollAnim) ?? false,
      selectedScrollAnimationIds: prefs.getStringList(_kScrollAnimIds) ?? const ['anim-1'],
      isScreensAnimationEnabled: prefs.getBool(_kScreensAnim) ?? false,
      selectedScreensAnimationIds: prefs.getStringList(_kScreensAnimIds) ?? const ['screen-anim-6'],
      isAllScreensScrollPullEnabled: prefs.getBool(_kScrollPull) ?? true,
      isAllScreensSpringPopEnabled: prefs.getBool(_kSpringPop) ?? true,
      isAllScreensFastReturnEnabled: prefs.getBool(_kFastReturn) ?? true,
      isAllScreensBounceEnabled: prefs.getBool(_kBounce) ?? true,
      isAllScreensBottomBarAnimEnabled: prefs.getBool(_kBottomBarAnim) ?? true,
    );
    notifyListeners();
  }

  Future<void> setTheme(String themeId) async {
    _state = _state.copyWith(themeId: themeId);
    notifyListeners();
    await _prefs?.setString(_kThemeId, themeId);
  }

  Future<void> setLanguage(String code) async {
    final safe = _allowedLanguages.contains(code) ? code : 'en';
    _state = _state.copyWith(language: safe);
    notifyListeners();
    await _prefs?.setString(_kLanguage, safe);
  }

  Future<void> setSubtitlesEnabled(bool enabled) async {
    _state = _state.copyWith(isSubtitlesEnabled: enabled);
    notifyListeners();
    await _prefs?.setBool(_kSubtitles, enabled);
  }

  Future<void> setSoundEffects(bool enabled) async {
    _state = _state.copyWith(soundEffects: enabled);
    notifyListeners();
    await _prefs?.setBool(_kSoundEffects, enabled);
  }

  Future<void> setMasterVolume(double volume) async {
    final safe = volume.clamp(0.0, 1.0);
    _state = _state.copyWith(masterVolume: safe, isMuted: safe == 0.0);
    notifyListeners();
    await _prefs?.setDouble(_kMasterVolume, safe);
    await _prefs?.setBool(_kIsMuted, safe == 0.0);
  }

  Future<void> setMuted(bool muted) async {
    _state = _state.copyWith(isMuted: muted);
    notifyListeners();
    await _prefs?.setBool(_kIsMuted, muted);
  }

  Future<void> setSpeechSpeed(double speed) async {
    final safe = speed.clamp(0.5, 1.5);
    _state = _state.copyWith(speechSpeed: safe);
    notifyListeners();
    await _prefs?.setDouble(_kSpeechSpeed, safe);
  }

  Future<void> setVoicePitch(double pitch) async {
    final safe = pitch.clamp(0.7, 1.3);
    _state = _state.copyWith(voicePitch: safe);
    notifyListeners();
    await _prefs?.setDouble(_kVoicePitch, safe);
  }

  Future<void> setSpeakerVoice(String voice) async {
    final safe = (voice == 'female') ? 'female' : 'male';
    _state = _state.copyWith(speakerVoice: safe);
    notifyListeners();
    await _prefs?.setString(_kSpeakerVoice, safe);
  }

  Future<void> setDailyReminders(bool enabled) async {
    _state = _state.copyWith(dailyReminders: enabled);
    notifyListeners();
    await _prefs?.setBool(_kDailyReminders, enabled);
  }

  Future<void> setWordOfTheDay(bool enabled) async {
    _state = _state.copyWith(wordOfTheDay: enabled);
    notifyListeners();
    await _prefs?.setBool(_kWordOfTheDay, enabled);
  }

  Future<void> setQuizReminders(bool enabled) async {
    _state = _state.copyWith(quizReminders: enabled);
    notifyListeners();
    await _prefs?.setBool(_kQuizReminders, enabled);
  }

  Future<void> setWeekendReview(bool enabled) async {
    _state = _state.copyWith(weekendReview: enabled);
    notifyListeners();
    await _prefs?.setBool(_kWeekendReview, enabled);
  }

  Future<void> setReminderTime(String time) async {
    _state = _state.copyWith(reminderTime: time);
    notifyListeners();
    await _prefs?.setString(_kReminderTime, time);
  }

  Future<void> setFocusModeEnabled(bool enabled) async {
    _state = _state.copyWith(focusModeEnabled: enabled);
    notifyListeners();
    await _prefs?.setBool(_kFocusMode, enabled);
  }

  Future<void> setDefaultAnimation(bool enabled) async {
    _state = _state.copyWith(isDefaultAnimation: enabled);
    notifyListeners();
    await _prefs?.setBool(_kDefaultAnim, enabled);
  }

  Future<void> setCenterExpandAnimEnabled(bool enabled) async {
    _state = _state.copyWith(
      isCenterExpandAnimEnabled: enabled,
      isDefaultAnimation: false,
    );
    notifyListeners();
    await _prefs?.setBool(_kCenterExpandAnim, enabled);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setSettingsSubScreenAnimEnabled(bool enabled) async {
    _state = _state.copyWith(
      isSettingsSubScreenAnimEnabled: enabled,
      isDefaultAnimation: false,
    );
    notifyListeners();
    await _prefs?.setBool(_kSettingsSubAnim, enabled);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setScrollAnimationIds(List<String> ids) async {
    final enabled = ids.isNotEmpty;
    _state = _state.copyWith(
      isScrollAnimationEnabled: enabled,
      selectedScrollAnimationIds: List<String>.unmodifiable(ids),
      isDefaultAnimation: false,
    );
    notifyListeners();
    await _prefs?.setBool(_kScrollAnim, enabled);
    await _prefs?.setStringList(_kScrollAnimIds, ids);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setScreensAnimationIds(List<String> ids) async {
    final enabled = ids.isNotEmpty;
    _state = _state.copyWith(
      isScreensAnimationEnabled: enabled,
      selectedScreensAnimationIds: List<String>.unmodifiable(ids),
      isDefaultAnimation: false,
    );
    notifyListeners();
    await _prefs?.setBool(_kScreensAnim, enabled);
    await _prefs?.setStringList(_kScreensAnimIds, ids);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setScrollPullEnabled(bool enabled) async {
    _state = _state.copyWith(isAllScreensScrollPullEnabled: enabled, isDefaultAnimation: false);
    notifyListeners();
    await _prefs?.setBool(_kScrollPull, enabled);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setSpringPopEnabled(bool enabled) async {
    _state = _state.copyWith(isAllScreensSpringPopEnabled: enabled, isDefaultAnimation: false);
    notifyListeners();
    await _prefs?.setBool(_kSpringPop, enabled);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setFastReturnEnabled(bool enabled) async {
    _state = _state.copyWith(isAllScreensFastReturnEnabled: enabled, isDefaultAnimation: false);
    notifyListeners();
    await _prefs?.setBool(_kFastReturn, enabled);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setBounceEnabled(bool enabled) async {
    _state = _state.copyWith(isAllScreensBounceEnabled: enabled, isDefaultAnimation: false);
    notifyListeners();
    await _prefs?.setBool(_kBounce, enabled);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> setBottomBarAnimEnabled(bool enabled) async {
    _state = _state.copyWith(isAllScreensBottomBarAnimEnabled: enabled, isDefaultAnimation: false);
    notifyListeners();
    await _prefs?.setBool(_kBottomBarAnim, enabled);
    await _prefs?.setBool(_kDefaultAnim, false);
  }

  Future<void> recordStudyLocation(AppScreen screen) async {
    if (screen == AppScreen.home || kHamburgerMenuScreens.contains(screen)) {
      return;
    }
    _state = _state.copyWith(lastStudyScreenName: screen.name);
    await _prefs?.setString(_kLastStudy, screen.name);
  }

  AppScreen getResumeTarget() {
    return screenFromStorageKey(_state.lastStudyScreenName) ?? AppScreen.basicKorean;
  }

  Future<void> resetToDefaults() async {
    _state = const AppSettingsState();
    notifyListeners();
    await _prefs?.clear();
  }
}
