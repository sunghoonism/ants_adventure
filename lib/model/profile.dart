import 'dart:convert';
import 'dart:math' as math;

import '../engine/entities.dart';
import '../engine/run_config.dart';
import '../engine/run_engine.dart';
import 'catalog.dart';

String dayKey(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// 한 판이 끝난 뒤 보여 줄 결과.
class RunResult {
  final RunMode mode;
  final int score, meters, food, bonusFood, xp, rescued;
  final bool newBest;
  final int levelBefore, levelAfter;
  final int levelFood;
  final List<AchievementDef> unlocked;

  const RunResult({
    required this.mode,
    required this.score,
    required this.meters,
    required this.food,
    required this.bonusFood,
    required this.xp,
    required this.rescued,
    required this.newBest,
    required this.levelBefore,
    required this.levelAfter,
    required this.levelFood,
    required this.unlocked,
  });

  bool get levelUp => levelAfter > levelBefore;
}

/// 플레이어의 모든 진행 상황. 기기에 저장하고, 로그인하면 클라우드와 합친다.
class Profile {
  int food = 0;
  int totalFood = 0;
  int xp = 0;
  int bestScore = 0;
  int bestMeters = 0;
  int plays = 0;
  int totalMeters = 0;
  int rescued = 0;
  int near = 0;
  int smash = 0;
  int fever = 0;
  int drawings = 0;
  bool tutorialDone = false;

  Set<String> owned = {'red'};
  String skin = 'red';
  Map<String, int> roomLevels = {};
  Map<String, int> met = {};
  Set<String> unlocked = {};
  Set<String> claimedAchievements = {};
  List<String> stages = [];

  String missionDay = '';
  List<int> missionProgress = [0, 0, 0];
  List<bool> missionClaimed = [false, false, false];
  bool missionBonusClaimed = false;
  int missionTier = 0;

  int attendance = 0;
  String attendanceDay = '';

  String dailyDay = '';
  int dailyBest = 0;

  /// 일개미가 먹이를 모으기 시작한 시각(ms).
  int gatherSince = 0;
  int updatedAt = 0;

  Profile();

  // ------------------------------------------------------------ 레벨

  ({int level, int into, int need}) get rank {
    var left = xp, level = 1;
    while (left >= xpForLevel(level)) {
      left -= xpForLevel(level);
      level++;
    }
    return (level: level, into: left, need: xpForLevel(level));
  }

  int get level => rank.level;
  int room(String id) => roomLevels[id] ?? 0;

  // ------------------------------------------------------------ 한 판

  RunConfig adventureConfig(int seed) {
    final nursery = room('nursery');
    return RunConfig(
      seed: seed,
      startBuddies: nursery >= 5
          ? 3
          : nursery >= 3
              ? 2
              : nursery >= 1
                  ? 1
                  : 0,
      powerBonus: room('gym') * 0.6,
      glideBonus: room('wing') * 14.0,
    );
  }

  RunResult finishRun(RunEngine run, DateTime now) {
    refreshDay(now);
    final before = level;
    final custom = run.config.mode == RunMode.custom;

    // 실험실은 쉬운 코스를 만들 수 있으므로 보상만 조금 주고 기록에는 넣지 않는다.
    if (custom) {
      final gain = math.min(run.food, 15);
      _earn(gain);
      return RunResult(
        mode: RunMode.custom,
        score: run.score,
        meters: run.meters,
        food: gain,
        bonusFood: 0,
        xp: 0,
        rescued: 0,
        newBest: false,
        levelBefore: before,
        levelAfter: before,
        levelFood: 0,
        unlocked: checkAchievements(),
      );
    }

    plays++;
    totalMeters += run.meters;
    rescued += run.rescued;
    near += run.nearCount;
    smash += run.smashCount;
    fever += run.feverCount;
    run.met.forEach((k, v) => met[k.name] = (met[k.name] ?? 0) + v);
    bestMeters = math.max(bestMeters, run.meters);

    var newBest = run.score > bestScore && run.score > 0;
    bestScore = math.max(bestScore, run.score);
    if (run.config.mode == RunMode.daily) {
      newBest = run.score > dailyBest;
      dailyBest = math.max(dailyBest, run.score);
    }

    final nursery = room('nursery');
    final bonus = run.rescued * (nursery >= 4 ? 6 : nursery >= 2 ? 3 : 0);
    _earn(run.food + bonus);

    final gainXp =
        ((run.meters / 8 + run.score / 60) * (1 + room('queen') * 0.1)).round();
    xp += gainXp;
    final after = level;
    var levelFood = 0;
    for (var l = before + 1; l <= after; l++) {
      levelFood += levelReward(l);
    }
    _earn(levelFood);

    _progress(MissionKind.food, run.food);
    _progress(MissionKind.distance, run.meters);
    _progress(MissionKind.near, run.nearCount);
    _progress(MissionKind.rescue, run.rescued);
    _progress(MissionKind.smash, run.smashCount);
    _progress(MissionKind.fever, run.feverCount);
    _progress(MissionKind.runs, 1);
    if (run.config.mode == RunMode.daily) _progress(MissionKind.daily, 1);
    _progress(MissionKind.reach, run.meters, absolute: true);

    return RunResult(
      mode: run.config.mode,
      score: run.score,
      meters: run.meters,
      food: run.food,
      bonusFood: bonus,
      xp: gainXp,
      rescued: run.rescued,
      newBest: newBest,
      levelBefore: before,
      levelAfter: after,
      levelFood: levelFood,
      unlocked: checkAchievements(),
    );
  }

  void _earn(int n) {
    food += n;
    totalFood += n;
  }

  // ------------------------------------------------------------ 하루 단위

  /// 날짜가 바뀌었으면 미션과 오늘의 도전 기록을 새로 시작한다.
  void refreshDay(DateTime now) {
    final key = dayKey(now);
    if (missionDay != key) {
      missionDay = key;
      missionProgress = [0, 0, 0];
      missionClaimed = [false, false, false];
      missionBonusClaimed = false;
      // 하루 동안 미션이 바뀌지 않도록 난이도를 그날 처음 값으로 고정한다.
      missionTier = level >= 12 ? 2 : level >= 5 ? 1 : 0;
    }
    if (dailyDay != key) {
      dailyDay = key;
      dailyBest = 0;
    }
  }

  List<Mission> get missions {
    var seed = 7;
    for (final c in missionDay.codeUnits) {
      seed = (seed * 31 + c) & 0x3fffffff;
    }
    final kinds = List.of(MissionKind.values)..shuffle(math.Random(seed));
    return [
      for (final k in kinds.take(3)) missionPool[k]![missionTier.clamp(0, 2)],
    ];
  }

  void _progress(MissionKind kind, int amount, {bool absolute = false}) {
    final list = missions;
    for (var i = 0; i < 3; i++) {
      if (list[i].kind != kind) continue;
      final v = absolute
          ? math.max(missionProgress[i], amount)
          : missionProgress[i] + amount;
      missionProgress[i] = math.min(v, list[i].target);
    }
  }

  bool missionReady(int i) =>
      !missionClaimed[i] && missionProgress[i] >= missions[i].target;

  int claimMission(int i) {
    if (!missionReady(i)) return 0;
    missionClaimed[i] = true;
    final r = missions[i].reward;
    _earn(r);
    return r;
  }

  bool get missionBonusReady =>
      !missionBonusClaimed && missionClaimed.every((c) => c);

  int claimMissionBonus() {
    if (!missionBonusReady) return 0;
    missionBonusClaimed = true;
    _earn(missionBonus);
    return missionBonus;
  }

  bool attendanceReady(DateTime now) => attendanceDay != dayKey(now);

  int claimAttendance(DateTime now) {
    if (!attendanceReady(now)) return 0;
    attendanceDay = dayKey(now);
    final r = attendanceRewards[attendance % attendanceRewards.length];
    attendance++;
    _earn(r);
    return r;
  }

  // ------------------------------------------------------------ 개미굴

  static const int maxGatherHours = 8;

  int gathered(DateTime now) {
    final lv = room('storage');
    if (lv == 0 || gatherSince == 0) return 0;
    final ms = (now.millisecondsSinceEpoch - gatherSince)
        .clamp(0, maxGatherHours * 3600 * 1000);
    return ms * lv * 4 ~/ (3600 * 1000);
  }

  int collectGathered(DateTime now) {
    final n = gathered(now);
    if (n > 0) {
      _earn(n);
      gatherSince = now.millisecondsSinceEpoch;
    }
    return n;
  }

  int? nextRoomCost(String id) {
    final lv = room(id);
    return lv >= maxRoomLevel ? null : roomCosts[lv];
  }

  bool upgradeRoom(String id, DateTime now) {
    final cost = nextRoomCost(id);
    if (cost == null || food < cost) return false;
    if (id == 'storage') {
      // 레벨이 오르기 전 속도로 모은 먹이를 먼저 거둔다.
      collectGathered(now);
      gatherSince = now.millisecondsSinceEpoch;
    }
    food -= cost;
    roomLevels[id] = room(id) + 1;
    return true;
  }

  // ------------------------------------------------------------ 의상

  bool buySkin(Skin s) {
    if (owned.contains(s.id) || food < s.price || level < s.level) return false;
    food -= s.price;
    owned.add(s.id);
    skin = s.id;
    return true;
  }

  // ------------------------------------------------------------ 업적

  int stat(Stat s) => switch (s) {
        Stat.bestMeters => bestMeters,
        Stat.bestScore => bestScore,
        Stat.rescued => rescued,
        Stat.near => near,
        Stat.smash => smash,
        Stat.fever => fever,
        Stat.food => totalFood,
        Stat.plays => plays,
        Stat.rooms => roomLevels.values.fold(0, (a, b) => a + b),
        Stat.skins => owned.length,
        Stat.codex => codex.where((c) => met.containsKey(c.kind.name)).length,
        Stat.drawings => drawings,
      };

  /// 새로 달성한 업적을 기록하고 돌려준다.
  List<AchievementDef> checkAchievements() {
    final fresh = [
      for (final a in achievements)
        if (!unlocked.contains(a.id) && stat(a.stat) >= a.target) a,
    ];
    unlocked.addAll(fresh.map((a) => a.id));
    return fresh;
  }

  int claimAchievement(AchievementDef a) {
    if (!unlocked.contains(a.id) || !claimedAchievements.add(a.id)) return 0;
    _earn(a.reward);
    return a.reward;
  }

  bool seen(Kind k) => met.containsKey(k.name);

  // ------------------------------------------------------------ 저장

  Map<String, dynamic> toJson() => {
        'v': 1,
        'food': food,
        'totalFood': totalFood,
        'xp': xp,
        'bestScore': bestScore,
        'bestMeters': bestMeters,
        'plays': plays,
        'totalMeters': totalMeters,
        'rescued': rescued,
        'near': near,
        'smash': smash,
        'fever': fever,
        'drawings': drawings,
        'tutorialDone': tutorialDone,
        'owned': owned.toList(),
        'skin': skin,
        'rooms': roomLevels,
        'met': met,
        'unlocked': unlocked.toList(),
        'claimed': claimedAchievements.toList(),
        'stages': stages,
        'missionDay': missionDay,
        'missionProgress': missionProgress,
        'missionClaimed': missionClaimed,
        'missionBonus': missionBonusClaimed,
        'missionTier': missionTier,
        'attendance': attendance,
        'attendanceDay': attendanceDay,
        'dailyDay': dailyDay,
        'dailyBest': dailyBest,
        'gatherSince': gatherSince,
        'updatedAt': updatedAt,
      };

  String encode() => jsonEncode(toJson());

  /// 읽을 수 없는 데이터면 null.
  static Profile? decode(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      return Profile.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  factory Profile.fromJson(Map<String, dynamic> j) {
    int n(String k) => math.max(0, (j[k] as num?)?.toInt() ?? 0);
    Map<String, int> m(String k) => {
          for (final e in ((j[k] as Map?) ?? {}).entries)
            e.key as String: (e.value as num).toInt(),
        };
    Set<String> s(String k) => {...((j[k] as List?) ?? []).cast<String>()};
    final p = Profile()
      ..food = n('food')
      ..totalFood = n('totalFood')
      ..xp = n('xp')
      ..bestScore = n('bestScore')
      ..bestMeters = n('bestMeters')
      ..plays = n('plays')
      ..totalMeters = n('totalMeters')
      ..rescued = n('rescued')
      ..near = n('near')
      ..smash = n('smash')
      ..fever = n('fever')
      ..drawings = n('drawings')
      ..tutorialDone = j['tutorialDone'] == true
      ..owned = s('owned')
      ..skin = j['skin'] as String? ?? 'red'
      ..roomLevels = m('rooms')
      ..met = m('met')
      ..unlocked = s('unlocked')
      ..claimedAchievements = s('claimed')
      ..stages = s('stages').toList()
      ..missionDay = j['missionDay'] as String? ?? ''
      ..missionBonusClaimed = j['missionBonus'] == true
      ..missionTier = n('missionTier')
      ..attendance = n('attendance')
      ..attendanceDay = j['attendanceDay'] as String? ?? ''
      ..dailyDay = j['dailyDay'] as String? ?? ''
      ..dailyBest = n('dailyBest')
      ..gatherSince = n('gatherSince')
      ..updatedAt = n('updatedAt');
    p.owned.add('red');
    if (!p.owned.contains(p.skin)) p.skin = 'red';
    final prog = ((j['missionProgress'] as List?) ?? []).cast<num>();
    final claimed = ((j['missionClaimed'] as List?) ?? []).cast<bool>();
    if (prog.length == 3) p.missionProgress = [for (final v in prog) v.toInt()];
    if (claimed.length == 3) p.missionClaimed = List.of(claimed);
    return p;
  }

  /// 기기와 클라우드의 진행 상황을 합친다. 어느 쪽에서 얻은 것도 잃지 않는다.
  ///
  /// 쓰면 줄어드는 먹이만은 더할 수 없으므로 더 많이 플레이한 쪽 값을 쓴다.
  static Profile merge(Profile a, Profile b) {
    final aLeads = a.totalFood != b.totalFood
        ? a.totalFood > b.totalFood
        : a.updatedAt >= b.updatedAt;
    final main = aLeads ? a : b, other = aLeads ? b : a;
    final p = Profile.fromJson(main.toJson());
    int max(int x, int y) => math.max(x, y);
    Map<String, int> maxMap(Map<String, int> x, Map<String, int> y) => {
          for (final k in {...x.keys, ...y.keys}) k: max(x[k] ?? 0, y[k] ?? 0),
        };
    p
      ..xp = max(a.xp, b.xp)
      ..bestScore = max(a.bestScore, b.bestScore)
      ..bestMeters = max(a.bestMeters, b.bestMeters)
      ..plays = max(a.plays, b.plays)
      ..totalMeters = max(a.totalMeters, b.totalMeters)
      ..rescued = max(a.rescued, b.rescued)
      ..near = max(a.near, b.near)
      ..smash = max(a.smash, b.smash)
      ..fever = max(a.fever, b.fever)
      ..drawings = max(a.drawings, b.drawings)
      ..tutorialDone = a.tutorialDone || b.tutorialDone
      ..owned = {...a.owned, ...b.owned}
      ..roomLevels = maxMap(a.roomLevels, b.roomLevels)
      ..met = maxMap(a.met, b.met)
      ..unlocked = {...a.unlocked, ...b.unlocked}
      ..claimedAchievements = {
        ...a.claimedAchievements,
        ...b.claimedAchievements
      }
      ..stages = {...main.stages, ...other.stages}.take(6).toList()
      ..attendance = max(a.attendance, b.attendance)
      ..attendanceDay = a.attendanceDay.compareTo(b.attendanceDay) >= 0
          ? a.attendanceDay
          : b.attendanceDay
      ..gatherSince = max(a.gatherSince, b.gatherSince)
      ..updatedAt = max(a.updatedAt, b.updatedAt);

    // 하루 단위 기록은 더 최근 날짜 쪽을, 같은 날이면 더 진행된 쪽을 쓴다.
    final byDay = a.missionDay.compareTo(b.missionDay);
    if (byDay == 0) {
      p.missionTier = math.min(a.missionTier, b.missionTier);
      for (var i = 0; i < 3; i++) {
        p.missionProgress[i] = max(a.missionProgress[i], b.missionProgress[i]);
        p.missionClaimed[i] = a.missionClaimed[i] || b.missionClaimed[i];
      }
      p.missionBonusClaimed = a.missionBonusClaimed || b.missionBonusClaimed;
    } else {
      final recent = byDay > 0 ? a : b;
      p
        ..missionDay = recent.missionDay
        ..missionTier = recent.missionTier
        ..missionProgress = List.of(recent.missionProgress)
        ..missionClaimed = List.of(recent.missionClaimed)
        ..missionBonusClaimed = recent.missionBonusClaimed;
    }
    final dailyCmp = a.dailyDay.compareTo(b.dailyDay);
    p.dailyDay = dailyCmp >= 0 ? a.dailyDay : b.dailyDay;
    p.dailyBest = dailyCmp == 0
        ? max(a.dailyBest, b.dailyBest)
        : (dailyCmp > 0 ? a.dailyBest : b.dailyBest);
    return p;
  }
}
