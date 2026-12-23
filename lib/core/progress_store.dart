import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'i18n.dart';
import 'models.dart';

class ProgressStore extends ChangeNotifier {
  static const _kLang = 'opsquest.lang';
  static const _kDifficulty = 'opsquest.difficulty';
  static const _kXp = 'opsquest.xp';
  static const _kProgress = 'opsquest.progress';
  static const _kLessons = 'opsquest.lessons';
  static const _kBookmarks = 'opsquest.bookmarks';

  SharedPreferences? _prefs;
  AppLanguage language = AppLanguage.ru;
  Difficulty difficulty = Difficulty.easy;
  int xp = 0;
  final Map<String, LevelProgress> completed = {};
  final Set<String> completedLessons = {};
  final Set<String> bookmarkedLessons = {};

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    language = AppLanguageX.fromCode(_prefs?.getString(_kLang));
    difficulty = DifficultyX.fromId(_prefs?.getString(_kDifficulty));
    xp = _prefs?.getInt(_kXp) ?? 0;
    final raw = _prefs?.getString(_kProgress);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        completed.clear();
        decoded.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            completed[k] = LevelProgress.fromJson(v);
          }
        });
      } catch (_) {
        // Ignore corrupted cache
      }
    }
    final savedLessons = _prefs?.getStringList(_kLessons) ?? const [];
    completedLessons
      ..clear()
      ..addAll(savedLessons);
    final savedBookmarks = _prefs?.getStringList(_kBookmarks) ?? const [];
    bookmarkedLessons
      ..clear()
      ..addAll(savedBookmarks);
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage next) async {
    language = next;
    await _prefs?.setString(_kLang, next.code);
    notifyListeners();
  }

  Future<void> toggleLanguage() =>
      setLanguage(language == AppLanguage.ru ? AppLanguage.en : AppLanguage.ru);

  Future<void> setDifficulty(Difficulty next) async {
    difficulty = next;
    await _prefs?.setString(_kDifficulty, next.id);
    notifyListeners();
  }

  Future<int> recordWin({
    required LevelDef level,
    required int stars,
    required int seconds,
    required Difficulty diff,
    required bool slaMet,
  }) async {
    final prev = completed[level.id];
    final firstTime = prev == null;
    final baseXp = (level.xpReward * diff.xpMultiplier).round();
    final slaBonus = (diff == Difficulty.hard && slaMet) ? 60 : 0;
    final earned = firstTime
        ? baseXp + slaBonus
        : (stars > (prev.bestStars) ? (baseXp * 0.35).round() : 25);

    xp += earned;
    completed[level.id] = LevelProgress(
      bestStars: prev == null ? stars : (stars > prev.bestStars ? stars : prev.bestStars),
      bestSeconds: prev == null || seconds < prev.bestSeconds ? seconds : prev.bestSeconds,
      bestDifficulty: diff,
    );

    await _prefs?.setInt(_kXp, xp);
    await _prefs?.setString(
      _kProgress,
      jsonEncode(completed.map((k, v) => MapEntry(k, v.toJson()))),
    );
    notifyListeners();
    return earned;
  }

  Future<bool> markLessonComplete(String lessonId, int xpReward) async {
    if (completedLessons.contains(lessonId)) return false;
    completedLessons.add(lessonId);
    xp += xpReward;
    await _prefs?.setInt(_kXp, xp);
    await _prefs?.setStringList(_kLessons, completedLessons.toList());
    notifyListeners();
    return true;
  }

  Future<void> toggleBookmark(String lessonId) async {
    if (!bookmarkedLessons.remove(lessonId)) {
      bookmarkedLessons.add(lessonId);
    }
    await _prefs?.setStringList(_kBookmarks, bookmarkedLessons.toList());
    notifyListeners();
  }

  Future<void> resetAll() async {
    xp = 0;
    completed.clear();
    completedLessons.clear();
    bookmarkedLessons.clear();
    await _prefs?.remove(_kXp);
    await _prefs?.remove(_kProgress);
    await _prefs?.remove(_kLessons);
    await _prefs?.remove(_kBookmarks);
    notifyListeners();
  }
}
