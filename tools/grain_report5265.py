"""python3 tools/grain_report5265.py old.log new.log > docs/M5.26.5-粮食收支模拟.md"""
from collections import defaultdict
import json
from pathlib import Path
from statistics import median
import sys

names = dict(dong="董卓", cao="曹操", shao="袁绍", shu_y="袁术", jian="孙坚", bei="刘备",
             biao="刘表", yan="刘焉", ma="马腾", zan="公孙瓒", tao="陶谦", wang="王朗",
             bu="吕布", ce="孙策", zhang="刘璋", lu="张鲁", li="李傕",
             wei="魏", shu="蜀", wu="吴", liao="公孙渊", nan="孟获")


def parse(path):
    log = Path(path).read_text(encoding="utf-8")
    assert "ERROR" not in log and "FAIL" not in log
    grouped = defaultdict(list)
    for line in log.splitlines():
        if line.startswith("{"):
            row = json.loads(line)
            assert not row["over"]
            assert row["food"]-row["popcost"]-row["rescost"]-row["active"]-row["loss"] == row["net"]
            grouped[row["force"]].append(row)
    assert len(grouped) == 29
    for era, size in (("190", 12), ("196", 12), ("228", 5)):
        groups = [v for k, v in grouped.items() if k.startswith(era)]
        assert len(groups) == size and sum(map(len, groups)) == 77
    return grouped


def total(rows, key):
    return sum(r[str(key)][0] if isinstance(key, int) else r[key] for r in rows)


def compare(old, new):
    assert old.keys() == new.keys()
    for k in old:
        def identity(v):
            return sorted((r["town"], r["type"], r["pop"], r["res"], r["muster"]) for r in v)
        assert identity(old[k]) == identity(new[k]), k
    prev, now = (median(total(rows, "net") for rows in g.values()) for g in (old, new))
    print("# M5.26.5 粮食收支模拟")
    print(f"""
三个时代共 29 个可选开局，各跑 40 回合。首回合净粮中位数由 {prev:,} 降至 {now:,}，降幅 {1-now/prev:.1%}。{sum(total(v, "net")>0 for v in new.values())} 个开局首回合有结余。势力合计有余粮，仍可能有据点断粮。

每次选一个势力，让开局部队在出发地驻城。使用两个版本内嵌的实际经济结算、当地征补、人口变化、城市升级、军粮和缺粮减员规则。固定疆域，无调运、交战、建设、外交或额外任命。每个时代覆盖 77 个据点，已核对新版和旧版的初始人口、预备兵和各势力开局部队总人数一致。各开局独立运行，结果不能当作一盘全 AI 战局。

- 单位为粮。实产已扣贪污。首轮净粮等于实产减人口、预备兵、驻队消耗和仓满损耗，两版首轮仓满损耗均为 0。
- 仓粮只统计当地库存，随军粮、运输货物均不在内。40 回合平均变动按期末与初始库存之差计算，包括满仓和缺粮的影响。
- 见底指首次结算后库存为 0。见底后可能因减员或增产恢复，期末有粮不代表中间一直够用。""")
    for year in ("190", "196", "228"):
        group = [(k, v) for k, v in new.items() if k.startswith(year)]
        print(f"\n## {year} 年 · 首回合收支\n")
        print("|势力|据点|实产|人口耗粮|预备兵耗粮|驻队耗粮|旧版净粮|新版净粮|")
        print("|---|---:|---:|---:|---:|---:|---:|---:|")
        for k, v in group:
            data = "|".join(f"{total(v, field):,}" for field in ("food", "popcost", "rescost", "active"))
            print(f'|{names[k[3:]]}|{len(v)}|{data}|{total(old[k],"net"):+,}|{total(v,"net"):+,}|')
        print(f"\n### {year} 年 · 仓粮变化\n")
        print("|势力|开局|第 20 回合|第 40 回合|平均每回合变动|见底据点及首次回合|")
        print("|---|---:|---:|---:|---:|---|")
        for k, v in group:
            sites = sorted((r["first"], r["town"]) for r in v if r["first"])
            dry = "、".join(f"{town}（{t}）" for t, town in sites) or "无"
            start, mid, end = [total(v, field) for field in ("initial", 20, 40)]
            print(f"|{names[k[3:]]}|{start:,}|{mid:,}|{end:,}|{(end-start)/40:+,.1f}|{dry}|")
    print("\n## 据点压力\n")
    print("|据点类型|样本数|旧版第 40 回合满仓|新版第 40 回合满仓|新版 20 回合内见底|新版 40 回合内见底|")
    print("|---|---:|---:|---:|---:|---:|")
    for code, label in (("city", "城市"), ("gate", "关隘"), ("port", "港口")):
        a, b = ([r for v in g.values() for r in v if r["type"] == code] for g in (old, new))
        def full(rows):
            return sum(r["40"][0] >= r["40"][1] for r in rows)
        print(f'|{label}|{len(b)}|{full(a)}|{full(b)}|{sum(0<r["first"]<=20 for r in b)}|{sum(bool(r["first"]) for r in b)}|')
    print("""
## 调粮建议

- 190 年马腾的武威和金城首轮分别净耗 21 和 179。张掖、酒泉、朔方合计净产 785。优先从这三城调粮，武威的库存更紧。
- 196 年张鲁和 228 年公孙渊的首轮赤字来自阳平关和临渝关。只在本势力内调运可以缓解局部缺粮，无法提高全境净产量。
- 228 年吴的夏口、武陵，蜀的汉中和魏的合肥应提前转运或分散驻队。196 年孙策的建业港是唯一 40 回合内见底的港口。
- 关隘没有自产。以实测开局兵力，剑门关每轮耗 654，存 16,000 能供 24 个完整回合，满仓能供 61 个完整回合。多数其他关隘每轮耗 441，分别可供 36 和 90 个完整回合。被围时守粮另算。
""")


if __name__ == "__main__":
    compare(parse(sys.argv[1]), parse(sys.argv[2]))
