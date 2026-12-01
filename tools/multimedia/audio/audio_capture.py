"""List and select ChucK input devices for individual offline recording takes."""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory


def input_devices(chuck, driver=None):
    command = [str(chuck)]
    if driver:
        command.append(f"--driver:{driver}")
    completed = subprocess.run(command + ["--probe"], capture_output=True, text=True, timeout=30)
    log = completed.stderr + "\n" + completed.stdout
    records = re.split(r"audio device:\s*(\d+)\s*\)", log)
    devices = []
    for index in range(1, len(records), 2):
        body = records[index + 1]
        name = re.search(r'device name\s*=\s*"([^"\r\n]*)"', body)
        channels = re.search(r"# input channels\s*=\s*(\d+)", body)
        if name and channels and int(channels[1]) > 0:
            devices.append(dict(id=int(records[index]), name=name[1], inputs=int(channels[1])))
    if not records[1:] and "found 0 audio device" not in log:
        raise RuntimeError(f"ChucK could not enumerate audio devices: {log.strip()}")
    return devices


def capture(chuck, chugins, destination, device, channels, frames, rate, driver=None,
            delay=0, threshold=0.0, wait=0):
    destination = Path(destination).absolute()
    if destination.suffix.lower() != ".wav" or os.path.lexists(destination):
        raise ValueError("Recording requires a new WAV destination")
    if not (1 <= len(channels) <= 8 and len(set(channels)) == len(channels) and
            all(0 <= channel < 256 for channel in channels) and
            1 <= frames <= 33554432 // len(channels) and 8000 <= rate <= 192000 and
            0 <= delay <= 33554432 and 0 <= wait <= 33554432 and 0 <= threshold <= 1):
        raise ValueError("Invalid channel selection or recording settings")
    selected = next((item for item in input_devices(chuck, driver) if item["id"] == device), None)
    if selected is None or max(channels) >= selected["inputs"]:
        raise ValueError("Selected device does not offer the requested input channels")

    recording = Path(__file__).with_name("AudioWaveRecording.ck").resolve()
    sources = ",".join(f"adc.chan({channel}) $ UGen" for channel in channels)
    with TemporaryDirectory(dir=destination.parent) as temp:
        directory = Path(temp)
        (directory / "take.ck").write_text(
            f'@import {json.dumps(recording.as_posix(), ensure_ascii=False)};\n'
            f'AudioBuffer take;\n'
            f'if(AudioWaveRecording.capture([{sources}],now+{delay}::samp,{frames},'
            f'{threshold:.17g},{wait},take) && take.sampleRate()=={rate} && take.saveBackup("take.wav")) '
            '<<< "CAPTURE_OK" >>>;\n',
            encoding="utf-8",
        )
        command = [str(chuck), f"--adc:{device}", f"--in:{max(channels)+1}",
                   f"--srate:{rate}", f"--chugin-path:{Path(chugins).resolve().as_posix()}"]
        if driver:
            command.append(f"--driver:{driver}")
        completed = subprocess.run(command + ["take.ck"], cwd=directory, text=True,
                                   capture_output=True, timeout=30+(delay+frames+wait)/rate)
        log = completed.stderr + completed.stdout
        staged = directory / "take.wav"
        if completed.returncode or "CAPTURE_OK" not in log or not staged.is_file():
            raise RuntimeError(f"Recording failed: {log.strip()}")
        os.link(staged, destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--chuck", default=os.environ.get("CHUCK_EXE", "chuck"))
    parser.add_argument("--driver")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("devices")
    record = commands.add_parser("record")
    record.add_argument("destination", type=Path)
    record.add_argument("--chugins", default=os.environ.get("CHUGIN_DIR"), required="CHUGIN_DIR" not in os.environ)
    record.add_argument("--device", type=int, required=True)
    record.add_argument("--channel", type=int, action="append", required=True)
    record.add_argument("--frames", type=int, required=True)
    record.add_argument("--rate", type=int, default=48000)
    record.add_argument("--delay", type=int, default=0)
    record.add_argument("--threshold", type=float, default=0.0)
    record.add_argument("--wait", type=int, default=0)
    args = parser.parse_args()
    try:
        if args.command == "devices":
            print(json.dumps(input_devices(args.chuck, args.driver), ensure_ascii=False))
        else:
            capture(args.chuck, args.chugins, args.destination, args.device, args.channel,
                    args.frames, args.rate, args.driver, args.delay, args.threshold, args.wait)
    except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
