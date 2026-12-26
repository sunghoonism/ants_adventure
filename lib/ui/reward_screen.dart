import 'package:material_ui/material_ui.dart';

import '../model/catalog.dart';
import '../render/achievement_icon.dart';
import '../services/audio.dart';
import '../services/game_store.dart';
import 'widgets.dart';

class RewardScreen extends StatelessWidget {
  final GameStore store;
  const RewardScreen(this.store, {super.key});

  void _got(BuildContext context, int n) {
    if (n <= 0) return;
    Audio.instance.play(Sfx.buy);
    showToast(context, '🍪 먹이 $n개를 받았어요!');
  }

  static const _title = TextStyle(
      color: Palette.ink, fontSize: 18, fontWeight: FontWeight.w900);
  static const _body = TextStyle(
      color: Palette.ink, fontSize: 14.5, fontWeight: FontWeight.w800);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = store.profile;
          final ready = p.attendanceReady(store.now());
          final done = p.attendance % attendanceRewards.length;
          // 오늘 받아서 한 주가 꽉 찼다면 다음 날까지는 꽉 찬 모습을 보여 준다.
          final filled =
              !ready && done == 0 && p.attendance > 0 ? attendanceRewards.length : done;
          return MenuScaffold(
            title: '미션과 선물',
            food: p.food,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                Panel(
                  child: Column(children: [
                    const Text('📅 출석 선물', style: _title),
                    const Text('하루 쉬어도 이어서 받을 수 있어요',
                        style: TextStyle(color: Palette.soft, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Row(children: [
                      for (final (i, r) in attendanceRewards.indexed)
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: i < filled
                                  ? const Color(0xFFCDEBB8)
                                  : i == filled && ready
                                      ? Palette.yellow
                                      : Palette.sand,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(children: [
                              Text(i < filled ? '✅' : i == 6 ? '🎁' : '🍪',
                                  style: const TextStyle(fontSize: 15)),
                              Text('$r',
                                  style: const TextStyle(
                                      color: Palette.ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900)),
                            ]),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 8),
                    ChunkyButton(
                      color: Palette.green,
                      onTap: ready
                          ? () => _got(context,
                              store.update((p) => p.claimAttendance(store.now())))
                          : null,
                      child: Text(ready ? '오늘 선물 받기' : '내일 또 만나요',
                          style: _body.copyWith(color: Colors.white)),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                Panel(
                  child: Column(children: [
                    const Text('🎯 오늘의 미션', style: _title),
                    const SizedBox(height: 4),
                    for (final (i, m) in p.missions.indexed)
                      _line(
                        m.text,
                        p.missionProgress[i],
                        m.target,
                        m.reward,
                        p.missionClaimed[i],
                        p.missionReady(i),
                        () => _got(context, store.update((p) => p.claimMission(i))),
                      ),
                    const Divider(color: Palette.sand, thickness: 2),
                    Row(children: [
                      const Expanded(
                          child: Text('세 개를 모두 끝내면 보너스!', style: _body)),
                      _claim(missionBonus, p.missionBonusClaimed,
                          p.missionBonusReady,
                          () => _got(context, store.update((p) => p.claimMissionBonus()))),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                Panel(
                  child: Column(children: [
                    Text(
                        '🏅 업적 ${p.unlocked.length}/${achievements.length}',
                        style: _title),
                    const SizedBox(height: 4),
                    for (final a in achievements)
                      _line(
                        '${a.name}\n${a.text}',
                        p.stat(a.stat).clamp(0, a.target),
                        a.target,
                        a.reward,
                        p.claimedAchievements.contains(a.id),
                        p.unlocked.contains(a.id),
                        () => _got(context,
                            store.update((p) => p.claimAchievement(a))),
                        icon: AchievementIcon(a.id,
                            on: p.unlocked.contains(a.id)),
                      ),
                  ]),
                ),
              ],
            ),
          );
        },
      );

  Widget _line(String text, int now, int target, int reward, bool claimed,
          bool ready, VoidCallback onTap, {Widget? icon}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          if (icon != null) ...[icon, const SizedBox(width: 10)],
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: _body),
                  const SizedBox(height: 4),
                  Row(children: [
                    Expanded(
                        child: ProgressBar(now / target,
                            color: Palette.orange, height: 10)),
                    const SizedBox(width: 8),
                    Text('${comma(now)}/${comma(target)}',
                        style: const TextStyle(
                            color: Palette.soft,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ]),
                ]),
          ),
          const SizedBox(width: 10),
          _claim(reward, claimed, ready, onTap),
        ]),
      );

  Widget _claim(int reward, bool claimed, bool ready, VoidCallback onTap) =>
      SizedBox(
        width: 86,
        child: claimed
            ? const Center(child: Text('✅', style: TextStyle(fontSize: 22)))
            : ChunkyButton(
                color: Palette.green,
                radius: 14,
                label: '먹이 $reward개 받기',
                padding: const EdgeInsets.symmetric(vertical: 8),
                onTap: ready ? onTap : null,
                child: Center(
                  child: Text('🍪 $reward',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                ),
              ),
      );
}
