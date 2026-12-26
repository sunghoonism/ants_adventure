import 'package:flutter/foundation.dart';
import 'package:games_services/games_services.dart';

import '../config/play_games_ids.dart';

class RankRow {
  final int rank, score;
  final String name;
  final bool me;
  const RankRow(this.rank, this.name, this.score, {this.me = false});
}

/// Google Play 게임즈 로그인, 순위표, 업적, 클라우드 저장.
///
/// 로그인하지 않았거나 인터넷이 없어도 예외를 던지지 않는다.
class PlayGames {
  static const _save = 'ants_adventure_profile';

  String? playerId;
  String? playerName;
  bool get enabled => PlayGamesIds.enabled;
  bool get signedIn => playerId != null;

  Future<T?> _try<T>(String what, Future<T?> Function() f) async {
    try {
      return await f().timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('Play 게임즈 $what 실패: $e');
      return null;
    }
  }

  /// 앱을 켤 때 Play 게임즈가 자동 로그인했는지 확인한다. 창을 띄우지 않는다.
  Future<bool> restore() async {
    if (!enabled) return false;
    if (await _try('확인', () => GameAuth.isSignedIn) != true) return false;
    return _loadPlayer();
  }

  Future<bool> signIn() async {
    if (!enabled) return false;
    await _try('로그인', () => GameAuth.signIn(ignoreImages: true));
    if (await _try('확인', () => GameAuth.isSignedIn) != true) return false;
    return _loadPlayer();
  }

  Future<bool> _loadPlayer() async {
    playerId = await _try('플레이어', Player.getPlayerID);
    playerName = await _try('이름', Player.getPlayerName);
    return signedIn;
  }

  Future<String?> loadCloud() async => signedIn
      ? _try('불러오기', () => SaveGame.loadGame(name: _save))
      : null;

  Future<void> saveCloud(String data) async {
    if (!signedIn) return;
    await _try('저장', () => SaveGame.saveGame(data: data, name: _save));
  }

  static String _board(bool daily) =>
      daily ? PlayGamesIds.dailyLeaderboard : PlayGamesIds.bestLeaderboard;

  Future<void> submit(int score, {required bool daily}) async {
    if (!signedIn || score <= 0 || _board(daily).isEmpty) return;
    await _try(
        '점수 등록',
        () => Leaderboards.submitScore(
            score: Score(androidLeaderboardID: _board(daily), value: score)));
  }

  Future<List<RankRow>> top({required bool daily, bool friends = false}) async {
    if (!signedIn || _board(daily).isEmpty) return const [];
    final rows = await _try(
        '순위',
        () => Leaderboards.loadLeaderboardScores(
              androidLeaderboardID: _board(daily),
              scope: friends ? PlayerScope.friendsOnly : PlayerScope.global,
              timeScope: daily ? TimeScope.today : TimeScope.allTime,
              maxResults: 20,
              forceRefresh: true,
              ignoreImages: true,
            ));
    return [
      for (final r in rows ?? const <LeaderboardScoreData>[])
        RankRow(r.rank, r.scoreHolder.displayName, r.rawScore,
            me: r.scoreHolder.playerID == playerId),
    ];
  }

  Future<void> showLeaderboards() async =>
      _try('순위표 열기', Leaderboards.showLeaderboards);

  Future<void> unlock(Iterable<String> ids) async {
    if (!signedIn) return;
    for (final id in ids) {
      final remote = PlayGamesIds.achievements[id] ?? '';
      if (remote.isEmpty) continue;
      await _try(
          '업적',
          () => Achievements.unlock(
              achievement: Achievement(androidID: remote, percentComplete: 100)));
    }
  }

  Future<void> showAchievements() async =>
      _try('업적 열기', Achievements.showAchievements);
}
