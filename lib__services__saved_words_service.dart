import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedWordsService extends ChangeNotifier {
  SavedWordsService._internal();
  static final SavedWordsService instance = SavedWordsService._internal();

  static const String _kSavedWordsKey = 'my_korea_saved_words';

  final List<int> _savedIds = <int>[];
  bool _initialized = false;

  List<int> get savedIds => List<int>.unmodifiable(_savedIds);

  bool isSaved(int wordId) => _savedIds.contains(wordId);

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kSavedWordsKey) ?? const <String>[];
    _savedIds
      ..clear()
      ..addAll(
        raw
            .map((e) => int.tryParse(e))
            .whereType<int>()
            .where((id) => id > 0),
      );
    _initialized = true;
    notifyListeners();
  }

  Future<void> toggleSave(int wordId) async {
    if (wordId <= 0) return;
    await init();
    if (_savedIds.contains(wordId)) {
      _savedIds.remove(wordId);
    } else {
      _savedIds.add(wordId);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kSavedWordsKey,
      _savedIds.map((e) => e.toString()).toList(growable: false),
    );
  }
}
