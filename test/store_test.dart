import 'dart:convert';
import 'dart:io';

import 'package:ants_adventure/config/play_games_ids.dart';
import 'package:ants_adventure/engine/entities.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/engine/run_engine.dart';
import 'package:ants_adventure/model/catalog.dart';
import 'package:ants_adventure/model/profile.dart';
import 'package:ants_adventure/services/art_store.dart';
import 'package:ants_adventure/services/game_store.dart';
import 'package:ants_adventure/services/play_games.dart';
import 'package:ants_adventure/ui/draw_screen.dart';
import 'package:ants_adventure/ui/game_screen.dart';
import 'package:ants_adventure/ui/ranking_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bot.dart';

/// Play 게임즈 서버 흉내.
class FakePlay extends PlayGames {
  final bool accept;
  bool auto;
  String? cloud;
  final List<(int, bool)> scores = [];
  final Set<String> achieved = {};
  FakePlay({this.accept = true, this.auto = false, this.cloud});

  bool _in(bool ok) {
    if (ok) {
      playerId = 'me';
      playerName = '도담';
    }
    return ok;
  }

  @override
  bool get enabled => true;
  @override
  Future<bool> restore() async => _in(auto);
  @override
  Future<bool> signIn() async => _in(accept);
  @override
  Future<String?> loadCloud() async => signedIn ? cloud : null;
  @override
  Future<void> saveCloud(String data) async {
    if (signedIn) cloud = data;
  }

  @override
  Future<void> submit(int score, {required bool daily}) async {
    if (signedIn) scores.add((score, daily));
  }

  @override
  Future<void> unlock(Iterable<String> ids) async {
    if (signedIn) achieved.addAll(ids);
  }

  @override
  Future<List<RankRow>> top({required bool daily, bool friends = false}) async =>
      signedIn
          ? const [
              RankRow(1, '번개 개미', 900),
              RankRow(2, '도담', 500, me: true),
              RankRow(3, '느림보', 300),
            ]
          : const [];
}

Future<GameStore> storeWith(FakePlay play) async {
  SharedPreferences.setMockInitialValues({});
  final s = GameStore(play: play, now: () => DateTime(2026, 12, 26, 11));
  await s.load();
  addTearDown(s.dispose);
  return s;
}

RunEngine played(RunConfig c) {
  final e = RunEngine(c);
  playWithBot(e, maxMeters: 80);
  return e;
}

void main() {
  test('업적 연결표가 게임 속 업적과 빠짐없이 맞는다', () {
    expect(PlayGamesIds.achievements.keys.toSet(),
        achievements.map((a) => a.id).toSet());
  });

  test('로그인하지 않아도 저장되고 다시 켜면 이어진다', () async {
    final s = await storeWith(FakePlay(accept: false));
    await s.connect();
    s.finish(played(const RunConfig(seed: 5)));
    await Future<void>.delayed(Duration.zero);
    expect(s.play.signedIn, isFalse);
    final again = GameStore(play: FakePlay(), now: s.now);
    await again.load();
    expect(again.profile.plays, 1);
    expect(again.profile.bestScore, s.profile.bestScore);
    expect(again.profile.bestScore, greaterThan(0));
  });

  test('예전 버전에서 그린 그림이 업데이트 뒤에도 나온다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('ants_art');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/old.png');
    await file.writeAsBytes(await (PixelGrid()..fill(0, 0, 0xFFFF0000)).toPng());
    SharedPreferences.setMockInitialValues({
      'GameObjectType.bee': file.path,
      'GameObjectType.ant': '${dir.path}/missing.png',
      'bgm_enabled': false,
    });
    final s = GameStore(play: FakePlay());
    await s.load();
    expect(s.art.enemies.keys, [Kind.bee]);
    expect(s.art.images.containsKey(ArtTarget.ant), isFalse);
  });

  test('저장 파일이 망가져도 새로 시작한다', () async {
    SharedPreferences.setMockInitialValues({'profile_v1': '{oops'});
    final s = GameStore(play: FakePlay());
    await s.load();
    expect(s.profile.plays, 0);
  });

  test('로그인하면 클라우드와 합치고 점수와 업적을 올린다', () async {
    final old = Profile()
      ..bestScore = 7777
      ..plays = 40
      ..owned = {'red', 'ninja'};
    final play = FakePlay(cloud: old.encode());
    final s = await storeWith(play);
    s.finish(played(const RunConfig(seed: 5)));
    await s.connect(interactive: true);
    expect(s.profile.bestScore, 7777);
    expect(s.profile.owned, contains('ninja'));
    expect(jsonDecode(play.cloud!)['bestScore'], 7777);
    expect(play.scores, contains((7777, false)));
    expect(play.achieved, contains('first_flight'));
    expect(s.rivals, hasLength(3));
  });

  test('오늘의 도전만 오늘 순위표에, 실험실 점수는 어디에도 안 올린다', () async {
    final play = FakePlay(auto: true);
    final s = await storeWith(play);
    await s.connect();
    play.scores.clear();
    s.finish(played(RunConfig.daily(DateTime(2026, 12, 26))));
    expect(play.scores.map((e) => e.$2), containsAll([true, false]));
    play.scores.clear();
    s.finish(played(const RunConfig(
        seed: 5, mode: RunMode.custom, stage: CustomStage())));
    expect(play.scores, isEmpty);
    final n = s.profile.plays;
    s.finish(played(const RunConfig(seed: 5)));
    expect(play.scores.single.$2, isFalse);
    expect(s.profile.plays, greaterThan(n));
  });

  test('라이벌은 바로 위 사람, 없으면 내 기록', () async {
    final s = await storeWith(FakePlay(auto: true));
    expect(nextRival(s, 10, RunMode.adventure, 50), contains('내 최고 기록'));
    await s.connect();
    expect(nextRival(s, 10, RunMode.adventure, 50), '느림보 300');
    expect(nextRival(s, 400, RunMode.adventure, 50), '번개 개미 900');
    expect(nextRival(s, 1000, RunMode.adventure, 50), isNull);
    expect(nextRival(s, 10, RunMode.custom, 50), isNull);
  });

  testWidgets('순위 화면에서 로그인하면 순위가 보인다', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(393, 1400);
    addTearDown(t.view.reset);
    final s = await storeWith(FakePlay());
    await t.pumpWidget(MaterialApp(home: RankingScreen(s)));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('번개 개미'), findsNothing);
    await t.tap(find.textContaining('로그인').last);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('번개 개미'), findsOneWidget);
    expect(find.text('🎮 도담 님'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
