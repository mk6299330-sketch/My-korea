import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'tts_service.dart';

class AudioPlayableLine {
  final String key;
  final String koreanText;
  final String? audioUrl;

  const AudioPlayableLine({
    required this.key,
    required this.koreanText,
    this.audioUrl,
  });
}

class AudioPlayerService {
  AudioPlayerService._internal() {
    _player.onPlayerComplete.listen((_) {
      isPlaying.value = false;
      position.value = Duration.zero;
      _handleTrackCompleted();
    });
    _player.onDurationChanged.listen((d) {
      duration.value = d;
    });
    _player.onPositionChanged.listen((p) {
      position.value = p;
    });
    _player.onPlayerStateChanged.listen((state) {
      isPlaying.value = state == PlayerState.playing;
    });
  }

  static final AudioPlayerService instance = AudioPlayerService._internal();
  final AudioPlayer _player = AudioPlayer();

  final ValueNotifier<String?> activeTrackKey = ValueNotifier<String?>(null);
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);
  final ValueNotifier<Duration> position = ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier<Duration>(Duration.zero);

  int _sessionId = 0;
  List<AudioPlayableLine> _queue = const [];
  int _queueIndex = 0;
  double _speechSpeed = 1.0;
  double _voicePitch = 1.0;
  double _volume = 1.0;
  bool _isMuted = false;

  bool isSafeHttpsUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  Future<void> setVolume(double volume, {bool muted = false}) async {
    _volume = volume.clamp(0.0, 1.0);
    _isMuted = muted;
    try {
      await _player.setVolume(_isMuted ? 0.0 : _volume);
    } catch (_) {}
  }

  Future<void> setPlaybackRate(double speed) async {
    _speechSpeed = speed.clamp(0.75, 1.35);
    try {
      await _player.setPlaybackRate(_speechSpeed);
    } catch (_) {}
  }

  Future<void> seek(Duration target) async {
    try {
      await _player.seek(target);
      position.value = target;
    } catch (_) {}
  }

  Future<void> playLine({
    required String key,
    required String koreanText,
    String? audioUrl,
    double speechSpeed = 1.0,
    double voicePitch = 1.0,
    double? volume,
    bool? muted,
    bool forceReplay = false,
  }) async {
    if (!forceReplay && activeTrackKey.value == key && isPlaying.value) {
      await stop();
      return;
    }
    _sessionId += 1;
    final mySession = _sessionId;
    _queue = const [];
    _queueIndex = 0;
    _speechSpeed = speechSpeed;
    _voicePitch = voicePitch;
    if (volume != null) _volume = volume.clamp(0.0, 1.0);
    if (muted != null) _isMuted = muted;

    await _stopEnginesOnly();
    if (mySession != _sessionId) return;

    await _playSingle(
      AudioPlayableLine(key: key, koreanText: koreanText, audioUrl: audioUrl),
      mySession,
    );
  }

  Future<void> playSequence({
    required List<AudioPlayableLine> lines,
    int startIndex = 0,
    double speechSpeed = 1.0,
    double voicePitch = 1.0,
  }) async {
    if (lines.isEmpty || startIndex < 0 || startIndex >= lines.length) return;
    _sessionId += 1;
    final mySession = _sessionId;
    _queue = lines;
    _queueIndex = startIndex;
    _speechSpeed = speechSpeed;
    _voicePitch = voicePitch;

    await _stopEnginesOnly();
    if (mySession != _sessionId) return;

    await _playSingle(_queue[_queueIndex], mySession);
  }

  Future<void> _playSingle(AudioPlayableLine item, int sessionId) async {
    if (sessionId != _sessionId) return;
    activeTrackKey.value = item.key;
    position.value = Duration.zero;
    duration.value = Duration.zero;

    if (isSafeHttpsUrl(item.audioUrl)) {
      try {
        await _player.setVolume(_isMuted ? 0.0 : _volume);
        await _player.setPlaybackRate(_speechSpeed.clamp(0.75, 1.35));
        await _player.play(UrlSource(item.audioUrl!.trim()));
        if (sessionId == _sessionId) {
          isPlaying.value = true;
        }
        return;
      } catch (_) {
        // Fallback smoothly to Korean TTS when offline or URL unavailable
      }
    }

    if (sessionId != _sessionId) return;
    isPlaying.value = true;
    await TtsService.instance.speak(
      item.koreanText,
      speechSpeed: _speechSpeed,
      pitch: _voicePitch,
    );
    if (sessionId != _sessionId) return;

    if (_queue.isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (sessionId == _sessionId) {
        _advanceQueue(sessionId);
      }
    } else {
      isPlaying.value = false;
      activeTrackKey.value = null;
    }
  }

  void _handleTrackCompleted() {
    final sessionId = _sessionId;
    if (_queue.isNotEmpty && _queueIndex + 1 < _queue.length) {
      _advanceQueue(sessionId);
    } else {
      _queue = const [];
      isPlaying.value = false;
      activeTrackKey.value = null;
    }
  }

  void _advanceQueue(int sessionId) {
    if (sessionId != _sessionId) return;
    _queueIndex += 1;
    if (_queueIndex < _queue.length) {
      unawaited(_playSingle(_queue[_queueIndex], sessionId));
    } else {
      _queue = const [];
      isPlaying.value = false;
      activeTrackKey.value = null;
    }
  }

  Future<void> _stopEnginesOnly() async {
    isPlaying.value = false;
    position.value = Duration.zero;
    try {
      await _player.stop();
    } catch (_) {}
    await TtsService.instance.stop();
  }

  Future<void> stop() async {
    _sessionId += 1;
    _queue = const [];
    _queueIndex = 0;
    activeTrackKey.value = null;
    duration.value = Duration.zero;
    await _stopEnginesOnly();
  }
}
