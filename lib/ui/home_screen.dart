import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine/run_config.dart';
import '../engine/run_engine.dart';
import '../model/catalog.dart';
import '../render/ant_painter.dart';
import '../render/scenery_painter.dart';
import '../services/art_store.dart';
import '../services/audio.dart';
import '../services/game_store.dart';
import 'closet_screen.dart';
import 'codex_screen.dart';
import 'game_screen.dart';
import 'lab_screen.dart';
import 'nest_screen.dart';
import 'ranking_screen.dart';
import 'reward_screen.dart';
import 'settings_sheet.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  final GameStore store;
  const HomeScreen(this.store, {super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameStore get store => widget.store;
  static const _lines = [
    '오늘은 어디까지 날아가 볼까?',
    '꾹 누르면 천천히 내려올 수 있어!',
    '친구가 많을수록 점수가 쑥쑥!',
    '위험할수록 아슬아슬 점수가 커져.',
    '페로몬이 가득 차면 피버 타임!',
    '비눗방울 속 친구를 꼭 구해 줘.',
    '개미굴 방을 키우면 더 멀리 갈 수 있어.',
  ];
  int _line = 0;

  @override
  void initState() {
    super.initState();
    _line = math.Random().nextInt(_lines.length);
    Audio.instance.music(Bgm.menu);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (!mounted) return;
    store.refreshDay();
    Audio.instance.music(Bgm.menu);
    setState(() => _line = (_line + 1) % _lines.length);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final p = store.profile;
            return Stack(children: [
              Positioned.fill(child: LivePaint(_backdrop)),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Column(children: [
                        _top(p.rank, p.food),
                        const SizedBox(height: 14),
                        const FittedBox(
                          child: InkText('개미의 모험',
                              size: 52, color: Color(0xFFFFE34D), stroke: 11),
                        ),
                        const FittedBox(
                          child: InkText('친구들과 함께 날아라!',
                              size: 17, stroke: 4.5),
                        ),
                        Expanded(child: _hero()),
                        ChunkyButton(
                          onTap: () => _open(GameScreen(store,
                              config: p.adventureConfig(
                                  DateTime.now().millisecondsSinceEpoch &
                                      0x7fffffff))),
                          radius: 28,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: Column(children: [
                            const Center(
                                child: InkText('모험 시작!', size: 31, stroke: 6)),
                            if (p.bestScore > 0)
                              Text(
                                  '최고 기록 ${comma(p.bestScore)}점 · ${comma(p.bestMeters)}m',
                                  style: const TextStyle(
                                      color: Palette.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800)),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(
                            child: ChunkyButton(
                              color: Palette.purple,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 9),
                              onTap: () => _open(GameScreen(store,
                                  config: RunConfig.daily(store.now()))),
                              child: Column(children: [
                                const FittedBox(
                                    child: InkText('오늘의 도전',
                                        size: 18, stroke: 4.5)),
                                Text(
                                    p.dailyBest > 0
                                        ? '오늘 ${comma(p.dailyBest)}점'
                                        : '모두 같은 코스!',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800)),
                              ]),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ChunkyButton(
                              color: Palette.pink,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 9),
                              onTap: () => _open(LabScreen(store)),
                              child: const Column(children: [
                                FittedBox(
                                    child: InkText('만들기 실험실',
                                        size: 18, stroke: 4.5)),
                                Text('내 그림 · 내 코스',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800)),
                              ]),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        Row(children: [
                          _nav('🏠', '개미굴', store.nestReady,
                              () => _open(NestScreen(store))),
                          _nav('👕', '옷장', false,
                              () => _open(ClosetScreen(store))),
                          _nav('🎁', '미션', store.rewardWaiting,
                              () => _open(RewardScreen(store))),
                          _nav('📖', '도감', false,
                              () => _open(CodexScreen(store))),
                          _nav('🏆', '순위', false,
                              () => _open(RankingScreen(store))),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
            ]);
          },
        ),
      );

  Widget _top(({int level, int into, int need}) r, int food) => Row(children: [
        Expanded(
          child: Panel(
            padding: const EdgeInsets.fromLTRB(8, 6, 12, 7),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: Palette.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Palette.ink, width: 2.2)),
                child: Text('${r.level}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titleForLevel(r.level),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Palette.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 3),
                      ProgressBar(r.into / r.need,
                          color: Palette.blue, height: 9),
                    ]),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        FoodBadge(food),
        const SizedBox(width: 8),
        ChunkyButton(
          color: Palette.yellow,
          radius: 16,
          label: '설정',
          padding: const EdgeInsets.all(7),
          onTap: () => showSettings(context, store),
          child: const Icon(Icons.settings_rounded, color: Palette.ink),
        ),
      ]);

  Widget _hero() => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Audio.instance.play(Sfx.flap);
          setState(() => _line = (_line + 1) % _lines.length);
        },
        child: Align(
          alignment: const Alignment(0, -0.75),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(20)),
            child: Text(_lines[_line],
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Palette.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
          ),
        ),
      );

  Widget _nav(String emoji, String label, bool dot, VoidCallback onTap) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Stack(clipBehavior: Clip.none, children: [
            SizedBox(
              width: double.infinity,
              child: ChunkyButton(
                color: Palette.cream,
                radius: 18,
                padding: const EdgeInsets.symmetric(vertical: 7),
                onTap: onTap,
                label: label,
                child: ExcludeSemantics(
                  child: Column(children: [
                    Text(emoji, style: const TextStyle(fontSize: 22)),
                    Text(label,
                        style: const TextStyle(
                            color: Palette.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900)),
                  ]),
                ),
              ),
            ),
            if (dot)
              Positioned(
                right: -2,
                top: -4,
                child: Container(
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                      color: const Color(0xFFFF4B3E),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.4)),
                ),
              ),
          ]),
        ),
      );

  void _backdrop(Canvas c, Size s, double t) {
    final p = store.profile;
    final scale = math.max(s.width / 400, s.height / 860);
    // 시간대에 맞는 하늘을 보여 준다.
    final hour = store.now().hour;
    final zone = hour >= 19 || hour < 6
        ? Zone.night
        : hour >= 17
            ? Zone.sunset
            : Zone.forest;
    c.save();
    c.scale(scale);
    final h = s.height / scale, w = s.width / scale;
    final lift = h * 0.66 - RunEngine.groundY;
    c.translate(0, lift);
    paintScenery(c, Rect.fromLTRB(0, -lift, w, h - lift),
        distance: 300 + t * 40, t: t, zoneAt: (_) => zone);

    // 구한 친구들이 뒤를 따라다닌다.
    final cx = w / 2 + 14, cy = RunEngine.groundY - 88;
    final n = math.min(6, p.rescued);
    for (var i = n - 1; i >= 0; i--) {
      c.save();
      c.translate(cx - 58 - i * 27, cy + math.sin(t * 2.4 - (i + 1) * 0.5) * 11 + 8);
      paintBuddy(c, t, i);
      c.restore();
    }
    c.save();
    c.translate(cx, cy + math.sin(t * 2.4) * 11);
    c.scale(1.9);
    paintAnt(c,
        skin: skinById(p.skin), t: t, custom: store.art.images[ArtTarget.ant]);
    c.restore();
    c.restore();
  }
}
