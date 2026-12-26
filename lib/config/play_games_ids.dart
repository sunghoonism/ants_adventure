/// Google Play 게임즈 서비스 ID.
///
/// Play Console > 사용자 늘리기 > Play Games 서비스에서 만든 값을 넣는다.
/// 숫자로 된 프로젝트(앱) ID는 android/app/src/main/res/values/games.xml에 넣는다.
/// 비어 있으면 로그인 관련 화면이 "준비 중"으로 보이고 나머지는 그대로 동작한다.
class PlayGamesIds {
  static const bool enabled = bestLeaderboard != '';

  /// 최고 점수 순위표.
  static const String bestLeaderboard = 'CgkI54bpvekdEAIQDg';

  /// 오늘의 도전 순위표. Play 게임즈가 하루, 한 주, 전체로 나눠 보여 준다.
  static const String dailyLeaderboard = 'CgkI54bpvekdEAIQDw';

  /// 게임 안 업적 ID -> Play 게임즈 업적 ID.
  static const Map<String, String> achievements = {
    'first_flight': 'CgkI54bpvekdEAIQBw',
    'sunset': 'CgkI54bpvekdEAIQAw',
    'candy': 'CgkI54bpvekdEAIQBA',
    'score10k': 'CgkI54bpvekdEAIQDA',
    'friends10': 'CgkI54bpvekdEAIQAQ',
    'friends100': 'CgkI54bpvekdEAIQCg',
    'near50': 'CgkI54bpvekdEAIQAg',
    'smash30': 'CgkI54bpvekdEAIQCA',
    'fever20': 'CgkI54bpvekdEAIQBQ',
    'food1000': 'CgkI54bpvekdEAIQBg',
    'nest10': 'CgkI54bpvekdEAIQCw',
    'codex': 'CgkI54bpvekdEAIQDQ',
    'closet5': 'CgkI54bpvekdEAIQAA',
    'artist': 'CgkI54bpvekdEAIQCQ',
    'friends1000': 'CgkI54bpvekdEAIQEw',
    'near500': 'CgkI54bpvekdEAIQFQ',
    'smash300': 'CgkI54bpvekdEAIQEg',
    'fever200': 'CgkI54bpvekdEAIQFA',
    'food10000': 'CgkI54bpvekdEAIQFg',
  };
}
