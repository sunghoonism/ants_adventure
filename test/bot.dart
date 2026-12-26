import 'package:ants_adventure/engine/run_engine.dart';

/// 몇 가지 목표 높이로 앞날을 미리 돌려 보고 살아남는 쪽을 고르는 봇.
/// 봇이 오래 살아남는다면 코스에 피할 길이 있다는 뜻이다.
class Bot {
  static const targets = [545.0, 470.0, 400.0, 330.0, 260.0, 190.0, 120.0];
  double _target = 330;
  int _cooldown = 0;

  static void steer(RunEngine e, double target) {
    if (e.antY > target && e.antVy > -40 && !(target > 540)) {
      e.press();
      e.release();
    }
  }

  void play(RunEngine e) {
    decide(e);
    e.tick();
  }

  /// 조작만 하고 시간은 흘리지 않는다.
  void decide(RunEngine e) {
    if (_cooldown-- <= 0) {
      _cooldown = 5;
      var best = -1.0;
      for (final t in [_target, ...targets]) {
        final f = RunEngine.fork(e);
        final before = f.buddies;
        var alive = 0;
        for (; alive < 110; alive++) {
          steer(f, t);
          f.tick();
          if (f.over || f.buddies < before) break;
        }
        final value = alive * 10.0 + (f.score - e.score) * 0.2;
        if (value > best) {
          best = value;
          _target = t;
        }
      }
    }
    steer(e, _target);
  }
}

/// [maxMeters]까지 플레이한 엔진을 돌려준다.
RunEngine playWithBot(RunEngine e, {int maxMeters = 2000}) {
  final bot = Bot();
  while (!e.over && e.meters < maxMeters) {
    bot.play(e);
    e.events.clear();
  }
  return e;
}
