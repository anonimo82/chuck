"""Summarize paired R1 results and detect abrupt steps in the test sine."""
from array import array
import json
from math import ceil, pi, sin
from pathlib import Path
import sys
import wave


def percentiles(values):
    ordered = sorted(values)
    return [ordered[ceil(q * len(values)) - 1] for q in (.5, .95, .99, 1)]


def inspect_wave(path):
    with wave.open(str(path)) as wav:
        if (wav.getframerate(), wav.getnchannels(), wav.getsampwidth()) != (48000, 2, 2):
            raise ValueError(path)
        wav.setpos(5 * 48000)
        data = array("h", wav.readframes(30 * 48000))
        if sys.byteorder != "little":
            data.byteswap()
        if len(data) != 2880000 or data[::2] != data[1::2]:
            raise ValueError(f"short or non-identical channels in {path}")
    samples = data[::2]
    # Maximum adjacent difference for the nominal sine plus PCM rounding.
    limit = ceil(2 * 32768 * .015 * sin(pi * 440 / 48000)) + 1
    return [(i, b-a) for i, (a, b) in enumerate(zip(samples, samples[1:]), 1)
            if abs(b-a) > limit]


def graph_stats(folder, graph):
    rows = [line.split() for line in (folder / "top.log").read_text().splitlines()]
    for node in ("player", "sink", "recorder"):
        active = [r for r in rows if len(r) >= 9 and r[:2] == ["R", str(graph[node])]]
        if not active:
            raise ValueError(f"no active {node}")
        print(node, "n", len(active), "ERR first/last/max",
              active[0][8], active[-1][8], max(int(r[8]) for r in active))
        if node == "player":
            active = [r for r in active if r[2:4] != ["0", "0"]]
            if any(r[2:4] != ["256", "48000"] for r in active):
                raise ValueError("unexpected graph format")
            busy = [float(r[5][:-2]) * {"us": 1, "ms": 1000, "ns": .001}[r[5][-2:]]
                    for r in active]
            print("player BUSY us", percentiles(busy))


device = None
for index in sys.argv[1:] or ["01", "02", "03"]:
    pair = json.loads(Path(f"pair{index}.json").read_text())
    for mode in ("baseline", "gui"):
        folder = Path(f"{mode}-{index}")
        graph = json.loads((folder / "graph.json").read_text())
        if device is None:
            device = graph["device"]
            print(device)
        if graph["device"] != device or graph["linked_s"] >= 5:
            raise ValueError(graph)
        log = (folder / "chuck.log").read_text().splitlines()
        result = pair[mode]
        print(folder, "weak/total", result["below_threshold_windows"], result["window_count"],
              "min RMS", round(result["minimum_rms"], 2))
        steps = inspect_wave(folder / "output.wav")
        print("steps", len(steps), "first 10 (frame, delta)", steps[:10])
        graph_stats(folder, graph)
        if mode == "gui":
            stats = next(line for line in log if line.startswith("STRESS_STATS"))
            print(next(line for line in log if line.startswith("MAIN ")), stats.strip())
            burst = int(stats.split()[1])
            times = [int(line.split()[1]) for line in log if line.startswith("RESPONSE_US ")]
            if len(times) != burst + 1650:
                raise ValueError("missing command timing")
            print("burst us", percentiles(times[:burst]), "steady us", percentiles(times[burst:]))
