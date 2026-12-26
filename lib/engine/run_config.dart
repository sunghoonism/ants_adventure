import 'entities.dart';

enum RunMode { adventure, daily, custom }

/// 게임 속 무대. 순서대로 지나가고 마지막 다음에는 처음으로 돌아간다.
enum Zone {
  forest('초록 풀숲'),
  sunset('노을 들판'),
  city('사람들의 공원'),
  night('반딧불이 밤숲'),
  candy('과자 나라');

  final String label;
  const Zone(this.label);
}

/// 실험실에서 만드는 나만의 코스. [code]로 친구와 주고받는다.
class CustomStage {
  /// 0~10. 5가 보통.
  final int speed, gravity, size;

  /// 적 종류별 등장 정도 0~3. [enemyKinds] 순서.
  final List<int> enemies;

  /// 먹이 양 0~3.
  final int food;

  /// 0~4는 [Zone], 5는 자동으로 바뀜.
  final int zone;

  const CustomStage({
    this.speed = 5,
    this.gravity = 5,
    this.size = 5,
    this.enemies = const [2, 1, 1, 1, 1, 1],
    this.food = 2,
    this.zone = 5,
  });

  double get speedFactor => 0.6 + speed * 0.08;
  double get gravityFactor => 0.5 + gravity * 0.1;
  double get sizeFactor => 0.6 + size * 0.08 + (size > 5 ? (size - 5) * 0.08 : 0);

  CustomStage copyWith({
    int? speed,
    int? gravity,
    int? size,
    List<int>? enemies,
    int? food,
    int? zone,
  }) =>
      CustomStage(
        speed: speed ?? this.speed,
        gravity: gravity ?? this.gravity,
        size: size ?? this.size,
        enemies: enemies ?? this.enemies,
        food: food ?? this.food,
        zone: zone ?? this.zone,
      );

  // 헷갈리는 글자(0/O, 1/I)를 뺀 32글자.
  static const String _alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

  String get code {
    var v = speed;
    v = v * 11 + gravity;
    v = v * 11 + size;
    for (final e in enemies) {
      v = v * 4 + e;
    }
    v = v * 4 + food;
    v = v * 6 + zone;
    v = v * 64 + _check(v);
    final out = StringBuffer();
    for (var i = 7; i >= 0; i--) {
      out.write(_alphabet[(v >> (i * 5)) & 31]);
      if (i == 4) out.write('-');
    }
    return out.toString();
  }

  static int _check(int v) => (v * 37 + 11) % 61;

  /// 잘못된 코드면 null.
  static CustomStage? parse(String input) {
    final s = input.toUpperCase().replaceAll(RegExp('[^0-9A-Z]'), '');
    if (s.length != 8) return null;
    var v = 0;
    for (final ch in s.split('')) {
      final i = _alphabet.indexOf(ch);
      if (i < 0) return null;
      v = (v << 5) | i;
    }
    final check = v % 64;
    v ~/= 64;
    if (_check(v) != check) return null;
    final zone = v % 6;
    v ~/= 6;
    final food = v % 4;
    v ~/= 4;
    final enemies = List.filled(6, 0);
    for (var i = 5; i >= 0; i--) {
      enemies[i] = v % 4;
      v ~/= 4;
    }
    final size = v % 11;
    v ~/= 11;
    final gravity = v % 11;
    v ~/= 11;
    if (v > 10) return null;
    return CustomStage(
      speed: v,
      gravity: gravity,
      size: size,
      enemies: enemies,
      food: food,
      zone: zone,
    );
  }

  @override
  bool operator ==(Object other) => other is CustomStage && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

class RunConfig {
  final RunMode mode;
  final int seed;
  final int startBuddies;

  /// 아이템이 늘어나는 시간(초).
  final double powerBonus;

  /// 활강할 때 줄어드는 낙하 속도(px/s).
  final double glideBonus;
  final CustomStage? stage;

  const RunConfig({
    required this.seed,
    this.mode = RunMode.adventure,
    this.startBuddies = 0,
    this.powerBonus = 0,
    this.glideBonus = 0,
    this.stage,
  });

  /// 오늘의 도전: 날짜가 같으면 누구나 같은 코스, 같은 조건이다.
  factory RunConfig.daily(DateTime day) => RunConfig(
        mode: RunMode.daily,
        seed: day.year * 10000 + day.month * 100 + day.day,
        startBuddies: 1,
      );

  bool get canRevive => mode == RunMode.adventure;
}
