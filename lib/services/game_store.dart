import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/run_engine.dart';
import '../model/catalog.dart';
import '../model/profile.dart';
import 'art_store.dart';
import 'play_games.dart';

/// 화면이 바라보는 하나뿐인 상태. 바뀔 때마다 기기에 저장한다.
class GameStore extends ChangeNotifier {
  static const _key = 'profile_v1';

  final PlayGames play;
  final ArtStore art = ArtStore();
  final DateTime Function() now;
  Profile profile = Profile();
  bool syncing = false;

  /// 순위표에서 가져온 라이벌. 게임 중에 "다음 라이벌"로 보여 준다.
  List<RankRow> rivals = const [];
  Timer? _cloudTimer;

  GameStore({PlayGames? play, this.now = DateTime.now})
      : play = play ?? PlayGames();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    profile = Profile.decode(prefs.getString(_key)) ?? Profile();
    profile.refreshDay(now());
    await art.load();
    notifyListeners();
  }

  /// 앱을 켠 뒤 뒤에서 조용히 로그인 상태를 확인하고 합친다.
  Future<void> connect({bool interactive = false}) async {
    if (!play.enabled || syncing) return;
    syncing = true;
    notifyListeners();
    final ok = interactive ? await play.signIn() : await play.restore();
    if (ok) {
      final cloud = Profile.decode(await play.loadCloud());
      if (cloud != null) {
        profile = Profile.merge(profile, cloud)..refreshDay(now());
      }
      await _saveLocal();
      await play.saveCloud(profile.encode());
      await play.unlock(profile.unlocked);
      await play.submit(profile.bestScore, daily: false);
      rivals = await play.top(daily: false);
    }
    syncing = false;
    notifyListeners();
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, profile.encode());
  }

  /// 진행 상황을 바꾸고 저장한다.
  T update<T>(T Function(Profile p) change) {
    final result = change(profile);
    final fresh = profile.checkAchievements();
    if (fresh.isNotEmpty) unawaited(play.unlock(fresh.map((a) => a.id)));
    profile.updatedAt = now().millisecondsSinceEpoch;
    unawaited(_saveLocal());
    _scheduleCloud();
    notifyListeners();
    return result;
  }

  // 클라우드는 너무 자주 쓰지 않도록 잠시 모았다가 보낸다.
  void _scheduleCloud() {
    if (!play.signedIn) return;
    _cloudTimer?.cancel();
    _cloudTimer = Timer(const Duration(seconds: 5), flushCloud);
  }

  Future<void> flushCloud() async {
    _cloudTimer?.cancel();
    await play.saveCloud(profile.encode());
  }

  RunResult finish(RunEngine run) {
    final result = update((p) => p.finishRun(run, now()));
    unawaited(play.unlock(result.unlocked.map((a) => a.id)));
    if (result.mode.name != 'custom') {
      unawaited(play.submit(result.score, daily: false));
      if (result.mode.name == 'daily') {
        unawaited(play.submit(result.score, daily: true));
      }
    }
    return result;
  }

  /// 날짜가 바뀐 채로 앱이 켜져 있을 때.
  void refreshDay() {
    if (profile.missionDay != dayKey(now())) update((p) => p.refreshDay(now()));
  }

  /// 홈에 빨간 점을 띄울지.
  bool get rewardWaiting {
    final p = profile;
    return p.attendanceReady(now()) ||
        [0, 1, 2].any(p.missionReady) ||
        p.missionBonusReady ||
        achievements.any((a) =>
            p.unlocked.contains(a.id) && !p.claimedAchievements.contains(a.id));
  }

  bool get nestReady =>
      rooms.any((r) {
        final c = profile.nextRoomCost(r.id);
        return c != null && profile.food >= c;
      }) ||
      profile.gathered(now()) >= 10;

  @override
  void dispose() {
    _cloudTimer?.cancel();
    super.dispose();
  }
}
