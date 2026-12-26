import 'package:material_ui/material_ui.dart';

import '../services/audio.dart';
import '../services/game_store.dart';
import 'widgets.dart';

Future<void> showSettings(BuildContext context, GameStore store) =>
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Panel(
              padding: const EdgeInsets.all(18),
              child: SingleChildScrollView(child: _Settings(store))),
        ),
      ),
    );

class _Settings extends StatefulWidget {
  final GameStore store;
  const _Settings(this.store);
  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  static const _style = TextStyle(
      color: Palette.ink, fontSize: 16, fontWeight: FontWeight.w800);

  Widget _toggle(String label, bool value, Future<void> Function(bool) set) =>
      Row(children: [
        Expanded(child: Text(label, style: _style)),
        Switch(
          value: value,
          activeTrackColor: Palette.green,
          onChanged: (v) async {
            await set(v);
            if (mounted) setState(() {});
          },
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final audio = Audio.instance;
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Column(mainAxisSize: MainAxisSize.min, children: [
        const InkText('설정', size: 25),
        const SizedBox(height: 8),
        _toggle('🎵 배경음악', audio.bgmOn, (v) => audio.set(bgm: v)),
        _toggle('🔔 효과음', audio.sfxOn, (v) => audio.set(sfx: v)),
        _toggle('📳 진동', audio.hapticOn, (v) => audio.set(haptic: v)),
        const Divider(color: Palette.sand, thickness: 2),
        PlayGamesPanel(widget.store),
        const SizedBox(height: 12),
        ChunkyButton(
          color: Palette.yellow,
          onTap: () => Navigator.of(context).pop(),
          child: const Text('닫기', style: _style),
        ),
      ]),
    );
  }
}

/// Google Play 게임즈 로그인 상태와 버튼. 설정과 순위 화면에서 함께 쓴다.
class PlayGamesPanel extends StatelessWidget {
  final GameStore store;
  const PlayGamesPanel(this.store, {super.key});

  @override
  Widget build(BuildContext context) {
    final play = store.play;
    const small = TextStyle(
        color: Palette.soft, fontSize: 13.5, fontWeight: FontWeight.w700);
    if (!play.enabled) {
      return const Text('Google Play 게임즈 순위와 클라우드 저장은 준비 중이에요.\n지금은 이 기기에 저장돼요.',
          textAlign: TextAlign.center, style: small);
    }
    if (store.syncing) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: Text('Google Play 게임즈와 연결하는 중...', style: small),
      );
    }
    if (play.signedIn) {
      return Column(children: [
        Text('🎮 ${play.playerName ?? '플레이어'} 님',
            style: const TextStyle(
                color: Palette.ink, fontSize: 16, fontWeight: FontWeight.w900)),
        const Text('기록이 클라우드에 안전하게 저장돼요.', style: small),
      ]);
    }
    return Column(children: [
      const Text('로그인하면 친구들과 순위를 겨루고,\n폰을 바꿔도 이어서 할 수 있어요.',
          textAlign: TextAlign.center, style: small),
      const SizedBox(height: 8),
      ChunkyButton(
        color: Palette.green,
        onTap: () async {
          await store.connect(interactive: true);
          if (context.mounted && !play.signedIn) {
            showToast(context, '로그인하지 못했어요. 나중에 다시 해 보세요.');
          }
        },
        child: const Text('🎮 Google Play 게임즈 로그인',
            style: TextStyle(
                color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
      ),
    ]);
  }
}
