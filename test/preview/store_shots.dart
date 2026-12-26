// 플레이스토어용 스크린샷(1080x1920)을 기기에서 찍는다. 봇이 실제 게임을 하다가 정한 순간에 멈춘다.
// flutter run --release -t test/preview/store_shots.dart
// adb pull /sdcard/Android/data/com.ant_revolution.ants_adventure/files/shots
// 저장 데이터를 덮어쓰므로 시험용 기기에서만 쓴다. 장면의 시드와 프레임은 find_moments.dart로 찾는다.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ants_adventure/engine/entities.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/model/catalog.dart';
import 'package:ants_adventure/model/profile.dart';
import 'package:ants_adventure/services/game_store.dart';
import 'package:ants_adventure/ui/closet_screen.dart';
import 'package:ants_adventure/ui/codex_screen.dart';
import 'package:ants_adventure/ui/game_screen.dart';
import 'package:ants_adventure/ui/home_screen.dart';
import 'package:ants_adventure/ui/lab_screen.dart';
import 'package:ants_adventure/ui/nest_screen.dart';
import 'package:ants_adventure/ui/reward_screen.dart';
import 'package:ants_adventure/ui/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../bot.dart';

const size = Size(405, 720);

/// 이름, 시드, 사건이 일어난 프레임, 그 뒤로 더 흘릴 프레임, 의상.
const moments = [
  ('near', 20, 983, 9, 'red'),
  ('buddy', 13, 3183, 16, 'soccer'),
  ('fever', 7, 5820, 26, 'dj'),
  ('giant', 16, 5645, 7, 'red'),
  ('magnet', 19, 6846, 46, 'cool'),
  ('rescue', 1, 2023, 14, 'leaf'),
  ('candy', 11, 7868, 10, 'space'),
  ('dandelion', 7, 6456, 34, 'berry'),
];

Profile sample() {
  final now = DateTime.now();
  final p = Profile()
    ..food = 3480
    ..totalFood = 10420
    ..xp = 7600
    ..bestScore = 48250
    ..bestMeters = 2140
    ..plays = 164
    ..totalMeters = 98000
    ..rescued = 742
    ..near = 518
    ..smash = 324
    ..fever = 208
    ..drawings = 3
    ..tutorialDone = true
    ..owned = {'red', 'leaf', 'ninja', 'soccer', 'berry', 'dj', 'cool'}
    ..roomLevels = {'storage': 4, 'nursery': 3, 'gym': 3, 'wing': 2, 'queen': 2}
    ..met = {for (final k in Kind.values) k.name: 12}
    ..attendance = 4
    ..gatherSince = now.millisecondsSinceEpoch - 3 * 3600 * 1000;
  p.refreshDay(now);
  p.missionProgress = [for (final m in p.missions) m.target * 2 ~/ 3];
  p.checkAchievements();
  p.claimedAchievements = {
    for (final a in achievements)
      if (p.unlocked.contains(a.id) && a.tenfoldOf == null) a.id,
  };
  return p;
}

final boundary = GlobalKey();
final screen = ValueNotifier<Widget>(const SizedBox());

Future<void> rest(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = GameStore();
  await store.load();
  store.profile = sample();
  runApp(MediaQuery(
    data: const MediaQueryData(
        size: size, devicePixelRatio: 1080 / 405, padding: EdgeInsets.only(top: 14)),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: FittedBox(
          child: SizedBox.fromSize(
            size: size,
            child: RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(
                    colorScheme:
                        ColorScheme.fromSeed(seedColor: Palette.orange)),
                home: ValueListenableBuilder(
                    valueListenable: screen, builder: (_, w, _) => w),
              ),
            ),
          ),
        ),
      ),
    ),
  ));

  final dir = Directory('${(await getExternalStorageDirectory())!.path}/shots');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
  Future<void> save(String name) async {
    final box = boundary.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final img = await box.toImage(pixelRatio: 1080 / 405);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    debugPrint('SHOT $name ${img.width}x${img.height}');
  }

  await rest(1000);
  store.profile.skin = 'red';
  for (final (name, w) in [
    ('home', HomeScreen(store)),
    ('achievements', RewardScreen(store)),
    ('closet', ClosetScreen(store)),
    ('nest', NestScreen(store)),
    ('codex', CodexScreen(store)),
    ('lab', LabScreen(store)),
  ]) {
    screen.value = KeyedSubtree(key: ValueKey(name), child: w);
    await rest(900);
    if (name == 'achievements') {
      ScrollPosition? pos;
      void find(Element e) {
        if (e is StatefulElement && e.state is ScrollableState) {
          pos ??= (e.state as ScrollableState).position;
        }
        e.visitChildren(find);
      }

      find(boundary.currentContext! as Element);
      for (var i = 0; i < 3; i++) {
        pos!.jumpTo(pos!.maxScrollExtent - 22);
        await rest(300);
      }
    }
    await save(name);
  }

  for (final (name, seed, frame, after, skin) in moments) {
    store.profile.skin = skin;
    final key = GlobalKey<GameScreenState>();
    screen.value = GameScreen(store,
        key: key,
        config: RunConfig(
            seed: seed, startBuddies: 3, powerBonus: 1.8, glideBonus: 28));
    await rest(700);
    final game = key.currentState!.game..pauseEngine();
    // 화면을 눌러 출발한 것과 같은 상태로 만든다.
    WidgetsBinding.instance.handlePointerEvent(const PointerDownEvent(
        pointer: 1, position: Offset(200, 450)));
    WidgetsBinding.instance.handlePointerEvent(
        const PointerUpEvent(pointer: 1, position: Offset(200, 450)));
    // find_moments.dart와 똑같은 출발 상태에서 시작한다.
    game.engine.antVy = 0;
    game.engine.sinceFlap = 9;
    game.engine.events.clear();
    final bot = Bot();
    void go(int n) {
      for (var i = 0; i < n; i++) {
        bot.decide(game.engine);
        // 반올림 때문에 한 스텝을 빠뜨리지 않도록 아주 조금 더 흘린다.
        game.update(1 / 60 + 1e-9);
      }
    }

    for (var done = 0; done < frame - 60; done += 120) {
      go((frame - 60 - done).clamp(0, 120));
      await rest(1);
    }
    await rest(2200);
    go(61 + after);
    game.stepEngine(stepTime: 0);
    await rest(650);
    final e = game.engine;
    debugPrint('AT $name ${e.meters}m over=${e.over} buddies=${e.buddies}');
    await save(name);
  }
  debugPrint('SHOTS DONE');
}
