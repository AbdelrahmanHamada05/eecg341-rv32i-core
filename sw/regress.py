"""Compare each cold-start run with the architectural model and save evidence."""
import argparse
import csv
import re
import subprocess
from pathlib import Path

from asm import assemble
from golden_model import RV32ICore, Halt, Trap


def reference(words):
    cpu = RV32ICore(words, trap_vector=0x100)
    retired = branches = traps = 0
    for _ in range(5000):
        try:
            branch = cpu.fetch() & 127 == 0x63
            cpu.step()
            retired += 1
            branches += int(branch)
        except Trap:
            traps += 1
            cpu.pc = cpu.trap_vector
        except Halt as reason:
            assert "EBREAK" in str(reason), reason
            return cpu.log_lines, cpu.pc, retired + 1, branches, traps
    raise RuntimeError("Reference timeout")


def run(sim, src, mode, out):
    words = assemble(src.read_text(encoding="utf8"))
    image = src.with_suffix(".hex")
    image.write_text("".join(f"{w:08x}\n" for w in words), newline="\n")
    trace, pc, retired, branches, traps = reference(words)
    dest = out / mode / src.stem
    dest.mkdir(parents=True, exist_ok=True)
    args = [sim, f"+PROGRAM={image.resolve()}", "+MAX_CYCLES=5000"]
    args.extend("+" + flag for flag in mode.split("-"))
    result = subprocess.run(args, cwd=dest, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT)
    log = result.stdout
    (dest / "simulation.log").write_text(log)
    (dest / "expected.txt").write_text("\n".join(trace) + "\n")
    halt = re.search(r"EBREAK retired at PC=0x(\w+) after (\d+)", log)
    assert result.returncode == 0 and halt and int(halt[1], 16) == pc, (dest, log[-500:])
    actual = (dest / "retire_log.txt").read_text().splitlines()
    assert actual == trace, (dest, actual[-5:], trace[-5:])
    stats = {k: int(v) for k, v in re.findall(r"(\w+)=(\d+)", re.search("METRICS .*", log)[0])}
    assert stats["retired"] == retired and stats["branches"] == branches, (dest, stats, retired, branches)
    assert stats.get("traps", 0) == traps, (dest, stats, traps)
    cycles = int(halt[2])
    row = dict(mode=mode, test=src.stem, cycles=cycles, **stats, cpi=round(cycles/retired, 4),
               miss_pct=round(100*stats["misses"]/branches, 2) if branches else "")
    print("PASS", mode, src.stem, cycles, stats, flush=True)
    return row


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--sim", type=Path, default=Path("obj_dir/Vtb_core"))
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--modes", nargs="+", default=["static", "dynamic"])
    args = parser.parse_args()
    rows = [run(args.sim.resolve(), src, mode, args.out)
            for mode in args.modes for src in sorted(Path("tb/programs").glob("*.s"))]
    with (args.out / "metrics.csv").open("w", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=rows[0])
        writer.writeheader()
        writer.writerows(rows)
