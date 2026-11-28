import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockSetProgress {
  final int bestPercent;
  final int bestCorrect;
  final int totalQuestions;
  final int attempts;

  const MockSetProgress({
    required this.bestPercent,
    required this.bestCorrect,
    required this.totalQuestions,
    required this.attempts,
  });

  Map<String, dynamic> toJson() => {
        'bestPercent': bestPercent,
        'bestCorrect': bestCorrect,
        'totalQuestions': totalQuestions,
        'attempts': attempts,
      };

  factory MockSetProgress.fromJson(Map<String, dynamic> json) {
    return MockSetProgress(
      bestPercent: (json['bestPercent'] as num?)?.toInt() ?? 0,
      bestCorrect: (json['bestCorrect'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
    );
  }
}

class MockTestProgressService extends ChangeNotifier {
  MockTestProgressService._internal();
  static final MockTestProgressService instance = MockTestProgressService._internal();

  static const String _storageKey = 'my_korea_mock_test_progress_v1';
  SharedPreferences? _prefs;
  final Map<String, MockSetProgress> _records = {};

  Future<void> init() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          decoded.forEach((k, v) {
            if (v is Map<String, dynamic>) {
              _records[k] = MockSetProgress.fromJson(v);
            }
          });
        }
      } catch (_) {}
    }
  }

  String _key(String sectionId, int setId) => '${sectionId}_set_$setId';

  MockSetProgress? getProgress(String sectionId, int setId) {
    return _records[_key(sectionId, setId)];
  }

  Future<void> recordResult({
    required String sectionId,
    required int setId,
    required int correct,
    required int total,
  }) async {
    if (total <= 0) return;
    final pct = ((correct / total) * 100).round();
    final k = _key(sectionId, setId);
    final existing = _records[k];
    final nextBestPct = existing != null && existing.bestPercent > pct
        ? existing.bestPercent
        : pct;
    final nextBestCorrect = existing != null && existing.bestCorrect > correct
        ? existing.bestCorrect
        : correct;
    _records[k] = MockSetProgress(
      bestPercent: nextBestPct,
      bestCorrect: nextBestCorrect,
      totalQuestions: total,
      attempts: (existing?.attempts ?? 0) + 1,
    );
    notifyListeners();
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      final encoded = jsonEncode(_records.map((rk, rv) => MapEntry(rk, rv.toJson())));
      await prefs.setString(_storageKey, encoded);
    } catch (_) {}
  }

  Future<void> clearAll() async {
    _records.clear();
    notifyListeners();
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (_) {}
  }
}
