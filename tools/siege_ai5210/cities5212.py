"""M5.21.2 五级城防测试。郡城使用固定样本，和其他城级各占 36 局。"""
import argparse
import tempfile
from pathlib import Path
import benchmark


def configure():
    levels = [(1, 910, 1949), (2, 1090, 1713), (3, 1225, 1385), (4, 1360, 2041), (5, 1450, 2105)]
    tests = [(level, hp, 0, tile, 5210) for level, hp, tile in levels]
    benchmark.SCENARIOS.clear()
    benchmark.SCENARIOS['full'] = ('满城防', tests, (1.5, 2))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('exe', type=Path)
    parser.add_argument('--godot', default='godot')
    parser.add_argument('--jobs', type=int, default=4, choices=range(1, 17))
    parser.add_argument('--output', type=Path, default=Path('M5.21.2-攻守逐局.csv'))
    configure()
    with tempfile.TemporaryDirectory() as tmp:
        benchmark.run(parser.parse_args(), Path(tmp))
