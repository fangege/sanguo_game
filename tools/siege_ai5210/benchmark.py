"""Run the M5.21.0 siege matrix using the packaged game, without changing game rules.

python benchmark.py /path/to/SanGuo-M5.21.0.exe --jobs 4 --output results.csv
Godot 4.8 must be available as godot or via --godot. Python 3.9+.
"""
import argparse
import csv
import itertools
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
TIERS = ['简单', '普通', '困难']
CITIES = ['', '村寨', '小城', '郡城', '大城', '都市']
RATIOS = (1, 1.5, 2, 2.5, 3, 4)
# M5.21.0: the campaign's automatic level update skips tier 3.
FULL = [(level, 550 + 9 * wall, 0, tile, 5210) for level, wall, tile in
        [(1, 40, 1949), (2, 60, 1713), (4, 90, 2041), (5, 100, 2105)]]
SCENARIOS = {
    'full': ('满城防', FULL, RATIOS),
    'drill': ('演武', [(4, 1050, -1, 0, 5210)], RATIOS),
    'repeat': ('大城复测', [(4, 1360, 0, 2041, n) for n in range(5211, 5216)], (1.5, 2, 2.5)),
}
HEAD = ['组别','组内序号','攻方','守方','攻军','守军','攻守兵力比','城级','墙段耐久','地形类型','地形种子',
        '计策种子','攻方AI','守方AI','胜方','结束轮','首次破墙轮','首次入内城轮','攻方终局在场兵数',
        '守方终局在场兵数','决策步数','触发随机判定','结算原因']


def cases(key):
    _, settings, ratios = SCENARIOS[key]
    for i, (cfg, s, m, a, b) in enumerate(itertools.product(settings, range(2), ratios, range(3), range(3))):
        yield ','.join(map(str, (i, s, m, *cfg, a, b)))


def collect(key, root):
    expected = list(cases(key))
    rows = {}
    for log in root.glob('*.log'):
        if 'ERROR:' in log.read_text(encoding='utf-8', errors='replace'):
            raise ValueError(f'Godot errors in {log}')
    for file in root.glob('*.out'):
        with file.open(encoding='utf-8', newline='') as f:
            for row in csv.reader(f):
                i = int(row[0])
                if len(row) != 20 or i in rows or ','.join(row[:10]) != expected[i]:
                    raise ValueError(row)
                _, side, ratio, level, wall, ground, tile, seed, a, b, win, turn, gap, entry, ra, rd, steps, rng, why, _ = row
                if int(turn) > 16 + 4 * int(level) or (win == '1' and gap == '0'):
                    raise ValueError(row)
                if int(entry) and not (0 < int(gap) <= int(entry) <= int(turn)):
                    raise ValueError(row)
                if side == '1':
                    sides = ['曹操', '赵云']
                else:
                    sides = ['赵云', '曹操']
                rows[i] = [SCENARIOS[key][0], i, *sides, round(3500 * float(ratio)), 3500, ratio, CITIES[int(level)],
                           wall, '演武' if ground == '-1' else '平地', tile, seed, TIERS[int(a)], TIERS[int(b)],
                           '攻方' if win == '1' else '守方', turn, gap, entry, ra, rd, steps, rng, why]
    if len(rows) != len(expected):
        raise ValueError(f'{key} incomplete: {len(rows)}/{len(expected)}')
    return [rows[i] for i in range(len(expected))]


def export(root, destination):
    rows = [row for case in SCENARIOS for row in collect(case, root / case)]
    with destination.open('w', newline='', encoding='utf-8-sig') as out:
        csv.writer(out).writerows([HEAD, *rows])
    print('Verified', len(rows), 'battles')
    for i in (12, 13):
        for tier in TIERS:
            subset = [r for r in rows if r[0] == '满城防' and r[i] == tier]
            wins = sum(r[14] == ('攻方' if i == 12 else '守方') for r in subset)
            print(HEAD[i], tier, wins, '/', len(subset))


def run(args, root):
    def godot(script, log, *files):
        cmd = [args.godot, '--headless', '--main-pack', args.exe.resolve(), '--script', HERE / script, '--', *files]
        with log.open('w', encoding='utf-8') as capture:
            subprocess.run(cmd, stdout=capture, stderr=subprocess.STDOUT, check=True)
        if 'ERROR:' in log.read_text(encoding='utf-8', errors='replace'):
            raise RuntimeError(log.read_text(encoding='utf-8', errors='replace')[-1200:])

    base = root / 'base.bin'
    godot('setup.gd', root / 'setup.log', base)
    def worker(task):
        case, n = task
        prefix = root / case / str(n)
        batch = list(cases(case))[n::args.jobs]
        prefix.with_suffix('.in').write_text('\n'.join(batch) + '\n', encoding='ascii')
        godot('duel.gd', prefix.with_suffix('.log'), base, prefix.with_suffix('.in'), prefix.with_suffix('.out'))

    for case in SCENARIOS:
        (root / case).mkdir()
    with ThreadPoolExecutor(args.jobs) as pool:
        list(pool.map(worker, itertools.product(SCENARIOS, range(args.jobs))))
    export(root, args.output)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('exe', type=Path)
    parser.add_argument('--godot', default='godot')
    parser.add_argument('--jobs', type=int, default=4, choices=range(1, 17))
    parser.add_argument('--output', type=Path, default=Path('M5.21.0-攻守逐局.csv'))
    with tempfile.TemporaryDirectory() as tmp:
        run(parser.parse_args(), Path(tmp))
