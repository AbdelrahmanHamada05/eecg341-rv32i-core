"""Validate named Verilator functional coverage against regression metrics."""
import argparse
import csv
import re
from collections import Counter
from pathlib import Path

POINTS = re.findall(
    r"^(cov_\\w+): cover property",
    Path("tb/bonus.svh").read_text(encoding="utf8"),
    re.M,
)


def read_points(path):
    hits = {}
    with path.open("rb") as stream:
        for line in stream:
            if b"v_user/" not in line:
                continue
            point = re.search(rb"\\x01o\\x02(cov_\\w+)\\x01", line)
            if point:
                key = point[1].decode()
                if key in hits:
                    raise ValueError(f"Duplicate {key} in {path}")
                hits[key] = int(line.split()[-1])
    if not POINTS or set(hits) != set(POINTS):
        missing = sorted(set(POINTS) - set(hits))
        extra = sorted(set(hits) - set(POINTS))
        raise ValueError(f"Coverage schema mismatch in {path}; missing={missing}, extra={extra}")
    return hits


def check_counts(row, hits):
    flags = row["mode"].split("-")
    branches = int(row["branches"])
    misses = int(row["misses"])
    accesses = int(row["accesses"])
    expected = {"correct": branches - misses, "mispredict": misses}
    for unit in ("cache", "tlb"):
        failed = int(row[unit + "_misses"])
        expected[unit + "_hit"] = accesses - failed if unit in flags else 0
        expected[unit + "_miss"] = failed
    for key, value in expected.items():
        if hits["cov_" + key] != value:
            raise ValueError(f"{row['mode']} {row['test']} {key} expected {value}, got {hits['cov_' + key]}")
    trap_points = sum(hits["cov_" + key] for key in ("illegal", "ecall", "bad_store", "bad_load"))
    if trap_points != int(row["traps"]):
        raise ValueError(f"Trap count mismatch in {row['mode']} {row['test']}: {trap_points} != {row['traps']}")
    branch_points = sum(
        value for key, value in hits.items()
        if key.endswith(("_taken", "_fallthrough"))
    )
    if branch_points != branches:
        raise ValueError(f"Branch count mismatch in {row['mode']} {row['test']}: {branch_points} != {branches}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--results", type=Path, default=Path("bonus_runs"))
    args = parser.parse_args()
    root = args.results
    with (root / "metrics.csv").open(newline="", encoding="utf8") as file:
        rows = list(csv.DictReader(file))
    if not rows:
        raise SystemExit("No regression metrics found; run the bonus regression first.")

    totals = Counter()
    runs = Counter()
    with (root / "by_run.csv").open("w", newline="", encoding="utf8") as out:
        writer = csv.writer(out)
        writer.writerow(["mode", "test", *POINTS])
        for row in rows:
            mode, test = row["mode"], row["test"]
            hits = read_points(root / mode / test / "coverage.dat")
            check_counts(row, hits)
            totals.update(hits)
            runs.update(key for key, value in hits.items() if value)
            writer.writerow([mode, test, *(hits[key] for key in POINTS)])

    with (root / "functional.csv").open("w", newline="", encoding="utf8") as out:
        writer = csv.writer(out)
        writer.writerow(["point", "events", "runs_hit"])
        for key in POINTS:
            writer.writerow([key, totals[key], runs[key]])

    print(f"{len(rows)} runs checked; {len(runs)}/{len(POINTS)} functional points hit.")
    uncovered = sorted(set(POINTS) - set(runs))
    if uncovered:
        raise SystemExit(f"Uncovered functional points: {uncovered}")


if __name__ == "__main__":
    main()
