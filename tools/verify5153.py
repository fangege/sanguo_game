"""Godot 4.8 + Python 3.10+. Run from the repository root. No saved games needed."""
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from itertools import product
from pathlib import Path
import csv
import random
import shutil
import subprocess
import sys
import tempfile

BASE = (13, 38, 97, 164, 207, 368, 632, 811)
EXTRA = (23, 71, 125, 254, 449, 586, 744, 924)
TARGET = {"廖化": (400, 600), "黄忠": (900, 1100), "张飞": (900, 1100),
          "关羽": (1200, 1400), "赵云": (1200, 1400), "吕布": (1500, 1700),
          "周瑜": (1300, 1600), "庞统": (1300, 1600), "诸葛亮": (1400, 1600)}


def cases():
    for opponent, names, gaps, seeds, mode in [
        ("无将", list(TARGET) + ["无将"], [-400, 0, 400, 600, 800, 1000, 1200, 1400, 1600, 2000], BASE+EXTRA, "full"),
        ("廖化", list(TARGET), [0, 400, 800, 1200, 1600], BASE, "full"),
        ("无将", ["诸葛亮", "周瑜", "庞统"], [0, 400, 600, 800, 1000, 1200, 1400, 1600], BASE, "noarts")
    ]:
        for name, gap, terrain, seed, side in product(names, gaps, range(4), seeds, [0, 1]):
            yield f"{name},{opponent},3500,{3500+gap},{terrain},{seed},{side},0,{mode}"


def simulate(pack, path, jobs=7):
    inputs = list(cases())
    random.Random(42).shuffle(inputs)
    with tempfile.TemporaryDirectory() as td:
        script = shutil.copy(Path(__file__).with_name("sim5153.gd"), td)

        def worker(i):
            prefix = Path(td) / f"sample{i}"
            batch = inputs[i::jobs]
            prefix.with_suffix(".in").write_text("\n".join(batch)+"\n", encoding="utf8")
            r = subprocess.run(["godot", "--headless", "--single-threaded-scene", "--main-pack",
                                str(pack.resolve()), "-s", script, "--", str(prefix)],
                               capture_output=True, check=True, timeout=1200)
            if b"ERROR" in r.stderr + r.stdout:
                raise RuntimeError(r.stderr[:1200])
            rows = prefix.with_suffix(".out").read_text(encoding="utf8").splitlines()
            assert [row.rsplit(",", 4)[0] for row in rows] == batch
            return rows

        with ThreadPoolExecutor(jobs) as pool:
            rows = [row for result in pool.map(worker, range(jobs)) for row in result]
    path.write_text("hero,enemy,n,foe,ground,seed,first,romance,mode,winner,turn,own_left,enemy_left\n"
                    + "\n".join(sorted(rows))+"\n", encoding="utf-8-sig")


def estimate(wins):
    # Pool adjacent violations of decreasing win rate. All cells have equal weight.
    gaps = sorted(wins)
    pools = []
    for gap in gaps:
        pools.append((sum(wins[gap]) / len(wins[gap]), 1))
        while len(pools) > 1 and pools[-2][0] < pools[-1][0]:
            b, n = pools.pop()
            a, m = pools.pop()
            pools.append(((a*m+b*n)/(m+n), m+n))
    rates = [p for p, n in pools for _ in range(n)]
    ties = [gap for gap, p in zip(gaps, rates) if p == .5]
    if ties:
        return (ties[0]+ties[-1])/2
    for i in range(1, len(gaps)):
        if rates[i] < .5 < rates[i-1]:
            return gaps[i-1]+(gaps[i]-gaps[i-1])*(rates[i-1]-.5)/(rates[i-1]-rates[i])
    raise ValueError("No crossing in tested range")


def report(path):
    cells = defaultdict(lambda: defaultdict(list))
    with path.open(encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))
    assert sorted(",".join(list(row.values())[:9]) for row in rows) == sorted(cases())
    for r in rows:
        assert r["winner"] in ("0", "1") and 1 <= int(r["turn"]) <= 40
        name = r["hero"]
        groups = ["禁用计策"] if r["mode"] == "noarts" else ["对廖化"] if r["enemy"] == "廖化" else [
            "原图" if int(r["seed"]) in BASE else "补充", "合计"]
        for group in groups:
            cells[group, name][int(r["foe"])-3500].append(int(r["winner"] == "0"))
    print(len(rows), "matches")
    failed = []
    for (group, name), counts in sorted(cells.items()):
        assert all(len(v) == (128 if group == "合计" else 64) for v in counts.values())
        value = estimate(counts)
        print(group, name, round(value, 1), "equal wins", sum(counts[0]))
        if group in ("原图", "补充", "合计"):
            low, high = TARGET.get(name, (0, 0))
            if not low <= value <= high:
                failed.append((group, name, value))
    if failed:
        raise SystemExit(f"Outside target: {failed}")


if __name__ == "__main__":
    dest = Path(sys.argv[2])
    if sys.argv[1] != "--report":
        simulate(Path(sys.argv[1]), dest)
    report(dest)
