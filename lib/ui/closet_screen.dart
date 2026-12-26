import 'package:material_ui/material_ui.dart';

import '../model/catalog.dart';
import '../services/art_store.dart';
import '../services/audio.dart';
import '../services/game_store.dart';
import 'widgets.dart';

class ClosetScreen extends StatelessWidget {
  final GameStore store;
  const ClosetScreen(this.store, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = store.profile;
          final drawn = store.art.images.containsKey(ArtTarget.ant);
          return MenuScaffold(
            title: '개미 옷장',
            food: p.food,
            child: Column(children: [
              if (drawn)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  child: Panel(
                    child: Row(children: [
                      const Expanded(
                        child: Text('지금은 직접 그린 개미를 쓰고 있어요.',
                            style: TextStyle(
                                color: Palette.ink,
                                fontWeight: FontWeight.w800)),
                      ),
                      ChunkyButton(
                        color: Palette.yellow,
                        radius: 14,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        onTap: () async {
                          await store.art.remove(ArtTarget.ant);
                          store.update((_) {});
                        },
                        child: const Text('의상 쓰기',
                            style: TextStyle(
                                color: Palette.ink,
                                fontWeight: FontWeight.w900)),
                      ),
                    ]),
                  ),
                ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      mainAxisExtent: 218,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10),
                  itemCount: skins.length,
                  itemBuilder: (_, i) => _card(context, skins[i]),
                ),
              ),
            ]),
          );
        },
      );

  Widget _card(BuildContext context, Skin s) {
    final p = store.profile;
    final owned = p.owned.contains(s.id), on = p.skin == s.id;
    final locked = !owned && p.level < s.level;
    return Panel(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      color: on ? const Color(0xFFFFE9A8) : Palette.cream,
      child: Column(children: [
        Expanded(
          child: Opacity(
              opacity: locked ? 0.45 : 1,
              child: FittedBox(child: AntView(s, scale: 1.5))),
        ),
        Text(s.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Palette.ink, fontSize: 15, fontWeight: FontWeight.w900)),
        Text(s.hint,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Palette.soft,
                fontSize: 11.5,
                height: 1.2,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 5),
        if (owned)
          ChunkyButton(
            color: Palette.blue,
            radius: 14,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            onTap: on ? null : () => store.update((p) => p.skin = s.id),
            child: Text(on ? '입는 중' : '입기',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900)),
          )
        else if (locked)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text('🔒 레벨 ${s.level}부터',
                style: const TextStyle(
                    color: Palette.soft, fontWeight: FontWeight.w900)),
          )
        else
          PriceButton(
            price: s.price,
            affordable: p.food >= s.price,
            onTap: () {
              if (store.update((p) => p.buySkin(s))) {
                Audio.instance.play(Sfx.buy);
                showToast(context, '${s.name} 의상을 얻었어요!');
              }
            },
          ),
      ]),
    );
  }
}
