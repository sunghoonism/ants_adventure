# 개미의 모험

날개 개미가 친구들을 구하며 날아가는 원터치 비행 게임입니다. (Flutter + Flame, 한국어)

- 패키지: `com.ant_revolution.ants_adventure`
- 조작: **톡** 누르면 날갯짓, **꾹** 누르고 있으면 천천히 활강

## 놀이 구성

| 구분 | 내용 |
|---|---|
| 모험 | 400m마다 무대가 바뀌는 끝없는 비행. 구한 친구가 뒤를 따라오고, 부딪힐 때 한 마리씩 막아 준다 |
| 속도 | 멀리 갈수록 계속 빨라진다. 400m 1.2배, 1600m 1.7배, 5000m 2.1배, 20000m 3.3배, 최대 5배에 가까워짐 (`RunEngine.baseSpeedAt`) |
| 페로몬 피버 | 먹이를 먹거나 적을 아슬아슬하게 스치면 게이지가 차고, 다 차면 점수 2배 |
| 오늘의 도전 | 날짜로 만든 같은 코스를 모두가 같은 조건으로 플레이 |
| 만들기 실험실 | 캐릭터 직접 그리기(사진 → 픽셀 그림 포함), 나만의 코스, `XXXX-XXXX` 코드로 공유 |
| 성장 | 레벨, 개미굴 방 5개, 의상 12벌, 도감 11종, 업적 19개(10배 업적 5개 포함), 오늘의 미션 3개, 출석 선물 |
| Google Play 게임즈 | 로그인, 순위표(전체, 친구, 오늘의 도전), 업적, 클라우드 저장, 게임 중 라이벌 표시 |

광고와 유료 상품은 없습니다. 그린 그림은 기기 안에만 저장합니다.

## 코드 구조

| 폴더 | 역할 |
|---|---|
| `lib/engine` | 게임 규칙. 화면과 무관하며 같은 시드면 늘 같은 결과 |
| `lib/model` | 의상, 방, 미션, 업적 목록과 저장 데이터(클라우드 합치기 포함) |
| `lib/render` | 캐릭터와 배경을 코드로 그리는 부분 (이미지 파일 없음) |
| `lib/game` | 엔진을 Flame 게임 루프에 연결 |
| `lib/services` | 저장, 소리, Play 게임즈, 내 그림 |
| `lib/ui` | 화면들 |
| `tool/make_sfx.py` | 효과음 합성 (numpy 필요) |

## Google Play 게임즈

Play Console > 개미의 모험 > 사용자 늘리기 > **Play Games 서비스**에 있습니다.

| 항목 | 값 |
|---|---|
| 프로젝트 ID | `1024747783015` (`android/app/src/main/res/values/games.xml`) |
| Google Cloud 프로젝트 | `googleplaystore` (`hale-music-518909-b7`) |
| 순위표 2개, 업적 19개 | ID는 `lib/config/play_games_ids.dart` |
| 저장된 게임 | 사용 |
| OAuth 클라이언트 | `ants_adventure Play signing`(스토어 설치용), `ants_adventure upload key`(직접 설치용) |

2026-12-26에 Play 게임즈 프로젝트와 로그인 동의 화면을 모두 **게시**했습니다. 누구나 로그인할 수 있습니다.

- 업적 점수는 1점이 100 XP입니다. 횟수 업적은 5점(500 XP), 그 10배 업적은 20점(2000 XP)입니다.
- 게시한 업적은 삭제할 수 없습니다. 업적을 고치거나 더하면 Play Games 서비스 > 게시에서 다시 게시해야 반영됩니다.
- 동의 화면(Google Cloud > Google 인증 플랫폼)에는 `games`, `games_lite` 범위와 홈페이지, 개인정보처리방침 주소가 있어야 합니다.
- 로그인이 안 되면 폰을 USB로 연결해 `adb shell setprop log.tag.Games VERBOSE` 뒤 `adb logcat`으로 원인을 봅니다.

업적을 추가하는 순서: `lib/model/catalog.dart`에 정의(10배 업적은 `tenfoldOf`) → 아이콘과 ZIP 만들기 → 콘솔에서 가져오기 → 받은 ID를 `lib/config/play_games_ids.dart`에 넣기 → 게시.

업적 아이콘은 `lib/render/achievement_icon.dart`에서 그리고 `test/preview/play_icons.dart`로 PNG를 뽑습니다. 업적 가져오기용 ZIP은 `tool/make_play_achievements.py`로 만듭니다.

## 테스트와 빌드

```powershell
flutter test
flutter build appbundle --release   # 스토어 업로드용
flutter build apk --release         # 폰에 직접 설치해 시험할 때
```

그림을 바꿨다면 `flutter test test/preview/art_preview.dart --dart-define=OUT=C:/temp`로 PNG를 뽑아 볼 수 있습니다.

## 스토어 스크린샷

`test/preview/store_shots.dart`를 시험용 기기에서 실행하면 봇이 게임을 하다가 정한 순간에 멈춰 1080x1920 PNG를 만듭니다.
결과물은 `../_aab_out/ants_adventure_store`에 있습니다. 찍을 순간은 `test/preview/find_moments.dart`로 찾습니다.
