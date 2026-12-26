import 'package:material_ui/material_ui.dart';

import '../engine/run_config.dart';
import '../services/game_store.dart';
import '../services/play_games.dart';
import 'settings_sheet.dart';
import 'widgets.dart';

enum _Board {
  best('전체 최고'),
  friends('친구'),
  daily('오늘의 도전');

  final String label;
  const _Board(this.label);
}

class RankingScreen extends StatefulWidget {
  final GameStore store;
  const RankingScreen(this.store, {super.key});
  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  _Board _board = _Board.best;
  Future<List<RankRow>>? _rows;
  bool _wasSignedIn = false;

  GameStore get store => widget.store;

  void _load() => _rows = store.play
      .top(daily: _board == _Board.daily, friends: _board == _Board.friends);

  static const _style = TextStyle(
      color: Palette.ink, fontSize: 15.5, fontWeight: FontWeight.w900);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = store.profile, play = store.play;
          if (play.signedIn && !_wasSignedIn) {
            _wasSignedIn = true;
            _load();
          }
          return MenuScaffold(
            title: '순위와 기록',
            zone: Zone.night,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                Panel(
                  child: Column(children: [
                    const Text('📊 나의 기록',
                        style: TextStyle(
                            color: Palette.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    for (final (k, v) in [
                      ('최고 점수', '${comma(p.bestScore)}점'),
                      ('가장 멀리', '${comma(p.bestMeters)}m'),
                      ('오늘의 도전', '${comma(p.dailyBest)}점'),
                      ('모험 횟수', '${comma(p.plays)}번'),
                      ('날아온 거리', '${comma(p.totalMeters)}m'),
                      ('구한 친구', '${comma(p.rescued)}마리'),
                      ('아슬아슬 피하기', '${comma(p.near)}번'),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(children: [
                          Expanded(child: Text(k, style: _style)),
                          Text(v, style: _style),
                        ]),
                      ),
                  ]),
                ),
                const SizedBox(height: 12),
                Panel(child: Center(child: PlayGamesPanel(store))),
                if (play.signedIn) ...[
                  const SizedBox(height: 12),
                  Row(children: [
                    for (final b in _Board.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChunkyButton(
                            color:
                                b == _board ? Palette.orange : Palette.cream,
                            radius: 14,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            onTap: () => setState(() {
                              _board = b;
                              _load();
                            }),
                            child: Center(
                                child: FittedBox(
                                    child: Text(b.label, style: _style))),
                          ),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 8),
                  Panel(child: _list()),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: ChunkyButton(
                          color: Palette.yellow,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          onTap: play.showLeaderboards,
                          child: const Center(
                              child: Text('순위표 크게', style: _style))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChunkyButton(
                          color: Palette.yellow,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          onTap: play.showAchievements,
                          child: const Center(
                              child: Text('Play 업적', style: _style))),
                    ),
                  ]),
                ],
              ],
            ),
          );
        },
      );

  Widget _list() => FutureBuilder(
        future: _rows,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator()));
          }
          final rows = snap.data ?? const <RankRow>[];
          if (rows.isEmpty) {
            return Text(
                _board == _Board.friends
                    ? '아직 보여 줄 친구 기록이 없어요.\n"순위표 크게"에서 친구 목록을 연결할 수 있어요.'
                    : '아직 기록이 없어요. 첫 주인공이 되어 보세요!',
                textAlign: TextAlign.center,
                style: _style);
          }
          return Column(children: [
            for (final r in rows)
              Container(
                color: r.me ? const Color(0x55FFCB3D) : null,
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
                child: Row(children: [
                  SizedBox(
                      width: 42,
                      child: Text(
                          switch (r.rank) {
                            1 => '🥇',
                            2 => '🥈',
                            3 => '🥉',
                            _ => '${r.rank}',
                          },
                          style: _style)),
                  Expanded(
                      child: Text(r.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _style)),
                  Text(comma(r.score), style: _style),
                ]),
              ),
          ]);
        },
      );
}
