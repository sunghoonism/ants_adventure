import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../model/catalog.dart';
import '../model/profile.dart';
import '../render/ant_painter.dart';
import '../services/audio.dart';
import '../services/game_store.dart';
import 'widgets.dart';

class NestScreen extends StatelessWidget {
  final GameStore store;
  const NestScreen(this.store, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = store.profile;
          final waiting = p.gathered(store.now());
          return MenuScaffold(
            title: '우리 개미굴',
            food: p.food,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                Panel(
                  child: Column(children: [
                    Text('🐜 함께 사는 친구 ${comma(p.rescued)}마리',
                        style: const TextStyle(
                            color: Palette.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                        p.rescued == 0
                            ? '모험에서 친구를 구하면 이곳으로 와요.'
                            : '모험에서 구한 친구들이 방마다 살고 있어요.',
                        style: const TextStyle(
                            color: Palette.soft,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700)),
                    if (p.room('storage') > 0) ...[
                      const SizedBox(height: 8),
                      ChunkyButton(
                        color: Palette.green,
                        onTap: waiting > 0
                            ? () {
                                final n = store
                                    .update((p) => p.collectGathered(store.now()));
                                Audio.instance.play(Sfx.cookie);
                                showToast(context, '일개미들이 먹이 $n개를 가져왔어요!');
                              }
                            : null,
                        child: Text(
                            waiting > 0
                                ? '🍪 모아 온 먹이 $waiting개 받기'
                                : '일개미들이 먹이를 찾고 있어요',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w900)),
                      ),
                      Text('최대 ${Profile.maxGatherHours}시간까지 모아요',
                          style: const TextStyle(
                              color: Palette.soft, fontSize: 12.5)),
                    ],
                  ]),
                ),
                for (final (i, r) in rooms.indexed) ...[
                  // 방과 방을 잇는 굴
                  Center(
                    child: Container(
                      width: 26,
                      height: 16,
                      decoration: const BoxDecoration(
                          color: Color(0xFF5B3A22),
                          border: Border.symmetric(
                              vertical:
                                  BorderSide(color: Palette.ink, width: 2.6))),
                    ),
                  ),
                  _RoomCard(store, r, i),
                ],
              ],
            ),
          );
        },
      );
}

class _RoomCard extends StatelessWidget {
  final GameStore store;
  final Room room;
  final int index;
  const _RoomCard(this.store, this.room, this.index);

  @override
  Widget build(BuildContext context) {
    final p = store.profile;
    final lv = p.room(room.id);
    final cost = p.nextRoomCost(room.id);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8A5A34),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Palette.ink, width: 2.6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        SizedBox(
          height: 84,
          width: double.infinity,
          child: LivePaint((c, s, t) => _scene(c, s, t, lv, p.rescued)),
        ),
        Container(
          color: Palette.cream,
          padding: const EdgeInsets.fromLTRB(14, 9, 12, 9),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${room.name}  Lv.$lv',
                        style: const TextStyle(
                            color: Palette.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                    if (lv > 0)
                      Text(room.effects[lv - 1],
                          style: const TextStyle(
                              color: Palette.green,
                              fontSize: 13,
                              fontWeight: FontWeight.w800)),
                    Text(
                        cost == null
                            ? '다 키웠어요!'
                            : '다음: ${room.effects[lv]}',
                        style: const TextStyle(
                            color: Palette.soft,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ]),
            ),
            const SizedBox(width: 8),
            if (cost != null)
              PriceButton(
                price: cost,
                affordable: p.food >= cost,
                onTap: () {
                  if (store.update((p) => p.upgradeRoom(room.id, store.now()))) {
                    Audio.instance.play(Sfx.buy);
                    showToast(context, '${room.emoji} ${room.name} 레벨 ${lv + 1}!');
                  }
                },
              )
            else
              const Text('⭐', style: TextStyle(fontSize: 26)),
          ]),
        ),
      ]),
    );
  }

  /// 방 안 풍경. 레벨이 오르면 물건이 늘고, 친구가 많으면 북적인다.
  void _scene(Canvas c, Size s, double t, int lv, int friends) {
    const colors = [
      Color(0xFFC98F55),
      Color(0xFFD9A4A0),
      Color(0xFF9FB39A),
      Color(0xFF93AFC9),
      Color(0xFFC3A0D6),
    ];
    final wall = lv == 0 ? const Color(0xFF74492A) : colors[index % 5];
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(8, 8, s.width - 8, s.height + 20),
            const Radius.circular(34)),
        fillOf(wall));
    c.drawRect(Rect.fromLTRB(0, s.height - 13, s.width, s.height),
        fillOf(const Color(0xFF6B4224)));
    final floor = s.height - 13;

    if (lv == 0) {
      final tp = TextPainter(
        text: TextSpan(
          text: '${room.emoji}  아직 비어 있어요',
          style: const TextStyle(
              fontSize: 15,
              color: Color(0xCCFFE9C9),
              fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset((s.width - tp.width) / 2, (floor - tp.height) / 2 + 5));
      tp.dispose();
      return;
    }
    for (var i = 0; i < lv; i++) {
      final tp = TextPainter(
        text: TextSpan(
            text: room.emoji, style: TextStyle(fontSize: 22.0 + (i % 2) * 5)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(28.0 + i * 34, floor - tp.height + 3));
      tp.dispose();
    }
    final n = math.min(friends - index, 3).clamp(0, 3);
    for (var i = 0; i < n; i++) {
      final span = s.width - 90;
      final p = ((t * (13 + i * 5) + i * 97 + index * 50) % (span * 2));
      final right = p < span;
      final x = 45 + (right ? p : span * 2 - p);
      c.save();
      c.translate(x, floor - 7);
      if (!right) c.scale(-1, 1);
      paintBuddy(c, t, i + index * 3, flying: false);
      c.restore();
    }
  }
}
