// 스토어 스크린샷에 쓸 장면(시드와 프레임)을 찾는다. store_shots.dart가 그 값을 쓴다.
// flutter test test/preview/find_moments.dart
import 'package:ants_adventure/engine/entities.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/engine/run_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bot.dart';

RunConfig shotConfig(int seed) =>
    RunConfig(seed: seed, startBuddies: 3, powerBonus: 1.8, glideBonus: 28);

void main() {
  for (var part = 0; part < 4; part++) {
    test('moments $part', () {
      final best = <String, (double, String)>{};
      for (var seed = 1 + part * 6; seed < 7 + part * 6; seed++) {
        final e = RunEngine(shotConfig(seed)), bot = Bot();
        for (var f = 0; !e.over && e.meters < 1900; f++) {
          bot.play(e);
          for (final ev in e.events) {
            final key = switch (ev.type) {
              EventType.fever => 'fever',
              EventType.buddy => 'buddy',
              EventType.near => 'near',
              EventType.power => ev.kind!.name,
              EventType.smash => e.giantT > 0 ? 'smash' : 'dashsmash',
              _ => null,
            };
            if (key == null) continue;
            final see = e.entities.where((x) => !x.dead && x.x > 0 && x.x < 390);
            final kinds = see.map((x) => x.kind).toSet().length;
            final value = e.buddies * 1.2 +
                kinds * 2 +
                see.where((x) => x.kind.isEnemy).length * 2 +
                see.where((x) => x.kind == Kind.cookie).length +
                (e.antY > 200 && e.antY < 470 ? 4 : 0);
            for (final k in [key, '$key/${e.zone.name}']) {
              if (value > (best[k]?.$1 ?? 0)) {
                best[k] = (value, 'seed $seed frame $f ${e.zone.name} ${e.meters}m '
                    'buddies ${e.buddies} y ${e.antY.round()} ${see.map((x) => x.kind.name).toSet()}');
              }
            }
          }
          e.events.clear();
        }
      }
      for (final b in best.entries) {
        // ignore: avoid_print
        print('MOMENT ${b.key} ${b.value.$1.toStringAsFixed(1)} ${b.value.$2}');
      }
    });
  }
}
