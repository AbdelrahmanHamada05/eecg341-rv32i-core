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
    addresses = []
    retired = branches = traps = 0
    for _ in range(5000):
        try:
            opcode = cpu.fetch() & 127
            branch = opcode == 0x63
            if opcode in (3, 35):
                ins = cpu.fetch()
                low = ins >> (20 if opcode == 3 else 7) & 31
                offset = ((ins >> 25) << 5) | low
                address = (cpu.read_reg(ins >> 15 & 31) + (offset ^ 2048) - 2048) & 0xffffffff
            cpu.step()
            if opcode in (3, 35):
                addresses.append(address)
            retired += 1
            branches += int(branch)
        except Trap:
            traps += 1
            cpu.pc = cpu.trap_vector
        except Halt as reason:
            assert "EBREAK" in str(reason), reason
            return cpu.log_lines, cpu.pc, retired + 1, branches, traps, addresses
    raise RuntimeError("Reference timeout")


def run(sim, src, mode, out):
    words = assemble(src.read_text(encoding="utf8"))
    image = src.with_suffix(".hex")
    image.write_text("".join(f"{w:08x}\n" for w in words), newline="\n")
    trace, pc, retired, branches, traps, addresses = reference(words)
    dest = out / mode / src.stem
    dest.mkdir(parents=True, exist_ok=True)
    args = [sim, f"+PROGRAM={image.resolve()}", "+MAX_CYCLES=5000"]
    flags = mode.split("-")
    if "static" in flags:
        args.append("+static")
    if "cache" not in flags:
        args.append("+no_cache")
    if "tlb" not in flags:
        args.append("+no_tlb")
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
    assert stats["traps"] == traps, (dest, stats, traps)
    if src.stem == "sample_branch":
        assert trace[-1] == "00000018 M 00000004 0000000f 2"
        assert stats["misses"] == (4 if "static" in flags else 2)
    if src.stem.startswith("trap_") and src.stem != "trap_wrong_path":
        assert trace[-1] == "00000104 R 9 0000002e" and traps == 1
    if src.stem == "trap_wrong_path":
        assert traps == 0
    # Count accesses from executed instructions, independently of bus retries.
    pages, lines = [], {}
    cm = tm = 0
    for addr in addresses:
        page = addr // 1024
        if "tlb" in flags and page not in pages:
            pages = (pages + [page])[-4:]
            tm += 1
        # Page translation preserves the cache index and is one-to-one.
        line = addr // 16
        if "cache" in flags and lines.get(line % 16) != line:
            lines[line % 16] = line
            cm += 1
    expected = dict(accesses=len(addresses), cache_misses=cm, tlb_misses=tm, waits=4*cm+2*tm)
    assert all(stats[k] == v for k, v in expected.items()), (dest, stats, expected)
    for kind, count in [("cache", cm), ("tlb", tm)]:
        stats[kind + "_hit_pct"] = (round(100*(1-count/len(addresses)), 3)
                                     if addresses and kind in flags else "")
    cycles = int(halt[2])
    row = dict(mode=mode, test=src.stem, cycles=cycles, **stats, cpi=round(cycles/retired, 4),
               miss_pct=round(100*stats["misses"]/branches, 2) if branches else "")
    print("PASS", mode, src.stem, cycles, stats, flush=True)
    return row


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--sim", type=Path, default=Path("obj_dir/Vtb_core"))
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--modes", nargs="+", default=["static", "dynamic", "dynamic-cache", "dynamic-tlb", "dynamic-cache-tlb"])
    args = parser.parse_args()
    if not __debug__:
        parser.error("Run without -O so verification checks stay enabled")
    if not set(args.modes) <= {p + m for p in ("static", "dynamic")
                               for m in ("", "-cache", "-tlb", "-cache-tlb")}:
        parser.error("Expected static or dynamic followed by optional -cache and -tlb")
    rows = [run(args.sim.resolve(), src, mode, args.out)
            for mode in args.modes for src in sorted(Path("tb/programs").glob("*.s"))]
    with (args.out / "metrics.csv").open("w", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=rows[0])
        writer.writeheader()
        writer.writerows(rows)
