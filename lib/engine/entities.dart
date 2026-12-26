import 'dart:math' as math;

/// 코스에 등장하는 모든 것. 이름은 저장 데이터와 이미지 키로도 쓰이므로 바꾸지 않는다.
enum Kind {
  bee,
  anteater,
  spider,
  frog,
  car,
  airplane,
  crumb,
  cookie,
  buddy,
  magnet,
  bread,
  dandelion;

  bool get isEnemy => index <= Kind.airplane.index;
  bool get isFood => this == Kind.crumb || this == Kind.cookie;
  bool get isPower => index >= Kind.magnet.index;
}

const List<Kind> enemyKinds = [
  Kind.bee,
  Kind.anteater,
  Kind.spider,
  Kind.frog,
  Kind.car,
  Kind.airplane,
];

class HitCircle {
  final double dx, dy, r;
  const HitCircle(this.dx, this.dy, this.r);
}

class Entity {
  final Kind kind;
  double x, y;
  final double baseY;

  /// 배경이 흐르는 속도에 더해지는 자체 속도(px/s).
  final double extraSpeed;
  final double wobble;
  double t = 0;
  bool dead = false;
  bool passed = false;
  bool knocked = false;
  double knockVy = 0;
  double minDist = double.infinity;

  /// 개미핥기 혀: 0이면 대기, 0보다 크면 공격이 시작된 뒤 지난 시간.
  double attack = 0;

  Entity(this.kind, this.x, this.baseY, {this.extraSpeed = 0, this.wobble = 0})
      : y = baseY;

  Entity.copy(Entity o)
      : kind = o.kind,
        x = o.x,
        y = o.y,
        baseY = o.baseY,
        extraSpeed = o.extraSpeed,
        wobble = o.wobble,
        t = o.t,
        dead = o.dead,
        passed = o.passed,
        knocked = o.knocked,
        knockVy = o.knockVy,
        minDist = o.minDist,
        attack = o.attack;

  static const double tongueWarn = 0.45;
  static const double tongueTime = 0.5;
  static const double tongueReach = 78;

  /// 지금 혀가 나온 길이.
  double get tongue {
    final a = attack - tongueWarn;
    if (a <= 0 || a >= tongueTime) return 0;
    return tongueReach * math.sin(a / tongueTime * math.pi);
  }

  bool get isWarning => attack > 0 && attack < tongueWarn;

  void updateMotion(double dt) {
    t += dt;
    if (knocked) {
      knockVy += 1400 * dt;
      y += knockVy * dt;
      return;
    }
    switch (kind) {
      case Kind.bee:
        y = baseY + math.sin(t * 4.2) * wobble;
      case Kind.spider:
        y = baseY + math.sin(t * 2.0) * wobble;
      case Kind.frog:
        final p = (t % 1.25) / 1.25;
        y = baseY - (p < 0.7 ? math.sin(p / 0.7 * math.pi) * wobble : 0);
      case Kind.airplane:
        y = baseY + math.sin(t * 2.4) * wobble;
      case Kind.buddy || Kind.magnet || Kind.bread || Kind.dandelion:
        y = baseY + math.sin(t * 3) * 8;
      default:
        break;
    }
  }

  List<HitCircle> get hits {
    switch (kind) {
      case Kind.bee:
        return const [HitCircle(0, 0, 13)];
      case Kind.anteater:
        final tg = tongue;
        return [
          const HitCircle(16, -22, 17),
          const HitCircle(-10, -20, 14),
          const HitCircle(-34, -14, 8),
          if (tg > 6) ...[
            HitCircle(-42 - tg * 0.5, -9, 5),
            HitCircle(-42 - tg, -9, 6),
          ],
        ];
      case Kind.spider:
        return const [HitCircle(0, 0, 16)];
      case Kind.frog:
        return const [HitCircle(0, -16, 16)];
      case Kind.car:
        return const [HitCircle(-20, -17, 16), HitCircle(18, -20, 18)];
      case Kind.airplane:
        return const [
          HitCircle(-24, 0, 10),
          HitCircle(0, 0, 12),
          HitCircle(24, -2, 10),
        ];
      case Kind.crumb:
        return const [HitCircle(0, 0, 14)];
      case Kind.cookie:
        return const [HitCircle(0, 0, 18)];
      default:
        return const [HitCircle(0, 0, 22)];
    }
  }
}
