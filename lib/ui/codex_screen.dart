import 'package:material_ui/material_ui.dart';

import '../engine/entities.dart';
import '../engine/run_config.dart';
import '../model/catalog.dart';
import '../render/creature_painter.dart';
import '../services/game_store.dart';
import 'widgets.dart';

class CodexScreen extends StatelessWidget {
  final GameStore store;
  const CodexScreen(this.store, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = store.profile;
    return MenuScaffold(
      title: '모험 도감 ${p.stat(Stat.codex)}/${codex.length}',
      zone: Zone.sunset,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        itemCount: codex.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final e = codex[i];
          final seen = p.seen(e.kind);
          return Panel(
            child: Row(children: [
              Container(
                width: 92,
                height: 84,
                decoration: BoxDecoration(
                    color: const Color(0xFFBFE6F7),
                    borderRadius: BorderRadius.circular(14)),
                clipBehavior: Clip.antiAlias,
                child: seen
                    ? LivePaint((c, s, t) => _draw(c, s, t, e.kind))
                    : const Center(child: InkText('?', size: 38)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(seen ? e.name : '아직 만나지 못했어요',
                          style: const TextStyle(
                              color: Palette.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w900)),
                      if (seen) ...[
                        Text(
                            '${e.kind.isEnemy ? '만난' : '얻은'} 횟수 ${comma(p.met[e.kind.name] ?? 0)}번',
                            style: const TextStyle(
                                color: Palette.orange,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(e.tip,
                            style: const TextStyle(
                                color: Palette.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text('💡 ${e.fact}',
                            style: const TextStyle(
                                color: Palette.soft, fontSize: 12.5)),
                      ] else
                        const Text('모험을 떠나 직접 찾아보세요.',
                            style: TextStyle(
                                color: Palette.soft, fontSize: 13)),
                    ]),
              ),
            ]),
          );
        },
      ),
    );
  }

  void _draw(Canvas c, Size s, double t, Kind kind) {
    final ground = kind == Kind.anteater || kind == Kind.car || kind == Kind.frog;
    c.translate(s.width / 2 + (kind == Kind.anteater ? -4 : 0),
        s.height * (ground ? 0.8 : 0.5));
    c.scale(kind.isEnemy ? 0.85 : 1.1);
    final e = Entity(kind, 0, 0)..t = t;
    paintEntity(c, e);
  }
}
