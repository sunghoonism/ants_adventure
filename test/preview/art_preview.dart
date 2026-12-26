// 그림을 PNG로 뽑아 눈으로 확인하는 도구. 테스트 묶음에는 들어가지 않는다.
// flutter test test/preview/art_preview.dart --dart-define=OUT=C:/temp
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ants_adventure/engine/entities.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/engine/run_engine.dart';
import 'package:ants_adventure/game/run_game.dart';
import 'package:ants_adventure/model/catalog.dart';
import 'package:ants_adventure/render/ant_painter.dart';
import 'package:ants_adventure/render/creature_painter.dart';
import 'package:flame/extensions.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bot.dart';

const out = String.fromEnvironment('OUT');

Future<void> save(String name, int w, int h, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('sheets', (t) async {
    await t.runAsync(() async {
      final font = File('C:/Windows/Fonts/malgunbd.ttf');
      final loader = FontLoader('Roboto')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await loader.load();

      await save('sheet', 1200, 760, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 1200, 760),
            Paint()..color = const Color(0xFFA9DDF5));
        for (var i = 0; i < skins.length; i++) {
          c.save();
          c.translate(110 + (i % 6) * 195, 100 + (i ~/ 6) * 150);
          c.scale(2.6);
          paintAnt(c, skin: skins[i], t: 1 + i * 0.13, flying: i.isEven,
              gliding: i % 4 == 0);
          c.restore();
        }
        for (var i = 0; i < Kind.values.length; i++) {
          c.save();
          c.translate(110 + (i % 6) * 195, 440 + (i ~/ 6) * 190);
          c.scale(1.9);
          final e = Entity(Kind.values[i], 0, 0)..t = 0.4;
          if (e.kind == Kind.anteater) e.attack = 0.3;
          paintEntity(c, e);
          c.restore();
        }
      });

      const w = 360.0, h = 760.0;
      final engines = <RunEngine>[];
      for (final m in [70, 470, 900, 1290, 1700]) {
        final e = RunEngine(const RunConfig(seed: 11, startBuddies: 4));
        e.distance = 0;
        playWithBot(e, maxMeters: m);
        engines.add(e);
      }
      engines[2].giantT = 3;
      engines[4].feverT = 4;
      await save('zones', 5 * 370, 760, (c) {
        for (var i = 0; i < engines.length; i++) {
          final g = RunGame(engine: engines[i], skin: skins[i], onEvent: (_) {});
          g.onGameResize(Vector2(w, h));
          g.running = true;
          for (var k = 0; k < 20; k++) {
            g.update(1 / 60);
          }
          c.save();
          c.translate(i * 370, 0);
          g.render(c);
          c.restore();
        }
      });
    });
  });
}
