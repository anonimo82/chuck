"""Smoke test; run after compiling ChucK and AudioIO."""
import os
import pathlib
import subprocess
import sys
import tempfile
import wave
from unittest.mock import patch
from audio_file import Export, export, probe
from audio_capture import capture, input_devices
HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
with tempfile.TemporaryDirectory() as d:
    p = pathlib.Path(d)
    with wave.open(str(p / "input.wav"), "wb") as w:
        w.setparams((1, 2, 8000, 0, "NONE", "not compressed"))
        w.writeframes(b"\x00\x00" * 8000)
    (p / "test.ck").write_text("""@import "AudioIO";
fun void check(int ok) { if(ok) <<< "PASS" >>>; else <<< "FAIL" >>>; }
check(AudioIO.sampleRate("input.wav") == 8000);
check(AudioIO.channels("input.wav") == 1);
check(AudioIO.seconds("input.wav") == 1.0);
check(AudioIO.convert("input.wav", "output.flac") == 1);
check(AudioIO.sampleRate("output.flac") == 8000);
check(AudioIO.convert("input.wav", "output.flac") == 0);
check(AudioIO.channels("missing.wav") == -1);
""")
    print("SMOKE_EXPECTED 7", flush=True)
    r = subprocess.run([os.environ.get("CHUCK_EXE", str(ROOT / "src/chuck")), "--silent", "--chugin-path:" + os.environ.get("CHUGIN_DIR", str(HERE)), "test.ck"], cwd=p, capture_output=True, text=True, timeout=30)
    log = r.stdout + r.stderr
    print(log)
    print(f"SMOKE_COUNTS {7} {log.count('PASS')} {log.count('FAIL')}", flush=True)
    if r.returncode or "FAIL" in log or log.count("PASS") != 7:
        raise SystemExit("AudioIO smoke test failed")
    if (p / "output.flac").read_bytes()[:4] != b"fLaC":
        raise SystemExit("Invalid FLAC signature")
    (p / "audio-response.tsv").write_text("0 0 linear\n4096 0 linear\n")
    for script, expected in (("wave_block_test.ck", 14), ("wave_block_02_test.ck", 18),
                             ("wave_block_03_test.ck", 17), ("wave_block_04_test.ck", 11),
                             ("wave_block_05_test.ck", 16), ("wave_block_06_test.ck", 15),
                             ("wave_block_07_test.ck", 6),
                             ("../midi/timeline_block_01_test.ck", 8),
                             ("../midi/timeline_block_02_test.ck", 14),
                             ("../midi/timeline_block_03_test.ck", 17),
                             ("../midi/timeline_block_04_test.ck", 23),
                             ("../midi/timeline_block_05_test.ck", 28),
                             ("../midi/timeline_block_06_test.ck", 32),
                             ("../midi/timeline_block_07_test.ck", 30),
                             ("../midi/timeline_block_08_test.ck", 19)):
        print(f"SMOKE_EXPECTED {expected}", flush=True)
        r = subprocess.run(
            [os.environ.get("CHUCK_EXE", str(ROOT / "src/chuck")), "--silent",
             "--chugin-path:" + os.environ.get("CHUGIN_DIR", str(HERE)),
             (HERE / script).as_posix()],
            cwd=p, capture_output=True, text=True, timeout=30,
        )
        log = r.stdout + r.stderr
        print(log)
        passed = sum(line.startswith("PASS ") for line in log.splitlines())
        failed = sum(line.startswith("FAIL ") for line in log.splitlines())
        print(f"SMOKE_COUNTS {expected} {passed} {failed}", flush=True)
        if r.returncode or failed or passed != expected:
            raise SystemExit(f"{script} failed")
    for name, contents in {
        "wave-samples.tsv": "0.25\t0.5\n-0.25\t-0.5\n",
        "wave-markers.tsv": "0\n5\n",
        "wave-ranges.tsv": "0\t2\n4\t8\n",
        "wave-numeric.tsv": "1.5\t2.25\n",
    }.items():
        if (p / name).read_text() != contents:
            raise SystemExit(f"Numeric export mismatch: {name}")

    expected = 17
    print(f"SMOKE_EXPECTED {expected}", flush=True)
    passed = 0
    try:
        source = p / "codec-source.wav"
        with wave.open(str(source), "wb") as w:
            w.setparams((1, 2, 48000, 0, "NONE", "not compressed"))
            w.writeframes(b"\x00\x10\x00\xf0" * 12000)
        codecs = {"flac": "flac", "mp3": "mp3", "ogg": "vorbis", "opus": "opus",
                  "aac": "aac", "m4a": "aac", "wma": "wmav2"}
        export(source, [Export(p / f"codec.{ext}") for ext in codecs])
        for ext, codec in codecs.items():
            path = p / f"codec.{ext}"
            decoded = p / f"decoded-{ext}.wav"
            assert probe(path)["streams"][0]["codec_name"] == codec
            export(path, [Export(decoded, bits=16)])
            with wave.open(str(decoded), "rb") as w:
                assert w.getnframes() > 0 and w.getnchannels() == 1
            passed += 1

        tags = dict(title="First", artist="Writer", album="Collection",
                    date="2026", genre="Test", comment="Note")
        tagged = p / "tagged.m4a"
        export(source, [Export(tagged, tags=tags, chapters=[(0.0, 0.2, "Intro")])])
        metadata = probe(tagged)
        assert all(metadata["format"]["tags"][key] == value for key, value in tags.items())
        assert metadata["chapters"][0]["tags"]["title"] == "Intro"
        passed += 1
        edited = p / "edited.m4a"
        export(tagged, [Export(edited, tags={"title": "Changed", "comment": ""}, chapters=[])])
        metadata = probe(edited)
        assert metadata["format"]["tags"]["title"] == "Changed"
        assert metadata["format"]["tags"]["artist"] == "Writer"
        assert "comment" not in metadata["format"]["tags"] and not metadata["chapters"]
        passed += 1

        interval = p / "interval.wav"
        high_depth = p / "high-depth.wav"
        export(source, [Export(interval, start=0.1, end=0.3, rate=8000, bits=16, dither=True),
                        Export(high_depth, bits=24, dither=True)])
        with wave.open(str(interval), "rb") as w:
            assert (w.getframerate(), w.getsampwidth(), w.getnframes()) == (8000, 2, 1600)
        passed += 1
        assert probe(high_depth)["streams"][0]["bits_per_sample"] == 24
        passed += 1

        untouched = p / "untouched.wav"
        try:
            export(source, [Export(untouched), Export(interval)])
        except FileExistsError:
            assert not untouched.exists()
        else:
            raise AssertionError("Export replaced an existing file")
        passed += 1

        device_listing = """
[chuck]: ------( audio device: 1 )------
[chuck]: device name = "Output only"
[chuck]: # input channels  = 0
[chuck]: ------( audio device: 2 )------
[chuck]: device name = "Stereo input"
[chuck]: # input channels  = 2
[chuck]: ------( audio device: 3 )------
[chuck]: device name = "Four channel input"
[chuck]: # input channels  = 4
"""
        def fake_chuck(command, **options):
            if command[-1] == "--probe":
                return subprocess.CompletedProcess(command, 0, "", device_listing)
            directory = options["cwd"]
            script_text = (directory / "take.ck").read_text()
            if "--adc:2" in command:
                assert "--in:1" in command and "adc.chan(0)" in script_text
            else:
                assert "--adc:3" in command and "--in:4" in command
                assert "adc.chan(3)" in script_text and "adc.chan(1)" in script_text
            (directory / "take.wav").write_bytes(b"synthetic capture")
            return subprocess.CompletedProcess(command, 0, "", '"CAPTURE_OK"')

        with patch("audio_capture.subprocess.run", side_effect=fake_chuck):
            assert [device["id"] for device in input_devices("chuck")] == [2, 3]
            passed += 1
            for device, channels in ((2, [0]), (3, [3, 1])):
                capture("chuck", p, p / f"take-{device}.wav", device, channels, 8, 48000)
                assert (p / f"take-{device}.wav").read_bytes() == b"synthetic capture"
            passed += 1
            try:
                capture("chuck", p, p / "invalid-take.wav", 2, [2], 8, 48000)
            except ValueError:
                assert not (p / "invalid-take.wav").exists()
            else:
                raise AssertionError("Capture accepted an unavailable input channel")
            passed += 1
        extended = p / "extended.m4a"
        export(source, [Export(extended, tags={"identifier": "asset-id", "description": "Take 1"})])
        metadata = probe(extended)["format"]["tags"]
        assert metadata["identifier"] == "asset-id" and metadata["description"] == "Take 1"
        passed += 1
        assets = HERE.parent / "midi" / "media_assets.py"
        archive = p / "session-assets.zip"
        restored = p / "session-restored"
        files = [p / "session-source.wav", p / "session-source.mid"]
        subprocess.run([sys.executable, str(assets), "pack", str(archive), *(str(path) for path in files)],
                       check=True)
        subprocess.run([sys.executable, str(assets), "restore", str(archive), str(restored)], check=True)
        assert all((restored / path.name).read_bytes() == path.read_bytes() for path in files)
        passed += 1
    finally:
        print(f"SMOKE_COUNTS {expected} {passed} {int(passed != expected)}", flush=True)
