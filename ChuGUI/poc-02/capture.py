"""One Linux CLI run. Only link the two test process output ports."""
import json
import os
from pathlib import Path
import signal
import subprocess as sp
import sys
import time

here = Path(__file__).resolve().parent
vm = here.parents[1] / "src/chuck"
work = Path.cwd()
kit = work / "ChuGUI_POC_R1"
mode, index = sys.argv[1:]
assert mode in ("baseline", "gui")
run = work / f"{mode}-{index}"
run.mkdir()


def graph():
    return json.loads(sp.check_output(["pw-dump"], timeout=4))


def props(item):
    return item.get("info", {}).get("props", {})


def ports(proc, direction):
    for _ in range(25):
        if proc.poll() is not None:
            raise RuntimeError(f"process exited early: {proc.returncode}")
        items = graph()
        clients = {o["id"] for o in items if o["type"].endswith(":Client")
                   and props(o).get("pipewire.sec.pid") == proc.pid}
        nodes = [o["id"] for o in items if o["type"].endswith(":Node")
                 and props(o).get("client.id") in clients
                 and props(o).get("media.class") == "Stream/" + direction + "/Audio"]
        if len(nodes) == 1:
            found = {props(o).get("audio.channel"): o["id"] for o in items
                     if o["type"].endswith(":Port") and props(o).get("node.id") == nodes[0]
                     and props(o).get("port.direction") == direction.lower()[:2 if direction=="Input" else 3]}
            if set(found) == {"FL", "FR"}:
                print(direction, nodes[0], found, flush=True)
                return nodes[0], found
        time.sleep(.1)
    raise RuntimeError("no unique stereo stream for process " + str(proc.pid))


def stop(proc):
    if proc is not None and proc.poll() is None:
        proc.send_signal(signal.SIGINT)
        try:
            proc.wait(timeout=4)
        except sp.TimeoutExpired:
            proc.kill()
            proc.wait()


def start(name, args):
    print(name, args, flush=True)
    with (run / (name + ".log")).open("x") as log:
        return sp.Popen(args, stdout=log, stderr=sp.STDOUT, cwd=run)


args = [str(vm), "--chugin-path-packages:", "--chugin-path-user:",
        "--srate:48000", "--bufsize:256", "--in:0", "--out:2"]
if mode == "baseline":
    args += ["--chugin-path-system:", "--chugin-load:off", str(kit / "tests/audio_baseline.ck")]
else:
    args += ["--chugin-path-system:" + str(work / "out/chugins"), "--chugin-load:on",
             str(here / "stress.ck")]
    os.environ["QT_QPA_PLATFORM"] = "xcb"
rec = player = top = None
try:
    rec = start("capture", ["pw-record", "--target=0", "--rate=48000", "--channels=2",
                            "--format=s16", "output.wav"])
    rid, inputs = ports(rec, "Input")
    t0 = time.monotonic()
    player = start("chuck", args)
    pid, outputs = ports(player, "Output")
    for ch in ("FL", "FR"):
        sp.run(["pw-link", str(outputs[ch]), str(inputs[ch])], check=True, timeout=3)
    time.sleep(.2)
    items = graph()
    links = [o["info"] for o in items if o["type"].endswith(":Link")]
    pairs = {(l["output-port-id"], l["input-port-id"]) for l in links if l["input-node-id"] == rid}
    if pairs != {(outputs[c], inputs[c]) for c in inputs}:
        raise RuntimeError("unexpected capture links")
    sinks = {l["input-node-id"] for l in links if l["output-node-id"] == pid} - {rid}
    if len(sinks) != 1:
        raise RuntimeError("expected one playback device")
    sink = sinks.pop()
    device = next(props(o)["node.name"] for o in items if o["id"] == sink)
    info = dict(device=device, sink=sink, player=pid, recorder=rid, linked_s=time.monotonic()-t0)
    print(info, flush=True)
    (run / "graph.json").write_text(json.dumps(info, indent=2))
    top = start("top", ["pw-top", "-b", "-n", "39"])
    code = player.wait(timeout=55)
    print("ChucK exit", code, "elapsed", time.monotonic()-t0, flush=True)
    log = (run / "chuck.log").read_text()
    markers = ["AUDIO_BASELINE_DONE"] if mode=="baseline" else ["STRESS_DONE", "POC_QT_QUIT_OK"]
    if code or "POC_FAIL" in log or not all(m in log for m in markers):
        raise RuntimeError("ChucK run failed")
finally:
    for proc in (player, rec, top):
        stop(proc)
