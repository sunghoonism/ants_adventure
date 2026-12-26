import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Bgm {
  menu('very_easy_푸른 지도를 펴면.mp3'),
  daily('hard_심장이 먼저 달려가.mp3'),
  adventure('medium_심장이 먼저 달려가.mp3'),
  custom('easy_푸른 지도를 펴면.mp3');

  final String file;
  const Bgm(this.file);
}

enum Sfx {
  flap(0.35, 3),
  crumb(0.4, 4),
  cookie(0.6, 2),
  buddy(0.7, 2),
  hurt(0.7, 1),
  smash(0.7, 2),
  near(0.55, 2),
  power(0.7, 1),
  fever(0.7, 1),
  over(0.7, 1),
  levelup(0.8, 1),
  tap(0.5, 2),
  buy(0.7, 1);

  final double volume;
  final int players;
  const Sfx(this.volume, this.players);
}

/// 배경음악, 효과음, 진동. 소리에 문제가 생겨도 게임은 계속된다.
class Audio {
  Audio._();
  static final Audio instance = Audio._();

  bool bgmOn = true, sfxOn = true, hapticOn = true;
  bool _ready = false;
  Bgm? _current;
  final Map<Sfx, AudioPool> _pools = {};
  final Map<Sfx, int> _last = {};

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    bgmOn = prefs.getBool('bgm_enabled') ?? true;
    sfxOn = prefs.getBool('sfx_enabled') ?? true;
    hapticOn = prefs.getBool('haptic_enabled') ?? true;
    await _guard(FlameAudio.bgm.initialize);
    for (final s in Sfx.values) {
      await _guard(() async {
        _pools[s] = await FlameAudio.createPool('sfx/${s.name}.wav',
            minPlayers: 1, maxPlayers: s.players);
      });
    }
    _ready = true;
  }

  static Future<void> _guard(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      debugPrint('소리 오류: $e');
    }
  }

  Future<void> set({bool? bgm, bool? sfx, bool? haptic}) async {
    bgmOn = bgm ?? bgmOn;
    sfxOn = sfx ?? sfxOn;
    hapticOn = haptic ?? hapticOn;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('bgm_enabled', bgmOn);
    await prefs.setBool('sfx_enabled', sfxOn);
    await prefs.setBool('haptic_enabled', hapticOn);
    if (bgm != null) {
      final now = _current;
      _current = null;
      if (bgmOn && now != null) {
        music(now);
      } else {
        await _guard(FlameAudio.bgm.stop);
        _current = now;
      }
    }
  }

  /// 준비가 끝나기 전에 요청된 음악을 튼다.
  void replay() {
    final now = _current;
    _current = null;
    if (now != null) music(now);
  }

  void music(Bgm b) {
    if (_current == b) return;
    _current = b;
    if (bgmOn && _ready) {
      _guard(() => FlameAudio.bgm.play(b.file, volume: 0.42));
    }
  }

  void play(Sfx s) {
    if (!sfxOn) return;
    // 같은 소리가 한꺼번에 몰리면 시끄럽고 느려지므로 간격을 둔다.
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_last[s] ?? 0) < 45) return;
    _last[s] = now;
    final pool = _pools[s];
    if (pool != null) _guard(() async => pool.start(volume: s.volume));
  }

  void buzz([bool strong = false]) {
    if (!hapticOn) return;
    strong ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
  }
}
