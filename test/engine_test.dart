import 'dart:math' as math;

import 'package:ants_adventure/engine/course.dart';
import 'package:ants_adventure/engine/entities.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/engine/run_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bot.dart';

void main() {
  test('같은 시드와 입력이면 결과가 같다', () {
    RunEngine run() {
      final e = RunEngine(RunConfig.daily(DateTime(2026, 12, 26)));
      for (var i = 0; i < 3000 && !e.over; i++) {
        if (i % 31 == 0) e.press();
        if (i % 31 == 9) e.release();
        e.tick();
      }
      return e;
    }

    final a = run(), b = run();
    expect(a.score, b.score);
    expect(a.distance, b.distance);
    expect(a.food, b.food);
  });

  test('오늘의 도전은 날짜마다 코스가 다르다', () {
    List<double> course(DateTime d) {
      final out = <Planned>[];
      Course(RunConfig.daily(d)).extend(20000, out);
      return [for (final p in out) p.arrival + p.y];
    }

    expect(course(DateTime(2026, 12, 26)), course(DateTime(2026, 12, 26)));
    expect(course(DateTime(2026, 12, 26)),
        isNot(course(DateTime(2026, 12, 27))));
  });

  test('가만히 있어도 첫 40m 안에는 죽지 않는다', () {
    for (var seed = 0; seed < 60; seed++) {
      final e = RunEngine(RunConfig(seed: seed));
      while (!e.over && e.meters < 40) {
        e.tick();
      }
      expect(e.over, isFalse, reason: 'seed $seed');
    }
  });

  test('친구가 있으면 친구가 대신 떨어지고, 없으면 끝난다', () {
    final e = RunEngine(const RunConfig(seed: 1, startBuddies: 1));
    e.entities.add(Entity(Kind.bee, RunEngine.antX, e.antY));
    e.tick();
    expect(e.over, isFalse);
    expect(e.buddies, 0);
    expect(e.invuln, greaterThan(1));
    // 무적 시간에는 다시 맞지 않는다.
    e.entities.add(Entity(Kind.bee, RunEngine.antX, e.antY));
    e.tick();
    expect(e.over, isFalse);
    e.invuln = 0;
    e.entities.add(Entity(Kind.bee, RunEngine.antX, e.antY));
    e.tick();
    expect(e.over, isTrue);
  });

  test('이어 하기는 모험에서 한 번만 된다', () {
    final e = RunEngine(const RunConfig(seed: 1))..over = true;
    e.revive();
    expect(e.over, isFalse);
    e.over = true;
    e.revive();
    expect(e.over, isTrue);
    final d = RunEngine(RunConfig.daily(DateTime(2026)))..over = true;
    d.revive();
    expect(d.over, isTrue);
  });

  test('페로몬이 가득 차면 피버가 되고 점수 배율이 두 배', () {
    final e = RunEngine(const RunConfig(seed: 1, startBuddies: 2));
    final before = e.multiplier;
    e.pheromone = 0.99;
    e.entities.add(Entity(Kind.cookie, RunEngine.antX, e.antY));
    e.tick();
    expect(e.feverT, greaterThan(6));
    expect(e.multiplier, closeTo(before * 2, 1e-9));
  });

  test('대왕 빵을 먹으면 적을 날려 버린다', () {
    final e = RunEngine(const RunConfig(seed: 1));
    e.entities.add(Entity(Kind.bread, RunEngine.antX, e.antY));
    e.tick();
    expect(e.giantT, greaterThan(4));
    e.entities.add(Entity(Kind.car, RunEngine.antX, e.antY));
    e.tick();
    expect(e.over, isFalse);
    expect(e.smashCount, 1);
  });

  test('자동차와 비행기가 공원에 나온다', () {
    final out = <Planned>[];
    Course(const RunConfig(seed: 3)).extend(24000, out);
    final city = out.where((p) => p.arrival > 16000).map((p) => p.kind).toSet();
    expect(city, containsAll([Kind.car, Kind.airplane]));
  });

  group('코스 코드', () {
    test('모든 값이 코드로 갔다가 그대로 돌아온다', () {
      final r = math.Random(5);
      for (var i = 0; i < 3000; i++) {
        final s = CustomStage(
          speed: r.nextInt(11),
          gravity: r.nextInt(11),
          size: r.nextInt(11),
          enemies: List.generate(6, (_) => r.nextInt(4)),
          food: r.nextInt(4),
          zone: r.nextInt(6),
        );
        final back = CustomStage.parse(s.code.toLowerCase())!;
        expect(back.code, s.code);
        expect(back.speed, s.speed);
        expect(back.enemies, s.enemies);
        expect(back.zone, s.zone);
      }
    });

    test('틀린 코드는 받아들이지 않는다', () {
      expect(CustomStage.parse(''), isNull);
      expect(CustomStage.parse('ABCD'), isNull);
      final code = const CustomStage().code;
      final last = code[code.length - 1] == '2' ? '3' : '2';
      expect(CustomStage.parse(code.substring(0, code.length - 1) + last),
          isNull);
    });
  });

  test('봇: 1500m까지 피할 길이 항상 있다', () {
    final results = <int, String>{};
    var reached = 0;
    for (var seed = 1; seed <= 24; seed++) {
      final e = playWithBot(RunEngine(RunConfig(seed: seed)), maxMeters: 1500);
      results[seed] =
          '${e.meters}m score=${e.score} food=${e.food} near=${e.nearCount} '
          'buddies=${e.rescued} fever=${e.feverCount} ${e.time.round()}s';
      if (!e.over) reached++;
    }
    results.forEach((k, v) => printOnFailure('seed $k: $v'));
    // ignore: avoid_print
    print('봇 완주 $reached/24, 예: ${results[1]} / ${results[2]}');
    expect(reached, greaterThanOrEqualTo(22));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
