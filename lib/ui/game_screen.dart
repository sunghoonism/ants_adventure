import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart' show GameWidget;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../engine/run_config.dart';
import '../engine/run_engine.dart';
import '../game/run_game.dart';
import '../model/catalog.dart';
import '../model/profile.dart';
import '../services/art_store.dart';
import '../services/audio.dart';
import '../services/game_store.dart';
import 'widgets.dart';

enum _Phase { ready, playing, paused, falling, revive, result }

class GameScreen extends StatefulWidget {
  final GameStore store;
  final RunConfig config;
  const GameScreen(this.store, {super.key, required this.config});

  static const int reviveCost = 40;

  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late RunGame game;
  _Phase _phase = _Phase.ready;
  RunResult? _result;
  String? _banner;
  Timer? _bannerTimer, _overTimer;
  bool _beatBest = false;
  int _startBest = 0;

  GameStore get store => widget.store;
  Profile get profile => store.profile;
  RunMode get mode => widget.config.mode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _newGame(widget.config);
  }

  void _newGame(RunConfig config) {
    _startBest = mode == RunMode.daily ? profile.dailyBest : profile.bestScore;
    _beatBest = _startBest == 0 || mode == RunMode.custom;
    game = RunGame(
      engine: RunEngine(config),
      skin: skinById(profile.skin),
      customAnt: store.art.images[ArtTarget.ant],
      customEnemies: store.art.enemies,
      onEvent: _onEvent,
    );
    _phase = _Phase.ready;
    _result = null;
    _banner = null;
    Audio.instance.music(switch (mode) {
      RunMode.adventure => Bgm.adventure,
      RunMode.daily => Bgm.daily,
      RunMode.custom => Bgm.custom,
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bannerTimer?.cancel();
    _overTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  void _onEvent(RunEvent e) {
    final a = Audio.instance;
    switch (e.type) {
      case EventType.flap:
        a.play(Sfx.flap);
      case EventType.crumb:
        a.play(Sfx.crumb);
      case EventType.cookie:
        a.play(Sfx.cookie);
      case EventType.buddy:
        a.play(Sfx.buddy);
      case EventType.hurt:
        a.play(Sfx.hurt);
        a.buzz(true);
      case EventType.smash:
        a.play(Sfx.smash);
        a.buzz();
      case EventType.near:
        a.play(Sfx.near);
        a.buzz();
      case EventType.power:
        a.play(Sfx.power);
      case EventType.fever:
        a.play(Sfx.fever);
        _show('페로몬 피버! 점수 2배!');
      case EventType.zone:
        _show('${Zone.values[e.value].label} 도착!');
      case EventType.over:
        a.play(Sfx.over);
        a.buzz(true);
        _fell();
    }
  }

  // 게임 루프 안에서 불리므로 화면 변경은 프레임이 끝난 뒤로 미룬다.
  void _later(VoidCallback f) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(f);
      });

  void _show(String text) {
    _later(() => _banner = text);
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _banner = null);
    });
  }

  void _fell() {
    game.running = false;
    _later(() => _phase = _Phase.falling);
    _overTimer?.cancel();
    _overTimer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      final e = game.engine;
      final offer = e.config.canRevive &&
          !e.revived &&
          e.meters >= 60 &&
          profile.food + e.food >= GameScreen.reviveCost;
      offer ? setState(() => _phase = _Phase.revive) : _finish();
    });
  }

  void _finish() {
    final result = store.finish(game.engine);
    if (result.levelUp || result.newBest) Audio.instance.play(Sfx.levelup);
    setState(() {
      _result = result;
      _phase = _Phase.result;
    });
  }

  void _revive() {
    // 이번 판에서 모은 먹이부터 쓰고, 모자라면 모아 둔 먹이를 쓴다.
    final e = game.engine;
    final fromRun = math.min(e.food, GameScreen.reviveCost);
    e.food -= fromRun;
    final rest = GameScreen.reviveCost - fromRun;
    if (rest > 0) store.update((p) => p.food -= rest);
    Audio.instance.play(Sfx.power);
    setState(() => _phase = _Phase.playing);
    game.continueRun();
  }

  void _pause() {
    if (_phase != _Phase.playing) return;
    game.running = false;
    game.release();
    setState(() => _phase = _Phase.paused);
  }

  void _resume() {
    setState(() => _phase = _Phase.playing);
    game.running = true;
  }

  void _down(PointerDownEvent _) {
    if (_phase == _Phase.ready) {
      if (!profile.tutorialDone) {
        store.update((p) => p.tutorialDone = true);
      }
      setState(() => _phase = _Phase.playing);
      game.running = true;
    }
    if (_phase == _Phase.playing) game.press();
  }

  void _retry() => setState(() => _newGame(mode == RunMode.adventure
      ? profile.adventureConfig(
          DateTime.now().millisecondsSinceEpoch & 0x7fffffff)
      : widget.config));

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _phase == _Phase.ready || _phase == _Phase.result,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _phase == _Phase.paused ? _resume() : _pause();
        },
        child: Scaffold(
          body: Stack(children: [
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _down,
                onPointerUp: (_) => game.release(),
                onPointerCancel: (_) => game.release(),
                child: GameWidget(key: ObjectKey(game), game: game),
              ),
            ),
            if (_phase != _Phase.result)
              SafeArea(
                child: ValueListenableBuilder(
                  valueListenable: game.frame,
                  builder: (_, _, _) => _hud(),
                ),
              ),
            if (_banner != null && _phase == _Phase.playing)
              IgnorePointer(
                child: Align(
                  alignment: const Alignment(0, -0.42),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_banner),
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.elasticOut,
                    builder: (_, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: InkText(_banner!,
                            size: 30, color: Palette.yellow, stroke: 7),
                      ),
                    ),
                  ),
                ),
              ),
            if (_phase == _Phase.ready) IgnorePointer(child: _ready()),
            if (_phase == _Phase.paused) _shade(_pausePanel()),
            if (_phase == _Phase.revive) _shade(_revivePanel()),
            if (_phase == _Phase.result)
              _shade(ResultPanel(
                store: store,
                result: _result!,
                config: widget.config,
                onRetry: _retry,
                onHome: () => Navigator.of(context).pop(),
              )),
          ]),
        ),
      );

  Widget _shade(Widget child) => Positioned.fill(
        child: ColoredBox(
          color: const Color(0x99241208),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: child),
              ),
            ),
          ),
        ),
      );

  Widget _hud() {
    final e = game.engine;
    if (!_beatBest && e.score > _startBest) {
      _beatBest = true;
      _show('최고 기록 돌파!');
      Audio.instance.play(Sfx.levelup);
    }
    final rival = nextRival(store, e.score, mode, _startBest);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: IgnorePointer(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                        child: InkText(comma(e.score), size: 34, stroke: 7)),
                    Row(children: [
                      const FoodIcon(size: 14),
                      const SizedBox(width: 3),
                      InkText('${e.food}', size: 15, stroke: 4),
                      const SizedBox(width: 12),
                      InkText('${comma(e.meters)}m', size: 15, stroke: 4),
                      const SizedBox(width: 12),
                      InkText('x${e.multiplier.toStringAsFixed(1)}',
                          size: 15,
                          stroke: 4,
                          color: e.feverT > 0
                              ? const Color(0xFFFF9BDD)
                              : e.buddies > 0
                                  ? const Color(0xFFB9FF8A)
                                  : Colors.white),
                    ]),
                    if (rival != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: InkText('▲ $rival',
                            size: 12.5, stroke: 3.5, color: Palette.yellow),
                      ),
                  ]),
            ),
          ),
          if (_phase == _Phase.playing)
            ChunkyButton(
              color: Palette.yellow,
              radius: 16,
              label: '잠깐 멈춤',
              padding: const EdgeInsets.all(7),
              onTap: _pause,
              child: const Icon(Icons.pause_rounded, color: Palette.ink),
            ),
        ]),
        const SizedBox(height: 7),
        IgnorePointer(child: _gauges(e)),
      ]),
    );
  }

  Widget _gauges(RunEngine e) {
    final items = <Widget>[
      _gauge('페로몬', e.feverT > 0 ? e.feverT / 7 : e.pheromone, Palette.pink),
      if (e.magnetT > 0)
        _gauge('자석', e.magnetT / (8 + e.config.powerBonus), Palette.yellow),
      if (e.giantT > 0)
        _gauge('대왕', e.giantT / (5 + e.config.powerBonus), Palette.orange),
      if (e.dashT > 0)
        _gauge('바람', e.dashT / (2.2 + e.config.powerBonus * 0.4), Palette.green),
    ];
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(children: items),
    );
  }

  Widget _gauge(String label, double v, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(children: [
          SizedBox(
              width: 46,
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: InkText(label, size: 13, stroke: 3.5))),
          SizedBox(width: 130, child: ProgressBar(v, color: color, height: 11)),
        ]),
      );

  Widget _ready() {
    final first = !profile.tutorialDone;
    return SafeArea(
      child: Align(
        alignment: const Alignment(0, 0.72),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (first)
              Panel(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final (icon, text) in const [
                    ('👆', '톡! 누르면 날아올라요'),
                    ('✋', '꾹 누르고 있으면 천천히 내려와요'),
                    ('🫧', '비눗방울 속 친구를 구해요. 위험할 때 지켜 줘요'),
                    ('✨', '적에게 가까이 스치면 아슬아슬 점수!'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Text(icon, style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(text,
                                style: const TextStyle(
                                    color: Palette.ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800))),
                      ]),
                    ),
                ]),
              )
            else if (mode == RunMode.daily)
              const InkText('오늘은 모두 같은 코스, 같은 조건!', size: 17, stroke: 4.5),
            const SizedBox(height: 12),
            const InkText('화면을 톡! 누르면 출발',
                size: 25, color: Palette.yellow, stroke: 6),
          ]),
        ),
      ),
    );
  }

  Widget _wide(String text, Color color, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SizedBox(
          width: double.infinity,
          child: ChunkyButton(
              color: color,
              onTap: onTap,
              child: Center(child: InkText(text, size: 19, stroke: 4.5))),
        ),
      );

  Widget _pausePanel() => Panel(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const InkText('잠깐 쉬는 중', size: 26),
          const SizedBox(height: 6),
          _wide('이어서 하기', Palette.green, _resume),
          _wide('여기서 끝내기', Palette.orange, _finish),
        ]),
      );

  Widget _revivePanel() => Panel(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const InkText('앗, 부딪혔다!', size: 26),
          const SizedBox(height: 6),
          Text('${comma(game.engine.score)}점까지 왔어요. 이어서 할까요?',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Palette.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
          _wide('🍪 ${GameScreen.reviveCost}개로 이어 하기', Palette.green, _revive),
          _wide('결과 보기', Palette.orange, _finish),
        ]),
      );
}

/// 바로 위에 있는 라이벌이나 내 기록. 따라잡을 상대가 없으면 null.
String? nextRival(GameStore store, int score, RunMode mode, int best) {
  if (mode == RunMode.custom) return null;
  if (mode == RunMode.adventure) {
    final above = store.rivals.where((r) => !r.me && r.score > score).toList()
      ..sort((a, b) => a.score - b.score);
    if (above.isNotEmpty) {
      final r = above.first;
      return '${r.name} ${comma(r.score)}';
    }
  }
  return best > score ? '내 최고 기록 ${comma(best)}' : null;
}

class ResultPanel extends StatelessWidget {
  final GameStore store;
  final RunResult result;
  final RunConfig config;
  final VoidCallback onRetry, onHome;
  const ResultPanel(
      {super.key,
      required this.store,
      required this.result,
      required this.config,
      required this.onRetry,
      required this.onHome});

  static const _style = TextStyle(
      color: Palette.ink, fontSize: 15, fontWeight: FontWeight.w800);

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(children: [
          Expanded(child: Text(label, style: _style)),
          Text(value, style: _style),
        ]),
      );

  /// 다음 판의 목표가 될 만한 것 하나.
  String get _next {
    final p = store.profile;
    if (config.mode != RunMode.custom) {
      for (var i = 0; i < 3; i++) {
        if (p.missionReady(i)) return '미션을 달성했어요! 선물을 받으러 가요 🎁';
      }
      final list = p.missions;
      for (var i = 0; i < 3; i++) {
        final left = list[i].target - p.missionProgress[i];
        if (!p.missionClaimed[i] && p.missionProgress[i] * 2 >= list[i].target) {
          return '${list[i].text}까지 $left 남았어요!';
        }
      }
    }
    for (final r in rooms) {
      final cost = p.nextRoomCost(r.id);
      if (cost != null && p.food >= cost) {
        return '${r.name}, 이제 키울 수 있어요! ${r.emoji}';
      }
    }
    final gap = p.bestScore - result.score;
    if (gap > 0 && gap < 500) return '최고 기록까지 겨우 ${comma(gap)}점!';
    return '친구를 많이 데리고 다니면 점수가 커져요.';
  }

  Future<void> _share() async {
    final what = switch (config.mode) {
      RunMode.daily => '오늘의 도전에서',
      RunMode.custom => '내가 고른 코스에서',
      RunMode.adventure => '모험에서',
    };
    final code = config.stage?.code;
    await SharePlus.instance.share(ShareParams(
        text: '🐜 개미의 모험 $what ${comma(result.score)}점! '
            '${comma(result.meters)}m까지 날았어. 너도 도전해 봐!\n'
            '${code == null ? '' : '코스 코드: $code\n'}'
            'https://play.google.com/store/apps/details?id=com.ant_revolution.ants_adventure'));
  }

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          InkText(result.newBest ? '🎉 새 최고 기록!' : '모험 끝!',
              size: 26, color: result.newBest ? Palette.yellow : Colors.white),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: result.score.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => FittedBox(
                child: InkText('${comma(v.round())}점', size: 46, stroke: 9)),
          ),
          const SizedBox(height: 6),
          _row('날아온 거리', '${comma(result.meters)}m'),
          _row('모은 먹이', '🍪 ${result.food}'),
          if (result.bonusFood > 0)
            _row('애벌레방 보너스', '🍪 ${result.bonusFood}'),
          if (result.rescued > 0)
            _row('개미굴에 온 친구', '${result.rescued}마리'),
          if (config.mode == RunMode.custom)
            const Text('실험실에서는 먹이를 한 판에 15개까지 받아요.',
                style: TextStyle(color: Palette.soft, fontSize: 12.5))
          else
            _row('경험치', '+${result.xp}'),
          if (result.levelUp)
            _badge(
                '레벨 ${result.levelAfter} 달성! ${titleForLevel(result.levelAfter)}  🍪 +${result.levelFood}',
                Palette.blue),
          for (final a in result.unlocked)
            _badge('업적 달성: ${a.name}', Palette.purple),
          const SizedBox(height: 8),
          Text(_next,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Palette.orange,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ChunkyButton(
                onTap: onRetry,
                child: const Center(
                    child: InkText('한 번 더!', size: 24, stroke: 5))),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: ChunkyButton(
                  color: Palette.yellow,
                  onTap: onHome,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: const Center(child: Text('🏠 홈으로', style: _style))),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ChunkyButton(
                  color: Palette.sand,
                  onTap: _share,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: const Center(child: Text('📣 자랑하기', style: _style))),
            ),
          ]),
        ]),
      );

  Widget _badge(String text, Color color) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(12)),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900)),
      );
}
