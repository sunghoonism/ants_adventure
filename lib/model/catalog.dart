import 'dart:ui' show Color;

import '../engine/entities.dart';

// ---------------------------------------------------------------- 의상

enum Accessory {
  none,
  headband,
  cap,
  leaf,
  strawberry,
  headphones,
  sunglasses,
  astronaut,
  robot,
  wizard,
  crown,
  star,
}

class Skin {
  final String id, name, hint;
  final int price;

  /// 0이면 바로 살 수 있고, 아니면 이 레벨부터.
  final int level;
  final Color body, dark, belly;
  final Accessory accessory;

  const Skin(this.id, this.name, this.hint, this.price, this.level, this.body,
      this.dark, this.belly, this.accessory);
}

const List<Skin> skins = [
  Skin('red', '불개미 도담', '모험을 시작한 용감한 개미', 0, 0, Color(0xFFC4532A),
      Color(0xFF7A2E17), Color(0xFFE98B4E), Accessory.none),
  Skin('leaf', '새싹 개미', '머리 위 새싹이 매일 자라요', 80, 0, Color(0xFF6BAA3A),
      Color(0xFF3C6B1E), Color(0xFFB9DD7A), Accessory.leaf),
  Skin('ninja', '그림자 닌자', '발소리가 여섯 배로 작아요', 180, 0, Color(0xFF3F4660),
      Color(0xFF1F2333), Color(0xFF6A7396), Accessory.headband),
  Skin('soccer', '축구왕 개미', '다리가 여섯 개라 드리블 천재', 300, 0, Color(0xFF2F7BD9),
      Color(0xFF173F78), Color(0xFFFFFFFF), Accessory.cap),
  Skin('berry', '딸기 개미', '달콤한 냄새가 나는 것 같아요', 450, 3, Color(0xFFF0587A),
      Color(0xFFA02A48), Color(0xFFFFC2CF), Accessory.strawberry),
  Skin('dj', 'DJ 붐비', '페로몬 피버만 기다리는 중', 650, 5, Color(0xFF8A56E8),
      Color(0xFF4B2A8F), Color(0xFFD6BEFF), Accessory.headphones),
  Skin('cool', '선글라스 형님', '햇빛보다 눈부신 자신감', 850, 7, Color(0xFFE0A21B),
      Color(0xFF8A5E07), Color(0xFFFFDF8A), Accessory.sunglasses),
  Skin('robot', '로보 개미 6호', '배터리는 설탕물', 1100, 9, Color(0xFF8FA3B5),
      Color(0xFF4A5B6B), Color(0xFFD5E2EC), Accessory.robot),
  Skin('space', '우주 개미', '다음 모험은 달나라', 1500, 12, Color(0xFFE9EEF5),
      Color(0xFF7C8CA3), Color(0xFFFFB65C), Accessory.astronaut),
  Skin('wizard', '꼬마 마법사', '주문은 "개미개미 얍!"', 2000, 15, Color(0xFF4D63D9),
      Color(0xFF26317E), Color(0xFFA9B6FF), Accessory.wizard),
  Skin('star', '별빛 개미', '밤하늘에서 떨어진 별을 달았어요', 2600, 20,
      Color(0xFF2B2F77), Color(0xFF14163F), Color(0xFFFFE27A), Accessory.star),
  Skin('queen', '황금 여왕', '개미굴 모두의 자랑', 4000, 25, Color(0xFFFFC73A),
      Color(0xFFB07A00), Color(0xFFFFF0B8), Accessory.crown),
];

Skin skinById(String id) =>
    skins.firstWhere((s) => s.id == id, orElse: () => skins.first);

// ---------------------------------------------------------------- 개미굴

class Room {
  final String id, name, emoji;
  final List<String> effects;
  const Room(this.id, this.name, this.emoji, this.effects);
}

const List<int> roomCosts = [60, 180, 420, 800, 1400];
const int maxRoomLevel = 5;

const List<Room> rooms = [
  Room('storage', '먹이 창고', '🌾', [
    '일개미들이 1시간마다 먹이 4개를 모아요',
    '1시간마다 먹이 8개',
    '1시간마다 먹이 12개',
    '1시간마다 먹이 16개',
    '1시간마다 먹이 20개',
  ]),
  Room('nursery', '애벌레방', '🥚', [
    '친구 1마리와 함께 출발해요',
    '구한 친구마다 먹이 +3',
    '친구 2마리와 함께 출발해요',
    '구한 친구마다 먹이 +6',
    '친구 3마리와 함께 출발해요',
  ]),
  Room('gym', '훈련장', '💪', [
    '아이템 시간 +0.6초',
    '아이템 시간 +1.2초',
    '아이템 시간 +1.8초',
    '아이템 시간 +2.4초',
    '아이템 시간 +3초',
  ]),
  Room('wing', '날개 연구소', '🪽', [
    '꾹 누를 때 더 천천히 내려와요',
    '활강이 더 부드러워져요',
    '활강이 더 부드러워져요',
    '활강이 더 부드러워져요',
    '깃털처럼 둥실둥실',
  ]),
  Room('queen', '여왕의 방', '👑', [
    '경험치 +10%',
    '경험치 +20%',
    '경험치 +30%',
    '경험치 +40%',
    '경험치 +50%',
  ]),
];

// ---------------------------------------------------------------- 계급

const List<String> _titles = [
  '꼬물꼬물 애벌레',
  '새내기 일개미',
  '부지런한 짐꾼',
  '길 찾는 정찰개미',
  '씩씩한 병정개미',
  '하늘 나는 날개개미',
  '든든한 대장개미',
  '개미굴의 영웅',
  '전설의 모험가',
];

String titleForLevel(int level) =>
    _titles[((level - 1) ~/ 4).clamp(0, _titles.length - 1)];

/// [level]에서 다음 레벨까지 필요한 경험치.
int xpForLevel(int level) => 80 + (level - 1) * 45;

int levelReward(int level) => 20 + level * 10;

// ---------------------------------------------------------------- 도감

class CodexEntry {
  final Kind kind;
  final String name, tip, fact;
  const CodexEntry(this.kind, this.name, this.tip, this.fact);
}

const List<CodexEntry> codex = [
  CodexEntry(Kind.bee, '붕붕 꿀벌', '위아래로 흔들리며 날아와요. 높이를 미리 바꾸세요.',
      '꿀벌은 꽃이 있는 방향과 거리를 춤으로 친구들에게 알려 줘요.'),
  CodexEntry(Kind.anteater, '날름 개미핥기', '느낌표가 뜨면 곧 혀를 내밀어요. 위로 날아 피하세요.',
      '개미핥기는 이빨이 없는 대신 60cm 가까이 되는 긴 혀로 개미를 먹어요.'),
  CodexEntry(Kind.spider, '대롱대롱 거미', '줄에 매달려 오르내려요. 아래쪽 길이 안전해요.',
      '거미는 다리가 여덟 개라서 곤충이 아니에요. 곤충은 다리가 여섯 개랍니다.'),
  CodexEntry(Kind.frog, '폴짝 개구리', '뛰어오르는 때를 보고 위로 넘어가세요.',
      '개구리는 폐뿐 아니라 촉촉한 피부로도 숨을 쉬어요.'),
  CodexEntry(Kind.car, '빵빵 장난감 자동차', '화면 끝에 경고가 뜨면 땅에서 떨어지세요.',
      '개미는 자기 몸무게보다 훨씬 무거운 것도 들 수 있어요. 하지만 자동차는 무리!'),
  CodexEntry(Kind.airplane, '슝슝 장난감 비행기', '아주 빨라요. 경고가 뜬 높이를 피하세요.',
      '여왕개미와 수개미는 결혼 비행을 할 때 날개로 하늘을 날아요.'),
  CodexEntry(Kind.crumb, '과자 부스러기', '페로몬 게이지가 조금씩 차요.',
      '먹이를 찾은 개미는 돌아가는 길에 페로몬을 남겨 친구들을 불러요.'),
  CodexEntry(Kind.cookie, '커다란 쿠키', '먹이 5개! 게이지도 많이 차요.',
      '개미는 몸속에 있는 먹이 주머니에 먹이를 담아 와서 친구들과 나눠 먹어요.'),
  CodexEntry(Kind.magnet, '꿀단지 자석', '주변 먹이가 저절로 끌려와요.',
      '꿀단지개미는 배에 단물을 가득 저장해 두었다가 친구들에게 나눠 줘요.'),
  CodexEntry(Kind.bread, '대왕 빵', '커다란 대왕개미가 되어 적을 날려 버려요.',
      '세계에는 1만 종이 넘는 개미가 살고, 크기도 1mm부터 3cm가 넘는 것까지 다양해요.'),
  CodexEntry(Kind.dandelion, '민들레 바람', '바람을 타고 슝! 잠깐 무적이에요.',
      '민들레 씨앗은 솜털 덕분에 바람을 타고 아주 멀리까지 날아가요.'),
];

// ---------------------------------------------------------------- 미션

enum MissionKind { food, distance, near, rescue, smash, fever, runs, daily, reach }

class Mission {
  final MissionKind kind;
  final int target, reward;
  const Mission(this.kind, this.target, this.reward);

  String get text => switch (kind) {
        MissionKind.food => '먹이 $target개 모으기',
        MissionKind.distance => '모두 합쳐 ${target}m 날기',
        MissionKind.near => '아슬아슬 피하기 $target번',
        MissionKind.rescue => '친구 $target마리 구하기',
        MissionKind.smash => '적 $target마리 날려 버리기',
        MissionKind.fever => '페로몬 피버 $target번 터뜨리기',
        MissionKind.runs => '모험 $target번 떠나기',
        MissionKind.daily => '오늘의 도전 $target번 하기',
        MissionKind.reach => '한 번에 ${target}m 가기',
      };
}

/// 미션 후보. 뒤로 갈수록 어렵고, 레벨에 맞는 것이 뽑힌다.
const Map<MissionKind, List<Mission>> missionPool = {
  MissionKind.food: [
    Mission(MissionKind.food, 60, 25),
    Mission(MissionKind.food, 150, 45),
    Mission(MissionKind.food, 300, 80),
  ],
  MissionKind.distance: [
    Mission(MissionKind.distance, 400, 25),
    Mission(MissionKind.distance, 1000, 45),
    Mission(MissionKind.distance, 2000, 80),
  ],
  MissionKind.near: [
    Mission(MissionKind.near, 3, 25),
    Mission(MissionKind.near, 8, 45),
    Mission(MissionKind.near, 15, 80),
  ],
  MissionKind.rescue: [
    Mission(MissionKind.rescue, 2, 25),
    Mission(MissionKind.rescue, 4, 45),
    Mission(MissionKind.rescue, 8, 80),
  ],
  MissionKind.smash: [
    Mission(MissionKind.smash, 2, 25),
    Mission(MissionKind.smash, 5, 45),
    Mission(MissionKind.smash, 10, 80),
  ],
  MissionKind.fever: [
    Mission(MissionKind.fever, 1, 25),
    Mission(MissionKind.fever, 3, 45),
    Mission(MissionKind.fever, 5, 80),
  ],
  MissionKind.runs: [
    Mission(MissionKind.runs, 3, 20),
    Mission(MissionKind.runs, 4, 35),
    Mission(MissionKind.runs, 5, 50),
  ],
  MissionKind.daily: [
    Mission(MissionKind.daily, 1, 30),
    Mission(MissionKind.daily, 1, 40),
    Mission(MissionKind.daily, 2, 60),
  ],
  MissionKind.reach: [
    Mission(MissionKind.reach, 150, 30),
    Mission(MissionKind.reach, 400, 50),
    Mission(MissionKind.reach, 800, 90),
  ],
};

const int missionBonus = 50;

// ---------------------------------------------------------------- 업적

enum Stat { bestMeters, bestScore, rescued, near, smash, fever, food, plays, rooms, skins, codex, drawings }

class AchievementDef {
  final String id, name, text;
  final Stat stat;
  final int target, reward;

  /// 10배 업적이면 바탕이 되는 업적의 ID. 같은 아이콘에 형광 테두리를 두른다.
  final String? tenfoldOf;
  const AchievementDef(
      this.id, this.name, this.text, this.stat, this.target, this.reward,
      {this.tenfoldOf});
}

const List<AchievementDef> achievements = [
  AchievementDef('first_flight', '첫 날갯짓', '모험을 한 번 떠나요', Stat.plays, 1, 20),
  AchievementDef('sunset', '노을까지 훨훨', '한 번에 400m를 가요', Stat.bestMeters, 400, 50),
  AchievementDef('candy', '과자 나라 도착', '한 번에 1600m를 가요', Stat.bestMeters, 1600, 200),
  AchievementDef('score10k', '만 점 클럽', '10000점을 넘겨요', Stat.bestScore, 10000, 200),
  AchievementDef('friends10', '우리는 친구', '친구 10마리를 구해요', Stat.rescued, 10, 50),
  AchievementDef('friends100', '북적북적 개미굴', '친구 100마리를 구해요', Stat.rescued, 100, 250),
  AchievementDef('near50', '아슬아슬 달인', '아슬아슬 피하기 50번', Stat.near, 50, 100),
  AchievementDef('smash30', '대왕개미 나가신다', '적 30마리를 날려 버려요', Stat.smash, 30, 100),
  AchievementDef('fever20', '피버 중독', '페로몬 피버 20번', Stat.fever, 20, 100),
  AchievementDef('food1000', '먹이 부자', '먹이를 모두 1000개 모아요', Stat.food, 1000, 100),
  AchievementDef('nest10', '개미굴 건축가', '방 레벨을 모두 합쳐 10', Stat.rooms, 10, 150),
  AchievementDef('codex', '곤충 박사', '도감을 모두 채워요', Stat.codex, 11, 200),
  AchievementDef('closet5', '패션 개미', '의상 5벌을 모아요', Stat.skins, 5, 150),
  AchievementDef('artist', '꼬마 예술가', '나만의 캐릭터를 그려요', Stat.drawings, 1, 50),
  AchievementDef('friends1000', '개미 왕국의 영웅', '친구 1000마리를 구해요', Stat.rescued, 1000, 1000,
      tenfoldOf: 'friends100'),
  AchievementDef('near500', '아슬아슬 전설', '아슬아슬 피하기 500번', Stat.near, 500, 600,
      tenfoldOf: 'near50'),
  AchievementDef('smash300', '대왕개미의 전설', '적 300마리를 날려 버려요', Stat.smash, 300, 600,
      tenfoldOf: 'smash30'),
  AchievementDef('fever200', '피버의 전설', '페로몬 피버 200번', Stat.fever, 200, 600,
      tenfoldOf: 'fever20'),
  AchievementDef('food10000', '먹이 재벌', '먹이를 모두 10000개 모아요', Stat.food, 10000, 600,
      tenfoldOf: 'food1000'),
];

// ---------------------------------------------------------------- 출석

/// 7일 주기 출석 보상. 하루를 빠뜨려도 처음으로 돌아가지 않고 이어진다.
const List<int> attendanceRewards = [20, 30, 40, 50, 60, 80, 150];
