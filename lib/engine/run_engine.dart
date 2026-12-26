import 'dart:math' as math;

import 'course.dart';
import 'entities.dart';
import 'run_config.dart';

enum EventType {
  flap,
  crumb,
  cookie,
  buddy,
  hurt,
  smash,
  near,
  power,
  fever,
  zone,
  over,
}

class RunEvent {
  final EventType type;
  final double x, y;
  final int value;
  final Kind? kind;
  const RunEvent(this.type, this.x, this.y, {this.value = 0, this.kind});
}

/// 한 판의 규칙과 물리. 화면과 무관하며, 같은 설정과 입력이면 결과가 항상 같다.
///
/// 좌표는 폭 400, 높이 640의 가상 화면 기준이다.
class RunEngine {
  static const double worldW = 400;
  static const double worldH = 640;
  static const double groundY = 560;
  static const double antX = 110;
  static const double step = 1 / 60;
  static const double pxPerMeter = 20;
  static const double zoneLength = 8000;
  static const double spawnAhead = 760;
  static const int maxBuddies = 8;
  static const int trailGap = 7;

  static const double _gravity = 1500;
  static const double _flapSpeed = -430;
  static const double _maxFall = 620;
  static const double _glideFall = 150;
  static const double _ceiling = 34;
  static const double antRadius = 12;
  static const double _feet = 14;

  final RunConfig config;
  final Course _course;
  final List<Planned> _queue;
  final List<Entity> entities;
  final List<RunEvent> events = [];

  /// 지나온 높이 기록. 친구 개미들이 이 길을 따라온다.
  final List<double> trail;

  double distance = 0;
  double antY = 330;
  double antVy = 0;
  bool holding = false;
  bool onGround = false;
  double sinceFlap = 9;
  double time = 0;

  int buddies;
  double invuln = 0;
  double magnetT = 0;
  double giantT = 0;
  double dashT = 0;
  double feverT = 0;

  /// 페로몬 게이지 0~1. 가득 차면 피버.
  double pheromone = 0;
  double _score = 0;
  int food = 0;
  int combo = 0;
  double _comboT = 0;
  bool over = false;
  bool revived = false;

  int nearCount = 0;
  int smashCount = 0;
  int rescued = 0;
  int feverCount = 0;
  final Map<Kind, int> met = {};
  Zone zone;

  RunEngine(this.config)
      : _course = Course(config),
        _queue = [],
        entities = [],
        trail = List.filled(80, 330, growable: true),
        buddies = config.startBuddies,
        zone = Zone.forest {
    zone = _course.zoneAt(0);
  }

  /// 테스트 봇이 앞날을 내다볼 때 쓰는 복사본. 코스는 더 만들지 않는다.
  RunEngine.fork(RunEngine o)
      : config = o.config,
        _course = o._course,
        _queue = List.of(o._queue),
        entities = [for (final e in o.entities) Entity.copy(e)],
        trail = List.of(o.trail),
        distance = o.distance,
        antY = o.antY,
        antVy = o.antVy,
        holding = o.holding,
        onGround = o.onGround,
        sinceFlap = o.sinceFlap,
        time = o.time,
        buddies = o.buddies,
        invuln = o.invuln,
        magnetT = o.magnetT,
        giantT = o.giantT,
        dashT = o.dashT,
        feverT = o.feverT,
        pheromone = o.pheromone,
        _score = o._score,
        food = o.food,
        over = o.over,
        zone = o.zone,
        _frozenCourse = true;

  bool _frozenCourse = false;

  int get score => _score.floor();
  int get meters => (distance / pxPerMeter).floor();
  double get multiplier => (1 + buddies * 0.1) * (feverT > 0 ? 2 : 1);
  bool get invincible => giantT > 0 || dashT > 0;
  double get sizeFactor => config.stage?.sizeFactor ?? 1;
  double get hitRadius =>
      giantT > 0 ? 38 : antRadius * sizeFactor.clamp(0.6, 2.0);

  static Zone zoneAtDistance(double d) =>
      Zone.values[(d ~/ zoneLength) % Zone.values.length];

  Zone zoneAt(double d) => _course.zoneAt(d);

  /// [d]만큼 갔을 때의 기본 속도(px/s).
  ///
  /// 출발의 1배에서 1000m쯤까지 빠르게 오르고, 그 뒤로도 꾸준히 올라
  /// 5000m에서 약 2.1배, 20000m에서 약 3.3배가 되며 5배에 가까워진다.
  static double baseSpeedAt(double d) {
    final m = d / pxPerMeter;
    return 190 *
        (1 + 0.6 * (1 - math.exp(-m / 1000)) + 3.4 * (1 - math.exp(-m / 30000)));
  }

  double get scrollSpeed {
    final s = baseSpeedAt(distance) * (config.stage?.speedFactor ?? 1);
    return dashT > 0 ? s * 2.1 : s;
  }

  double get _g => _gravity * (config.stage?.gravityFactor ?? 1);

  void press() {
    if (over) return;
    holding = true;
    antVy = _flapSpeed * math.sqrt(config.stage?.gravityFactor ?? 1);
    onGround = false;
    sinceFlap = 0;
    events.add(RunEvent(EventType.flap, antX, antY));
  }

  void release() => holding = false;

  /// 한 스텝(1/60초) 진행.
  void tick() {
    if (over) return;
    const dt = step;
    time += dt;
    sinceFlap += dt;
    invuln = math.max(0, invuln - dt);
    magnetT = math.max(0, magnetT - dt);
    giantT = _countDownPower(giantT, dt);
    dashT = _countDownPower(dashT, dt);
    feverT = math.max(0, feverT - dt);
    _comboT = math.max(0, _comboT - dt);
    if (_comboT == 0) combo = 0;

    final speed = scrollSpeed;
    distance += speed * dt;
    _score += speed * dt / pxPerMeter * multiplier;

    _moveAnt(dt);
    _spawn(speed);
    _moveEntities(speed, dt);

    final z = zoneAt(distance);
    if (z != zone) {
      zone = z;
      events.add(RunEvent(EventType.zone, 0, 0, value: z.index));
    }
  }

  // 무적 아이템이 끝나는 순간 바로 부딪히지 않도록 잠깐 보호한다.
  double _countDownPower(double v, double dt) {
    if (v <= 0) return 0;
    final n = v - dt;
    if (n <= 0) {
      invuln = math.max(invuln, 1.2);
      return 0;
    }
    return n;
  }

  void _moveAnt(double dt) {
    antVy += _g * dt;
    final maxFall = holding && antVy > 0
        ? math.max(60, _glideFall - config.glideBonus)
        : _maxFall;
    if (antVy > maxFall) antVy = maxFall.toDouble();
    antY += antVy * dt;
    if (antY < _ceiling) {
      antY = _ceiling;
      antVy = 0;
    }
    final floor = groundY - _feet * (giantT > 0 ? 2.4 : sizeFactor);
    if (antY >= floor) {
      antY = floor;
      antVy = 0;
      onGround = true;
    } else {
      onGround = false;
    }
    trail.insert(0, antY);
    trail.removeLast();
  }

  void _spawn(double speed) {
    if (!_frozenCourse) _course.extend(distance + 3000, _queue);
    for (var i = 0; i < _queue.length; i++) {
      final p = _queue[i];
      final ahead = (p.arrival - distance) * (1 + p.extraSpeed / speed);
      if (ahead <= spawnAhead) {
        _queue.removeAt(i--);
        entities.add(Entity(p.kind, antX + ahead, p.y,
            extraSpeed: p.extraSpeed, wobble: p.wobble));
      }
    }
  }

  void _moveEntities(double speed, double dt) {
    final r = hitRadius;
    final pull = magnetT > 0 || feverT > 0;
    for (final e in entities) {
      if (e.dead) continue;
      e.x -= (speed + e.extraSpeed) * dt;
      e.updateMotion(dt);
      if (e.x < -420 || e.y > 900) {
        e.dead = true;
        continue;
      }
      if (e.knocked) continue;

      if (e.kind == Kind.anteater) {
        if (e.attack > 0) {
          e.attack += dt;
        } else if (e.x - antX < 250) {
          e.attack = dt;
        }
      }
      if (pull && e.kind.isFood && e.x < 380 && e.x > -40) {
        final dx = antX - e.x, dy = antY - e.y;
        final d = math.sqrt(dx * dx + dy * dy) + 0.01;
        if (d < 230) {
          final v = math.min(d, 620 * dt);
          e.x += dx / d * v;
          e.y += dy / d * v;
        }
      }

      var gap = double.infinity;
      for (final h in e.hits) {
        final dx = e.x + h.dx - antX, dy = e.y + h.dy - antY;
        gap = math.min(gap, math.sqrt(dx * dx + dy * dy) - h.r - r);
      }
      if (e.kind.isEnemy) {
        e.minDist = math.min(e.minDist, gap);
        if (gap < 0) {
          _touchEnemy(e);
          if (over) return;
        } else if (!e.passed && e.x < antX - 30) {
          _passEnemy(e);
        }
      } else if (gap < 0) {
        _pickUp(e);
      }
    }
    entities.removeWhere((e) => e.dead);
  }

  void _touchEnemy(Entity e) {
    if (invincible) {
      e.knocked = true;
      e.knockVy = -520;
      smashCount++;
      met[e.kind] = (met[e.kind] ?? 0) + 1;
      final gain = (40 * multiplier).round();
      _score += gain;
      events.add(RunEvent(EventType.smash, e.x, e.y, value: gain, kind: e.kind));
      return;
    }
    if (invuln > 0) return;
    combo = 0;
    if (buddies > 0) {
      buddies--;
      invuln = 1.8;
      events.add(RunEvent(EventType.hurt, antX, antY, kind: e.kind));
    } else {
      over = true;
      holding = false;
      events.add(RunEvent(EventType.over, antX, antY, kind: e.kind));
    }
  }

  void _passEnemy(Entity e) {
    e.passed = true;
    met[e.kind] = (met[e.kind] ?? 0) + 1;
    _score += 10 * multiplier;
    if (e.minDist < 22 && invuln == 0 && !invincible) {
      nearCount++;
      combo++;
      _comboT = 5;
      final gain = (20 * math.min(combo, 10) * multiplier).round();
      _score += gain;
      _addPheromone(0.1);
      events.add(RunEvent(EventType.near, antX, antY - 34, value: gain));
    }
  }

  void _pickUp(Entity e) {
    e.dead = true;
    switch (e.kind) {
      case Kind.crumb || Kind.cookie:
        final big = e.kind == Kind.cookie;
        food += (big ? 5 : 1) * (feverT > 0 ? 2 : 1);
        _score += (big ? 25 : 5) * multiplier;
        _addPheromone(big ? 0.08 : 0.018);
        met[e.kind] = (met[e.kind] ?? 0) + 1;
        events.add(
            RunEvent(big ? EventType.cookie : EventType.crumb, e.x, e.y));
      case Kind.buddy:
        rescued++;
        if (buddies < maxBuddies) buddies++;
        _score += 50 * multiplier;
        events.add(RunEvent(EventType.buddy, e.x, e.y, value: buddies));
      default:
        met[e.kind] = (met[e.kind] ?? 0) + 1;
        if (e.kind == Kind.magnet) magnetT = 8 + config.powerBonus;
        if (e.kind == Kind.bread) giantT = 5 + config.powerBonus;
        if (e.kind == Kind.dandelion) dashT = 2.2 + config.powerBonus * 0.4;
        events.add(RunEvent(EventType.power, e.x, e.y, kind: e.kind));
    }
  }

  void _addPheromone(double v) {
    if (feverT > 0) return;
    pheromone += v;
    if (pheromone >= 1) {
      pheromone = 0;
      feverT = 7;
      feverCount++;
      events.add(RunEvent(EventType.fever, antX, antY));
    }
  }

  /// 한 판에 한 번, 그 자리에서 이어 하기.
  void revive() {
    if (!over || revived || !config.canRevive) return;
    over = false;
    revived = true;
    invuln = 3;
    antVy = _flapSpeed;
    entities.removeWhere((e) => e.kind.isEnemy && e.x < antX + 320);
  }
}
