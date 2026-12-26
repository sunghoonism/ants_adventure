import 'package:ants_adventure/engine/entities.dart';
import 'package:ants_adventure/engine/run_config.dart';
import 'package:ants_adventure/engine/run_engine.dart';
import 'package:ants_adventure/model/catalog.dart';
import 'package:ants_adventure/model/profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day1 = DateTime(2026, 12, 26, 15);
  final day2 = DateTime(2026, 12, 27, 9);

  RunEngine finished({int food = 40, int px = 10000, RunMode? mode}) {
    final e = RunEngine(RunConfig(seed: 1, mode: mode ?? RunMode.adventure))
      ..food = food
      ..distance = px.toDouble()
      ..rescued = 2
      ..over = true;
    e.met[Kind.bee] = 3;
    return e;
  }

  test('저장했다가 읽으면 그대로다', () {
    final p = Profile()..refreshDay(day1);
    p.finishRun(finished(), day1);
    p.claimAttendance(day1);
    final back = Profile.decode(p.encode())!;
    expect(back.encode(), p.encode());
  });

  test('깨진 저장 데이터는 null', () {
    expect(Profile.decode('{oops'), isNull);
    expect(Profile.decode('[]'), isNull);
    expect(Profile.decode(null), isNull);
  });

  test('한 판의 먹이와 기록이 쌓이고 레벨이 오른다', () {
    final p = Profile();
    final r = p.finishRun(finished(px: 40000), day1);
    expect(p.bestMeters, 2000);
    expect(p.met['bee'], 3);
    expect(r.levelUp, isTrue);
    expect(p.food, 40 + r.levelFood);
    expect(r.unlocked.map((a) => a.id), containsAll(['first_flight', 'candy']));
    // 같은 업적은 두 번 나오지 않는다.
    expect(p.finishRun(finished(px: 40000), day1).unlocked, isEmpty);
  });

  test('실험실은 기록과 미션에 들어가지 않고 보상이 제한된다', () {
    final p = Profile()..refreshDay(day1);
    final r = p.finishRun(finished(food: 900, mode: RunMode.custom), day1);
    expect(r.food, 15);
    expect(p.bestMeters, 0);
    expect(p.plays, 0);
    expect(p.missionProgress, [0, 0, 0]);
  });

  test('미션은 하루에 세 개, 날이 바뀌면 새로 시작', () {
    final p = Profile()..refreshDay(day1);
    expect(p.missions.map((m) => m.kind).toSet().length, 3);
    for (var i = 0; i < 3; i++) {
      p.missionProgress[i] = p.missions[i].target;
      final before = p.food;
      expect(p.claimMission(i), greaterThan(0));
      expect(p.food, greaterThan(before));
      expect(p.claimMission(i), 0);
    }
    expect(p.claimMissionBonus(), missionBonus);
    expect(p.claimMissionBonus(), 0);
    p.refreshDay(day2);
    expect(p.missionClaimed, [false, false, false]);
  });

  test('모든 미션 종류가 언젠가 나온다', () {
    final kinds = <MissionKind>{};
    for (var i = 0; i < 60; i++) {
      final p = Profile()..refreshDay(day1.add(Duration(days: i)));
      kinds.addAll(p.missions.map((m) => m.kind));
    }
    expect(kinds, MissionKind.values.toSet());
  });

  test('출석은 하루 한 번, 빠뜨려도 이어진다', () {
    final p = Profile();
    expect(p.claimAttendance(day1), 20);
    expect(p.claimAttendance(day1), 0);
    expect(p.claimAttendance(day1.add(const Duration(days: 5))), 30);
  });

  test('일개미는 최대 8시간까지 모으고, 시계를 되돌려도 손해가 없다', () {
    final p = Profile()..food = 60;
    expect(p.upgradeRoom('storage', day1), isTrue);
    expect(p.gathered(day1.add(const Duration(hours: 2))), 8);
    expect(p.gathered(day1.add(const Duration(days: 9))), 32);
    expect(p.gathered(day1.subtract(const Duration(days: 1))), 0);
  });

  test('먹이가 모자라거나 레벨이 낮으면 살 수 없다', () {
    final p = Profile();
    expect(p.upgradeRoom('gym', day1), isFalse);
    p.food = 99999;
    expect(p.buySkin(skinById('queen')), isFalse);
    expect(p.buySkin(skinById('ninja')), isTrue);
    expect(p.skin, 'ninja');
  });

  test('클라우드와 합쳐도 얻은 것을 잃지 않는다', () {
    final a = Profile()..refreshDay(day1);
    final b = Profile()..refreshDay(day1);
    a
      ..totalFood = 500
      ..food = 10
      ..bestScore = 100
      ..owned = {'red', 'leaf'}
      ..roomLevels = {'gym': 2};
    b
      ..totalFood = 300
      ..food = 250
      ..bestScore = 900
      ..owned = {'red', 'ninja'}
      ..roomLevels = {'gym': 1, 'wing': 1}
      ..missionClaimed = [true, false, false];
    for (final m in [Profile.merge(a, b), Profile.merge(b, a)]) {
      expect(m.food, 10);
      expect(m.bestScore, 900);
      expect(m.owned, {'red', 'leaf', 'ninja'});
      expect(m.roomLevels, {'gym': 2, 'wing': 1});
      expect(m.missionClaimed, [true, false, false]);
    }
  });

  test('합치기는 여러 번 해도 같다', () {
    final a = Profile()..refreshDay(day1);
    a.finishRun(finished(), day1);
    final once = Profile.merge(a, Profile());
    expect(Profile.merge(once, a).encode(), once.encode());
  });

  test('10배 업적은 바탕 업적의 정확히 10배다', () {
    final tenfold = achievements.where((a) => a.tenfoldOf != null).toList();
    expect(tenfold, hasLength(5));
    for (final a in tenfold) {
      final base = achievements.firstWhere((b) => b.id == a.tenfoldOf);
      expect(a.stat, base.stat);
      expect(a.target, base.target * 10);
      expect(a.reward, greaterThan(base.reward));
    }
    final p = Profile()..near = 500;
    expect(p.checkAchievements().map((a) => a.id), ['near50', 'near500']);
  });

  test('도감 업적 목표가 도감 수와 같다', () {
    expect(achievements.firstWhere((a) => a.id == 'codex').target, codex.length);
    expect(skins.map((s) => s.id).toSet().length, skins.length);
    for (final r in rooms) {
      expect(r.effects.length, maxRoomLevel);
    }
  });
}
