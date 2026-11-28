import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService._internal();
  static final TtsService instance = TtsService._internal();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  double _defaultVolume = 1.0;
  double _defaultPitchMultiplier = 1.0;

  void syncAudioPreferences({
    required double volume,
    required double pitchMultiplier,
  }) {
    _defaultVolume = volume.clamp(0.0, 1.0);
    _defaultPitchMultiplier = pitchMultiplier.clamp(0.7, 1.35);
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _tts.setLanguage('ko-KR');
    await _tts.awaitSpeakCompletion(false);
    _initialized = true;
  }

  String _sanitizeKoreanInput(String raw) {
    final normalized = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length > 220) {
      return normalized.substring(0, 220);
    }
    return normalized;
  }

  Future<void> speak(
    String text, {
    double speechSpeed = 1.0,
    double? pitch,
    double? volume,
  }) async {
    final clean = _sanitizeKoreanInput(text);
    if (clean.isEmpty) return;
    final effectiveVol = (volume ?? _defaultVolume).clamp(0.0, 1.0);
    if (effectiveVol <= 0.01) {
      await stop();
      return;
    }
    try {
      await _ensureInitialized();
      // FlutterTts speechRate is 0.0..1.0 where ~0.5 is normal human pace
      final rate = (0.48 * speechSpeed).clamp(0.25, 0.85);
      final safePitch = (pitch ?? _defaultPitchMultiplier).clamp(0.7, 1.35);
      await _tts.setVolume(effectiveVol);
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(safePitch);
      await _tts.stop();
      await _tts.speak(clean);
    } catch (_) {
      // Fail gracefully on devices without a Korean TTS engine installed
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
