"""Play Console '업적 가져오기'용 ZIP을 만든다. 업적 이름과 설명은 lib/model/catalog.dart에서 읽는다.

python tool/make_play_achievements.py <아이콘 폴더> <출력 zip> [넣을 업적 ID ...]
ID를 적지 않으면 모두 넣는다. 이미 콘솔에 있는 업적은 빼고 새 것만 가져온다.
아이콘은 test/preview/play_icons.dart로 만든다.
"""
import re
import sys
import zipfile
from pathlib import Path

# 1점은 Play 게임즈에서 100 XP다. 횟수 업적은 5점(500 XP), 그 10배 업적은 20점(2000 XP).
POINTS = {
    'first_flight': 5, 'sunset': 20, 'candy': 120, 'score10k': 120,
    'friends10': 5, 'friends100': 5, 'near50': 5, 'smash30': 5,
    'fever20': 5, 'food1000': 5, 'nest10': 80, 'codex': 100,
    'closet5': 80, 'artist': 20,
    'friends1000': 20, 'near500': 20, 'smash300': 20, 'fever200': 20,
    'food10000': 20,
}

icons, out = Path(sys.argv[1]), Path(sys.argv[2])
src = (Path(__file__).parent.parent / 'lib/model/catalog.dart').read_text('utf-8')
rows = re.findall(r"AchievementDef\('(\w+)', '([^']+)', '([^']+)'", src)
assert [r[0] for r in rows] == list(POINTS), rows
assert not any(',' in name + text for _, name, text in rows)

only = sys.argv[3:] or list(POINTS)
assert set(only) <= set(POINTS), only
rows = [(k, *r) for k, r in enumerate(rows, 1) if r[0] in only]
meta = [f'{n},{t},False,,Revealed,{POINTS[i]},{k}' for k, i, n, t in rows]
maps = [f'{n},{i}.png' for _, i, n, _ in rows]
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('AchievementsMetadata.csv', '\n'.join(meta) + '\n')
    z.writestr('AchievementsIconsMappings.csv', '\n'.join(maps) + '\n')
    for _, i, _, _ in rows:
        z.write(icons / f'{i}.png', f'{i}.png')
print('\n'.join(meta), sum(POINTS.values()), out.stat().st_size, sep='\n')
