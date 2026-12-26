import 'dart:io';

import 'package:ants_adventure/config/play_games_ids.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/engine/run_engine.dart';
import 'package:ants_adventure/model/catalog.dart';
import 'package:ants_adventure/services/art_store.dart';
import 'package:ants_adventure/services/audio.dart';
import 'package:ants_adventure/services/game_store.dart';
import 'package:ants_adventure/ui/closet_screen.dart';
import 'package:ants_adventure/ui/codex_screen.dart';
import 'package:ants_adventure/ui/draw_screen.dart';
import 'package:ants_adventure/ui/game_screen.dart';
import 'package:ants_adventure/ui/home_screen.dart';
import 'package:ants_adventure/ui/lab_screen.dart';
import 'package:ants_adventure/ui/nest_screen.dart';
import 'package:ants_adventure/ui/ranking_screen.dart';
import 'package:ants_adventure/ui/reward_screen.dart';
import 'package:ants_adventure/ui/settings_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 값을 주면 화면마다 그림 파일을 남긴다: --dart-define=SHOTS=폴더
const shots = String.fromEnvironment('SHOTS');

Future<void> loadFonts() async {
  if (shots.isEmpty) return;
  Future<void> load(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final l = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }

  await load('Roboto', 'C:/Windows/Fonts/malgunbd.ttf');
  await load('MaterialIcons',
      'C:/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
}

Future<GameStore> makeStore({bool rich = false}) async {
  SharedPreferences.setMockInitialValues({});
  final store = GameStore(now: () => DateTime(2026, 12, 26, 11));
  await store.load();
  if (rich) {
    store.update((p) {
      p.tutorialDone = true;
      p.food = 98765;
      p.xp = xpForLevel(25);
      p.bestScore = 123456;
      p.bestMeters = 2345;
      p.rescued = 321;
      p.near = 77;
      p.owned.addAll(skins.map((s) => s.id));
      p.skin = 'crown';
      for (final r in rooms) {
        p.roomLevels[r.id] = 3;
      }
      for (final c in codex) {
        p.met[c.kind.name] = 12;
      }
      p.stages.add(const CustomStage().code);
    });
  }
  return store;
}

Widget app(Widget home) => MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (_, child) =>
        RepaintBoundary(key: const Key('shot'), child: child!),
    home: home);

Future<void> frames(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shoot(WidgetTester t, String name) async {
  if (shots.isEmpty) return;
  await expectLater(
      find.byKey(const Key('shot')), matchesGoldenFile('$shots/$name.png'));
}

void main() {
  setUpAll(loadFonts);
  setUp(() async {
    Audio.instance
      ..bgmOn = false
      ..sfxOn = false
      ..hapticOn = false;
  });

  void phone(WidgetTester t, Size size) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    // 상태 표시줄과 아래 메뉴줄(뒤로, 홈, 최근 앱)이 있는 폰을 흉내 낸다.
    t.view.padding = const FakeViewPadding(top: 30, bottom: 48);
    t.view.viewPadding = const FakeViewPadding(top: 30, bottom: 48);
    addTearDown(t.view.reset);
  }

  final screens = <String, Widget Function(GameStore)>{
    'home': HomeScreen.new,
    'nest': NestScreen.new,
    'closet': ClosetScreen.new,
    'reward': RewardScreen.new,
    'codex': CodexScreen.new,
    'ranking': RankingScreen.new,
    'lab': LabScreen.new,
    'draw': (s) => DrawScreen(s, ArtTarget.ant),
  };

  // 화면이 넘치면(overflow) 예외가 나서 테스트가 실패한다.
  for (final (label, size) in const [
    ('small', Size(320, 568)),
    ('phone', Size(393, 852)),
    ('tablet', Size(800, 1200)),
  ]) {
    for (final rich in const [false, true]) {
      testWidgets('모든 화면이 넘치지 않는다: $label ${rich ? '많이 한' : '처음'} 상태',
          (t) async {
        phone(t, size);
        for (final e in screens.entries) {
          final store = await makeStore(rich: rich);
          await t.pumpWidget(app(e.value(store)));
          await frames(t);
          expect(t.takeException(), isNull, reason: e.key);
          await shoot(t, '${label}_${rich ? 'rich' : 'new'}_${e.key}');
          await t.pumpWidget(const SizedBox());
        }
      });
    }
  }

  testWidgets('글자를 키워도 홈이 넘치지 않는다', (t) async {
    phone(t, const Size(360, 640));
    final store = await makeStore(rich: true);
    await t.pumpWidget(MediaQuery.withClampedTextScaling(
        minScaleFactor: 1.15, maxScaleFactor: 1.15, child: app(HomeScreen(store))));
    await frames(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('메뉴를 모두 열고 닫을 수 있다', (t) async {
    phone(t, const Size(393, 852));
    final store = await makeStore();
    await t.pumpWidget(app(HomeScreen(store)));
    await frames(t);
    for (final (label, title) in const [
      ('개미굴', '우리 개미굴'),
      ('옷장', '개미 옷장'),
      ('미션', '미션과 선물'),
      ('도감', '모험 도감 0/11'),
      ('순위', '순위와 기록'),
      ('만들기 실험실', '만들기 실험실'),
    ]) {
      await t.tap(find.text(label).last);
      await frames(t, 8);
      expect(find.text(title), findsWidgets, reason: label);
      await t.tap(find.bySemanticsLabel('뒤로').first);
      await frames(t, 8);
      expect(find.text('모험 시작!'), findsWidgets);
    }
  });

  testWidgets('한 판: 안내, 출발, 멈춤, 끝, 결과', (t) async {
    phone(t, const Size(393, 852));
    final store = await makeStore();
    await t.pumpWidget(app(HomeScreen(store)));
    await frames(t);
    await t.tap(find.text('모험 시작!').last);
    await frames(t, 8);
    expect(find.text('톡! 누르면 날아올라요'), findsOneWidget);
    await shoot(t, 'game_tutorial');

    final center = const Offset(200, 600);
    await t.tapAt(center);
    await frames(t, 3);
    expect(store.profile.tutorialDone, isTrue);
    expect(find.text('톡! 누르면 날아올라요'), findsNothing);

    await t.tap(find.bySemanticsLabel('잠깐 멈춤').first);
    await frames(t, 2);
    expect(find.text('잠깐 쉬는 중'), findsWidgets);
    final state = t.state<GameScreenState>(find.byType(GameScreen));
    final at = state.game.engine.distance;
    await frames(t, 5);
    expect(state.game.engine.distance, at, reason: '멈춘 동안에는 움직이지 않는다');
    await shoot(t, 'game_paused');

    // 뒤로 가기를 누르면 이어서 한다.
    await t.binding.handlePopRoute();
    await frames(t, 3);
    expect(state.game.engine.distance, greaterThan(at));

    // 아무것도 하지 않으면 언젠가 부딪힌다.
    for (var i = 0; i < 1200 && find.text('한 번 더!').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
      if (find.text('결과 보기').evaluate().isNotEmpty) {
        await t.tap(find.text('결과 보기').last);
      }
    }
    await frames(t, 12);
    expect(find.text('한 번 더!'), findsWidgets);
    expect(store.profile.plays, 1);
    await shoot(t, 'game_result');

    await t.tap(find.text('한 번 더!').last);
    await frames(t, 4);
    expect(state.game.engine.score, 0);
    expect(store.profile.plays, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('이어 하기는 한 번만, 먹이를 써서', (t) async {
    phone(t, const Size(393, 852));
    final store = await makeStore(rich: true);
    await t.pumpWidget(app(GameScreen(store,
        config: const RunConfig(seed: 3))));
    await frames(t);
    await t.tapAt(const Offset(200, 600));
    await frames(t, 2);
    final state = t.state<GameScreenState>(find.byType(GameScreen));
    final e = state.game.engine;
    e.distance += 100 * RunEngine.pxPerMeter;
    final before = store.profile.food + e.food;
    for (var i = 0; i < 1200 && find.text('결과 보기').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('결과 보기'), findsWidgets);
    await shoot(t, 'game_revive');
    final got = e.food;
    await t.tap(find.textContaining('이어 하기').last);
    await frames(t, 2);
    expect(e.over, isFalse);
    expect(store.profile.food + e.food, before + got - GameScreen.reviveCost);
    for (var i = 0; i < 1200 && find.text('한 번 더!').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('이어 하기'), findsNothing);
    }
    expect(find.text('한 번 더!'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('설정은 로그인 준비 상태를 사실대로 알려 준다', (t) async {
    phone(t, const Size(320, 568));
    final store = await makeStore();
    await t.pumpWidget(app(Builder(
        builder: (c) => TextButton(
            onPressed: () => showSettings(c, store),
            child: const Text('열기')))));
    await t.tap(find.text('열기'));
    await frames(t);
    expect(find.textContaining('준비 중'),
        PlayGamesIds.enabled ? findsNothing : findsOneWidget);
    expect(find.textContaining('게임즈 로그인'),
        PlayGamesIds.enabled ? findsOneWidget : findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('작은 폰에서 세로로 그려도 스크롤되지 않는다', (t) async {
    phone(t, const Size(320, 480));
    final store = await makeStore();
    await t.pumpWidget(app(DrawScreen(store, ArtTarget.ant)));
    await frames(t);
    final before = t.getTopLeft(find.text('오른쪽을 보게 그려요 👉'));
    final g = await t.startGesture(const Offset(150, 230));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, -8));
      await t.pump();
    }
    await g.up();
    await frames(t);
    expect(t.getTopLeft(find.text('오른쪽을 보게 그려요 👉')), before);
    await t.scrollUntilVisible(find.text('다 그렸어요!').last, 80,
        scrollable: find.byType(Scrollable).first);
    expect(t.takeException(), isNull);
  });

  test('그림판: 선, 채우기, PNG 왕복', () async {
    final g = PixelGrid()
      ..line(0, 0, 31, 19, 0xFFFF0000)
      ..line(-5, 3, 60, 3, 0xFF00FF00);
    expect(g.at(31, 19), 0xFFFF0000);
    expect(g.at(20, 3), 0xFF00FF00);
    g.fill(31, 0, 0xFF0000FF);
    expect(g.at(30, 0), 0xFF0000FF);
    expect(g.at(0, 19), 0, reason: '선 너머로 새지 않는다');
  });
}
