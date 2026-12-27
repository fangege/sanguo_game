"""Summarize complete 40-turn siege runs, keeping unresolved cases in the denominator."""
from collections import Counter
import json
from pathlib import Path
import sys

CASES = {"190-ma", "196-ma", "228-shu", "228-wei", "190-dong", "196-cao"}


def read_case(path):
    lines = path.read_text(encoding="utf-8").splitlines()
    assert not any("ERROR" in x or "FAIL" in x for x in lines), path
    done, year, side, level, day, count, starts = lines[-1].split()
    assert done == "DONE" and day == "40", path
    assert path.stem == f"{level}-{year}-{side}", path
    rows = [json.loads(x[4:]) for x in lines if x.startswith("ROW ")]
    assert len(rows) == int(count) == int(starts), path
    for row in rows:
        row["player"] = row["def"] == side
        row["case"] = f"{year}-{side}"
        if row["type"] != "city":
            continue
        if row["result"] == "assault":
            assert row["elapsed"] >= row["need"] and "won" in row, row
            if not row["ready"]:
                row["result"] = "forced"
        if row["result"] == "starved":
            assert row["grain"] <= 0, row
        yield row


def load_level(folder, level):
    rows = []
    for case in sorted(CASES):
        rows.extend(read_case(Path(folder) / f"{level}-{case}.log"))
    return rows


def summary(rows):
    counts = Counter(r["result"] for r in rows)
    attacks = counts["assault"]
    wins = sum(r["won"] for r in rows if r["result"] == "assault")
    dry = counts["starved"]
    return dict(n=len(rows), attacks=attacks, dry=dry, wins=wins,
                cancel=counts["cancel"], ongoing=counts["ongoing"],
                other=len(rows)-attacks-dry-counts["cancel"]-counts["ongoing"])


def rate(n, total):
    return f"{100*n/total:.1f}%" if total else "—"


def show(name, data, difficulty):
    for scope, subset in [("all", data), ("player", [r for r in data if r["player"]]),
                          ("bots", [r for r in data if not r["player"]])]:
        d = summary(subset)
        attacks = [r for r in subset if r["result"] == "assault"]
        d["above_last_ration"] = sum(not r["low"] for r in attacks)
        d["first_opportunity"] = sum(r["elapsed"] == r["need"] for r in attacks)
        print(name, difficulty, scope, d, rate(d["attacks"], d["n"]),
              rate(d["dry"], d["n"]), rate(d["wins"], d["attacks"]))


if __name__ == "__main__":
    for difficulty in range(3):
        groups = [load_level(directory, difficulty) for directory in sys.argv[1:]]
        for directory, data in zip(sys.argv[1:], groups):
            show(directory, data, difficulty)
        if len(groups) == 3:
            show("both new seeds", groups[1] + groups[2], difficulty)
