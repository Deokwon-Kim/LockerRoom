import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// DAU 50명 루틴: 오늘의 ILU 1분 루틴 상태 및 스페셜 프리패스 관리
class DailyRoutineService extends ChangeNotifier {
  DailyRoutineService._();
  static final DailyRoutineService instance = DailyRoutineService._();

  static const _keyDate = 'ilu_daily_routine_date';
  static const _keyQuiz = 'ilu_daily_routine_quiz';
  static const _keyLounge = 'ilu_daily_routine_lounge';
  static const _keyStudio = 'ilu_daily_routine_studio';
  static const _keyRewardClaimedDate = 'ilu_daily_routine_reward_date';
  static const _keySpecialPassCount = 'ilu_special_free_pass_count';

  bool _loaded = false;
  String _date = '';
  bool _quizDone = false;
  bool _loungeDone = false;
  bool _studioDone = false;
  int _specialPassCount = 0;

  bool get loaded => _loaded;
  bool get quizDone => _quizDone;
  bool get loungeDone => _loungeDone;
  bool get studioDone => _studioDone;
  int get completedCount =>
      (_quizDone ? 1 : 0) + (_loungeDone ? 1 : 0) + (_studioDone ? 1 : 0);
  bool get allCompleted => _quizDone && _loungeDone && _studioDone;
  int get specialPassCount => _specialPassCount;

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> ensureLoaded() async {
    final today = _todayKey();
    if (_loaded && _date == today) return;

    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(_keyDate) ?? '';
    _specialPassCount = prefs.getInt(_keySpecialPassCount) ?? 0;

    if (savedDate != today) {
      _date = today;
      _quizDone = false;
      _loungeDone = false;
      _studioDone = false;
      await prefs.setString(_keyDate, today);
      await prefs.setBool(_keyQuiz, false);
      await prefs.setBool(_keyLounge, false);
      await prefs.setBool(_keyStudio, false);
    } else {
      _date = savedDate;
      _quizDone = prefs.getBool(_keyQuiz) ?? false;
      _loungeDone = prefs.getBool(_keyLounge) ?? false;
      _studioDone = prefs.getBool(_keyStudio) ?? false;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> markQuizDone() async {
    await ensureLoaded();
    if (_quizDone) return;
    _quizDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyQuiz, true);
    await _grantPassIfAllDone(prefs);
    notifyListeners();
  }

  Future<void> markLoungeDone() async {
    await ensureLoaded();
    if (_loungeDone) return;
    _loungeDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLounge, true);
    await _grantPassIfAllDone(prefs);
    notifyListeners();
  }

  Future<void> markStudioDone() async {
    await ensureLoaded();
    if (_studioDone) return;
    _studioDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyStudio, true);
    await _grantPassIfAllDone(prefs);
    notifyListeners();
  }

  Future<void> _grantPassIfAllDone(SharedPreferences prefs) async {
    if (!allCompleted) return;
    final claimedDate = prefs.getString(_keyRewardClaimedDate) ?? '';
    if (claimedDate == _date) return;
    _specialPassCount += 1;
    await prefs.setString(_keyRewardClaimedDate, _date);
    await prefs.setInt(_keySpecialPassCount, _specialPassCount);
  }

  /// 루틴 완료로 받은 스페셜 프리패스가 있으면 1회 차감 후 true 반환
  Future<bool> consumeSpecialFreePass() async {
    await ensureLoaded();
    if (_specialPassCount <= 0) return false;
    _specialPassCount -= 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keySpecialPassCount, _specialPassCount);
    notifyListeners();
    return true;
  }
}
