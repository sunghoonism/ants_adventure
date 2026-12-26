import 'dart:math' as math;

import 'entities.dart';
import 'run_config.dart';
import 'run_engine.dart';

/// 개미 위치에 도착할 시점(코스 거리)으로 예약된 등장물.
class Planned {
  final double arrival;
  final Kind kind;
  final double y;
  final double extraSpeed;
  final double wobble;
  const Planned(this.arrival, this.kind, this.y,
      {this.extraSpeed = 0, this.wobble = 0});
}

/// 시드로 코스를 이어 붙인다. 같은 시드는 언제나 같은 코스를 만든다.
///
/// 모든 패턴은 피할 길을 남기고, 먹이는 그 길을 따라 놓아 안내 역할을 한다.
class Course {
  final RunConfig config;
  final math.Random _rng;
  double _cursor = 520;
  double _nextBuddy = 1800;
  double _nextPower = 4200;
  Kind? _last;

  Course(this.config) : _rng = math.Random(config.seed);

  static const double top = 70;
  static const double ground = RunEngine.groundY;

  double _r(double a, double b) => a + _rng.nextDouble() * (b - a);

  Zone zoneAt(double d) {
    final fixed = config.stage?.zone;
    if (fixed != null && fixed < Zone.values.length) return Zone.values[fixed];
    return RunEngine.zoneAtDistance(d);
  }

  /// [until]까지의 등장물을 [out]에 추가한다.
  void extend(double until, List<Planned> out) {
    while (_cursor < until) {
      _addPattern(out);
    }
  }

  void _addPattern(List<Planned> out) {
    final m = _cursor / RunEngine.pxPerMeter;
    final hard = math.min(1.0, m / 1800);
    // 아주 빨라진 뒤에도 피할 시간이 남도록 간격을 최소 0.85초 거리로 둔다.
    final gap = math.max(
        430 - 90 * hard, RunEngine.baseSpeedAt(_cursor) * 0.85);

    if (_cursor >= _nextBuddy) {
      _nextBuddy = _cursor + _r(4200, 6200);
      final y = _r(180, 430);
      out.add(Planned(_cursor + 120, Kind.buddy, y));
      _foodLine(out, _cursor - 60, 3, y);
      _cursor += 320;
      return;
    }
    if (_cursor >= _nextPower) {
      _nextPower = _cursor + _r(6500, 9500);
      const powers = [Kind.magnet, Kind.bread, Kind.dandelion];
      out.add(Planned(_cursor + 100, powers[_rng.nextInt(3)], _r(160, 440)));
      _cursor += 300;
      return;
    }

    final enemy = _pickEnemy(m);
    if (enemy == null) {
      _restFood(out);
      return;
    }
    _last = enemy;
    switch (enemy) {
      case Kind.bee:
        _bees(out, hard, gap);
      case Kind.anteater:
        _anteater(out, hard, gap);
      case Kind.spider:
        _spider(out, hard, gap);
      case Kind.frog:
        _frog(out, hard, gap);
      case Kind.car:
        _car(out, hard, gap);
      default:
        _airplane(out, hard, gap);
    }
  }

  Kind? _pickEnemy(double m) {
    final stage = config.stage;
    final weights = <Kind, int>{};
    if (stage != null) {
      for (var i = 0; i < enemyKinds.length; i++) {
        weights[enemyKinds[i]] = stage.enemies[i] * 2;
      }
      if (weights.values.every((w) => w == 0)) return null;
      if (_rng.nextInt(6) < stage.food) return null;
    } else {
      // 처음 40m는 먹이만 나와 조작을 익힌다.
      if (m < 40) return null;
      if (_rng.nextDouble() < 0.24 - 0.12 * math.min(1.0, m / 1800)) return null;
      switch (zoneAt(_cursor)) {
        case Zone.forest:
          weights.addAll({Kind.bee: 5, Kind.anteater: 4});
          if (m > 150) weights[Kind.spider] = 2;
        case Zone.sunset:
          weights.addAll({Kind.bee: 4, Kind.frog: 5, Kind.spider: 2});
        case Zone.city:
          weights.addAll({Kind.car: 5, Kind.airplane: 4, Kind.bee: 2});
        case Zone.night:
          weights.addAll({Kind.spider: 5, Kind.anteater: 3, Kind.frog: 3});
        case Zone.candy:
          for (final k in enemyKinds) {
            weights[k] = 2;
          }
      }
      // 같은 적이 이어지면 지루하므로 확률을 줄인다.
      final last = _last;
      if (last != null && weights.containsKey(last)) {
        weights[last] = math.max(1, weights[last]! ~/ 2);
      }
    }
    var pick = _rng.nextInt(weights.values.fold(0, (a, b) => a + b));
    for (final e in weights.entries) {
      pick -= e.value;
      if (pick < 0) return e.key;
    }
    return null;
  }

  void _foodLine(List<Planned> out, double at, int n, double y) {
    for (var i = 0; i < n; i++) {
      out.add(Planned(at + i * 34, Kind.crumb, y));
    }
  }

  void _foodArc(List<Planned> out, double center, double peakY, {int n = 7}) {
    for (var i = 0; i < n; i++) {
      final p = i / (n - 1);
      final y = ground - 30 - math.sin(p * math.pi) * (ground - 30 - peakY);
      out.add(Planned(center + (p - 0.5) * (n * 36), Kind.crumb, y));
    }
  }

  void _restFood(List<Planned> out) {
    final amount = config.stage?.food ?? 2;
    if (amount == 0) {
      _cursor += 300;
      return;
    }
    switch (_rng.nextInt(4)) {
      case 0:
        _foodArc(out, _cursor + 160, _r(240, 380), n: 9);
      case 1:
        final c = _r(260, 400);
        for (var i = 0; i < 11; i++) {
          out.add(Planned(_cursor + i * 34, Kind.crumb,
              c + math.sin(i / 10 * math.pi * 2) * 70));
        }
      case 2:
        // 쿠키를 둘러싼 부스러기
        final y = _r(200, 420);
        out.add(Planned(_cursor + 150, Kind.cookie, y));
        for (var i = 0; i < 6; i++) {
          final a = i / 6 * math.pi * 2;
          out.add(Planned(_cursor + 150 + math.cos(a) * 46, Kind.crumb,
              y + math.sin(a) * 46));
        }
      default:
        _foodLine(out, _cursor, 5, ground - 26);
        _foodLine(out, _cursor + 200, 5, _r(300, 420));
    }
    _cursor += 460;
  }

  void _bees(List<Planned> out, double hard, double gap) {
    final speed = 50 + 70 * hard;
    final wobble = hard > 0.3 ? 12 + 14 * hard : 0.0;
    switch (_rng.nextInt(hard > 0.15 ? 4 : 2)) {
      case 0:
        final y = _r(150, 480);
        out.add(Planned(_cursor + 60, Kind.bee, y,
            extraSpeed: speed, wobble: wobble));
        _foodLine(out, _cursor, 4, y > 310 ? y - 130 : y + 130);
        _cursor += gap - 60;
      case 1:
        // 위아래 벌 사이를 통과
        final c = _r(210, 420);
        final half = 110 - 20 * hard;
        out.add(Planned(_cursor + 60, Kind.bee, c - half, extraSpeed: speed));
        out.add(Planned(_cursor + 60, Kind.bee, c + half, extraSpeed: speed));
        _foodLine(out, _cursor - 10, 5, c);
        _cursor += gap;
      case 2:
        // 계단 편대: 위 또는 아래가 비어 있다
        final down = _rng.nextBool();
        for (var i = 0; i < 3; i++) {
          final y = down ? 130.0 + i * 70 : 470.0 - i * 70;
          out.add(Planned(_cursor + 40 + i * 90, Kind.bee, y,
              extraSpeed: speed));
        }
        _foodLine(out, _cursor + 60, 6, down ? 460 : 140);
        _cursor += gap + 150;
      default:
        final y1 = _r(140, 260), y2 = _r(380, 490);
        out.add(Planned(_cursor + 40, Kind.bee, y1,
            extraSpeed: speed, wobble: wobble));
        out.add(Planned(_cursor + 230, Kind.bee, y2,
            extraSpeed: speed, wobble: wobble));
        out.add(Planned(_cursor + 135, Kind.cookie, (y1 + y2) / 2));
        _cursor += gap + 120;
    }
  }

  void _anteater(List<Planned> out, double hard, double gap) {
    out.add(Planned(_cursor + 120, Kind.anteater, ground,
        extraSpeed: 10 + 40 * hard));
    _foodArc(out, _cursor + 110, _r(330, 390));
    if (hard > 0.25 && _rng.nextBool()) {
      out.add(Planned(_cursor + 120, Kind.bee, _r(110, 170), extraSpeed: 60));
    }
    _cursor += gap + 80;
  }

  void _spider(List<Planned> out, double hard, double gap) {
    final low = _r(200, 330);
    out.add(Planned(_cursor + 80, Kind.spider, low, wobble: 30 + 40 * hard));
    _foodLine(out, _cursor, 5, ground - 40);
    if (hard > 0.4 && _rng.nextBool()) {
      out.add(Planned(_cursor + 330, Kind.spider, _r(180, 300),
          wobble: 30 + 30 * hard));
      _cursor += 240;
    }
    _cursor += gap;
  }

  void _frog(List<Planned> out, double hard, double gap) {
    out.add(Planned(_cursor + 100, Kind.frog, ground,
        extraSpeed: 20 + 40 * hard, wobble: 110 + 40 * hard));
    _foodLine(out, _cursor + 10, 6, _r(230, 310));
    _cursor += gap + 40;
  }

  void _car(List<Planned> out, double hard, double gap) {
    out.add(Planned(_cursor + 100, Kind.car, ground,
        extraSpeed: 130 + 80 * hard));
    _foodArc(out, _cursor + 100, _r(360, 410), n: 6);
    if (hard > 0.45 && _rng.nextBool()) {
      out.add(Planned(_cursor + 330, Kind.car, ground,
          extraSpeed: 130 + 80 * hard));
      _cursor += 200;
    }
    _cursor += gap + 40;
  }

  void _airplane(List<Planned> out, double hard, double gap) {
    final y = _r(150, 420);
    out.add(Planned(_cursor + 100, Kind.airplane, y,
        extraSpeed: 150 + 90 * hard, wobble: 10 + 20 * hard));
    _foodLine(out, _cursor + 20, 5, y > 290 ? y - 140 : y + 140);
    _cursor += gap + 40;
  }
}
