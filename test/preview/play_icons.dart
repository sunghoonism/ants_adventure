// Play Console에 올리는 업적/순위표 아이콘과 그래픽을 PNG로 만든다. 테스트 묶음에는 들어가지 않는다.
// flutter test test/preview/play_icons.dart --dart-define=OUT=C:/temp
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ants_adventure/engine/entities.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/engine/run_engine.dart';
import 'package:ants_adventure/model/catalog.dart';
import 'package:ants_adventure/render/achievement_icon.dart';
import 'package:ants_adventure/render/ant_painter.dart';
import 'package:ants_adventure/render/creature_painter.dart';
import 'package:ants_adventure/render/scenery_painter.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const out = String.fromEnvironment('OUT');

Future<void> save(String name, int w, int h, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('icons', (t) async {
    await t.runAsync(() async {
      final font = File('C:/Windows/Fonts/malgunbd.ttf');
      await (FontLoader('Roboto')
            ..addFont(
                Future.value(ByteData.sublistView(font.readAsBytesSync()))))
          .load();

      final ids = [
        for (final a in achievements) a.id,
        'lb_best',
        'lb_daily',
        'game_icon',
      ];
      for (final id in ids) {
        await save(id, 512, 512, (c) => paintGameIcon(c, id));
      }

      final zones = RunEngine(const RunConfig(seed: 11));
      await save('feature', 1024, 500, (c) {
        paintScenery(c, const Rect.fromLTWH(0, 0, 1024, 560),
            distance: 700, t: 1, zoneAt: zones.zoneAt);
        void at(double x, double y, double k, void Function() f) {
          c.save();
          c.translate(x, y);
          c.scale(k);
          f();
          c.restore();
        }

        for (var i = 0; i < 4; i++) {
          at(215.0 - i * 62, 330 + (i.isEven ? 14 : -10), 2.5,
              () => paintBuddy(c, i * 0.3, i));
        }
        at(345, 300, 3.9, () => paintAnt(c, skin: skins[0], t: 1.1, flying: true));
        at(905, 395, 2.6, () => paintEntity(c, Entity(Kind.bee, 0, 0)..t = 0.4));
        for (final (x, y) in const [(500.0, 420.0), (565.0, 435.0), (630.0, 420.0)]) {
          at(x, y, 2, () => paintEntity(c, Entity(Kind.crumb, 0, 0)..t = 0.4));
        }
        void title(String s, double y, double size, Color color) {
          for (final stroke in [true, false]) {
            final p = TextPainter(
                textDirection: TextDirection.ltr,
                text: TextSpan(
                    text: s,
                    style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: size,
                        foreground: Paint()
                          ..style =
                              stroke ? PaintingStyle.stroke : PaintingStyle.fill
                          ..strokeWidth = size * 0.2
                          ..strokeJoin = StrokeJoin.round
                          ..color = stroke ? ink : color)))
              ..layout();
            p.paint(c, Offset(735 - p.width / 2, y - p.height / 2));
          }
        }

        title('개미의 모험', 175, 92, const Color(0xFFFFE34D));
        title('친구들과 함께 날아라!', 272, 36, const Color(0xFFFFFFFF));
      });

      final names = Directory(out)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png') &&
              !f.path.contains('sheet') && !f.path.contains('feature'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      final images = <ui.Image>[];
      for (final f in names) {
        final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
        images.add((await codec.getNextFrame()).image);
      }
      await save('sheet', 6 * 200, 4 * 200, (c) {
        for (var i = 0; i < images.length; i++) {
          c.save();
          c.translate((i % 6) * 200.0, (i ~/ 6) * 200.0);
          c.clipPath(Path()..addOval(const Rect.fromLTWH(4, 4, 192, 192)));
          c.scale(200 / 512);
          c.drawImage(images[i], Offset.zero, Paint()..filterQuality = FilterQuality.medium);
          c.restore();
        }
      });
    });
  });
}
