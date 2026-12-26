"""Compare both versions with the same grain_balance5265.gd opening simulation."""
from pathlib import Path
import json
import sys


def load(filename):
    text = Path(filename).read_text(encoding="utf-8")
    assert "ERROR" not in text and "FAIL" not in text
    rows = [json.loads(line) for line in text.splitlines() if line.startswith("{")]
    assert len(rows) == 231 and len({r["force"] for r in rows}) == 29
    return rows


def compare(old, new):
    gates = []
    for a, b in zip(old, new):
        for key in ["force", "town", "type", "res", "muster", "active", "initial", "capacity"]:
            assert a[key] == b[key], (b["town"], key)
        if b["type"] != "gate":
            assert a == b, b["town"]
            continue
        assert b["pop"] == b["popcost"] == b["food"] == b["first"] == 0
        assert b["net"] == a["net"] + a["popcost"] == -b["active"] - b["rescost"]
        assert b["40"][0] == b["initial"] + b["net"] * 40
        gates.append((a, b))
    assert len(gates) == 18
    print("# M5.26.7 关隘军粮对照")
    print("""
三个时代各 77 个据点。每个势力单独作为玩家开局，将开局部队驻扎在原据点，保留人口增长、征补、军粮与缺粮减员，不交战、不调运、不建设。每个开局运行 40 回合，两个版本使用同一脚本。18 组关隘全部移除民户和民粮，其他 213 组城市、港口的采样结果与上版相同。

各关隘开局存粮 16,000，上限 40,000。可用回合按首回合实际消耗向下取整，假设不增减兵力且未遭围攻。196 年张鲁开局的阳平关另有驻队，粮耗包括该队。电脑控制的同一据点可能有不同的起始兵力。

|时代|关隘|预备兵|旧版民粮|驻队耗粮|旧版总耗粮|新版总耗粮|可用完整回合|第 40 回合余粮|
|---|---|---:|---:|---:|---:|---:|---:|---:|""")
    for a, b in sorted(gates, key=lambda pair: (pair[1]["force"][:3], pair[1]["town"])):
        print(f'|{b["force"][:3]}|{b["town"]}|{b["res"]:,}|{a["popcost"]}|{b["active"]}|{-a["net"]}|{-b["net"]}|{b["initial"]//-b["net"]}|{b["40"][0]:,}|')


if __name__ == "__main__":
    compare(load(sys.argv[1]), load(sys.argv[2]))
