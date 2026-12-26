"""Compare old/new storage profiles and the corresponding 40-turn economic simulations."""
import json
from pathlib import Path
import sys


def rows(filename, prefix):
    text = Path(filename).read_text(encoding="utf-8")
    assert "ERROR" not in text and "FAIL" not in text
    data = [json.loads(line) for line in text.splitlines() if line.startswith(prefix)]
    assert len(data) == 231
    return data


def main(old, new, old_sim, new_sim):
    profiles = rows(new, "[")
    original = rows(old, "[")
    for a, b in zip(original, profiles):
        assert a[:9] == b[:9] and a[10] == b[10] and a[9][3] == b[9][3]
        assert all(m <= n for m, n in zip(a[9], b[9]))
        if a[3] == "gate":
            assert a[9] == b[9]
        elif a[3] == "port":
            assert b[9][:3] == [3000, 7000, 12000] and b[9][4] == 32000
        else:
            for i, j in [(0, 6), (1, 7), (2, 8), (4, 5)]:
                assert a[9][i]*(9+int(a[j])) == b[9][i]*10
    sims = [rows(f, "{") for f in (old_sim, new_sim)]
    for a, b in zip(*sims):
        for k in ("town", "type", "force", "pop", "res", "muster", "initial", "food", "net", "first"):
            assert a[k] == b[k], (k, a, b)
    full = [sum(r["type"]=="city" and r["40"][0]>=r["40"][1] for r in results) for results in sims]
    print("# M5.26.6 城市与港口仓储一览")
    print("""
各时代各 77 个据点，表中数值为开局容量，未加玩家后续建造的粮仓和马厩。普通城市的农业、战马、铁矿、木材一星至五星分别加成 0%、10%、20%、30%、40%。先计星级，再计建筑。港口和关隘固定容量，预备兵上限沿用当前人口的 8.5% 向下取整。

|据点|储粮|战马|铁|木材|
|---|---:|---:|---:|---:|
|港口调整前|24,000|1,800|4,000|6,500|
|港口调整后|32,000|3,000|7,000|12,000|
|关隘保持不变|40,000|3,000|10,000|15,000|""")
    print(f"""
新旧版开局逐项对照，231 组库存相同。按每个势力单独驻城 40 回合，保留人口增长、征补与缺粮减员，不建设、不调运、不交战。首回合实产、净粮和各地首次见底回合一致。第 40 回合达到储粮上限的普通城市从 {full[0]} 个降至 {full[1]} 个，共 183 个普通城市样本。""")
    for year in ("190", "196", "228"):
        group = [r for r in profiles if r[0] == year]
        assert len({r[1] for r in group}) == 77
        print(f"\n## {year} 年\n")
        print("|据点|级别|星级（农／马／铁／木）|储粮|战马|铁|木材|预备兵|")
        print("|---|---|---|---:|---:|---:|---:|---:|")
        for r in sorted(group, key=lambda x: (x[3], -x[4], x[2])):
            label = {"gate": "关隘", "port": "港口"}.get(r[3], ["村寨","小城","郡城","大城","都市"][r[4]-1])
            stars = "／".join(str(int(v)) for v in r[5:9]) if r[3]=="city" else "固定"
            cells = "|".join(f"{r[9][i]:,}" for i in [4,0,1,2,3])
            print(f"|{r[2]}|{label}|{stars}|{cells}|")


if __name__ == "__main__":
    main(*sys.argv[1:])
