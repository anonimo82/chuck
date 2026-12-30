"""Audit R1 artifacts from three distinct RAM capture pairs. Run in the build dir."""
from array import array
import json
from math import ceil
from pathlib import Path
import re
import subprocess
import sys
import wave


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def check_graph(folder, graph):
    rows = [line.split() for line in (folder / "top.log").read_text().splitlines()]
    for node in ("player", "sink", "recorder"):
        active = [r for r in rows if len(r) >= 9 and r[:2] == ["R", str(graph[node])]]
        require(len(active) >= 35, f"{folder} insufficient {node} samples")
        require(all(r[8] == "0" for r in active), f"{folder} ERR {node}")
        formats = {tuple(r[2:4]) for r in active} - {("0", "0")}
        require(formats == {("256", "48000")}, f"{folder} format {node}")
    rec = (folder / "capture.log").read_text()
    require(re.fullmatch(r"frames=\d+ xruns=0\s*", rec), f"{folder} recorder {rec}")


def check_audio(folder, result):
    path = folder / "output.wav"
    require(Path(result["file"]) == path and result["window_count"] == 3000
            and result["below_threshold_windows"] == 0, f"{folder} RMS")
    with wave.open(str(path)) as wav:
        wav.setpos(5 * 48000)
        data = array("h", wav.readframes(30 * 48000))
    if sys.byteorder != "little":
        data.byteswap()
    # 440 Hz at 48 kHz repeats after 11 cycles = 1200 stereo frames.
    require(len(data) == 2880000 and data[2400:] == data[:-2400], f"{folder} periodicity")
    left = data[::2]
    require(max(abs(x - y) for x, y in zip(left, left[1:])) <= 30, f"{folder} jump")


def check_gui(log):
    stats = next(line for line in log if line.startswith("STRESS_STATS "))
    n, refused, clicks, ack, ticks, delivered = map(int, stats.split()[1:])
    require(0 < n < 512 and n + refused == 512 and clicks == n + 1650
            and ack == clicks + 5 and ticks > 0 and delivered == 1, stats)
    timings = [int(line.split()[1]) for line in log if line.startswith("RESPONSE_US ")]
    require(len(timings) == clicks and min(timings) >= 0, "missing or negative timing")
    steady = sorted(timings[n:])
    p95, p99 = [steady[ceil(q * len(steady)) - 1] for q in (.95, .99)]
    require(p95 <= 10000 and p99 <= 20000 and steady[-1] <= 50000, "steady response")
    require(max(timings[:n]) <= 250000, "burst response")


indices = sys.argv[1:] or ["j1", "j2", "j3"]
require(len(indices) == len(set(indices)) == 3, "three distinct pairs required")
subprocess.run([sys.executable, str(Path(__file__).with_name("report.py")), *indices], check=True)
for index in indices:
    pair = json.loads(Path(f"pair{index}.json").read_text())
    for mode in ("baseline", "gui"):
        folder = Path(f"{mode}-{index}")
        check_graph(folder, json.loads((folder / "graph.json").read_text()))
        check_audio(folder, pair[mode])
        log = (folder / "chuck.log").read_text()
        markers = ["AUDIO_BASELINE_DONE"] if mode == "baseline" else ["STRESS_DONE", "POC_QT_QUIT_OK"]
        require("POC_FAIL" not in log and all(m in log for m in markers), folder)
        if mode == "gui":
            check_gui(log.splitlines())
        print(folder, "periodic PCM, zero xruns, limits met")
