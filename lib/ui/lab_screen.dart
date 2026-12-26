import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../engine/entities.dart';
import '../engine/run_config.dart';
import '../model/catalog.dart';
import '../services/art_store.dart';
import '../services/game_store.dart';
import 'draw_screen.dart';
import 'game_screen.dart';
import 'widgets.dart';

/// 만들기 실험실: 캐릭터를 직접 그리고, 나만의 코스를 만들어 코드로 나눈다.
class LabScreen extends StatefulWidget {
  final GameStore store;
  const LabScreen(this.store, {super.key});
  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  static const int maxStages = 6;
  GameStore get store => widget.store;
  late CustomStage _stage;

  static const _title = TextStyle(
      color: Palette.ink, fontSize: 18, fontWeight: FontWeight.w900);
  static const _body = TextStyle(
      color: Palette.ink, fontSize: 14.5, fontWeight: FontWeight.w800);

  @override
  void initState() {
    super.initState();
    final saved = store.profile.stages;
    _stage = (saved.isEmpty ? null : CustomStage.parse(saved.first)) ??
        const CustomStage();
  }

  void _set(CustomStage s) => setState(() => _stage = s);

  void _save(String code) => store.update((p) {
        p.stages.remove(code);
        p.stages.insert(0, code);
        if (p.stages.length > maxStages) p.stages.removeLast();
      });

  Future<void> _play() async {
    _save(_stage.code);
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => GameScreen(store,
            config: RunConfig(
              mode: RunMode.custom,
              // 코드가 같으면 친구도 같은 코스를 만난다.
              seed: _stage.code.codeUnits
                  .fold(17, (a, b) => (a * 31 + b) & 0x3fffffff),
              startBuddies: 1,
              stage: _stage,
            ))));
    if (mounted) setState(() {});
  }

  Future<void> _enterCode() async {
    final text = await showDialog<String>(
        context: context, builder: (_) => const _CodeDialog());
    if (text == null || !mounted) return;
    final s = CustomStage.parse(text);
    if (s == null) {
      showToast(context, '코드를 다시 확인해 주세요.');
    } else {
      _set(s);
      _save(s.code);
      showToast(context, '친구의 코스를 가져왔어요!');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => MenuScaffold(
          title: '만들기 실험실',
          zone: Zone.candy,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
            children: [
              _artPanel(),
              const SizedBox(height: 12),
              _stagePanel(),
              if (store.profile.stages.isNotEmpty) ...[
                const SizedBox(height: 12),
                _savedPanel(),
              ],
            ],
          ),
        ),
      );

  Widget _artPanel() => Panel(
        child: Column(children: [
          const Text('🎨 내 그림으로 바꾸기', style: _title),
          const Text('그린 그림이 모든 모험에 나와요. 그림은 이 기기에만 저장돼요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Palette.soft, fontSize: 12.5)),
          const SizedBox(height: 8),
          Row(children: [
            for (final t in ArtTarget.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChunkyButton(
                    color: store.art.images.containsKey(t)
                        ? const Color(0xFFCDEBB8)
                        : Colors.white,
                    radius: 14,
                    label: '${t.label} 그리기',
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => DrawScreen(store, t)));
                      if (mounted) setState(() {});
                    },
                    child: ExcludeSemantics(
                      child: Column(children: [
                        SizedBox(
                          height: 38,
                          child: store.art.images[t] == null
                              ? Center(
                                  child: Text(
                                      const {
                                        ArtTarget.ant: '🐜',
                                        ArtTarget.bee: '🐝',
                                        ArtTarget.anteater: '🦡',
                                        ArtTarget.car: '🚗',
                                        ArtTarget.airplane: '✈️',
                                      }[t]!,
                                      style: const TextStyle(fontSize: 24)))
                              : Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  child: RawImage(
                                      image: store.art.images[t],
                                      filterQuality: FilterQuality.none)),
                        ),
                        FittedBox(
                          child: Text(t.label,
                              style: const TextStyle(
                                  color: Palette.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      );

  Widget _slider(String label, List<String> words, int value, int max,
          ValueChanged<int> set) =>
      Row(children: [
        SizedBox(width: 84, child: Text(label, style: _body)),
        Expanded(
          child: Slider(
            value: value.toDouble(),
            max: max.toDouble(),
            divisions: max,
            activeColor: Palette.orange,
            label: label,
            onChanged: (v) => set(v.round()),
          ),
        ),
        SizedBox(
          width: 58,
          child: Text(words[(value / max * (words.length - 1)).round()],
              textAlign: TextAlign.right,
              style: const TextStyle(
                  color: Palette.soft,
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
        ),
      ]);

  Widget _stagePanel() {
    final s = _stage;
    return Panel(
      child: Column(children: [
        const Text('🧪 나만의 코스', style: _title),
        const SizedBox(height: 4),
        _slider('빠르기', const ['느릿', '천천히', '보통', '빠르게', '번개'], s.speed,
            10, (v) => _set(s.copyWith(speed: v))),
        _slider('중력', const ['달나라', '가볍게', '보통', '무겁게', '쿵쿵'], s.gravity,
            10, (v) => _set(s.copyWith(gravity: v))),
        _slider('개미 크기', const ['꼬마', '작게', '보통', '크게', '대왕'], s.size, 10,
            (v) => _set(s.copyWith(size: v))),
        _slider('먹이', const ['없음', '조금', '보통', '가득'], s.food, 3,
            (v) => _set(s.copyWith(food: v))),
        const SizedBox(height: 4),
        const Align(
            alignment: Alignment.centerLeft,
            child: Text('누가 나올까? (누를 때마다 바뀌어요)', style: _body)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (i, k) in enemyKinds.indexed)
            ChunkyButton(
              color: const [
                Palette.grey,
                Color(0xFFFFE38A),
                Color(0xFFFFB45C),
                Color(0xFFFF7A5C),
              ][s.enemies[i]],
              radius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              onTap: () => _set(s.copyWith(
                  enemies: List.of(s.enemies)..[i] = (s.enemies[i] + 1) % 4)),
              child: Text(
                  '${codex[i].name.split(' ').skip(1).join(' ')} '
                  '${const ['없음', '조금', '보통', '많이'][s.enemies[i]]}',
                  semanticsLabel:
                      '${codex.firstWhere((c) => c.kind == k).name} ${const ['없음', '조금', '보통', '많이'][s.enemies[i]]}',
                  style: _body.copyWith(fontSize: 13)),
            ),
        ]),
        const SizedBox(height: 10),
        const Align(
            alignment: Alignment.centerLeft, child: Text('무대', style: _body)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var z = 0; z < 6; z++)
            ChunkyButton(
              color: s.zone == z ? Palette.blue : Colors.white,
              radius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              onTap: () => _set(s.copyWith(zone: z)),
              child: Text(z < 5 ? Zone.values[z].label : '차례대로',
                  style: _body.copyWith(
                      fontSize: 13,
                      color: s.zone == z ? Colors.white : Palette.ink)),
            ),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ChunkyButton(
              onTap: _play,
              child: const Center(
                  child: InkText('이 코스로 출발!', size: 21, stroke: 5))),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: ChunkyButton(
                color: Palette.yellow,
                padding: const EdgeInsets.symmetric(vertical: 9),
                onTap: () {
                  _save(_stage.code);
                  SharePlus.instance.share(ShareParams(
                      text: '🐜 개미의 모험 내 코스에 도전해 봐!\n코스 코드: ${_stage.code}\n'
                          '만들기 실험실에서 코드를 넣으면 돼.\n'
                          'https://play.google.com/store/apps/details?id=com.ant_revolution.ants_adventure'));
                },
                child: const Center(child: Text('친구에게 보내기', style: _body))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ChunkyButton(
                color: Palette.sand,
                padding: const EdgeInsets.symmetric(vertical: 9),
                onTap: _enterCode,
                child: const Center(child: Text('코드 넣기', style: _body))),
          ),
        ]),
      ]),
    );
  }

  Widget _savedPanel() => Panel(
        child: Column(children: [
          const Text('📁 최근 코스', style: _title),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final code in store.profile.stages)
              ChunkyButton(
                color: code == _stage.code ? Palette.blue : Colors.white,
                radius: 14,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                onTap: () {
                  final s = CustomStage.parse(code);
                  if (s != null) _set(s);
                },
                child: Text(code,
                    style: _body.copyWith(
                        color: code == _stage.code
                            ? Colors.white
                            : Palette.ink)),
              ),
          ]),
        ]),
      );
}

class _CodeDialog extends StatefulWidget {
  const _CodeDialog();
  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Palette.cream,
        title: const Text('친구의 코스 코드',
            style:
                TextStyle(color: Palette.ink, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 9,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9a-zA-Z-]')),
          ],
          decoration: const InputDecoration(hintText: '예: ABCD-EFGH'),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소')),
          FilledButton(
              onPressed: () => Navigator.of(context).pop(_controller.text),
              child: const Text('가져오기')),
        ],
      );
}
