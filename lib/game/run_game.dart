import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' hide Matrix4;

import '../engine/entities.dart';
import '../engine/run_engine.dart';
import '../model/catalog.dart';
import '../render/ant_painter.dart';
import '../render/creature_painter.dart';
import '../render/scenery_painter.dart';

class _Particle {
  double x, y, vx, vy, life;
  final double max, size;
  final Color color;
  final bool star;
  _Particle(this.x, this.y, this.vx, this.vy, this.life, this.size, this.color,
      {this.star = false})
      : max = life;
}

class _Popup {
  final TextPainter painter;
  double x, y, life = 0.95;
  _Popup(String text, this.x, this.y, Color color, double size)
      : painter = _text(text, color, size);

  static TextPainter _text(String text, Color color, double size) =>
      TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: color,
            shadows: const [
              Shadow(color: Color(0xCC3A2418), offset: Offset(0, 2)),
              Shadow(color: Color(0xCC3A2418), offset: Offset(1.5, 0)),
              Shadow(color: Color(0xCC3A2418), offset: Offset(-1.5, 0)),
              Shadow(color: Color(0xCC3A2418), offset: Offset(0, -1.5)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
}

/// [RunEngine]을 Flame 게임 루프에 올려 그리는 화면. 규칙은 전부 엔진에 있다.
class RunGame extends Game {
  RunEngine engine;
  final Skin skin;
  final ui.Image? customAnt;
  final Map<Kind, ui.Image> customEnemies;

  /// 소리, 진동, 화면 표시를 맡은 쪽에 게임 사건을 알린다.
  final void Function(RunEvent e) onEvent;

  /// 화면 위 점수판을 새로 그릴 때마다 값이 바뀐다.
  final ValueNotifier<int> frame = ValueNotifier(0);

  bool running = false;
  double _acc = 0;
  double _clock = 0;
  double _shake = 0;
  double _dead = 0;
  double _deadVy = 0;
  final List<_Particle> _particles = [];
  final List<_Popup> _popups = [];
  final math.Random _rng = math.Random();

  RunGame({
    required this.engine,
    required this.skin,
    required this.onEvent,
    this.customAnt,
    this.customEnemies = const {},
  });

  @override
  Color backgroundColor() => const Color(0xFF4FB6F2);

  void press() {
    if (running) engine.press();
  }

  void release() => engine.release();

  void continueRun() {
    engine.revive();
    _dead = 0;
    running = true;
  }

  @override
  void update(double dt) {
    final d = math.min(dt, 0.1);
    _clock += d;
    _shake = math.max(0, _shake - d * 2.6);
    if (running && !engine.over) {
      _acc += d;
      while (_acc >= RunEngine.step) {
        _acc -= RunEngine.step;
        engine.tick();
        if (engine.over) break;
      }
      _drain();
      _trailParticles();
    } else if (engine.over) {
      _dead += d;
      _deadVy += 1300 * d;
      engine.antY = math.min(engine.antY + _deadVy * d, 760);
    }
    for (final p in _particles) {
      p.life -= d;
      p.x += p.vx * d;
      p.y += p.vy * d;
      p.vy += 260 * d;
    }
    _particles.removeWhere((p) => p.life <= 0);
    for (final p in _popups) {
      p.life -= d;
      p.y -= 46 * d;
    }
    _popups.removeWhere((p) => p.life <= 0);
    // Flame은 화면을 배치하는 중에도 한 번 update를 부른다. 그때 알리면
    // 만드는 중인 위젯을 다시 만들라는 오류가 나므로 건너뛴다.
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      frame.value++;
    }
  }

  void _burst(double x, double y, Color color, int n,
      {double speed = 160, double size = 4, bool star = false}) {
    if (_particles.length > 160) return;
    for (var i = 0; i < n; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final v = speed * (0.4 + _rng.nextDouble() * 0.8);
      _particles.add(_Particle(x, y, math.cos(a) * v, math.sin(a) * v - 40,
          0.35 + _rng.nextDouble() * 0.35, size * (0.6 + _rng.nextDouble()),
          color,
          star: star));
    }
  }

  void _pop(String text, double x, double y, Color color, [double size = 19]) =>
      _popups.add(_Popup(text, x, y, color, size));

  void _drain() {
    for (final e in engine.events) {
      switch (e.type) {
        case EventType.flap:
          _burst(e.x - 8, e.y + 12, const Color(0xAAFFFFFF), 3, speed: 60);
        case EventType.crumb:
          _burst(e.x, e.y, const Color(0xFFFFD36B), 4, speed: 90, size: 3);
        case EventType.cookie:
          _burst(e.x, e.y, const Color(0xFFFFB347), 12);
          _pop('+5', e.x, e.y, const Color(0xFFFFE27A));
        case EventType.buddy:
          _burst(e.x, e.y, const Color(0xFF9FF0FF), 16);
          _pop('친구 구출!', e.x, e.y - 14, const Color(0xFFB9FF8A), 21);
        case EventType.hurt:
          _shake = 0.6;
          _burst(e.x, e.y, const Color(0xFFFF7A6B), 16);
          _pop('친구가 대신 막아 줬어!', e.x + 60, e.y - 34, const Color(0xFFFFC2B8), 16);
        case EventType.smash:
          _shake = 0.35;
          _burst(e.x, e.y - 10, const Color(0xFFFFFFFF), 14, star: true, size: 7);
          _pop('+${e.value}', e.x, e.y - 30, const Color(0xFFFFFFFF), 22);
        case EventType.near:
          _burst(e.x, e.y + 20, const Color(0xFFFFF29A), 6, star: true, size: 6);
          _pop('아슬아슬! +${e.value}', e.x + 30, e.y, const Color(0xFFFFF29A), 17);
        case EventType.power:
          _burst(e.x, e.y, const Color(0xFFFFFFFF), 18, star: true, size: 7);
          final name = codex.firstWhere((c) => c.kind == e.kind).name;
          _pop('$name!', e.x + 20, e.y - 20, const Color(0xFFFFFFFF), 21);
        case EventType.fever:
          _shake = 0.4;
          _burst(e.x, e.y, const Color(0xFFFF8FD8), 30, star: true, size: 8, speed: 260);
        case EventType.over:
          _shake = 1;
          _deadVy = -430;
          _burst(e.x, e.y, const Color(0xFFFF7A6B), 24);
        case EventType.zone:
          break;
      }
      onEvent(e);
    }
    engine.events.clear();
  }

  void _trailParticles() {
    if (engine.feverT > 0) {
      final hue = (_clock * 260) % 360;
      _particles.add(_Particle(
          RunEngine.antX - 18, engine.antY + _rng.nextDouble() * 12 - 6, -170,
          -10, 0.6, 7, HSVColor.fromAHSV(0.9, hue, 0.6, 1).toColor()));
    } else if (engine.dashT > 0) {
      _particles.add(_Particle(RunEngine.antX - 14,
          engine.antY + _rng.nextDouble() * 24 - 12, -380, 0, 0.35, 3,
          const Color(0xCCFFFFFF)));
    }
  }

  /// 가상 화면을 실제 화면에 맞춘다. 폭이든 높이든 중요한 영역이 늘 다 보인다.
  static ({double scale, double dx, double dy, Rect view}) fit(Size size) {
    final scale = math.min(
        size.width / RunEngine.worldW, size.height / RunEngine.worldH);
    final dx = (size.width - RunEngine.worldW * scale) / 2;
    // 남는 세로 공간은 하늘보다 땅 쪽에 더 준다. 엄지가 개미를 가리지 않게 된다.
    final dy = (size.height - RunEngine.worldH * scale) * 0.42;
    return (
      scale: scale,
      dx: dx,
      dy: dy,
      view: Rect.fromLTRB(-dx / scale, -dy / scale, (size.width - dx) / scale,
          (size.height - dy) / scale),
    );
  }

  @override
  void render(Canvas canvas) {
    final s = Size(size.x, size.y);
    if (s.isEmpty) return;
    final f = fit(s);
    canvas.save();
    canvas.clipRect(Offset.zero & s);
    final sh = _shake * _shake * 9;
    canvas.translate(f.dx + (_rng.nextDouble() - 0.5) * sh,
        f.dy + (_rng.nextDouble() - 0.5) * sh);
    canvas.scale(f.scale);

    paintScenery(canvas, f.view.inflate(6),
        distance: engine.distance, t: _clock, zoneAt: engine.zoneAt);
    if (engine.feverT > 0) _feverGlow(canvas, f.view);

    for (final e in engine.entities) {
      if (e.x < f.view.left - 80 || e.x > f.view.right + 80) continue;
      canvas.save();
      canvas.translate(e.x, e.y);
      if (e.knocked) canvas.rotate(e.t * 9);
      paintEntity(canvas, e, custom: customEnemies);
      canvas.restore();
    }
    _warnings(canvas, f.view);
    _pheromoneTrail(canvas);
    _friends(canvas);
    _ant(canvas);

    for (final p in _particles) {
      final k = (p.life / p.max).clamp(0.0, 1.0);
      final paint = fillOf(p.color.withValues(alpha: p.color.a * k));
      p.star
          ? canvas.drawPath(starPath(Offset(p.x, p.y), p.size * k + 1), paint)
          : canvas.drawCircle(Offset(p.x, p.y), p.size * k, paint);
    }
    for (final p in _popups) {
      final half = p.painter.width / 2;
      final x = p.x.clamp(f.view.left + half + 6, f.view.right - half - 6);
      p.painter.paint(canvas, Offset(x - half, p.y - p.painter.height));
    }
    canvas.restore();
  }

  void _feverGlow(Canvas c, Rect view) {
    final hue = (_clock * 120) % 360;
    Color at(double h) =>
        HSVColor.fromAHSV(0.24, (hue + h) % 360, 0.75, 1).toColor();
    c.drawRect(
        view,
        Paint()
          ..shader = ui.Gradient.linear(
              view.topLeft, view.bottomRight, [at(0), at(90), at(200)], [0, 0.5, 1]));
  }

  /// 화면 밖에서 빠르게 달려오는 것을 미리 알려 준다.
  void _warnings(Canvas c, Rect view) {
    if ((_clock * 6).floor().isOdd) return;
    for (final e in engine.entities) {
      if (e.kind != Kind.car && e.kind != Kind.airplane) continue;
      if (e.x < view.right + 30 || e.x > view.right + 420) continue;
      final o = Offset(view.right - 26, e.y - (e.kind == Kind.car ? 24 : 0));
      final p = Path()
        ..moveTo(o.dx - 17, o.dy)
        ..lineTo(o.dx + 11, o.dy - 17)
        ..lineTo(o.dx + 11, o.dy + 17)
        ..close();
      c.drawPath(p, fillOf(const Color(0xFFFF4B3E)));
      c.drawPath(p, lineOf(const Color(0xFFFFFFFF), 2.5));
      c.drawLine(o + const Offset(3, -5), o + const Offset(3, 2),
          lineOf(const Color(0xFFFFFFFF), 3));
      c.drawCircle(o + const Offset(3, 7), 1.8, fillOf(const Color(0xFFFFFFFF)));
    }
  }

  double _trailX(int i) => RunEngine.antX - 27.0 * (i + 1);

  void _pheromoneTrail(Canvas c) {
    final n = engine.buddies;
    for (var i = 1; i < 6 + n * 7 && i < engine.trail.length; i += 3) {
      final x = RunEngine.antX - 16 - i * 27 / RunEngine.trailGap;
      final k = engine.feverT > 0 ? 1.0 : engine.pheromone;
      c.drawCircle(Offset(x, engine.trail[i] + 5), 2 + k * 2.4,
          fillOf(Color.lerp(const Color(0x66FFFFFF), const Color(0xCCFF7FD0), k)!));
    }
  }

  void _friends(Canvas c) {
    for (var i = engine.buddies - 1; i >= 0; i--) {
      final y = engine.trail[math.min(
          (i + 1) * RunEngine.trailGap, engine.trail.length - 1)];
      c.save();
      c.translate(_trailX(i), y + 4);
      paintBuddy(c, _clock, i, flying: y < RunEngine.groundY - 18);
      c.restore();
    }
  }

  void _ant(Canvas c) {
    final e = engine;
    if (e.over && _dead > 1.4) return;
    // 무적 시간에는 깜빡인다.
    if (!e.over && e.invuln > 0 && !e.invincible && (e.invuln * 11).floor().isOdd) {
      return;
    }
    c.save();
    c.translate(RunEngine.antX, e.antY);
    if (e.over) {
      c.rotate(_dead * 7);
    } else if (!e.onGround) {
      c.rotate((e.antVy / 1500).clamp(-0.3, 0.35));
    }
    var k = e.sizeFactor;
    if (e.giantT > 0) k *= e.giantT < 1 && (e.giantT * 10).floor().isOdd ? 2.1 : 2.6;
    if (e.magnetT > 0) {
      c.drawCircle(Offset.zero, 34 + math.sin(_clock * 8) * 4,
          lineOf(const Color(0x99FFD34D), 3));
    }
    c.scale(k);
    paintAnt(
      c,
      skin: skin,
      t: _clock,
      flying: !e.onGround,
      sinceFlap: e.sinceFlap,
      gliding: e.holding && e.antVy > 0,
      hurt: e.over,
      custom: customAnt,
    );
    c.restore();
  }
}
