"""Run with Python 3 and FFmpeg CLI after building ChucK and all Chugins."""
import os
import pathlib
import re
import subprocess
import tempfile
HERE = pathlib.Path(__file__).resolve().parent
CHUCK = HERE.parents[1] / "src/chuck"

def run(module, script, expected, directory):
    path = directory / "test.ck"
    name = {"audio": "AudioIO", "vector": "VectorIO", "model": "ModelIO", "midi": "MidiFileIO", "video": "VideoIO", "subtitle": "SubtitleIO", "keyframe": "KeyframeIO", "raster": "RasterIO", "text": "TextIO", "transport": "MediaTransport", "geometry": "MediaGeometry", "analysis": "MediaAnalysis", "music": ""}[module]
    path.write_text((f'@import "{name}";\n' if name else "") + '0 => int smokeCheckIndex;\nfun void check(int ok) { smokeCheckIndex++; if(ok) <<< "PASS", smokeCheckIndex >>>; else <<< "FAIL", smokeCheckIndex >>>; }\n' + script, encoding="utf-8")
    timeout = 60
    if module == "raster" or re.search(r'(?m)^\s*@import\s+"RasterIO"\s*;', script):
        try:
            timeout = int(os.environ.get("MULTIMEDIA_RASTER_TIMEOUT", "180"))
            if not 1 <= timeout <= 900:
                raise ValueError
        except ValueError:
            raise SystemExit("MULTIMEDIA_RASTER_TIMEOUT must be an integer from 1 to 900 seconds")
        print(f"Raster smoke timeout: {timeout} seconds", flush=True)
    print(f"SMOKE_EXPECTED {expected}", flush=True)
    try:
        r = subprocess.run([os.environ.get("CHUCK_EXE", str(CHUCK)), "--silent", "--chugin-path:" + os.environ.get("CHUGIN_DIR", str(HERE / module)), path.name], cwd=directory, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        def decoded(value):
            return value.decode("utf-8", errors="replace") if isinstance(value, bytes) else (value or "")
        log = decoded(exc.stdout) + decoded(exc.stderr)
        print(module, log, flush=True)
        print(f"SMOKE_COUNTS {expected} {log.count('PASS')} {log.count('FAIL')}", flush=True)
        print(f"SMOKE_TIMEOUT module={module} seconds={exc.timeout}", flush=True)
        raise
    log = r.stdout + r.stderr
    print(module, log)
    print(f"SMOKE_COUNTS {expected} {log.count('PASS')} {log.count('FAIL')}", flush=True)
    if r.returncode or "FAIL" in log or log.count("PASS") != expected:
        raise RuntimeError(module + " smoke test failed")

def legacy():
    directory = tempfile.TemporaryDirectory()
    p = pathlib.Path(directory.name)
    run("vector", """
check(VectorIO.save("<svg xmlns='http://www.w3.org/2000/svg' width='4' height='4'><rect width='4' height='4' fill='red'/></svg>", "test.svg"));
check(VectorIO.valid("test.svg"));
check(VectorIO.render("test.svg", "test.png", 4, 4));
check(!VectorIO.render("test.svg", "test.png", 4, 4));
""", 4, p)
    assert (p / "test.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
    (p / "triangle.obj").write_text("v 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 2 3\n")
    (p / "unsupported.blend").write_bytes((p / "triangle.obj").read_bytes())
    (p / "unsupported_upper.BLEND").write_bytes((p / "triangle.obj").read_bytes())
    run("model", """
check(ModelIO.valid("triangle.obj"));
check(ModelIO.meshes("triangle.obj") == 1);
check(ModelIO.vertices("triangle.obj") == 3);
check(ModelIO.convert("triangle.obj", "converted/triangle.stl"));
check(ModelIO.valid("converted/triangle.stl"));
check(!ModelIO.convert("triangle.obj", "converted/triangle.stl"));
check(!ModelIO.valid("unsupported.blend"));
check(!ModelIO.valid("unsupported_upper.BLEND"));
check(ModelIO.meshes("unsupported.blend") == -1);
check(ModelIO.vertices("unsupported.blend") == -1);
check(!ModelIO.convert("unsupported.blend", "rejected/triangle.stl"));
Model3D model;
check(model.load("triangle.obj"));
check(!model.load("unsupported.blend"));
check(model.loaded() && model.meshes() == 1 && model.vertices() == 3);
""", 14, p)
    assert not (p / "rejected").exists()
    run("midi", """
check(MidiFileIO.writeNote("note.mid", 60, 100, 480));
check(MidiFileIO.tracks("note.mid") == 1);
check(MidiFileIO.events("note.mid", 0) >= 2);
check(MidiFileIO.copy("note.mid", "copy.mid"));
check(!MidiFileIO.copy("note.mid", "copy.mid"));
""", 5, p)
    assert (p / "copy.mid").read_bytes().startswith(b"MThd")
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i", "color=c=red:s=16x16:r=2:d=1", "-c:v", "ffv1", str(p / "clip.mkv")], check=True, timeout=30)
    run("video", """
check(VideoIO.width("clip.mkv") == 16);
check(VideoIO.height("clip.mkv") == 16);
check(VideoIO.fps("clip.mkv") == 2.0);
check(VideoIO.firstFrame("clip.mkv", "frame.ppm"));
check(!VideoIO.firstFrame("clip.mkv", "frame.ppm"));
check(VideoIO.remux("clip.mkv", "copy.mkv"));
check(VideoIO.width("copy.mkv") == 16);
check(VideoIO.height("copy.mkv") == 16);
check(!VideoIO.remux("clip.mkv", "copy.mkv"));
check(!VideoIO.remux("clip.mkv", "bad.unknown"));
check(!VideoIO.remux("clip.mkv", "bad.webm"));
""", 11, p)
    assert not (p / "bad.webm").exists()
    assert not (p / "bad.unknown").exists()
    for name in ("clip.mkv", "copy.mkv"):
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / name), "-f", "null", "-"], check=True, timeout=30)
    def decoded(name):
        return subprocess.check_output(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / name), "-map", "0:v:0", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"], timeout=30)
    assert decoded("clip.mkv") == decoded("copy.mkv")
    assert (p / "frame.ppm").read_bytes().startswith(b"P6\n16 16\n255\n")

    # Two distinct RGB frames, and one wrong-sized frame for error cleanup.
    red = bytes((255, 0, 0)) * (16 * 16)
    blue = bytes((0, 0, 255)) * (16 * 16)
    for i, pixels in enumerate((red, blue)):
        (p / f"seq{i:06d}.ppm").write_bytes(b"P6\n16 16\n255\n" + pixels)
    (p / "seq000002.ppm").write_bytes(b"P6\n1 1\n255\n" + b"\x00\x00\x00")
    run("video", """
check(VideoIO.encodeSequence("seq", "generated.mkv", 2, 2));
check(VideoIO.width("generated.mkv") == 16);
check(VideoIO.height("generated.mkv") == 16);
check(VideoIO.fps("generated.mkv") == 2.0);
check(!VideoIO.encodeSequence("seq", "generated.mkv", 2, 2));
check(!VideoIO.encodeSequence("seq", "invalid.mkv", 3, 2));
check(!VideoIO.encodeSequence("missing", "missing.mkv", 1, 2));
check(!VideoIO.encodeSequence("seq", "zero.mkv", 0, 2));
check(!VideoIO.encodeSequence("seq", "bad-rate.mkv", 2, 0));
check(!VideoIO.encodeSequence("seq", "wrong.mp4", 2, 2));
""", 10, p)
    for name in ("invalid.mkv", "missing.mkv", "zero.mkv", "bad-rate.mkv", "wrong.mp4"):
        assert not (p / name).exists(), name
    assert decoded("generated.mkv") == red + blue

    # Optional encoders: availability is determined by the linked FFmpeg build.
    for mode, ext, quality, codec in (("h264", "mp4", 23, "h264"), ("vp9", "webm", 32, "vp9")):
        target = "compressed." + ext
        run("video", f"""
if(VideoIO.encoderAvailable("{mode}")) {{
    check(VideoIO.encodeSequence("seq", "{target}", 2, 2, "{mode}", {quality}));
    check(VideoIO.width("{target}") == 16);
    check(VideoIO.height("{target}") == 16);
    check(!VideoIO.encodeSequence("seq", "{target}", 2, 2, "{mode}", {quality}));
}} else {{
    <<< "SKIP encoder {mode} unavailable" >>>;
    check(!VideoIO.encodeSequence("seq", "{target}", 2, 2, "{mode}", {quality}));
    check(!VideoIO.encoderAvailable("{mode}"));
    check(!VideoIO.encodeSequence("seq", "wrong.bin", 2, 2, "{mode}", {quality}));
    check(!VideoIO.encodeSequence("seq", "{target}", 2, 2, "{mode}", -1));
}}
""", 4, p)
        if (p / target).exists():
            actual = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=codec_name", "-of", "default=nw=1:nk=1", str(p / target)], timeout=30).decode().strip()
            assert actual == codec, actual
            pixels = decoded(target)
            assert len(pixels) == len(red + blue)
            # Lossy RGB conversion: check color dominance and frame order.
            n = len(red)
            assert pixels[0] > 200 and pixels[2] < 50
            assert pixels[n] < 50 and pixels[n + 2] > 200
    run("video", """
check(!VideoIO.encoderAvailable("unknown"));
check(!VideoIO.encodeSequence("seq", "bad-codec.mkv", 2, 2, "unknown", 20));
check(!VideoIO.encodeSequence("seq", "bad-quality.mp4", 2, 2, "h264", 52));
check(!VideoIO.encodeSequence("seq", "bad-container.webm", 2, 2, "h264", 23));
""", 4, p)
    for name in ("bad-codec.mkv", "bad-quality.mp4", "bad-container.webm"):
        assert not (p / name).exists(), name

    # Independent PCM fixture, one second, matching the two-frame video.
    import wave
    pcm = b"\x00\x10\x00\xf0" * 4000
    with wave.open(str(p / "sound.wav"), "wb") as wav:
        wav.setparams((1, 2, 8000, 0, "NONE", "not compressed"))
        wav.writeframes(pcm)
    run("video", """
check(VideoIO.muxAudio("generated.mkv", "sound.wav", "audiovisual.mkv"));
check(VideoIO.width("audiovisual.mkv") == 16);
check(VideoIO.height("audiovisual.mkv") == 16);
check(!VideoIO.muxAudio("generated.mkv", "sound.wav", "audiovisual.mkv"));
check(!VideoIO.muxAudio("generated.mkv", "missing.wav", "missing-audio.mkv"));
check(!VideoIO.muxAudio("generated.mkv", "generated.mkv", "no-audio.mkv"));
check(!VideoIO.muxAudio("sound.wav", "sound.wav", "no-video.mkv"));
check(!VideoIO.muxAudio("generated.mkv", "sound.wav", "unsupported.bin"));
""", 8, p)
    for name in ("missing-audio.mkv", "no-audio.mkv", "no-video.mkv", "unsupported.bin"):
        assert not (p / name).exists(), name
    assert decoded("audiovisual.mkv") == red + blue
    audio_bytes = subprocess.check_output(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / "audiovisual.mkv"), "-map", "0:a:0", "-c:a", "pcm_s16le", "-f", "s16le", "-"], timeout=30)
    assert audio_bytes == pcm

    run("video", """
check(VideoIO.transcode("generated.mkv", "resized.mkv", 32, 24, "ffv1", 0));
check(VideoIO.width("resized.mkv") == 32);
check(VideoIO.height("resized.mkv") == 24);
check(!VideoIO.transcode("generated.mkv", "resized.mkv", 32, 24, "ffv1", 0));
check(VideoIO.transcode("audiovisual.mkv", "preserved-audio.mkv", 32, 24, "ffv1", 0));
check(!VideoIO.transcode("generated.mkv", "invalid-size.mkv", 0, 24, "ffv1", 0));
check(!VideoIO.transcode("generated.mkv", "invalid-codec.mkv", 32, 24, "unknown", 0));
check(!VideoIO.transcode("missing.mkv", "missing-source.mkv", 32, 24, "ffv1", 0));
""", 8, p)
    assert decoded("resized.mkv") == bytes((255, 0, 0)) * (32 * 24) + bytes((0, 0, 255)) * (32 * 24)
    for name in ("invalid-size.mkv", "invalid-codec.mkv", "missing-source.mkv"):
        assert not (p / name).exists(), name
    for mode, ext, quality in (("h264", "mp4", 23), ("vp9", "webm", 32)):
        name = "transcoded." + ext
        run("video", f"""
if(VideoIO.encoderAvailable("{mode}")) {{
    check(VideoIO.transcode("generated.mkv", "{name}", 32, 24, "{mode}", {quality}));
    check(VideoIO.width("{name}") == 32);
    check(VideoIO.height("{name}") == 24);
}} else {{
    <<< "SKIP encoder {mode} unavailable" >>>;
    check(!VideoIO.transcode("generated.mkv", "{name}", 32, 24, "{mode}", {quality}));
    check(!VideoIO.encoderAvailable("{mode}"));
    check(!VideoIO.transcode("generated.mkv", "wrong.bin", 32, 24, "{mode}", {quality}));
}}
""", 3, p)
        if (p / name).exists():
            rgb = decoded(name)
            assert len(rgb) == 32 * 24 * 3 * 2
            assert rgb[0] > 200 and rgb[2] < 50
            assert rgb[32 * 24 * 3 + 2] > 200

    # Frame extraction: exact pixels, range selection and rollback on collision.
    (p / "collision000001.ppm").write_bytes(b"sentinel")
    run("video", """
check(VideoIO.extractSequence("generated.mkv", "extracted", 0, 10) == 2);
check(VideoIO.extractSequence("generated.mkv", "second", 1, 1) == 1);
check(VideoIO.extractSequence("generated.mkv", "beyond", 2, 1) == 0);
check(VideoIO.extractSequence("generated.mkv", "extracted", 0, 2) == -1);
check(VideoIO.extractSequence("generated.mkv", "collision", 0, 2) == -1);
check(VideoIO.extractSequence("missing.mkv", "missing-frame", 0, 1) == -1);
check(VideoIO.extractSequence("generated.mkv", "invalid-frame", -1, 1) == -1);
check(VideoIO.extractSequence("generated.mkv", "invalid-frame", 0, 0) == -1);
check(VideoIO.encodeSequence("extracted", "roundtrip.mkv", 2, 2));
""", 9, p)
    header = b"P6\n16 16\n255\n"
    assert (p / "extracted000000.ppm").read_bytes() == header + red
    assert (p / "extracted000001.ppm").read_bytes() == header + blue
    assert (p / "second000000.ppm").read_bytes() == header + blue
    assert not (p / "extracted000002.ppm").exists()
    assert not (p / "beyond000000.ppm").exists()
    assert not (p / "collision000000.ppm").exists()
    assert (p / "collision000001.ppm").read_bytes() == b"sentinel"
    assert not (p / "missing-frame000000.ppm").exists()
    assert not (p / "invalid-frame000000.ppm").exists()
    assert decoded("roundtrip.mkv") == red + blue

    # Preserve two independent audio tracks, their metadata and their decoded samples.
    pcm2 = b"\x00\x20\x00\xe0" * 4000
    with wave.open(str(p / "sound2.wav"), "wb") as wav:
        wav.setparams((1, 2, 8000, 0, "NONE", "not compressed"))
        wav.writeframes(pcm2)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / "generated.mkv"),
                    "-i", str(p / "sound.wav"), "-i", str(p / "sound2.wav"),
                    "-map", "0:v:0", "-map", "1:a:0", "-map", "2:a:0", "-c", "copy",
                    "-metadata:s:a:0", "language=ita", "-metadata:s:a:1", "language=eng",
                    str(p / "multi-audio.mkv")], check=True, timeout=30)
    run("video", """
check(VideoIO.width("preserved-audio.mkv") == 32);
check(VideoIO.height("preserved-audio.mkv") == 24);
check(VideoIO.transcode("multi-audio.mkv", "multi-preserved.mkv", 32, 24, "ffv1", 0));
check(!VideoIO.transcode("multi-audio.mkv", "multi-preserved.mkv", 32, 24, "ffv1", 0));
check(!VideoIO.transcode("multi-audio.mkv", "incompatible.webm", 32, 24, "vp9", 32));
""", 5, p)
    import json
    def audio_tracks(name):
        info = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "a",
                                        "-show_streams", "-of", "json", str(p / name)], timeout=30)
        return json.loads(info)["streams"]
    def audio_samples(name, index):
        return subprocess.check_output(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / name),
                                        "-map", f"0:a:{index}", "-c:a", "pcm_s16le",
                                        "-f", "s16le", "-"], timeout=30)
    assert len(audio_tracks("preserved-audio.mkv")) == 1
    assert audio_samples("preserved-audio.mkv", 0) == pcm
    tracks = audio_tracks("multi-preserved.mkv")
    assert len(tracks) == 2
    assert [x["tags"]["language"] for x in tracks] == ["ita", "eng"]
    assert audio_samples("multi-preserved.mkv", 0) == pcm
    assert audio_samples("multi-preserved.mkv", 1) == pcm2
    assert decoded("multi-preserved.mkv") == decoded("resized.mkv")
    assert not (p / "incompatible.webm").exists()

    # Audio extraction preserves the selected stream rather than mixing tracks.
    (p / "existing.wav").write_bytes(b"sentinel")
    run("video", """
check(VideoIO.audioTracks("multi-audio.mkv") == 2);
check(VideoIO.audioTracks("generated.mkv") == 0);
check(VideoIO.audioTracks("missing.mkv") == -1);
check(VideoIO.extractAudio("multi-audio.mkv", "italian.wav", 0));
check(VideoIO.extractAudio("multi-audio.mkv", "english.mka", 1));
check(!VideoIO.extractAudio("multi-audio.mkv", "existing.wav", 0));
check(!VideoIO.extractAudio("multi-audio.mkv", "invalid-track.wav", 2));
check(!VideoIO.extractAudio("multi-audio.mkv", "negative-track.wav", -1));
check(!VideoIO.extractAudio("generated.mkv", "silent.wav", 0));
check(!VideoIO.extractAudio("multi-audio.mkv", "wrong-codec.mp3", 0));
check(!VideoIO.extractAudio("missing.mkv", "missing-audio-output.wav", 0));
check(!VideoIO.extractAudio("multi-audio.mkv", "wrong-extension.bin", 0));
""", 12, p)
    assert audio_samples("italian.wav", 0) == pcm
    assert audio_samples("english.mka", 0) == pcm2
    assert len(audio_tracks("english.mka")) == 1
    assert audio_tracks("english.mka")[0]["tags"]["language"] == "eng"
    assert (p / "existing.wav").read_bytes() == b"sentinel"
    for name in ("invalid-track.wav", "negative-track.wav", "silent.wav", "wrong-codec.mp3",
                 "missing-audio-output.wav", "wrong-extension.bin"):
        assert not (p / name).exists(), name

    # AAC fixture exercises planar floating-point decoding, independent of PCM copy.
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / "generated.mkv"),
                    "-i", str(p / "sound.wav"), "-map", "0:v:0", "-map", "1:a:0",
                    "-c:v", "copy", "-c:a", "aac", str(p / "aac-video.mkv")], check=True, timeout=30)
    run("video", """
check(VideoIO.convertAudio("multi-audio.mkv", "decoded.wav", 0));
check(VideoIO.convertAudio("multi-audio.mkv", "decoded.flac", 1));
check(VideoIO.convertAudio("aac-video.mkv", "decoded-aac.wav", 0));
check(!VideoIO.convertAudio("multi-audio.mkv", "decoded.wav", 0));
check(!VideoIO.convertAudio("multi-audio.mkv", "bad-track.wav", 2));
check(!VideoIO.convertAudio("multi-audio.mkv", "bad-format.bin", 0));
check(!VideoIO.convertAudio("generated.mkv", "no-track.wav", 0));
check(!VideoIO.convertAudio("missing.mkv", "missing-source.wav", 0));
""", 8, p)
    assert audio_samples("decoded.wav", 0) == pcm
    assert audio_samples("decoded.flac", 0) == pcm2
    # Compare AAC decoded samples with independent FFmpeg decode, allowing PCM rounding.
    import struct
    ref = audio_samples("aac-video.mkv", 0)
    got = audio_samples("decoded-aac.wav", 0)
    assert len(ref) == len(got) and len(got) > 0
    assert max(abs(a[0] - b[0]) for a, b in zip(struct.iter_unpack("<h", ref), struct.iter_unpack("<h", got))) <= 2
    for name in ("bad-track.wav", "bad-format.bin", "no-track.wav", "missing-source.wav"):
        assert not (p / name).exists(), name

    # Simultaneous conversion: verify independent video/audio codecs, sample rate,
    # track count and approximate duration (codec priming/padding may differ).
    for mode, ext, quality, acodec in (("h264", "mp4", 23, "aac"),
                                       ("vp9", "webm", 32, "opus")):
        target = "av-converted." + ext
        # These audio encoders are required for this specific test environment.
        available = subprocess.check_output(["ffmpeg", "-hide_banner", "-encoders"], stderr=subprocess.STDOUT, timeout=30).decode()
        audio_encoder = "aac" if mode == "h264" else "libopus"
        if audio_encoder not in available:
            print("SKIP audio encoder", audio_encoder)
            continue
        run("video", f"""
if(VideoIO.encoderAvailable("{mode}")) {{
    check(VideoIO.transcodeAV("multi-audio.mkv", "{target}", 32, 24, "{mode}", {quality}, 64));
    check(VideoIO.width("{target}") == 32);
    check(VideoIO.height("{target}") == 24);
    check(!VideoIO.transcodeAV("multi-audio.mkv", "{target}", 32, 24, "{mode}", {quality}, 64));
}} else {{
    <<< "SKIP video encoder {mode}" >>>;
    check(!VideoIO.transcodeAV("multi-audio.mkv", "{target}", 32, 24, "{mode}", {quality}, 64));
    check(!VideoIO.encoderAvailable("{mode}"));
    check(!VideoIO.transcodeAV("multi-audio.mkv", "bad.bin", 32, 24, "{mode}", {quality}, 64));
    check(!VideoIO.transcodeAV("multi-audio.mkv", "{target}", 32, 24, "{mode}", {quality}, 0));
}}
""", 4, p)
        if (p / target).exists():
            tracks = audio_tracks(target)
            assert len(tracks) == 2
            assert all(t["codec_name"] == acodec and t["sample_rate"] == "48000" and t["channels"] == 1 for t in tracks)
            assert len(decoded(target)) == 32 * 24 * 3 * 2
            for i in range(2):
                assert abs(len(audio_samples(target, i)) / 96000 - 1) < 0.08
            # Compare stream start times where reported (encoder delay allowed).
            probe = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-show_streams", "-of", "json", str(p / target)], timeout=30))
            starts = [float(t["start_time"]) for t in probe["streams"] if "start_time" in t]
            assert len(starts) == 3 and max(starts) - min(starts) < 0.08
    run("video", """
check(!VideoIO.transcodeAV("multi-audio.mkv", "bad-rate.mp4", 32, 24, "h264", 23, 0));
check(!VideoIO.transcodeAV("multi-audio.mkv", "bad-mode.mkv", 32, 24, "ffv1", 0, 64));
check(!VideoIO.transcodeAV("missing.mkv", "missing-av.mp4", 32, 24, "h264", 23, 64));
""", 3, p)
    for name in ("bad-rate.mp4", "bad-mode.mkv", "missing-av.mp4"):
        assert not (p / name).exists(), name

    # Independent all-intra fixture: four half-second frames, with two PCM tracks.
    colors = (red, blue, red, blue)
    for i, pixels in enumerate(colors):
        (p / f"trimsrc{i:06d}.ppm").write_bytes(b"P6\n16 16\n255\n" + pixels)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-framerate", "2",
                    "-i", str(p / "trimsrc%06d.ppm"), "-c:v", "ffv1", "-g", "1",
                    str(p / "trim-source.mkv")], check=True, timeout=30)
    # PCM fixture is two seconds; both tracks share the same timeline.
    with wave.open(str(p / "trim-audio.wav"), "wb") as wav:
        wav.setparams((1, 2, 8000, 0, "NONE", "not compressed"))
        wav.writeframes(pcm + pcm2)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / "trim-source.mkv"),
                    "-i", str(p / "trim-audio.wav"), "-map", "0:v:0", "-map", "1:a:0",
                    "-c", "copy", str(p / "trim-av.mkv")], check=True, timeout=30)
    run("video", """
check(VideoIO.trim("trim-source.mkv", "trimmed.mkv", 0.5, 1.5));
check(VideoIO.trim("trim-source.mkv", "rounded.mkv", 0.1, 1.5));
check(VideoIO.trim("trim-av.mkv", "trimmed-av.mkv", 0.5, 1.5));
check(!VideoIO.trim("trim-source.mkv", "trimmed.mkv", 0.5, 1.5));
check(!VideoIO.trim("trim-source.mkv", "negative.mkv", -1.0, 1.0));
check(!VideoIO.trim("trim-source.mkv", "reversed.mkv", 1.5, 0.5));
check(!VideoIO.trim("trim-source.mkv", "beyond-end.mkv", 3.0, 4.0));
check(!VideoIO.trim("trim-source.mkv", "no-keyframe.mkv", 0.1, 0.4));
check(!VideoIO.trim("missing.mkv", "missing-trim.mkv", 0.0, 1.0));
check(!VideoIO.trim("trim-source.mkv", "invalid-trim.bin", 0.0, 1.0));
""", 10, p)
    assert decoded("trimmed.mkv") == blue + red
    assert decoded("rounded.mkv") == blue + red
    assert decoded("trimmed-av.mkv") == blue + red
    assert len(audio_tracks("trimmed-av.mkv")) == 1
    # Complete audio packets only: a little shorter than the requested interval.
    cut_pcm = audio_samples("trimmed-av.mkv", 0)
    assert 0 < len(cut_pcm) <= 16000
    assert len(cut_pcm) >= 10000
    for name in ("negative.mkv", "reversed.mkv", "beyond-end.mkv",
                 "no-keyframe.mkv", "missing-trim.mkv", "invalid-trim.bin"):
        assert not (p / name).exists(), name

    # Concatenate identical stream configurations, checking actual decoded content.
    run("video", """
check(VideoIO.concat("trim-source.mkv", "trim-source.mkv", "joined.mkv"));
check(VideoIO.concat("trim-av.mkv", "trim-av.mkv", "joined-av.mkv"));
check(!VideoIO.concat("trim-source.mkv", "trim-source.mkv", "joined.mkv"));
check(!VideoIO.concat("trim-source.mkv", "trim-av.mkv", "bad-streams.mkv"));
check(!VideoIO.concat("trim-source.mkv", "resized.mkv", "bad-size.mkv"));
check(!VideoIO.concat("missing.mkv", "trim-source.mkv", "bad-source.mkv"));
check(!VideoIO.concat("trim-source.mkv", "missing.mkv", "bad-second.mkv"));
check(!VideoIO.concat("trim-source.mkv", "trim-source.mkv", "bad-container.bin"));
""", 8, p)
    assert decoded("joined.mkv") == (red + blue + red + blue) * 2
    assert decoded("joined-av.mkv") == decoded("joined.mkv")
    assert len(audio_tracks("joined-av.mkv")) == 1
    assert audio_samples("joined-av.mkv", 0) == (pcm + pcm2) * 2
    for name in ("bad-streams.mkv", "bad-size.mkv", "bad-source.mkv",
                 "bad-second.mkv", "bad-container.bin"):
        assert not (p / name).exists(), name

    # Exact decoded-frame selection, including a non-keyframe in an inter-frame clip.
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-framerate", "2",
                    "-i", str(p / "trimsrc%06d.ppm"), "-c:v", "ffv1", "-g", "12",
                    str(p / "inter-source.mkv")], check=True, timeout=30)
    packets = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0",
                   "-show_packets", "-of", "json", str(p / "inter-source.mkv")], timeout=30))["packets"]
    assert len(packets) == 4 and "K" not in packets[1]["flags"]
    run("video", """
check(VideoIO.trimFrames("inter-source.mkv", "exact.mkv", 1, 2));
check(VideoIO.trimFrames("inter-source.mkv", "last-frame.mkv", 3, 1));
check(VideoIO.width("exact.mkv") == 16);
check(VideoIO.height("exact.mkv") == 16);
check(!VideoIO.trimFrames("inter-source.mkv", "exact.mkv", 0, 1));
check(!VideoIO.trimFrames("inter-source.mkv", "short-range.mkv", 3, 2));
check(!VideoIO.trimFrames("inter-source.mkv", "past-end.mkv", 4, 1));
check(!VideoIO.trimFrames("inter-source.mkv", "negative-index.mkv", -1, 1));
check(!VideoIO.trimFrames("inter-source.mkv", "zero-count.mkv", 0, 0));
check(!VideoIO.trimFrames("trim-av.mkv", "audio-rejected.mkv", 0, 1));
check(!VideoIO.trimFrames("inter-source.mkv", "wrong-trim.mp4", 0, 1));
check(!VideoIO.trimFrames("missing.mkv", "missing-exact.mkv", 0, 1));
""", 12, p)
    assert decoded("exact.mkv") == blue + red
    assert decoded("last-frame.mkv") == blue
    exact_packets = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0",
                   "-show_packets", "-of", "json", str(p / "exact.mkv")], timeout=30))["packets"]
    assert [float(x["pts_time"]) for x in exact_packets] == [0.0, 0.5]
    for name in ("short-range.mkv", "past-end.mkv", "negative-index.mkv", "zero-count.mkv",
                 "audio-rejected.mkv", "wrong-trim.mp4", "missing-exact.mkv"):
        assert not (p / name).exists(), name
    if "libx264" in subprocess.check_output(["ffmpeg", "-hide_banner", "-encoders"],
                                             stderr=subprocess.STDOUT, timeout=30).decode():
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-framerate", "2",
                        "-i", str(p / "trimsrc%06d.ppm"), "-c:v", "libx264", "-g", "12",
                        "-bf", "2", "-x264-params", "b-adapt=0:scenecut=0", "-pix_fmt", "yuv420p",
                        str(p / "reordered.mp4")], check=True, timeout=30)
        run("video", """
check(VideoIO.trimFrames("reordered.mp4", "reordered-cut.mkv", 1, 2));
""", 1, p)
        original = decoded("reordered.mp4")
        stride = 16 * 16 * 3
        result = decoded("reordered-cut.mkv")
        assert len(result) == 2 * stride
        assert max(abs(x-y) for x,y in zip(result, original[stride:3*stride])) <= 3

    # Exact audiovisual cut across PCM packet boundaries.
    run("video", """
check(VideoIO.trimAV("trim-av.mkv", "exact-av.mkv", 1, 2));
check(VideoIO.trimAV("multi-audio.mkv", "exact-multi.mkv", 0, 1));
check(VideoIO.trimAV("trim-av.mkv", "exact-tail.mkv", 3, 1));
check(VideoIO.trimAV("trim-source.mkv", "exact-silent.mkv", 1, 2));
check(!VideoIO.trimAV("trim-av.mkv", "exact-av.mkv", 0, 1));
check(!VideoIO.trimAV("trim-av.mkv", "bad-av-range.mkv", 3, 2));
check(!VideoIO.trimAV("trim-av.mkv", "bad-av-codec.mkv", 0, 100));
check(!VideoIO.trimAV("trim-av.mkv", "bad-av-count.mkv", 0, 0));
check(!VideoIO.trimAV("missing.mkv", "bad-av-source.mkv", 0, 1));
""", 9, p)
    assert decoded("exact-av.mkv") == blue + red
    assert audio_samples("exact-av.mkv", 0) == (pcm + pcm2)[8000:24000]
    assert decoded("exact-tail.mkv") == blue
    assert audio_samples("exact-tail.mkv", 0) == pcm2[8000:16000]
    assert decoded("exact-silent.mkv") == blue + red
    assert len(audio_tracks("exact-multi.mkv")) == 2
    assert audio_samples("exact-multi.mkv", 0) == pcm[:8000]
    assert audio_samples("exact-multi.mkv", 1) == pcm2[:8000]
    assert [x["tags"]["language"] for x in audio_tracks("exact-multi.mkv")] == ["ita", "eng"]
    for name in ("bad-av-range.mkv", "bad-av-codec.mkv", "bad-av-count.mkv", "bad-av-source.mkv"):
        assert not (p / name).exists(), name

    # Compressed audio: encode a two-second fixture with video and continuous
    # audio. Compare a middle interval to independently decoded S16 samples.
    for codec, encoder, rate in (("aac", "aac", 8000),
                                 ("mp3", "libmp3lame", 8000),
                                 ("opus", "libopus", 48000)):
        encoders = subprocess.check_output(["ffmpeg", "-hide_banner", "-encoders"],
                                           stderr=subprocess.STDOUT, timeout=30).decode()
        if encoder not in encoders:
            print("SKIP compressed trim encoder", encoder)
            continue
        source = "trim-" + codec + ".mkv"
        target = "cut-" + codec + ".mkv"
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / "trim-source.mkv"),
                        "-i", str(p / "trim-audio.wav"), "-map", "0:v:0", "-map", "1:a:0",
                        "-c:v", "copy", "-c:a", encoder, "-ar", str(rate), str(p / source)],
                       check=True, timeout=30)
        run("video", f"""
check(VideoIO.trimAV("{source}", "{target}", 1, 2));
check(!VideoIO.trimAV("{source}", "{target}", 1, 2));
""", 2, p)
        assert decoded(target) == blue + red
        track = audio_tracks(target)[0]
        assert track["codec_name"] == "pcm_s16le" and int(track["sample_rate"]) == rate
        def first_pts(selector):
            frames = json.loads(subprocess.check_output(["ffprobe", "-v", "error",
                "-select_streams", selector, "-show_frames", "-of", "json", str(p / source)],
                timeout=30))["frames"]
            return float(frames[0]["best_effort_timestamp_time"])
        import math
        start_sample = math.ceil((first_pts("v:0") + 0.5)*rate - 1e-7) - round(first_pts("a:0")*rate)
        reference = audio_samples(source, 0)
        actual = audio_samples(target, 0)
        assert start_sample >= 0 and len(actual) == rate * 2
        assert actual == reference[start_sample*2:(start_sample+rate)*2]

    # Different dimensions, codecs and frame rates; test both duplication and dropping.
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-framerate", "4",
                    "-i", str(p / "trimsrc%06d.ppm"), "-vf", "scale=32:24",
                    "-c:v", "mpeg4", "-pix_fmt", "yuv420p", str(p / "different.mp4")],
                   check=True, timeout=30)
    run("video", """
check(VideoIO.concatNormalized("trim-source.mkv", "different.mp4", "normalized.mkv", 16, 16, 4));
check(VideoIO.concatNormalized("trim-source.mkv", "different.mp4", "normalized-low.mkv", 16, 16, 2));
check(VideoIO.width("normalized.mkv") == 16);
check(VideoIO.height("normalized.mkv") == 16);
check(Math.fabs(VideoIO.fps("normalized.mkv") - 4.0) < 0.01);
check(!VideoIO.concatNormalized("trim-source.mkv", "different.mp4", "normalized.mkv", 16, 16, 4));
check(!VideoIO.concatNormalized("trim-source.mkv", "different.mp4", "bad-norm-size.mkv", 0, 16, 4));
check(!VideoIO.concatNormalized("trim-source.mkv", "different.mp4", "bad-norm-fps.mkv", 16, 16, 0));
check(!VideoIO.concatNormalized("trim-av.mkv", "different.mp4", "bad-norm-audio.mkv", 16, 16, 4));
check(!VideoIO.concatNormalized("missing.mkv", "different.mp4", "bad-norm-source.mkv", 16, 16, 4));
check(!VideoIO.concatNormalized("trim-source.mkv", "different.mp4", "bad-norm.mp4", 16, 16, 4));
""", 11, p)
    stride = 16 * 16 * 3
    high = decoded("normalized.mkv")
    low = decoded("normalized-low.mkv")
    assert len(high) == 12 * stride and len(low) == 6 * stride
    assert high[:8*stride] == red*2 + blue*2 + red*2 + blue*2
    assert low[:4*stride] == red + blue + red + blue
    assert max(abs(x-y) for x,y in zip(high[8*stride:], red+blue+red+blue)) <= 5
    assert max(abs(x-y) for x,y in zip(low[4*stride:], red+red)) <= 5
    for name, expected in (("normalized.mkv", 12), ("normalized-low.mkv", 6)):
        packets = json.loads(subprocess.check_output(["ffprobe", "-v", "error",
            "-select_streams", "v:0", "-show_packets", "-of", "json", str(p / name)],
            timeout=30))["packets"]
        rate = 4 if expected == 12 else 2
        assert [float(x["pts_time"]) for x in packets] == [i/rate for i in range(expected)]
    for name in ("bad-norm-size.mkv", "bad-norm-fps.mkv", "bad-norm-audio.mkv",
                 "bad-norm-source.mkv", "bad-norm.mp4"):
        assert not (p / name).exists(), name

    # Heterogeneous AV: normalize different rates and channel counts; preserve
    # the clip boundary and insert silence when the second clip has no audio.
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(p / "different.mp4"),
                    "-i", str(p / "trim-audio.wav"), "-map", "0:v:0", "-map", "1:a:0",
                    "-c:v", "copy", "-c:a", "pcm_s16le", "-ar", "16000", "-ac", "2",
                    "-t", "1", str(p / "different-av.mkv")], check=True, timeout=30)
    run("video", """
check(VideoIO.concatAV("trim-av.mkv", "different-av.mkv", "normalized-av.mkv", 16, 16, 4, 16000, 2));
check(VideoIO.concatAV("trim-av.mkv", "different.mp4", "normalized-silent.mkv", 16, 16, 4, 8000, 1));
check(VideoIO.concatAV("different.mp4", "trim-av.mkv", "normalized-leading.mkv", 16, 16, 4, 8000, 1));
check(!VideoIO.concatAV("trim-av.mkv", "different-av.mkv", "normalized-av.mkv", 16, 16, 4, 16000, 2));
check(!VideoIO.concatAV("multi-audio.mkv", "different.mp4", "bad-av-multi.mkv", 16, 16, 4, 16000, 2));
check(!VideoIO.concatAV("trim-av.mkv", "different.mp4", "bad-av-rate.mkv", 16, 16, 4, 0, 1));
check(!VideoIO.concatAV("trim-av.mkv", "different.mp4", "bad-av-channels.mkv", 16, 16, 4, 8000, 3));
""", 7, p)
    assert decoded("normalized-av.mkv") == high
    tracks = audio_tracks("normalized-av.mkv")
    assert len(tracks) == 1 and tracks[0]["codec_name"] == "pcm_s16le"
    assert tracks[0]["sample_rate"] == "16000" and tracks[0]["channels"] == 2
    audio = audio_samples("normalized-av.mkv", 0)
    assert len(audio) == 3 * 16000 * 4
    assert any(audio[:2*16000*4]) and any(audio[2*16000*4:])
    assert audio_samples("normalized-silent.mkv", 0) == pcm + pcm2 + bytes(16000)
    assert audio_samples("normalized-leading.mkv", 0) == bytes(16000) + pcm + pcm2
    for name in ("bad-av-multi.mkv", "bad-av-rate.mkv", "bad-av-channels.mkv"):
        assert not (p / name).exists(), name

    # Linear crossfade: 2 s + 2 s - 1 s = 3 s at 4 fps.
    run("video", """
check(VideoIO.crossfade("trim-av.mkv", "trim-av.mkv", "fade.mkv", 16, 16, 4, 8000, 1, 1.0));
check(VideoIO.crossfade("trim-av.mkv", "trim-source.mkv", "fade-silent.mkv", 16, 16, 4, 8000, 1, 1.0));
check(!VideoIO.crossfade("trim-av.mkv", "trim-av.mkv", "fade.mkv", 16, 16, 4, 8000, 1, 1.0));
check(!VideoIO.crossfade("trim-av.mkv", "trim-av.mkv", "fade-zero.mkv", 16, 16, 4, 8000, 1, 0.0));
check(!VideoIO.crossfade("trim-av.mkv", "trim-av.mkv", "fade-long.mkv", 16, 16, 4, 8000, 1, 3.0));
check(!VideoIO.crossfade("trim-av.mkv", "trim-av.mkv", "fade-grid.mkv", 16, 16, 3, 8000, 1, 1.0));
check(!VideoIO.crossfade("missing.mkv", "trim-av.mkv", "fade-missing.mkv", 16, 16, 4, 8000, 1, 1.0));
""", 7, p)
    # Constant matching frames in the overlap must remain bit-exact.
    expected = (red*2 + blue*2)*3
    assert decoded("fade.mkv") == expected
    assert decoded("fade-silent.mkv") == expected
    import struct
    def shorts(data):
        return struct.unpack("<" + "h"*(len(data)//2), data)
    x,y = shorts(pcm2),shorts(pcm)
    blended = [int((a*(7999-i)+b*i)/7999) for i,(a,b) in enumerate(zip(x,y))]
    faded = [int(a*(7999-i)/7999) for i,a in enumerate(x)]
    assert shorts(audio_samples("fade.mkv",0)) == shorts(pcm)+tuple(blended)+shorts(pcm2)
    assert shorts(audio_samples("fade-silent.mkv",0)) == shorts(pcm)+tuple(faded)+(0,)*8000
    # Different colors across the overlap exercise actual pixel blending.
    run("video", """
check(VideoIO.crossfade("trim-av.mkv", "generated.mkv", "fade-colors.mkv", 16, 16, 4, 8000, 1, 0.5));
""", 1, p)
    expected_colors = red*2+blue*2+red*2+blue+red+blue*2
    assert decoded("fade-colors.mkv") == expected_colors
    for name in ("fade-zero.mkv","fade-long.mkv","fade-grid.mkv","fade-missing.mkv"):
        assert not (p/name).exists(), name

    # Three-frame transition: A, intermediate, B.
    run("video", """
check(VideoIO.transition("trim-av.mkv", "trim-av.mkv", "wipe-x.mkv", 16, 16, 4, 8000, 1, 0.75, "wipeLeft", "linear"));
check(VideoIO.transition("trim-av.mkv", "trim-av.mkv", "wipe-y.mkv", 16, 16, 4, 8000, 1, 0.75, "wipeDown", "linear"));
check(VideoIO.transition("trim-av.mkv", "trim-av.mkv", "dip-black.mkv", 16, 16, 4, 8000, 1, 0.75, "black", "linear"));
check(VideoIO.transition("trim-av.mkv", "trim-av.mkv", "power.mkv", 16, 16, 4, 8000, 1, 1.0, "linear", "equalPower"));
check(VideoIO.transition("trim-av.mkv", "trim-av.mkv", "linear-mode.mkv", 16, 16, 4, 8000, 1, 1.0, "linear", "linear"));
check(!VideoIO.transition("trim-av.mkv", "trim-av.mkv", "bad-visual.mkv", 16, 16, 4, 8000, 1, 1.0, "unknown", "linear"));
check(!VideoIO.transition("trim-av.mkv", "trim-av.mkv", "bad-curve.mkv", 16, 16, 4, 8000, 1, 1.0, "linear", "unknown"));
check(!VideoIO.transition("trim-av.mkv", "trim-av.mkv", "power.mkv", 16, 16, 4, 8000, 1, 1.0, "linear", "equalPower"));
""", 8, p)
    # At overlap index 1, the old frame is blue and the new frame red.
    row_red = red[:16*3]
    row_blue = blue[:16*3]
    mid_x = (row_red[:8*3]+row_blue[8*3:])*16
    mid_y = red[:8*16*3]+blue[8*16*3:]
    for name, middle in (("wipe-x.mkv",mid_x),("wipe-y.mkv",mid_y),("dip-black.mkv",bytes(stride))):
        data=decoded(name)
        assert len(data)==13*stride
        assert data[6*stride:7*stride]==middle
        assert data[5*stride:6*stride]==red
        assert data[7*stride:8*stride]==blue
    assert decoded("linear-mode.mkv")==decoded("fade.mkv")
    assert audio_samples("linear-mode.mkv",0)==audio_samples("fade.mkv",0)
    import math
    def rounded(v):
        return math.floor(v+0.5) if v>=0 else math.ceil(v-0.5)
    expected_power=tuple(max(-32768,min(32767,rounded(a*math.cos(i/7999*math.pi/2)+b*math.sin(i/7999*math.pi/2)))) for i,(a,b) in enumerate(zip(x,y)))
    assert shorts(audio_samples("power.mkv",0))==shorts(pcm)+expected_power+shorts(pcm2)
    assert not (p/"bad-visual.mkv").exists()
    assert not (p/"bad-curve.mkv").exists()

    # Overlay begins at the first presentation frame and disappears at EOF.
    # Generate a short solid-blue layer independently of the base.
    subprocess.run(["ffmpeg","-nostdin","-v","error","-f","lavfi","-i",
                    "color=c=blue:s=16x16:r=2:d=1","-c:v","ffv1",
                    "-pix_fmt","bgr0",str(p/"overlay-blue.mkv")],check=True,timeout=30)
    layer_rgb=decoded("overlay-blue.mkv")[:stride]
    run("video", """
check(VideoIO.overlay("trim-av.mkv", "overlay-blue.mkv", "pip.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1));
check(VideoIO.overlay("trim-av.mkv", "overlay-blue.mkv", "pip-half.mkv", 16, 16, 4, 4, 4, 8, 8, 0.5, 8000, 1));
check(VideoIO.overlay("trim-av.mkv", "overlay-blue.mkv", "pip-zero.mkv", 16, 16, 4, 4, 4, 8, 8, 0.0, 8000, 1));
check(VideoIO.overlay("trim-source.mkv", "trim-av.mkv", "pip-silent.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1));
check(!VideoIO.overlay("trim-av.mkv", "overlay-blue.mkv", "pip.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1));
check(!VideoIO.overlay("trim-av.mkv", "overlay-blue.mkv", "pip-bounds.mkv", 16, 16, 4, 10, 4, 8, 8, 1.0, 8000, 1));
check(!VideoIO.overlay("trim-av.mkv", "overlay-blue.mkv", "pip-alpha.mkv", 16, 16, 4, 4, 4, 8, 8, 1.1, 8000, 1));
check(!VideoIO.overlay("trim-av.mkv", "missing.mkv", "pip-missing.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1));
check(!VideoIO.overlay("multi-audio.mkv", "overlay-blue.mkv", "pip-multi.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1));
""",9,p)
    original=red*2+blue*2+red*2+blue*2
    assert decoded("pip-zero.mkv")==original
    for name,alpha in (("pip.mkv",65535),("pip-half.mkv",32768)):
        expected=bytearray(original)
        for frame in range(4):
            for yy in range(4,12):
                for xx in range(4,12):
                    for ch in range(3):
                        j=frame*stride+(yy*16+xx)*3+ch
                        expected[j]=(expected[j]*(65535-alpha)+layer_rgb[ch]*alpha+32767)//65535
        assert decoded(name)==expected
        assert audio_samples(name,0)==pcm+pcm2
    assert audio_samples("pip-silent.mkv",0)==bytes(32000)
    for name in ("pip-bounds.mkv","pip-alpha.mkv","pip-missing.mkv","pip-multi.mkv"):
        assert not (p/name).exists(),name

    # Key out the blue layer (including small YUV-to-RGB rounding errors).
    run("video", """
check(VideoIO.composite("trim-av.mkv", "overlay-blue.mkv", "keyed.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1, 255, 0.02, 0.0, 1.0, 0.0));
check(VideoIO.composite("trim-av.mkv", "overlay-blue.mkv", "key-other.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1, 65280, 0.02, 0.0, 1.0, 0.0));
check(VideoIO.composite("trim-av.mkv", "trim-av.mkv", "mixed-audio.mkv", 16, 16, 4, 0, 0, 16, 16, 0.0, 8000, 1, -1, 0.0, 0.0, 0.25, 0.5));
check(VideoIO.composite("trim-source.mkv", "trim-av.mkv", "layer-audio.mkv", 16, 16, 4, 0, 0, 16, 16, 0.0, 8000, 1, -1, 0.0, 0.0, 0.0, 1.0));
check(VideoIO.composite("trim-av.mkv", "trim-av.mkv", "mixed-clipped.mkv", 16, 16, 4, 0, 0, 16, 16, 0.0, 8000, 1, -1, 0.0, 0.0, 4.0, 4.0));
check(!VideoIO.composite("trim-av.mkv", "overlay-blue.mkv", "bad-key.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1, 16777216, 0.02, 0.0, 1.0, 0.0));
check(!VideoIO.composite("trim-av.mkv", "overlay-blue.mkv", "bad-softness.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1, 255, 0.8, 0.5, 1.0, 0.0));
check(!VideoIO.composite("trim-av.mkv", "overlay-blue.mkv", "bad-gain.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1, 255, 0.02, 0.0, 1.0, 5.0));
check(!VideoIO.composite("trim-av.mkv", "overlay-blue.mkv", "keyed.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1, 255, 0.02, 0.0, 1.0, 0.0));
""",9,p)
    assert decoded("keyed.mkv")==original
    assert decoded("key-other.mkv")==decoded("pip.mkv")
    assert audio_samples("keyed.mkv",0)==pcm+pcm2
    assert decoded("mixed-audio.mkv")==original
    assert shorts(audio_samples("mixed-audio.mkv",0))==tuple(rounded(v*0.75) for v in shorts(pcm+pcm2))
    assert audio_samples("layer-audio.mkv",0)==pcm+pcm2
    assert shorts(audio_samples("mixed-clipped.mkv",0))==tuple(max(-32768,min(32767,v*8)) for v in shorts(pcm+pcm2))
    for name in ("bad-key.mkv","bad-softness.mkv","bad-gain.mkv"):
        assert not (p/name).exists(),name

    # Construct an exact RGBA PNG using the Python standard library.
    import zlib
    def png_chunk(kind,data):
        return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data)&0xffffffff)
    rgba_row=bytes((0,255,0,0))*4+bytes((0,255,0,128))*4+bytes((0,255,0,255))*8
    (p/"mark.png").write_bytes(b"\x89PNG\r\n\x1a\n"+
        png_chunk(b"IHDR",struct.pack(">IIBBBBB",16,16,8,6,0,0,0))+
        png_chunk(b"IDAT",zlib.compress((b"\0"+rgba_row)*16))+
        png_chunk(b"IEND",b""))
    run("video", """
check(VideoIO.watermark("trim-av.mkv", "mark.png", "marked.mkv", 16, 16, 4, 0, 0, 16, 16, 1.0, 8000, 1));
check(VideoIO.watermark("trim-av.mkv", "mark.png", "marked-half.mkv", 16, 16, 4, 0, 0, 16, 16, 0.5, 8000, 1));
check(VideoIO.watermark("trim-av.mkv", "mark.png", "marked-zero.mkv", 16, 16, 4, 0, 0, 16, 16, 0.0, 8000, 1));
check(VideoIO.watermark("trim-source.mkv", "mark.png", "marked-small.mkv", 16, 16, 4, 4, 4, 8, 8, 1.0, 8000, 1));
check(!VideoIO.watermark("trim-av.mkv", "mark.png", "marked.mkv", 16, 16, 4, 0, 0, 16, 16, 1.0, 8000, 1));
check(!VideoIO.watermark("trim-av.mkv", "missing.png", "mark-missing.mkv", 16, 16, 4, 0, 0, 16, 16, 1.0, 8000, 1));
check(!VideoIO.watermark("trim-av.mkv", "trim-source.mkv", "mark-video.mkv", 16, 16, 4, 0, 0, 16, 16, 1.0, 8000, 1));
check(!VideoIO.watermark("trim-av.mkv", "mark.png", "mark-bounds.mkv", 16, 16, 4, 4, 4, 16, 16, 1.0, 8000, 1));
check(!VideoIO.watermark("trim-av.mkv", "mark.png", "mark-alpha.mkv", 16, 16, 4, 0, 0, 16, 16, -0.1, 8000, 1));
""",9,p)
    for name,global_alpha in (("marked.mkv",65535),("marked-half.mkv",32768),("marked-zero.mkv",0)):
        expected=bytearray(original)
        for frame in range(8):
            for yy in range(16):
                for xx in range(16):
                    a=(global_alpha*(0 if xx<4 else 128 if xx<8 else 255)+127)//255
                    for ch in range(3):
                        j=frame*stride+(yy*16+xx)*3+ch
                        expected[j]=(expected[j]*(65535-a)+(255 if ch==1 else 0)*a+32767)//65535
        assert decoded(name)==expected,name
        assert audio_samples(name,0)==pcm+pcm2
    small=decoded("marked-small.mkv")
    assert len(small)==len(original)
    for frame in range(8):
        for yy in range(16):
            for xx in range(16):
                j=frame*stride+(yy*16+xx)*3
                if not (4<=yy<12 and 4<=xx<12):
                    assert small[j:j+3]==original[j:j+3]
    assert audio_samples("marked-small.mkv",0)==bytes(32000)
    for name in ("mark-missing.mkv","mark-video.mkv","mark-bounds.mkv","mark-alpha.mkv"):
        assert not (p/name).exists(),name

    # Ordered layers, with an image over a video and vice versa.
    (p/"layers.tsv").write_text("video\toverlay-blue.mkv\t0\t0\t16\t16\t1\nimage\tmark.png\t0\t0\t16\t16\t1\n",encoding="utf-8")
    (p/"reverse.tsv").write_text("image\tmark.png\t0\t0\t16\t16\t1\nvideo\toverlay-blue.mkv\t0\t0\t16\t16\t1\n",encoding="utf-8")
    (p/"one.tsv").write_text("image\tmark.png\t0\t0\t16\t16\t0.5\n",encoding="utf-8")
    (p/"empty.tsv").write_text("# no layers\n",encoding="utf-8")
    (p/"bad.tsv").write_text("image\tmark.png\t0\t0\t16\t16\t1\tjunk\n",encoding="utf-8")
    (p/"too-many.tsv").write_text("image\tmark.png\t0\t0\t16\t16\t1\n"*9,encoding="utf-8")
    (p/"missing-layer.tsv").write_text("image\tmissing.png\t0\t0\t16\t16\t1\n",encoding="utf-8")
    run("video", """
check(VideoIO.multilayer("trim-av.mkv", "layers.tsv", "layers.mkv", 16, 16, 4, 8000, 1));
check(VideoIO.multilayer("trim-av.mkv", "reverse.tsv", "reverse.mkv", 16, 16, 4, 8000, 1));
check(VideoIO.multilayer("trim-av.mkv", "one.tsv", "one.mkv", 16, 16, 4, 8000, 1));
check(!VideoIO.multilayer("trim-av.mkv", "layers.tsv", "layers.mkv", 16, 16, 4, 8000, 1));
check(!VideoIO.multilayer("trim-av.mkv", "empty.tsv", "empty.mkv", 16, 16, 4, 8000, 1));
check(!VideoIO.multilayer("trim-av.mkv", "bad.tsv", "bad-layers.mkv", 16, 16, 4, 8000, 1));
check(!VideoIO.multilayer("trim-av.mkv", "too-many.tsv", "too-many.mkv", 16, 16, 4, 8000, 1));
check(!VideoIO.multilayer("trim-av.mkv", "missing-layer.tsv", "missing-layer.mkv", 16, 16, 4, 8000, 1));
""",8,p)
    expected=bytearray(decoded("marked.mkv"))
    for frame in range(4):
        for yy in range(16):
            for xx in range(16):
                a=(0 if xx<4 else 128 if xx<8 else 255)*257
                for ch in range(3):
                    j=frame*stride+(yy*16+xx)*3+ch
                    expected[j]=(layer_rgb[ch]*(65535-a)+(255 if ch==1 else 0)*a+32767)//65535
    assert decoded("layers.mkv")==expected
    assert decoded("reverse.mkv")==layer_rgb*4+decoded("marked.mkv")[4*stride:]
    assert decoded("one.mkv")==decoded("marked-half.mkv")
    for name in ("layers.mkv","reverse.mkv","one.mkv"):
        assert audio_samples(name,0)==pcm+pcm2
    for name in ("empty.mkv","bad-layers.mkv","too-many.mkv","missing-layer.mkv"):
        assert not (p/name).exists(),name

    # Text uses system fonts, so test visibility and timing rather than font-specific pixels.
    run("video", """
check(VideoIO.title("trim-av.mkv", "title.mkv", "A", "Sans Bold", 12, 16777215, 0, 0, 0.5, 1.5));
check(VideoIO.title("trim-av.mkv", "title-color.mkv", "A", "Sans Bold", 12, 65280, 0, 0, 0.5, 1.5));
check(VideoIO.title("trim-av.mkv", "title-outside.mkv", "A", "Sans", 12, 16777215, 0, 0, 3.0, 4.0));
check(VideoIO.title("trim-source.mkv", "title-utf8.mkv", "Città", "Sans", 10, 16777215, 0, 0, 0.0, 2.0));
check(!VideoIO.title("trim-av.mkv", "title.mkv", "A", "Sans", 12, 16777215, 0, 0, 0.0, 1.0));
check(!VideoIO.title("trim-av.mkv", "title-empty.mkv", "", "Sans", 12, 16777215, 0, 0, 0.0, 1.0));
check(!VideoIO.title("trim-av.mkv", "title-time.mkv", "A", "Sans", 12, 16777215, 0, 0, 1.0, 1.0));
check(!VideoIO.title("trim-av.mkv", "title-position.mkv", "A", "Sans", 12, 16777215, 16, 0, 0.0, 1.0));
check(!VideoIO.title("trim-av.mkv", "title-size.mkv", "A", "Sans", 0, 16777215, 0, 0, 0.0, 1.0));
""",9,p)
    # title preserves the native 2 FPS fixture, unlike earlier 4 FPS overlays.
    title_original=red+blue+red+blue
    assert decoded("trim-av.mkv")==title_original
    for name in ("title.mkv","title-color.mkv"):
        data=decoded(name)
        assert len(data)==len(title_original), (name,len(data)//stride,4)
        for frame in range(4):
            lo,hi=frame*stride,(frame+1)*stride
            assert (data[lo:hi]!=title_original[lo:hi])==(1<=frame<3), (name,frame)
        assert audio_samples(name,0)==pcm+pcm2
    assert decoded("title.mkv")!=decoded("title-color.mkv")
    assert decoded("title-outside.mkv")==title_original
    utf8=decoded("title-utf8.mkv")
    assert len(utf8)==len(title_original)
    assert utf8!=title_original
    for name in ("title-empty.mkv","title-time.mkv","title-position.mkv","title-size.mkv"):
        assert not (p/name).exists(),name

    # Plain-text UTF-8 subtitle round trip; compare exact canonical bytes.
    srt="1\n00:00:00,125 --> 00:00:01,250\nHello\nWorld\n\n2\n00:00:01,000 --> 00:00:02,500\nCittà\n\n"
    vtt="WEBVTT\n\n00:00:00.125 --> 00:00:01.250\nHello\nWorld\n\n00:00:01.000 --> 00:00:02.500\nCittà\n\n"
    (p/"sub.srt").write_bytes(b"\xef\xbb\xbf"+srt.replace("\n","\r\n").encode("utf-8"))
    (p/"short.vtt").write_bytes(b"WEBVTT\n\n00:01.000 --> 00:02.000\nShort\n\n")
    (p/"invalid.srt").write_bytes(b"1\n00:00:02,000 --> 00:00:01,000\nBad\n")
    (p/"styled.vtt").write_bytes(b"WEBVTT\n\n00:01.000 --> 00:02.000 align:start\nBad\n")
    (p/"bad-utf8.srt").write_bytes(b"1\n00:00:01,000 --> 00:00:02,000\n\xff\n")
    run("subtitle", r"""
check(SubtitleIO.count("sub.srt")==2);
check(SubtitleIO.startTime("sub.srt",0)==0.125);
check(SubtitleIO.endTime("sub.srt",0)==1.25);
check(SubtitleIO.text("sub.srt",0)=="Hello\nWorld");
check(SubtitleIO.count("short.vtt")==1);
check(SubtitleIO.startTime("short.vtt",0)==1.0);
check(SubtitleIO.convert("sub.srt","sub.vtt"));
check(SubtitleIO.convert("sub.vtt","roundtrip.srt"));
check(SubtitleIO.writeCue("single.srt","New cue",250,1750));
check(SubtitleIO.writeCue("single.vtt","New cue",250,1750));
check(!SubtitleIO.convert("sub.srt","sub.vtt"));
check(!SubtitleIO.writeCue("single.srt","Replace",0,1000));
check(SubtitleIO.count("invalid.srt")==-1);
check(SubtitleIO.count("styled.vtt")==-1);
check(SubtitleIO.count("bad-utf8.srt")==-1);
check(SubtitleIO.count("missing.srt")==-1);
check(SubtitleIO.startTime("sub.srt",2)==-1.0);
check(SubtitleIO.text("sub.srt",-1)=="");
check(!SubtitleIO.writeCue("bad-cue.vtt","Bad",1000,500));
check(!SubtitleIO.convert("sub.srt","bad-cue.txt"));
""",20,p)
    assert (p/"sub.vtt").read_bytes()==vtt.encode("utf-8")
    assert (p/"roundtrip.srt").read_bytes()==srt.encode("utf-8")
    assert (p/"single.srt").read_bytes()==b"1\n00:00:00,250 --> 00:00:01,750\nNew cue\n\n"
    assert (p/"single.vtt").read_bytes()==b"WEBVTT\n\n00:00:00.250 --> 00:00:01.750\nNew cue\n\n"
    assert not (p/"bad-cue.vtt").exists()
    assert not (p/"bad-cue.txt").exists()

    # At native 2 FPS, only frames 1 and 2 have captions.
    captions="1\n00:00:00,500 --> 00:00:01,500\nA\n\n"
    overlap=captions+"2\n00:00:01,000 --> 00:00:01,500\nB\n\n"
    (p/"burn.srt").write_bytes(captions.encode("utf-8"))
    (p/"burn-overlap.srt").write_bytes(overlap.encode("utf-8"))
    (p/"burn.vtt").write_bytes(b"WEBVTT\n\n00:00:00.500 --> 00:00:01.500\nA\n\n")
    (p/"burn-outside.srt").write_bytes(b"1\n00:00:03,000 --> 00:00:04,000\nA\n\n")
    run("video", """
check(VideoIO.burnSubtitles("trim-av.mkv","burn.srt","burned.mkv","Sans Bold",6,16777215,1));
check(VideoIO.burnSubtitles("trim-av.mkv","burn.vtt","burned-vtt.mkv","Sans Bold",6,16777215,1));
check(VideoIO.burnSubtitles("trim-av.mkv","burn-overlap.srt","burned-overlap.mkv","Sans Bold",6,16777215,1));
check(VideoIO.burnSubtitles("trim-av.mkv","burn-outside.srt","burned-outside.mkv","Sans Bold",6,16777215,1));
check(!VideoIO.burnSubtitles("trim-av.mkv","burn.srt","burned.mkv","Sans Bold",6,16777215,1));
check(!VideoIO.burnSubtitles("trim-av.mkv","missing.srt","burn-missing.mkv","Sans Bold",6,16777215,1));
check(!VideoIO.burnSubtitles("trim-av.mkv","invalid.srt","burn-invalid.mkv","Sans Bold",6,16777215,1));
check(!VideoIO.burnSubtitles("trim-av.mkv","burn.srt","burn-margin.mkv","Sans Bold",6,16777215,16));
check(!VideoIO.burnSubtitles("trim-av.mkv","burn.srt","burn-size.mkv","Sans Bold",0,16777215,1));
""",9,p)
    burned=decoded("burned.mkv")
    stacked=decoded("burned-overlap.mkv")
    assert len(burned)==len(stacked)==len(title_original)
    for frame in range(4):
        lo,hi=frame*stride,(frame+1)*stride
        assert (burned[lo:hi]!=title_original[lo:hi])==(1<=frame<3)
        assert (stacked[lo:hi]!=burned[lo:hi])==(frame==2)
        # Last row lies within the reserved bottom margin.
        assert burned[hi-48:hi]==title_original[hi-48:hi]
    assert decoded("burned-vtt.mkv")==burned
    assert decoded("burned-outside.mkv")==title_original
    for name in ("burned.mkv","burned-vtt.mkv","burned-overlap.mkv","burned-outside.mkv"):
        assert audio_samples(name,0)==pcm+pcm2
    for name in ("burn-missing.mkv","burn-invalid.mkv","burn-margin.mkv","burn-size.mkv"):
        assert not (p/name).exists(),name

    # Shared scalar automation: mixed outgoing interpolation and strict input validation.
    (p/"curve.tsv").write_bytes(b"# seconds value outgoing\n0\t10\tlinear\n2\t30\tsmooth\n4\t50\tstep\n6\t70\tlinear\n")
    (p/"duplicate.tsv").write_bytes(b"0 1 linear\n0 2 step\n")
    (p/"bad-mode.tsv").write_bytes(b"0 1 unknown\n")
    (p/"bad-number.tsv").write_bytes(b"0 nan linear\n")
    (p/"descending.tsv").write_bytes(b"2 1 linear\n1 2 linear\n")
    (p/"single-key.tsv").write_bytes(b"1 -5 linear\r\n")
    run("keyframe", """
check(KeyframeIO.valid("curve.tsv"));
check(KeyframeIO.count("curve.tsv")==4);
check(KeyframeIO.valueAt("curve.tsv",-1.0)==10.0);
check(KeyframeIO.valueAt("curve.tsv",1.0)==20.0);
check(KeyframeIO.valueAt("curve.tsv",2.0)==30.0);
check(KeyframeIO.valueAt("curve.tsv",2.5)==33.125);
check(KeyframeIO.valueAt("curve.tsv",3.5)==46.875);
check(KeyframeIO.valueAt("curve.tsv",5.0)==50.0);
check(KeyframeIO.valueAt("curve.tsv",6.0)==70.0);
check(KeyframeIO.valueAt("curve.tsv",9.0)==70.0);
check(KeyframeIO.valueAt("single-key.tsv",10.0)==-5.0);
check(KeyframeIO.interpolate(0.0,100.0,0.25,"linear")==25.0);
check(KeyframeIO.interpolate(0.0,100.0,0.25,"smooth")==15.625);
check(KeyframeIO.interpolate(0.0,100.0,0.25,"easeIn")==6.25);
check(KeyframeIO.interpolate(0.0,100.0,0.25,"easeOut")==43.75);
check(KeyframeIO.interpolate(0.0,100.0,0.25,"step")==0.0);
check(KeyframeIO.interpolate(0.0,100.0,1.0,"step")==100.0);
check(KeyframeIO.interpolate(0.0,100.0,-1.0,"linear")==0.0);
check(KeyframeIO.interpolate(0.0,100.0,2.0,"linear")==100.0);
check(!KeyframeIO.valid("duplicate.tsv"));
check(!KeyframeIO.valid("bad-mode.tsv"));
check(!KeyframeIO.valid("bad-number.tsv"));
check(!KeyframeIO.valid("descending.tsv"));
check(KeyframeIO.count("missing-curve.tsv")==-1);
""",24,p)

    # A native 16x16 RGBA watermark has transparent, half-alpha and opaque stripes.
    # Create a separate asymmetric 2x1 opaque image to test exact nearest-neighbor rotation.
    (p/"anim.png").write_bytes(b"\x89PNG\r\n\x1a\n"+
        png_chunk(b"IHDR",struct.pack(">IIBBBBB",2,1,8,6,0,0,0))+
        png_chunk(b"IDAT",zlib.compress(b"\0\x00\xff\x00\xff\xff\xff\x00\xff"))+
        png_chunk(b"IEND",b""))
    static_curve="x 0 2 linear\ny 0 2 linear\nwidth 0 4 linear\nheight 0 2 linear\nrotation 0 0 linear\nopacity 0 1 linear\n"
    moving_curve=static_curve.replace("x 0 2 linear\n","x 0 2 linear\nx 1 6 linear\n").replace("opacity 0 1 linear\n","opacity 0 0 linear\nopacity 1 1 linear\n")
    rotate_curve=static_curve.replace("rotation 0 0 linear","rotation 0 90 linear")
    scale_curve=static_curve.replace("width 0 4 linear","width 0 4 linear\nwidth 1 8 linear")
    for name,curve in (("anim-static",static_curve),("anim-moving",moving_curve),
        ("anim-rotate",rotate_curve),("anim-scale",scale_curve),
        ("anim-invalid",static_curve.replace("opacity 0 1","opacity 0 2")),
        ("anim-incomplete",static_curve.replace("rotation 0 0 linear\n","")),
        ("anim-duplicate",static_curve+"x 0 4 linear\n"),
        ("anim-clipped",static_curve.replace("x 0 2","x 0 -2"))):
        (p/(name+".tsv")).write_text(curve,encoding="utf-8")
    run("video", """
check(VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-static.tsv","animated-static.mkv",16,16,4));
check(VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-moving.tsv","animated-moving.mkv",16,16,4));
check(VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-rotate.tsv","animated-rotate.mkv",16,16,4));
check(VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-scale.tsv","animated-scale.mkv",16,16,4));
check(VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-clipped.tsv","animated-clipped.mkv",16,16,4));
check(!VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-static.tsv","animated-static.mkv",16,16,4));
check(!VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-invalid.tsv","anim-bad.mkv",16,16,4));
check(!VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-incomplete.tsv","anim-bad.mkv",16,16,4));
check(!VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-duplicate.tsv","anim-bad.mkv",16,16,4));
check(!VideoIO.animateOverlay("trim-av.mkv","missing.png","anim-static.tsv","anim-bad.mkv",16,16,4));
check(!VideoIO.animateOverlay("trim-av.mkv","anim.png","anim-static.tsv","anim-bad.mkv",16,16,0));
""",11,p)
    def anim_pixel(data,frame,x,y):
        i=frame*stride+(y*16+x)*3
        return data[i:i+3]
    green=bytes((0,255,0))
    yellow=bytes((255,255,0))
    # Exact expected full-frame RGB for unrotated integer rectangles.
    for name in ("animated-static","animated-moving","animated-scale","animated-clipped","animated-rotate"):
        data=decoded(name+".mkv")
        assert len(data)==len(original),name
        assert audio_samples(name+".mkv",0)==pcm+pcm2,name
        for frame in range(8):
            for yy in range(16):
                for xx in range(16):
                    base=anim_pixel(original,frame,xx,yy)
                    x=2+min(frame,4) if name=="animated-moving" else -2 if name=="animated-clipped" else 2
                    width=4+min(frame,4) if name=="animated-scale" else 4
                    alpha=int(min(frame,4)*65535/4+0.5) if name=="animated-moving" else 65535
                    color=None
                    if name=="animated-rotate":
                        if 3<=xx<5 and 1<=yy<5:
                            color=green if yy<3 else yellow
                    elif x<=xx<x+width and 2<=yy<4:
                        color=green if (xx-x+0.5)<width/2 else yellow
                    expected=base if color is None else bytes((b*(65535-alpha)+c*alpha+32767)//65535 for b,c in zip(base,color))
                    assert anim_pixel(data,frame,xx,yy)==expected,(name,frame,xx,yy)
    assert not (p/"anim-bad.mkv").exists()

    # Independent RGBA fixture, including a partially transparent pixel.
    (p/"raster-anim.png").write_bytes(b"\x89PNG\r\n\x1a\n"+
        png_chunk(b"IHDR",struct.pack(">IIBBBBB",2,1,8,6,0,0,0))+
        png_chunk(b"IDAT",zlib.compress(b"\0\x64\x32\x00\xff\x14\x28\x3c\x80"))+
        png_chunk(b"IEND",b""))
    (p/"raster-curve.tsv").write_text("red 0 1 linear\nred 1 2 linear\nopacity 0 1 linear\nopacity 1 0.5 linear\nbrightness 0 0 linear\nbrightness 1 0.1 linear\n",encoding="utf-8")
    (p/"raster-invalid.tsv").write_text("opacity 0 2 linear\n",encoding="utf-8")
    (p/"raster-duplicate.tsv").write_text("red 0 1 linear\nred 0 2 linear\n",encoding="utf-8")
    (p/"raster-identity.tsv").write_text("red 0 1 linear\n",encoding="utf-8")
    (p/"collision000001.png").write_bytes(b"keep")
    run("raster", """
check(RasterIO.animate("raster-anim.png","raster-curve.tsv","raster-frame",3,2));
check(RasterIO.animate("raster-anim.png","raster-identity.tsv","raster-id",1,2));
check(!RasterIO.animate("raster-anim.png","raster-curve.tsv","raster-frame",3,2));
check(!RasterIO.animate("raster-anim.png","raster-curve.tsv","collision",3,2));
check(!RasterIO.animate("raster-anim.png","raster-invalid.tsv","raster-bad",3,2));
check(!RasterIO.animate("raster-anim.png","raster-duplicate.tsv","raster-bad",3,2));
check(!RasterIO.animate("missing.png","raster-curve.tsv","raster-bad",3,2));
check(!RasterIO.animate("raster-anim.png","raster-curve.tsv","raster-bad",0,2));
check(!RasterIO.animate("raster-anim.png","raster-curve.tsv","raster-bad",3,0));
""",9,p)
    def rgba_png(name):
        return subprocess.check_output(["ffmpeg","-v","error","-i",str(p/name),
            "-frames:v","1","-f","rawvideo","-pix_fmt","rgba","-"],timeout=30)
    source_rgba=bytes((100,50,0,255,20,40,60,128))
    assert rgba_png("raster-id000000.png")==source_rgba
    for i in range(3):
        t=i/2
        expected=bytearray()
        for j in (0,4):
            for c in range(3):
                v=source_rgba[j+c]*(1+t if c==0 else 1)+255*0.1*t
                expected.append(int(min(255,v)+0.5))
            expected.append(int(source_rgba[j+3]*(1-0.5*t)+0.5))
        assert rgba_png(f"raster-frame{i:06d}.png")==expected,i
    assert not (p/"collision000000.png").exists()
    assert (p/"collision000001.png").read_bytes()==b"keep"
    assert not list(p.glob("raster-bad*.png"))

    run("keyframe", """
KeyframeCurve a;
KeyframeCurve b;
check(a.count()==0);
check(a.add(0.0,10.0,"linear"));
check(a.add(2.0,30.0,"smooth"));
check(a.valueAt(1.0)==20.0);
check(b.count()==0);
check(!a.add(2.0,40.0,"linear"));
check(a.count()==2);
check(a.set(1,2.0,50.0,"linear"));
check(a.valueAt(1.0)==30.0);
check(!a.set(1,0.0,99.0,"linear"));
check(a.valueAt(1.0)==30.0);
check(b.load("curve.tsv"));
check(b.count()==4);
check(b.valueAt(2.5)==33.125);
check(!b.load("duplicate.tsv"));
check(b.count()==4);
check(b.valueAt(2.5)==33.125);
check(b.remove(1));
check(b.count()==3);
check(b.valueAt(2.0)==30.0);
check(!b.remove(99));
check(a.count()==2);
a.clear();
check(a.count()==0);
check(b.count()==3);
""",24,p)
    # Exercise a second resident curve and reuse it after clearing.
    (p/"resident.tsv").write_bytes(b"0 10 linear\n2 30 linear\n")
    run("keyframe", """
KeyframeCurve resident;
check(resident.load("resident.tsv"));
check(resident.valueAt(1.0)==20.0);
resident.clear();
check(resident.add(0.0,1.0,"step"));
check(resident.add(1.0,2.0,"linear"));
check(resident.valueAt(0.5)==1.0);
""",5,p)

    # Persistent images receive ordinary numerical parameters, independent of KeyframeIO.
    run("raster", """
RasterImage a;
RasterImage b;
check(!a.loaded());
check(a.width()==0 && a.height()==0);
check(!a.save("unloaded.png"));
check(a.load("raster-anim.png"));
check(a.loaded() && a.width()==2 && a.height()==1);
check(!b.loaded());
check(a.red()==1.0 && a.green()==1.0 && a.blue()==1.0);
check(a.opacity()==1.0 && a.brightness()==0.0);
check(a.red(2.0)==2.0);
check(a.green(0.5)==0.5);
check(a.blue(0.5)==0.5);
check(a.opacity(0.5)==0.5);
check(a.brightness(0.1)==0.1);
check(a.save("object-adjusted.png"));
check(!a.save("object-adjusted.png"));
check(!a.load("missing.png"));
check(a.loaded() && a.red()==2.0 && a.opacity()==0.5);
a.opacity(2.0);
check(a.opacity()==0.5);
a.reset();
check(a.red()==1.0 && a.green()==1.0 && a.blue()==1.0);
check(a.opacity()==1.0 && a.brightness()==0.0);
check(a.save("object-reset.png"));
check(b.load("raster-anim.png"));
0.5 => b.red;
check(b.red()==0.5 && a.red()==1.0);
check(b.save("object-second.png"));
check(b.load("raster-anim.png") && b.red()==1.0);
a.clear();
check(!a.loaded() && a.width()==0 && a.height()==0);
check(b.loaded());
check(!a.save("cleared.png"));
""",28,p)
    assert rgba_png("object-adjusted.png")==bytes((226,51,26,128,66,46,56,64))
    assert rgba_png("object-reset.png")==source_rgba
    assert rgba_png("object-second.png")==bytes((50,50,0,255,10,40,60,128))
    assert not (p/"unloaded.png").exists() and not (p/"cleared.png").exists()
    # Explicit composition test: no manifest, no native coupling between the classes.
    run("raster", """
@import "KeyframeIO";
RasterImage image;
KeyframeCurve gain;
check(image.load("raster-anim.png"));
check(gain.add(0.0,1.0,"linear"));
check(gain.add(2.0,2.0,"linear"));
gain.valueAt(1.0) => image.red;
check(image.red()==1.5);
check(image.save("object-curve.png"));
""",5,p)
    assert rgba_png("object-curve.png")==bytes((150,50,0,255,30,40,60,128))

    # VectorImage: independent geometry, opacity and persistent document.
    svg='<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><rect x="2" y="4" width="4" height="2" fill="#ff0000"/></svg>'
    (p/"vector-object.svg").write_text(svg,encoding="utf-8")
    run("vector", """
VectorImage a;
VectorImage b;
check(!a.loaded());
check(!a.render("vector-empty.png",16,16));
check(a.load("vector-object.svg"));
check(a.loaded() && !b.loaded());
check(a.x()==0.0 && a.y()==0.0 && a.scaleX()==1.0 && a.scaleY()==1.0);
check(a.rotation()==0.0 && a.opacity()==1.0);
check(a.render("vector-original.png",16,16));
check(!a.render("vector-original.png",16,16));
4.0 => a.x;
2.0 => a.y;
check(a.x()==4.0 && a.y()==2.0);
check(a.render("vector-moved.png",16,16));
check(!a.load("missing.svg"));
check(a.loaded() && a.x()==4.0);
check(!a.setSvg("not svg"));
check(a.x()==4.0);
a.reset();
check(a.x()==0.0 && a.y()==0.0);
2.0 => a.scaleX;
2.0 => a.scaleY;
check(a.render("vector-scaled.png",16,16));
a.reset();
90.0 => a.rotation;
check(a.render("vector-rotated.png",16,16));
a.reset();
0.5 => a.opacity;
check(a.render("vector-alpha.png",16,16));
a.opacity(2.0);
check(a.opacity()==0.5);
check(!a.render("vector-invalid-size.png",0,16));
check(b.setSvg("<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16'><rect width='16' height='16' fill='blue'/></svg>"));
check(b.loaded() && b.opacity()==1.0 && a.opacity()==0.5);
check(b.render("vector-blue.png",16,16));
a.clear();
check(!a.loaded() && b.loaded());
check(!a.render("vector-cleared.png",16,16));
""",25,p)
    def vector_rect(x0,y0,x1,y1,alpha=255,color=(255,0,0)):
        return bytes(c for y in range(16) for x in range(16)
                     for c in ((*color,alpha) if x0<=x<x1 and y0<=y<y1 else (0,0,0,0)))
    assert rgba_png("vector-original.png")==vector_rect(2,4,6,6)
    assert rgba_png("vector-moved.png")==vector_rect(6,6,10,8)
    assert rgba_png("vector-scaled.png")==vector_rect(0,0,4,4)
    assert rgba_png("vector-rotated.png")==vector_rect(10,2,12,6)
    assert rgba_png("vector-alpha.png")==vector_rect(2,4,6,6,128)
    assert rgba_png("vector-blue.png")==vector_rect(0,0,16,16,color=(0,0,255))
    for name in ("vector-empty.png","vector-invalid-size.png","vector-cleared.png"):
        assert not (p/name).exists()
    run("vector", """
@import "KeyframeIO";
VectorImage image;
KeyframeCurve move;
check(image.load("vector-object.svg"));
check(move.add(0.0,0.0,"linear"));
check(move.add(2.0,8.0,"linear"));
move.valueAt(1.0) => image.x;
check(image.x()==4.0);
check(image.render("vector-curve.png",16,16));
""",5,p)
    assert rgba_png("vector-curve.png")==vector_rect(6,4,10,6)

    # Export transformed scene and independently inspect OBJ world-space vertices.
    run("model", """
Model3D a;
Model3D b;
check(!a.loaded());
check(a.meshes()==-1 && a.vertices()==-1);
check(!a.save("model-empty/out.obj"));
check(a.load("triangle.obj"));
check(a.loaded() && !b.loaded());
check(a.meshes()==1 && a.vertices()==3);
check(a.x()==0.0 && a.y()==0.0 && a.z()==0.0);
check(a.rotationX()==0.0 && a.rotationY()==0.0 && a.rotationZ()==0.0);
check(a.scaleX()==1.0 && a.scaleY()==1.0 && a.scaleZ()==1.0);
check(a.save("model-original/out.obj"));
check(!a.save("model-original/out.obj"));
2.0 => a.x;
3.0 => a.y;
4.0 => a.z;
check(a.x()==2.0 && a.y()==3.0 && a.z()==4.0);
check(a.save("model-translated/out.obj"));
check(!a.load("missing.obj"));
check(a.loaded() && a.x()==2.0);
a.reset();
2.0 => a.scaleX;
3.0 => a.scaleY;
4.0 => a.scaleZ;
check(a.save("model-scaled/out.obj"));
a.scaleX(0.0);
check(a.scaleX()==2.0);
a.reset();
90.0 => a.rotationZ;
check(a.save("model-rotated/out.obj"));
a.reset();
90.0 => a.rotationX;
check(a.save("model-rotated-x/out.obj"));
a.reset();
90.0 => a.rotationY;
check(a.save("model-rotated-y/out.obj"));
check(b.load("triangle.obj"));
check(b.rotationY()==0.0 && a.rotationY()==90.0);
check(b.save("model-independent/out.obj"));
a.clear();
check(!a.loaded() && b.loaded());
check(!a.save("model-cleared/out.obj"));
""",25,p)
    def obj_vertices(path):
        return sorted(tuple(round(float(v),5)+0.0 for v in line.split()[1:4])
                      for line in (p/path).read_text(encoding="utf-8").splitlines()
                      if line.startswith("v "))
    def check_model(directory,expected):
        assert obj_vertices(directory+"/out.obj")==sorted(expected),directory
    triangle=[(0,0,0),(1,0,0),(0,1,0)]
    check_model("model-original",triangle)
    check_model("model-translated",[(2,3,4),(3,3,4),(2,4,4)])
    check_model("model-scaled",[(0,0,0),(2,0,0),(0,3,0)])
    check_model("model-rotated",[(0,0,0),(0,1,0),(-1,0,0)])
    check_model("model-rotated-x",[(0,0,0),(1,0,0),(0,0,1)])
    check_model("model-rotated-y",[(0,0,0),(0,0,-1),(0,1,0)])
    check_model("model-independent",triangle)
    assert not (p/"model-empty").exists() and not (p/"model-cleared").exists()
    run("model", """
@import "KeyframeIO";
Model3D model;
KeyframeCurve motion;
check(model.load("triangle.obj"));
check(motion.add(0.0,0.0,"linear"));
check(motion.add(2.0,6.0,"linear"));
motion.valueAt(1.0) => model.z;
check(model.z()==3.0);
check(model.save("model-curve/out.obj"));
""",5,p)
    check_model("model-curve",[(0,0,3),(1,0,3),(0,1,3)])

    import wave
    with wave.open(str(p/"buffer-input.wav"),"wb") as wav:
        wav.setnchannels(2)
        wav.setsampwidth(2)
        wav.setframerate(8000)
        wav.writeframes(struct.pack("<8h",8192,-8192,16384,-16384,4096,8192,0,0))
    run("audio", """
AudioBuffer a;
AudioBuffer b;
check(!a.loaded());
check(a.frames()==0 && a.channels()==0 && a.sampleRate()==0);
check(!a.save("buffer-empty.wav"));
check(a.load("buffer-input.wav"));
check(a.loaded() && !b.loaded());
check(a.frames()==4 && a.channels()==2 && a.sampleRate()==8000);
check(a.seconds()==0.0005);
check(a.sampleAt(0,0)==0.25 && a.sampleAt(0,1)==-0.25);
check(a.gain()==1.0 && a.balance()==0.0);
2.0 => a.gain;
0.5 => a.balance;
check(a.valueAt(0,0)==0.25 && a.valueAt(0,1)==-0.5);
check(a.sampleAt(0,0)==0.25);
check(a.save("buffer-adjusted.wav"));
check(!a.save("buffer-adjusted.wav"));
check(!a.load("missing.wav"));
check(a.loaded() && a.gain()==2.0);
a.gain(-1.0);
a.balance(2.0);
check(a.gain()==2.0 && a.balance()==0.5);
a.reset();
check(a.gain()==1.0 && a.balance()==0.0);
check(a.save("buffer-reset.wav"));
check(a.setSample(0,0,0.75));
check(a.sampleAt(0,0)==0.75);
check(!a.setSample(4,0,0.5));
check(!a.setSample(0,2,0.5));
check(!a.setSample(0,0,2.0));
2.0 => a.gain;
check(a.valueAt(0,0)==1.0);
check(b.load("buffer-input.wav"));
check(b.sampleAt(0,0)==0.25 && b.gain()==1.0);
a.clear();
check(!a.loaded() && a.frames()==0 && b.loaded());
check(!a.save("buffer-cleared.wav"));
""",28,p)
    def buffer_pcm(name):
        data=subprocess.check_output(["ffmpeg","-v","error","-i",str(p/name),
            "-f","s32le","-acodec","pcm_s32le","-"],timeout=30)
        return struct.unpack("<"+"i"*(len(data)//4),data)
    # PCM24 rounding permits one output least significant bit (256 in s32).
    def check_buffer(name,expected):
        actual=buffer_pcm(name)
        assert len(actual)==len(expected),name
        assert all(abs(a-b*65536)<=256 for a,b in zip(actual,expected)),(name,actual)
    check_buffer("buffer-adjusted.wav",[8192,-16384,16384,-32768,4096,16384,0,0])
    check_buffer("buffer-reset.wav",[8192,-8192,16384,-16384,4096,8192,0,0])
    assert not (p/"buffer-empty.wav").exists() and not (p/"buffer-cleared.wav").exists()
    run("audio", """
@import "KeyframeIO";
AudioBuffer audio;
KeyframeCurve volume;
check(audio.load("buffer-input.wav"));
check(volume.add(0.0,0.0,"linear"));
check(volume.add(2.0,2.0,"linear"));
volume.valueAt(0.5) => audio.gain;
check(audio.gain()==0.5);
check(audio.save("buffer-curve.wav"));
""",5,p)
    check_buffer("buffer-curve.wav",[4096,-4096,8192,-8192,2048,4096,0,0])

    # Independent SMF fixture: tempo, note-on, note-off, controller, end-of-track.
    midi_track=bytes.fromhex("00 ff 51 03 07 a1 20 00 90 3c 64 83 60 80 3c 20 00 b0 07 50 00 ff 2f 00")
    (p/"sequence-input.mid").write_bytes(b"MThd"+struct.pack(">IHHH",6,0,1,480)+
        b"MTrk"+struct.pack(">I",len(midi_track))+midi_track)
    run("midi", """
MidiSequence a;
MidiSequence b;
check(!a.loaded());
check(a.tracks()==-1 && a.ticksPerQuarter()==-1);
check(!a.save("sequence-empty.mid"));
check(a.load("sequence-input.mid"));
check(a.loaded() && !b.loaded());
check(a.tracks()==1 && a.events(0)==5);
check(a.ticksPerQuarter()==480);
check(a.tickAt(0,1)==0 && a.tickAt(0,2)==480);
check(a.sizeAt(0,1)==3);
check(a.byteAt(0,1,0)==144 && a.byteAt(0,1,1)==60 && a.byteAt(0,1,2)==100);
check(a.byteAt(0,99,0)==-1 && a.byteAt(0,1,3)==-1);
check(a.transpose()==0 && a.velocityGain()==1.0);
12 => a.transpose;
0.5 => a.velocityGain;
check(a.transpose()==12 && a.velocityGain()==0.5);
check(a.save("sequence-adjusted.mid"));
check(!a.save("sequence-adjusted.mid"));
check(a.byteAt(0,1,1)==60 && a.byteAt(0,1,2)==100);
check(!a.load("missing.mid"));
check(a.loaded() && a.transpose()==12);
a.transpose(200);
a.velocityGain(0.0);
check(a.transpose()==12 && a.velocityGain()==0.5);
127 => a.transpose;
check(!a.save("sequence-overflow.mid"));
a.reset();
check(a.transpose()==0 && a.velocityGain()==1.0);
check(a.setVelocity(0,1,80));
check(a.byteAt(0,1,2)==80);
check(!a.setVelocity(0,2,80));
check(!a.setVelocity(0,1,0));
check(a.save("sequence-edited.mid"));
check(b.load("sequence-input.mid"));
check(b.byteAt(0,1,2)==100 && a.byteAt(0,1,2)==80);
a.clear();
check(!a.loaded() && b.loaded());
check(!a.save("sequence-cleared.mid"));
""",30,p)
    # Parse the actual exported SMF independently (including running status).
    def smf_events(path):
        data=(p/path).read_bytes()
        assert data[:4]==b"MThd" and struct.unpack_from(">H",data,12)[0]==480
        pos=8+struct.unpack_from(">I",data,4)[0]
        assert data[pos:pos+4]==b"MTrk"
        end=pos+8+struct.unpack_from(">I",data,pos+4)[0]
        pos+=8
        tick=0
        running=None
        events=[]
        def vlq():
            nonlocal pos
            v=0
            for _ in range(4):
                b=data[pos]
                pos+=1
                v=(v<<7)|(b&127)
                if b<128:
                    return v
            raise AssertionError("invalid VLQ")
        while pos<end:
            tick+=vlq()
            status=data[pos]
            if status>=128:
                pos+=1
                running=status if status<240 else None
            else:
                status=running
            assert status is not None
            if status==255:
                kind=data[pos]
                pos+=1
                size=vlq()
                msg=(status,kind,*data[pos:pos+size])
            else:
                size=1 if status&240 in (192,208) else 2
                msg=(status,*data[pos:pos+size])
            pos+=size
            events.append((tick,msg))
        assert pos==end
        return events
    baseline=smf_events("sequence-input.mid")
    expected=list(baseline)
    expected[1]=(0,(144,72,50))
    expected[2]=(480,(128,72,32))
    assert smf_events("sequence-adjusted.mid")==expected
    expected=list(baseline)
    expected[1]=(0,(144,60,80))
    assert smf_events("sequence-edited.mid")==expected
    assert not any((p/name).exists() for name in ("sequence-empty.mid","sequence-overflow.mid","sequence-cleared.mid"))
    run("midi", """
@import "KeyframeIO";
MidiSequence sequence;
KeyframeCurve pitch;
check(sequence.load("sequence-input.mid"));
check(pitch.add(0.0,0.0,"linear"));
check(pitch.add(2.0,12.0,"linear"));
(pitch.valueAt(1.0) $ int) => sequence.transpose;
check(sequence.transpose()==6);
check(sequence.save("sequence-curve.mid"));
""",5,p)
    expected=list(baseline)
    expected[1]=(0,(144,66,100))
    expected[2]=(480,(128,66,32))
    assert smf_events("sequence-curve.mid")==expected

    # Persistent sequential decoder: two independent readers, original and processed frames.
    run("video", """
VideoClip a;
VideoClip b;
check(!a.loaded());
check(a.frameIndex()==-1 && a.timeSeconds()==-1.0);
check(a.next()==-1);
check(!a.saveFrame("clip-empty.ppm"));
check(a.load("generated.mkv"));
check(a.loaded() && !b.loaded());
check(a.width()==16 && a.height()==16);
check(a.frameIndex()==0 && a.timeSeconds()==0.0 && !a.eof());
check(a.red()==1.0 && a.green()==1.0 && a.blue()==1.0 && a.brightness()==0.0);
check(a.saveFrame("clip-object-first.ppm"));
check(!a.saveFrame("clip-object-first.ppm"));
check(a.saveFrame("clip-object-scaled.ppm",8,8));
check(!a.saveFrame("clip-invalid-size.ppm",0,8));
0.5 => a.red;
0.1 => a.brightness;
check(a.saveFrame("clip-object-adjusted.ppm"));
a.red(-1.0);
check(a.red()==0.5 && a.brightness()==0.1);
check(!a.load("missing.mkv"));
check(a.loaded() && a.frameIndex()==0 && a.red()==0.5);
check(a.next()==1);
check(a.frameIndex()==1 && a.timeSeconds()==0.5 && a.eof());
a.reset();
check(a.red()==1.0 && a.brightness()==0.0);
check(a.saveFrame("clip-object-last.ppm"));
check(a.next()==0);
check(a.frameIndex()==1 && a.loaded());
check(b.load("generated.mkv"));
check(b.frameIndex()==0 && a.frameIndex()==1);
check(b.saveFrame("clip-object-independent.ppm"));
check(a.load("generated.mkv"));
check(a.frameIndex()==0 && !a.eof());
a.clear();
check(!a.loaded() && b.loaded());
check(!a.saveFrame("clip-cleared.ppm"));
""",30,p)
    def clip_ppm(name,w=16,h=16):
        header=f"P6\n{w} {h}\n255\n".encode()
        data=(p/name).read_bytes()
        assert data.startswith(header),name
        return data[len(header):]
    assert clip_ppm("clip-object-first.ppm")==red
    assert clip_ppm("clip-object-scaled.ppm",8,8)==bytes((255,0,0))*64
    assert clip_ppm("clip-object-adjusted.ppm")==bytes((153,26,26))*256
    assert clip_ppm("clip-object-last.ppm")==blue
    assert clip_ppm("clip-object-independent.ppm")==red
    assert not any((p/name).exists() for name in ("clip-empty.ppm","clip-invalid-size.ppm","clip-cleared.ppm"))
    run("video", """
@import "KeyframeIO";
VideoClip clip;
KeyframeCurve gain;
check(clip.load("generated.mkv"));
check(gain.add(0.0,1.0,"linear"));
check(gain.add(1.0,0.0,"linear"));
check(clip.next()==1);
gain.valueAt(clip.timeSeconds()) => clip.blue;
check(clip.blue()==0.5);
check(clip.saveFrame("clip-object-curve.ppm"));
""",6,p)
    assert clip_ppm("clip-object-curve.ppm")==bytes((0,0,128))*256

    (p/"track-input.srt").write_text("1\n00:00:01,000 --> 00:00:02,000\nFirst\n\n2\n00:00:01,500 --> 00:00:03,000\nSecond\n\n",encoding="utf-8")
    run("subtitle", """
SubtitleTrack a;
SubtitleTrack b;
check(a.count()==0);
check(!a.save("track-empty.srt"));
check(a.load("track-input.srt"));
check(a.count()==2 && b.count()==0);
check(a.startTime(0)==1.0 && a.endTime(0)==2.0);
check(a.text(0)=="First");
check(a.startTime(99)==-1.0 && a.text(99)=="");
check(a.textAt(0.5)=="");
check(a.textAt(1.0)=="First");
check(a.textAt(1.75)=="First\\nSecond");
check(a.textAt(2.0)=="Second");
check(a.textAt(3.0)=="");
check(a.offset()==0.0 && a.timeScale()==1.0);
0.5 => a.offset;
2.0 => a.timeScale;
check(a.offset()==0.5 && a.timeScale()==2.0);
check(a.textAt(2.5)=="First");
check(a.textAt(4.0)=="First\\nSecond");
check(a.save("track-shifted.vtt"));
check(!a.save("track-shifted.vtt"));
check(a.startTime(0)==1.0);
check(!a.load("missing.srt"));
check(a.count()==2 && a.offset()==0.5);
a.timeScale(0.0);
check(a.timeScale()==2.0);
-100.0 => a.offset;
check(!a.save("track-negative.srt"));
a.reset();
check(a.offset()==0.0 && a.timeScale()==1.0);
check(a.set(0,1000,2000,"Edited"));
check(a.add(3000,4000,"Third"));
check(a.count()==3 && a.text(2)=="Third");
check(!a.add(2000,3000,"Out of order"));
check(!a.set(0,2000,3000,"Out of order"));
check(!a.add(4000,5000,"<markup>"));
check(!a.add(5000,4000,"Invalid"));
check(a.remove(1));
check(a.count()==2 && a.text(1)=="Third");
check(!a.remove(99));
check(a.save("track-edited.srt"));
check(b.load("track-input.srt"));
check(b.text(0)=="First" && a.text(0)=="Edited");
a.clear();
check(a.count()==0 && b.count()==2);
""",38,p)
    assert (p/"track-shifted.vtt").read_bytes()==b"WEBVTT\n\n00:00:02.500 --> 00:00:04.500\nFirst\n\n00:00:03.500 --> 00:00:06.500\nSecond\n\n"
    assert (p/"track-edited.srt").read_bytes()==b"1\n00:00:01,000 --> 00:00:02,000\nEdited\n\n2\n00:00:03,000 --> 00:00:04,000\nThird\n\n"
    assert not (p/"track-empty.srt").exists() and not (p/"track-negative.srt").exists()
    run("subtitle", """
@import "KeyframeIO";
SubtitleTrack captions;
KeyframeCurve delay;
check(captions.load("track-input.srt"));
check(delay.add(0.0,0.0,"linear"));
check(delay.add(2.0,2.0,"linear"));
delay.valueAt(1.0) => captions.offset;
check(captions.offset()==1.0);
check(captions.textAt(2.0)=="First");
check(captions.save("track-curve.srt"));
""",6,p)
    assert (p/"track-curve.srt").read_bytes()==b"1\n00:00:02,000 --> 00:00:03,000\nFirst\n\n2\n00:00:02,500 --> 00:00:04,000\nSecond\n\n"

    run("raster", """
RasterImage image;
int pixels[8];
check(image.create(2,1));
check(image.width()==2 && image.height()==1);
check(image.pixelAt(0,0,3)==0);
check(image.setPixel(0,0,200,100,50,255));
check(image.pixelAt(0,0,0)==200);
check(!image.setPixel(2,0,1,2,3,4));
check(!image.setPixel(0,0,256,0,0,255));
0.5 => image.red;
check(image.exportPixels(pixels));
check(pixels[0]==100 && pixels[1]==100 && pixels[2]==50 && pixels[3]==255);
check(image.pixelAt(0,0,0)==200);
RasterImage copy;
check(copy.importPixels(2,1,pixels));
check(copy.red()==1.0 && copy.pixelAt(0,0,0)==100);
-1 => pixels[0];
check(!copy.importPixels(2,1,pixels));
check(copy.pixelAt(0,0,0)==100);
check(!copy.create(0,1));
check(copy.save("memory-raster.png"));
""",16,p)
    assert decoded("memory-raster.png")==bytes((100,100,50,0,0,0))
    run("audio", """
AudioBuffer audio;
float samples[4];
check(audio.create(2,8000,2));
check(audio.frames()==2 && audio.channels()==2);
check(audio.sampleAt(0,0)==0.0);
check(audio.setSample(0,0,0.25));
check(audio.setSample(0,1,-0.5));
2.0 => audio.gain;
check(audio.exportSamples(samples));
check(samples[0]==0.5 && samples[1]==-1.0);
AudioBuffer copy;
check(copy.importSamples(8000,2,samples));
check(copy.gain()==1.0 && copy.sampleAt(0,0)==0.5);
2.0 => samples[0];
check(!copy.importSamples(8000,2,samples));
check(copy.sampleAt(0,0)==0.5);
check(!copy.create(2,0,2));
check(copy.save("memory-audio.wav"));
""",13,p)
    check_buffer("memory-audio.wav",[16384,-32768,0,0])
    run("video", """
@import "RasterIO";
VideoClip clip;
RasterImage image;
int pixels[1024];
check(clip.load("generated.mkv"));
check(clip.exportPixels(pixels));
check(pixels[0]==255 && pixels[1]==0 && pixels[2]==0 && pixels[3]==255);
check(image.importPixels(16,16,pixels));
check(image.setPixel(0,0,0,255,0,255));
check(image.save("memory-video-frame.png"));
check(clip.next()==1);
0.5 => clip.blue;
check(clip.exportPixels(pixels));
check(pixels[0]==0 && pixels[1]==0 && pixels[2]==128 && pixels[3]==255);
check(image.importPixels(16,16,pixels));
check(image.save("memory-video-blue.png"));
""",11,p)
    assert decoded("memory-video-frame.png")==bytes((0,255,0))+red[3:]
    assert decoded("memory-video-blue.png")==bytes((0,0,128))*256

    # Incremental writer with raster synthesis and decoder -> raster -> encoder exchange.
    run("video", """
@import "RasterIO";
VideoWriter writer;
RasterImage image;
VideoClip clip;
int pixels[1024];
int bad[4];
check(!writer.active());
check(writer.frames()==0);
check(!writer.appendFrame(pixels));
check(!writer.finish());
check(!writer.open("writer-invalid.mp4",16,16,2));
check(!writer.open("writer-invalid.mkv",0,16,2));
check(writer.open("writer-created.mkv",16,16,2));
check(writer.active());
check(!writer.open("writer-other.mkv",16,16,2));
check(!writer.appendFrame(bad));
check(!writer.appendFrame(pixels));
check(writer.frames()==0);
check(image.create(16,16));
for(0 => int y; y<16; y++)
    for(0 => int x; x<16; x++) image.setPixel(x,y,255,0,0,255);
check(image.exportPixels(pixels));
check(writer.appendFrame(pixels));
check(writer.frames()==1);
for(0 => int y; y<16; y++)
    for(0 => int x; x<16; x++) image.setPixel(x,y,0,0,255,255);
check(image.exportPixels(pixels));
256 => pixels[0];
check(!writer.appendFrame(pixels));
check(writer.frames()==1);
0 => pixels[0];
check(writer.appendFrame(pixels));
check(writer.frames()==2);
check(writer.finish());
check(!writer.active() && writer.frames()==0);
check(!writer.open("writer-created.mkv",16,16,2));
check(writer.open("writer-empty.mkv",16,16,2));
check(!writer.finish());
check(writer.open("writer-abort.mkv",16,16,2));
check(writer.appendFrame(pixels));
writer.abort();
check(!writer.active());
check(clip.load("generated.mkv"));
check(writer.open("writer-processed.mkv",16,16,2));
0.5 => clip.red;
check(clip.exportPixels(pixels));
check(image.importPixels(16,16,pixels));
check(image.setPixel(0,0,0,255,0,255));
check(image.exportPixels(pixels));
check(writer.appendFrame(pixels));
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(writer.appendFrame(pixels));
check(writer.finish());
""",40,p)
    assert decoded("writer-created.mkv")==red+blue
    assert decoded("writer-processed.mkv")==bytes((0,255,0))+bytes((128,0,0))*255+blue
    assert not any((p/name).exists() for name in ("writer-invalid.mp4","writer-invalid.mkv",
        "writer-other.mkv","writer-empty.mkv","writer-abort.mkv"))
    run("video", """
VideoWriter a;
VideoWriter b;
int pixels[1024];
for(0 => int i; i<256; i++) 255 => pixels[4*i+3];
check(a.open("writer-a.mkv",16,16,4));
check(b.open("writer-b.mkv",16,16,4));
check(a.appendFrame(pixels));
check(b.appendFrame(pixels));
check(a.frames()==1 && b.frames()==1);
check(a.appendFrame(pixels));
check(a.finish());
check(b.active() && b.frames()==1);
check(b.finish());
""",9,p)
    assert decoded("writer-a.mkv")==bytes(16*16*3*2)
    assert decoded("writer-b.mkv")==bytes(16*16*3)

    # Synchronized raster + AudioBuffer blocks; no temporary media files.
    run("video", """
@import "RasterIO";
@import "AudioIO";
VideoWriter writer;
RasterImage image;
AudioBuffer audio;
int pixels[1024];
float block[8000];
float bad[1];
check(writer.nextAudioFrames()==0);
check(writer.audioFrames()==0);
check(!writer.openAV("avwriter-bad.mkv",16,16,2,7999,2));
check(!writer.openAV("avwriter-bad.mkv",16,16,2,8000,3));
check(writer.openAV("avwriter.mkv",16,16,2,8000,2));
check(writer.nextAudioFrames()==4000);
check(image.create(16,16));
for(0 => int y; y<16; y++)
    for(0 => int x; x<16; x++) image.setPixel(x,y,255,0,0,255);
check(image.exportPixels(pixels));
check(audio.create(4000,8000,2));
for(0 => int i; i<4000; i++) {
    audio.setSample(i,0,0.25);
    audio.setSample(i,1,-0.5);
}
check(audio.exportSamples(block));
check(!writer.appendFrame(pixels));
check(!writer.appendAV(pixels,bad));
2.0 => block[0];
check(!writer.appendAV(pixels,block));
check(writer.frames()==0 && writer.audioFrames()==0);
check(audio.exportSamples(block));
0 => pixels[3];
check(!writer.appendAV(pixels,block));
check(writer.frames()==0 && writer.audioFrames()==0);
255 => pixels[3];
check(writer.appendAV(pixels,block));
check(writer.frames()==1 && writer.audioFrames()==4000);
check(writer.nextAudioFrames()==4000);
for(0 => int y; y<16; y++)
    for(0 => int x; x<16; x++) image.setPixel(x,y,0,0,255,255);
check(image.exportPixels(pixels));
0.5 => audio.gain;
check(audio.exportSamples(block));
check(writer.appendAV(pixels,block));
check(writer.frames()==2 && writer.audioFrames()==8000);
check(writer.finish());
check(!writer.active() && writer.audioFrames()==0);
check(!writer.openAV("avwriter.mkv",16,16,2,8000,2));
check(writer.openAV("avwriter-abort.mkv",16,16,2,8000,2));
check(writer.appendAV(pixels,block));
writer.abort();
check(!writer.active());
check(writer.open("avwriter-video.mkv",16,16,2));
check(!writer.appendAV(pixels,block));
check(writer.appendFrame(pixels));
check(writer.finish());
""",34,p)
    assert decoded("avwriter.mkv")==red+blue
    def writer_pcm(name):
        return subprocess.check_output(["ffmpeg","-nostdin","-v","error","-i",str(p/name),
            "-map","0:a:0","-f","s16le","-acodec","pcm_s16le","-"],timeout=30)
    assert writer_pcm("avwriter.mkv")==struct.pack("<hh",8192,-16384)*4000+struct.pack("<hh",4096,-8192)*4000
    assert not (p/"avwriter-bad.mkv").exists() and not (p/"avwriter-abort.mkv").exists()
    # 8000 / 3 is nonintegral: use rounded cumulative boundaries, not fixed blocks.
    run("video", """
VideoWriter writer;
int pixels[1024];
float longBlock[2667];
float shortBlock[2666];
for(0 => int i; i<256; i++) 255 => pixels[i*4+3];
check(writer.openAV("avwriter-fractional.mkv",16,16,3,8000,1));
check(writer.nextAudioFrames()==2667);
check(writer.appendAV(pixels,longBlock));
check(writer.nextAudioFrames()==2666);
check(!writer.appendAV(pixels,longBlock));
check(writer.appendAV(pixels,shortBlock));
check(writer.nextAudioFrames()==2667);
check(writer.appendAV(pixels,longBlock));
check(writer.audioFrames()==8000 && writer.frames()==3);
check(writer.finish());
""",10,p)
    assert decoded("avwriter-fractional.mkv")==bytes(16*16*3*3)
    assert writer_pcm("avwriter-fractional.mkv")==bytes(16000)

    run("video", """
@import "AudioIO";
VideoAudio source;
VideoAudio other;
AudioBuffer audio;
float samples[16000];
float block[8000];
float small[3];
check(!source.loaded());
check(source.frames()==0 && source.channels()==0 && source.sampleRate()==0);
check(!source.exportSamples(samples));
check(!source.load("generated.mkv",0));
check(!source.load("avwriter.mkv",-1));
check(!source.load("avwriter.mkv",1));
check(source.load("avwriter.mkv",0));
check(source.loaded() && !other.loaded());
check(source.frames()==8000 && source.channels()==2 && source.sampleRate()==8000);
check(!source.exportSamples(block));
check(source.exportSamples(samples));
check(samples[0]==0.25 && samples[1]==-0.5);
check(samples[8000]==0.125 && samples[8001]==-0.25);
check(source.readSamples(4000,block));
check(block[0]==0.125 && block[1]==-0.25);
check(!source.readSamples(4001,block));
check(!source.readSamples(-1,block));
check(!source.readSamples(0,small));
check(audio.importSamples(source.sampleRate(),source.channels(),samples));
check(audio.frames()==8000 && audio.sampleAt(4000,0)==0.125);
0.5 => audio.gain;
check(audio.save("videoaudio-memory.wav"));
check(!source.load("missing.mkv",0));
check(source.frames()==8000);
check(other.load("avwriter-fractional.mkv",0));
check(other.frames()==8000 && other.channels()==1);
source.clear();
check(!source.loaded() && source.frames()==0 && other.loaded());
""",26,p)
    assert writer_pcm("videoaudio-memory.wav")==struct.pack("<hh",4096,-8192)*4000+struct.pack("<hh",2048,-4096)*4000

    run("raster", """
RasterImage image;
int overlay[8];
check(!image.fill(0,0,0,255));
check(image.create(4,4));
check(image.fill(0,0,0,255));
check(image.fillRect(1,1,2,2,255,0,0,255));
check(image.pixelAt(1,1,0)==255 && image.pixelAt(0,0,0)==0);
check(!image.fillRect(3,3,2,2,0,0,0,255));
check(image.line(0,0,3,3,0,255,0,255));
check(image.pixelAt(2,2,1)==255 && image.pixelAt(1,2,0)==255);
check(!image.line(-1,0,3,3,0,0,0,255));
check(image.fillCircle(0,0,1,0,0,255,255));
check(image.pixelAt(0,1,2)==255 && image.pixelAt(1,0,2)==255);
check(image.pixelAt(1,1,1)==255);
check(!image.fillCircle(0,0,-1,0,0,0,255));
check(!image.fill(256,0,0,255));
check(image.save("draw-primitives.png"));
0.5 => image.red;
check(image.crop(1,1,2,2));
check(image.width()==2 && image.height()==2 && image.red()==0.5);
check(!image.crop(1,1,2,2));
check(image.resize(4,4));
check(image.pixelAt(0,0,1)==255 && image.pixelAt(3,0,0)==255);
check(image.pixelAt(0,3,0)==255 && image.pixelAt(3,3,1)==255);
check(!image.resize(0,4));
check(image.save("draw-resize.png"));
image.reset();
check(image.fill(0,0,255,255));
255 => overlay[0]; 128 => overlay[3];
255 => overlay[5]; 255 => overlay[7];
check(image.composite(0,0,2,1,overlay,1.0));
check(image.pixelAt(0,0,0)==128 && image.pixelAt(0,0,2)==127);
check(image.pixelAt(1,0,1)==255);
check(image.composite(-1,1,2,1,overlay,0.5));
check(image.pixelAt(0,1,1)==128 && image.pixelAt(0,1,2)==128);
check(!image.composite(0,0,2,1,overlay,2.0));
256 => overlay[0];
check(!image.composite(0,0,2,1,overlay,1.0));
check(image.pixelAt(0,0,0)==128);
check(image.save("draw-composite.png"));
check(image.fill(0,0,0,0));
255 => overlay[0];
check(image.composite(0,0,2,1,overlay,1.0));
check(image.pixelAt(0,0,0)==255 && image.pixelAt(0,0,3)==128);
check(image.pixelAt(1,0,1)==255 && image.pixelAt(1,0,3)==255);
""",37,p)
    black=bytes((0,0,0))
    green=bytes((0,255,0))
    assert decoded("draw-primitives.png")==b"".join((blue[:3],blue[:3],black,black,
        blue[:3],green,red[:3],black,black,red[:3],green,black,black,black,black,green))
    halfred=bytes((128,0,0))
    assert decoded("draw-resize.png")==((green*2+halfred*2)*2+(halfred*2+green*2)*2)
    assert decoded("draw-composite.png")==bytes((128,0,127))+green+blue[:3]*2+bytes((0,128,128))+blue[:3]*11

    run("vector", """
@import "RasterIO";
VectorImage image;
VectorImage copy;
RasterImage raster;
int pixels[1024];
float points[6];
check(image.shapes()==-1);
check(!image.addRect(0.0,0.0,4.0,4.0,16711680,1.0));
check(image.create(16,16));
check(image.loaded() && image.shapes()==0);
check(!image.create(0,16));
check(image.addRect(2.0,4.0,4.0,2.0,16711680,1.0));
check(image.addCircle(12.0,12.0,2.0,255,1.0));
check(image.addLine(0.0,8.0,8.0,8.0,1.0,65280,1.0));
0.0 => points[0]; 0.0 => points[1];
4.0 => points[2]; 0.0 => points[3];
0.0 => points[4]; 4.0 => points[5];
check(image.addPolygon(points,16777215,1.0));
check(image.shapes()==4);
check(!image.addRect(0.0,0.0,-1.0,1.0,0,1.0));
check(!image.addCircle(2.0,2.0,1.0,16777216,1.0));
check(!image.addLine(0.0,0.0,1.0,1.0,0.0,0,1.0));
check(!image.addPolygon(points,0,2.0));
check(image.shapes()==4);
check(image.save("vector-shapes.svg"));
check(!image.save("vector-shapes.svg"));
check(copy.load("vector-shapes.svg"));
check(copy.shapes()==-1);
check(!copy.removeShape(0));
check(image.removeShape(3));
check(image.removeShape(2));
check(image.removeShape(1));
check(!image.removeShape(1));
check(image.shapes()==1);
check(image.exportPixels(16,16,pixels));
check(pixels[(4*16+2)*4]==255 && pixels[(4*16+2)*4+3]==255);
check(pixels[3]==0);
check(raster.importPixels(16,16,pixels));
check(raster.save("vector-memory.png"));
2.0 => image.x;
check(image.exportPixels(16,16,pixels));
check(pixels[(4*16+2)*4+3]==0 && pixels[(4*16+4)*4]==255);
check(image.save("vector-raw.svg"));
check(image.render("vector-moved-memory.png",16,16));
image.clear();
check(!image.loaded() && image.shapes()==-1);
check(!image.exportPixels(16,16,pixels));
check(copy.loaded());
""",37,p)
    import xml.etree.ElementTree as ET
    ns="{http://www.w3.org/2000/svg}"
    assert [e.tag for e in ET.parse(p/"vector-shapes.svg").getroot()]==[ns+"rect",ns+"circle",ns+"line",ns+"polygon"]
    assert len(ET.parse(p/"vector-raw.svg").getroot())==1
    def expected_vector_rect(left):
        return b"".join(bytes((255,0,0)) if left<=x<left+4 and 4<=y<6 else bytes(3)
                        for y in range(16) for x in range(16))
    assert decoded("vector-memory.png")==expected_vector_rect(2)
    assert decoded("vector-moved-memory.png")==expected_vector_rect(4)

    run("model", """
Model3D model;
Model3D copy;
float xyz[9];
int triangles[3];
float outXYZ[9];
int outFaces[3];
check(!model.loaded());
check(model.faces(0)==-1);
check(!model.createMesh(xyz,triangles));
1.0 => xyz[3]; 1.0 => xyz[7];
1 => triangles[1]; 2 => triangles[2];
check(model.createMesh(xyz,triangles));
check(model.loaded() && model.meshes()==1 && model.vertices()==3);
check(model.meshVertices(0)==3 && model.faces(0)==1);
check(model.faceSize(0,0)==3 && model.faceIndex(0,0,2)==2);
check(model.faceIndex(0,0,3)==-1);
check(model.vertexAt(0,1,0)==1.0);
check(model.exportVertices(0,outXYZ));
check(model.exportTriangles(0,outFaces));
check(outXYZ[3]==1.0 && outXYZ[7]==1.0 && outFaces[2]==2);
check(model.setVertex(1,2.0,0.0,0.0));
check(model.vertexAt(0,1,0)==2.0);
check(!model.setVertex(3,0.0,0.0,0.0));
3 => triangles[2];
check(!model.createMesh(xyz,triangles));
check(model.vertexAt(0,1,0)==2.0);
2.0 => model.x;
check(model.save("procedural-triangle/mesh.obj"));
check(!model.save("procedural-triangle/mesh.obj"));
check(copy.load("procedural-triangle/mesh.obj"));
check(copy.faces(0)==1);
check(!copy.setVertex(0,0.0,0.0,0.0));
check(model.createBox(2.0,4.0,6.0));
check(model.vertices()==8 && model.faces(0)==12);
check(model.vertexAt(0,0,0)==-1.0 && model.vertexAt(0,0,1)==-2.0 && model.vertexAt(0,0,2)==-3.0);
check(model.x()==0.0);
check(!model.createBox(0.0,4.0,6.0));
check(model.vertices()==8);
check(!model.exportVertices(0,outXYZ));
check(model.save("procedural-box/mesh.obj"));
model.clear();
check(!model.loaded() && copy.loaded());
""",31,p)
    def procedural_obj(name):
        lines=(p/name).read_text().splitlines()
        return ([tuple(map(float,l.split()[1:4])) for l in lines if l.startswith("v ")],
                [l.split()[1:] for l in lines if l.startswith("f ")])
    vertices,faces=procedural_obj("procedural-triangle/mesh.obj")
    assert set(vertices)=={(2.,0.,0.),(4.,0.,0.),(2.,1.,0.)} and len(faces)==1
    vertices,faces=procedural_obj("procedural-box/mesh.obj")
    assert set(vertices)=={(x,y,z) for x in (-1.,1.) for y in (-2.,2.) for z in (-3.,3.)}
    assert len(faces)==12 and all(len(face)==3 for face in faces)

    run("midi", """
MidiSequence seq;
MidiSequence copy;
int pitches[3];
check(!seq.loaded());
check(seq.addTrack()==-1);
check(!seq.create(0,120.0));
check(!seq.create(480,0.0));
check(seq.create(480,120.0));
check(seq.loaded() && seq.tracks()==1 && seq.ticksPerQuarter()==480);
check(seq.addTrack()==1);
check(seq.tracks()==2);
check(seq.addProgram(1,0,0,10));
check(seq.addCC(1,0,0,7,100));
check(seq.addNote(1,480,240,0,72,100));
check(seq.addNote(1,0,240,0,60,80));
60 => pitches[0]; 64 => pitches[1]; 67 => pitches[2];
check(seq.addChord(1,960,480,0,pitches,90));
check(seq.addTempo(960,60.0));
check(!seq.addTempo(960,90.0));
check(!seq.addNote(2,0,1,0,60,80));
check(!seq.addNote(1,0,0,0,60,80));
check(!seq.addNote(1,0,1,16,60,80));
check(!seq.addNote(1,0,1,0,128,80));
check(!seq.addCC(1,0,0,128,100));
check(!seq.addProgram(1,0,0,128));
60 => pitches[1];
check(!seq.addChord(1,960,480,0,pitches,90));
check(seq.events(1)==12);
check(seq.events(0)==2);
check(seq.tickAt(1,0)==0 && seq.tickAt(1,11)==1440);
check(seq.save("procedural.mid"));
check(!seq.save("procedural.mid"));
check(copy.load("procedural.mid"));
check(copy.tracks()==2 && copy.ticksPerQuarter()==480);
check(copy.addTrack()==-1);
2 => seq.transpose;
0.5 => seq.velocityGain;
check(seq.save("procedural-adjusted.mid"));
check(seq.create(96,90.0));
check(seq.tracks()==1 && seq.transpose()==0 && seq.velocityGain()==1.0);
seq.clear();
check(!seq.loaded() && copy.loaded());
""",34,p)
    # Independent SMF parsing: no dependency on midifile for verification.
    def procedural_midi(name):
        data=(p/name).read_bytes()
        assert data[:4]==b"MThd" and int.from_bytes(data[4:8],"big")==6
        assert data[8:14]==b"\x00\x01\x00\x02\x01\xe0"
        tracks=[]
        pos=14
        def vlq():
            nonlocal pos
            value=0
            for _ in range(4):
                b=data[pos]; pos+=1
                value=(value<<7)|(b&127)
                if b<128: return value
            raise AssertionError("invalid VLQ")
        for _ in range(2):
            assert data[pos:pos+4]==b"MTrk"
            end=pos+8+int.from_bytes(data[pos+4:pos+8],"big")
            pos+=8
            tick=0; running=None; events=[]
            while pos<end:
                tick+=vlq()
                status=data[pos]
                if status>=128: pos+=1
                else:
                    assert running is not None
                    status=running
                if status==255:
                    kind=data[pos]; pos+=1
                    size=vlq()
                    payload=data[pos:pos+size]; pos+=size
                    events.append((tick,status,kind,payload))
                    running=None
                else:
                    assert 128<=status<240
                    running=status
                    size=1 if status&240 in (192,208) else 2
                    payload=data[pos:pos+size]; pos+=size
                    events.append((tick,status,payload))
            assert pos==end
            tracks.append(events)
        assert pos==len(data)
        return tracks
    original=procedural_midi("procedural.mid")
    adjusted=procedural_midi("procedural-adjusted.mid")
    assert [(e[0],e[3]) for e in original[0] if e[1:3]==(255,81)]==[(0,b"\x07\xa1\x20"),(960,b"\x0f\x42\x40")]
    assert (0,192,bytes((10,))) in original[1] and (0,176,bytes((7,100))) in original[1]
    def note_ons(events):
        return sorted((e[0],e[2][0],e[2][1]) for e in events if e[1]==144 and e[2][1]>0)
    assert note_ons(original[1])==[(0,60,80),(480,72,100),(960,60,90),(960,64,90),(960,67,90)]
    assert note_ons(adjusted[1])==[(0,62,40),(480,74,50),(960,62,45),(960,66,45),(960,69,45)]

    run("audio", """
AudioBuffer audio;
float input[8];
float tail[4];
float block[4];
float bad[3];
check(!audio.reverse());
check(!audio.normalize(1.0));
0.25 => input[0]; -0.5 => input[1];
0.5 => input[2]; -0.25 => input[3];
0.75 => input[4]; -1.0 => input[5];
0.125 => input[6]; -0.125 => input[7];
check(audio.importSamples(8000,2,input));
check(audio.peak()==1.0);
0.5 => audio.gain;
check(audio.crop(1,2));
check(audio.frames()==2 && audio.gain()==0.5);
check(audio.sampleAt(0,0)==0.5 && audio.sampleAt(1,1)==-1.0);
check(!audio.crop(1,2));
check(audio.reverse());
check(audio.sampleAt(0,0)==0.75 && audio.sampleAt(0,1)==-1.0);
check(audio.sampleAt(1,0)==0.5 && audio.sampleAt(1,1)==-0.25);
check(audio.normalize(0.5));
check(audio.peak()==0.5 && audio.sampleAt(0,0)==0.375);
check(!audio.normalize(2.0));
check(audio.fade(0,2,0.0,1.0));
check(audio.sampleAt(0,0)==0.0 && audio.sampleAt(1,0)==0.25);
check(!audio.fade(0,1,0.0,1.0));
check(!audio.fade(0,2,-1.0,1.0));
0.5 => tail[0]; -0.5 => tail[1];
0.25 => tail[2]; -0.25 => tail[3];
check(audio.appendSamples(tail));
check(audio.frames()==4);
check(!audio.appendSamples(bad));
2.0 => tail[0];
check(!audio.appendSamples(tail));
check(audio.frames()==4);
0.5 => tail[0];
check(audio.mixSamples(1,tail,2.0));
check(audio.sampleAt(1,0)==1.0 && audio.sampleAt(1,1)==-1.0);
check(audio.sampleAt(2,0)==1.0 && audio.sampleAt(2,1)==-1.0);
check(!audio.mixSamples(3,tail,1.0));
check(!audio.mixSamples(0,tail,-1.0));
check(audio.readSamples(1,block));
check(block[0]==0.5 && block[1]==-0.5 && block[2]==0.5 && block[3]==-0.5);
check(!audio.readSamples(3,block));
check(block[0]==0.5);
check(audio.remove(1,1));
check(audio.frames()==3 && audio.sampleAt(1,0)==1.0);
check(!audio.remove(0,3));
check(audio.save("audio-edited.wav"));
check(audio.create(2,8000,1));
check(audio.normalize(1.0) && audio.peak()==0.0);
check(audio.fade(0,2,1.0,0.0));
check(audio.reverse());
check(audio.peak()==0.0);
""",41,p)
    check_buffer("audio-edited.wav",[0,0,16384,-16384,4096,-4096])

    run("audio", """
AudioBuffer audio;
float stereo[8];
float mono[4];
check(!audio.resample(16000));
check(!audio.changeSpeed(2.0));
check(!audio.convertChannels(1));
check(!audio.lowPass(1000.0));
0.5 => stereo[0]; 0.0 => stereo[1];
0.25 => stereo[2]; 0.75 => stereo[3];
-0.5 => stereo[4]; 0.5 => stereo[5];
-0.25 => stereo[6]; -0.75 => stereo[7];
check(audio.importSamples(8000,2,stereo));
0.5 => audio.gain;
check(audio.convertChannels(1));
check(audio.channels()==1 && audio.frames()==4 && audio.gain()==0.5);
check(audio.sampleAt(0,0)==0.25 && audio.sampleAt(1,0)==0.5);
check(audio.sampleAt(2,0)==0.0 && audio.sampleAt(3,0)==-0.5);
check(!audio.convertChannels(3));
check(audio.convertChannels(2));
check(audio.sampleAt(1,0)==0.5 && audio.sampleAt(1,1)==0.5);
check(audio.resample(8000));
check(audio.frames()==4 && audio.sampleAt(1,0)==0.5);
check(!audio.resample(0));
check(!audio.changeSpeed(0.0));
for(0 => int i; i<4; i++) 0.25 => mono[i];
check(audio.importSamples(8000,1,mono));
check(audio.resample(16000));
check(audio.frames()==8 && audio.sampleRate()==16000);
check(Math.fabs(audio.sampleAt(3,0)-0.25)<0.000001);
check(audio.changeSpeed(2.0));
check(audio.frames()==4 && audio.sampleRate()==16000);
check(Math.fabs(audio.sampleAt(3,0)-0.25)<0.000001);
check(audio.save("dsp-constant.wav"));
check(audio.resample(8000));
check(audio.frames()==2 && audio.sampleRate()==8000);
check(audio.changeSpeed(0.5));
check(audio.frames()==4 && audio.sampleRate()==8000);
check(!audio.lowPass(4000.0));
check(!audio.highPass(0.0));
check(audio.importSamples(8000,1,mono));
check(audio.lowPass(1000.0));
1.0-Math.exp(-2.0*pi*1000.0/8000.0) => float coeff;
check(Math.fabs(audio.sampleAt(0,0)-0.25*coeff)<0.000001);
check(Math.fabs(audio.sampleAt(1,0)-0.25*(1.0-Math.pow(1.0-coeff,2.0)))<0.000001);
check(audio.importSamples(8000,1,mono));
check(audio.highPass(1000.0));
check(Math.fabs(audio.sampleAt(0,0)-0.25*(1.0-coeff))<0.000001);
check(Math.fabs(audio.sampleAt(3,0)-0.25*Math.pow(1.0-coeff,4.0))<0.000001);
check(audio.create(8,8000,2));
check(audio.setSample(0,0,1.0));
check(audio.lowPass(1000.0));
check(audio.sampleAt(0,1)==0.0 && audio.sampleAt(7,1)==0.0);
check(audio.create(1024,16000,1));
for(0 => int i; i<1024; i++) audio.setSample(i,0,0.8*Math.sin(2.0*pi*6000.0*i/16000.0));
check(audio.resample(8000));
check(audio.frames()==512);
check(audio.crop(64,384));
check(audio.peak()<0.01);
check(audio.create(4,8000,3));
check(!audio.convertChannels(2));
check(audio.channels()==3);
""",50,p)
    check_buffer("dsp-constant.wav",[8192]*4)

    run("midi", """
MidiSequence seq;
MidiSequence copy;
check(seq.notes(0)==-1);
check(seq.create(480,120.0));
check(seq.addTrack()==1);
check(seq.addNote(1,113,60,0,60,80));
check(seq.addNote(1,251,90,0,64,90));
check(seq.addCC(1,100,0,7,100));
check(seq.notes(1)==2);
check(seq.noteLength(1,0)==60 && seq.noteLength(1,1)==90);
check(seq.noteLength(1,2)==-1);
check(seq.quantize(1,120,1.0));
check(seq.noteLength(1,0)==60 && seq.noteLength(1,1)==90);
check(seq.tickAt(1,0)==100 && seq.tickAt(1,1)==120);
check(seq.tickAt(1,3)==240);
check(!seq.quantize(1,0,1.0));
check(!seq.shiftNotes(1,-121));
check(seq.tickAt(1,1)==120);
check(seq.shiftNotes(1,10));
check(seq.scaleLengths(1,0.5));
check(seq.noteLength(1,0)==30 && seq.noteLength(1,1)==45);
check(seq.setNote(1,0,130,40,62,70));
check(seq.noteLength(1,0)==40);
check(!seq.setNote(1,0,250,100,64,70));
check(seq.noteLength(1,0)==40);
check(seq.save("midi-edited.mid"));
check(copy.load("midi-edited.mid"));
check(copy.notes(1)==2 && copy.noteLength(1,0)==40);
check(copy.removeNote(1,0));
check(copy.notes(1)==1 && copy.noteLength(1,0)==45);
check(!copy.removeNote(1,1));
check(copy.save("midi-removed.mid"));
check(seq.notes(1)==2);
check(seq.removeNote(1,1));
check(seq.notes(1)==1);
check(seq.removeNote(1,0));
check(seq.notes(1)==0);
check(seq.create(480,120.0));
check(seq.addNote(0,0,100,0,60,80));
check(seq.addNote(0,50,100,0,60,80));
check(seq.notes(0)==-1);
check(!seq.quantize(0,120,1.0));
""",40,p)
    edited=procedural_midi("midi-edited.mid")
    removed=procedural_midi("midi-removed.mid")
    assert note_ons(edited[1])==[(130,62,70),(250,64,90)]
    assert note_ons(removed[1])==[(250,64,90)]
    assert (100,176,bytes((7,100))) in edited[1] and (100,176,bytes((7,100))) in removed[1]
    def note_ends(events):
        return sorted((e[0],e[2][0]) for e in events if e[1]==128 or (e[1]==144 and e[2][1]==0))
    assert note_ends(edited[1])==[(170,62),(295,64)]
    assert note_ends(removed[1])==[(295,64)]

    run("model", """
Model3D model;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[0.0,0.0,1.0,0.0,0.0,1.0] @=> float uv[];
float normals[9];
float outUV[6];
float shortUV[2];
[1.0,0.0,0.0,2.0,0.0,1.0,0.0,3.0,0.0,0.0,1.0,4.0] @=> float matrix[];
check(model.addMesh(xyz,tris)==-1);
check(!model.computeNormals(0));
check(model.createMesh(xyz,tris));
check(model.meshes()==1);
check(model.addMesh(xyz,tris)==1);
check(model.meshes()==2 && model.vertices()==6);
check(model.meshVertices(1)==3 && model.faces(1)==1);
check(!model.hasNormals(1));
check(model.computeNormals(1));
check(model.hasNormals(1));
check(model.exportNormals(1,normals));
check(normals[0]==0.0 && normals[1]==0.0 && normals[2]==1.0);
check(normals[5]==1.0 && normals[8]==1.0);
check(!model.exportUV(1,outUV));
check(model.setUV(1,uv));
check(model.exportUV(1,outUV));
check(outUV[2]==1.0 && outUV[5]==1.0);
check(!model.setUV(1,shortUV));
check(!model.transformMesh(1,shortUV));
check(model.transformMesh(1,matrix));
check(model.vertexAt(1,0,0)==2.0 && model.vertexAt(1,0,1)==3.0 && model.vertexAt(1,0,2)==4.0);
check(model.vertexAt(0,0,0)==0.0);
check(!model.hasNormals(1));
check(model.exportUV(1,outUV));
check(model.computeNormals(1));
check(model.setVertex(1,2,2.0,4.0,5.0));
check(!model.hasNormals(1));
check(model.computeNormals(1));
check(model.exportNormals(1,normals));
check(Math.fabs(normals[1]+0.70710678)<0.00001 && Math.fabs(normals[2]-0.70710678)<0.00001);
check(!model.setVertex(2,0,0.0,0.0,0.0));
check(model.computeNormals(0));
check(model.setVertex(0,0.0,0.0,0.0));
check(!model.hasNormals(0));
check(model.computeNormals(0));
check(model.setUV(0,uv));
check(model.save("multi-mesh/model.obj"));
check(!model.save("multi-mesh/model.obj"));
Model3D imported;
check(imported.load("multi-mesh/model.obj"));
check(imported.meshes()>=1);
check(imported.hasNormals(0));
check(!imported.setVertex(0,0,0.0,0.0,0.0));
check(imported.addMesh(xyz,tris)==-1);
""",43,p)
    obj=(p/"multi-mesh/model.obj").read_text(encoding="utf-8")
    rows=[line.split() for line in obj.splitlines()]
    assert len([row for row in rows if row and row[0]=="f"])==2
    assert any(row and row[0]=="vn" for row in rows)
    assert any(row and row[0]=="vt" for row in rows)
    assert any(row and row[0]=="v" and tuple(map(float,row[1:4]))==(2.0,4.0,5.0) for row in rows)

    run("model", """
Model3D model;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[1.0,0.0,0.0,1.0,0.0,1.0,0.0,1.0,0.0,0.0,1.0,0.5] @=> float rgba[];
[1.0,0.0,0.5,0.5,0.25,0.75] @=> float weights[];
float colorsOut[12];
float weightsOut[6];
float small[2];
check(model.materials()==-1);
check(model.addMaterial("red",1.0,0.0,0.0,1.0)==-1);
check(model.createMesh(xyz,tris));
check(model.materials()==1);
check(model.addMaterial("red",1.0,0.0,0.0,1.0)==1);
check(model.materials()==2);
check(model.addMaterial("bad",2.0,0.0,0.0,1.0)==-1);
check(model.assignMaterial(0,1));
check(model.materialAt(0)==1);
check(!model.assignMaterial(0,2));
check(model.materialAt(0)==1);
check(!model.exportColors(0,colorsOut));
check(model.setColors(0,rgba));
check(model.exportColors(0,colorsOut));
check(colorsOut[0]==1.0 && colorsOut[5]==1.0 && colorsOut[10]==1.0 && colorsOut[11]==0.5);
check(!model.setColors(0,small));
2.0 => rgba[0];
check(!model.setColors(0,rgba));
check(model.exportColors(0,colorsOut) && colorsOut[0]==1.0);
check(model.bones(0)==0);
check(!model.setSkin(0,2,small));
0.0 => weights[0];
check(!model.setSkin(0,2,weights));
check(model.bones(0)==0);
0.5 => weights[0];
check(model.setSkin(0,2,weights));
check(model.bones(0)==2);
check(model.exportWeights(0,weightsOut));
check(weightsOut[0]==1.0 && weightsOut[1]==0.0);
check(weightsOut[2]==0.5 && weightsOut[3]==0.5);
check(weightsOut[4]==0.25 && weightsOut[5]==0.75);
check(!model.setSkin(0,2,weights));
check(!model.exportWeights(0,small));
check(model.computeNormals(0));
check(model.save("weighted/model.gltf"));
check(!model.save("weighted/model.gltf"));
Model3D imported;
check(imported.load("weighted/model.gltf"));
check(imported.bones(0)==2);
check(imported.exportWeights(0,weightsOut));
check(Math.fabs(weightsOut[2]+weightsOut[3]-1.0)<0.00001);
check(imported.exportColors(0,colorsOut));
check(Math.fabs(colorsOut[11]-0.5)<0.00001);
""",39,p)
    import json
    skin_doc=json.loads((p/"weighted/model.gltf").read_text(encoding="utf-8"))
    assert len(skin_doc["skins"])==1
    assert len(skin_doc["skins"][0]["joints"])==2
    attrs=skin_doc["meshes"][0]["primitives"][0]["attributes"]
    assert all(k in attrs for k in ("POSITION","NORMAL","COLOR_0","JOINTS_0","WEIGHTS_0"))

    run("model", """
Model3D model;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[1.0,0.0,0.5,0.5,0.0,1.0] @=> float weights[];
float posed[9];
float small[3];
check(model.boneParent(0,0)==-2);
check(model.createMesh(xyz,tris));
check(!model.resetPose(0));
check(model.setSkin(0,2,weights));
check(model.boneParent(0,0)==-1 && model.boneParent(0,1)==-1);
check(model.exportPosedVertices(0,posed));
check(posed[3]==1.0 && posed[7]==1.0);
check(!model.exportPosedVertices(0,small));
check(model.setBoneParent(0,1,0));
check(model.boneParent(0,1)==0);
check(!model.setBoneParent(0,0,1));
check(!model.setBoneParent(0,1,1));
check(model.boneParent(0,0)==-1 && model.boneParent(0,1)==0);
check(model.setBonePose(0,0,2.0,0.0,0.0,0.0,0.0,0.0));
check(model.setBonePose(0,1,0.0,2.0,0.0,0.0,0.0,0.0));
check(model.exportPosedVertices(0,posed));
check(posed[0]==2.0 && posed[1]==0.0);
check(posed[3]==3.0 && posed[4]==1.0);
check(posed[6]==2.0 && posed[7]==3.0);
check(model.vertexAt(0,1,0)==1.0 && model.vertexAt(0,2,1)==1.0);
check(model.exportPosedVertices(0,posed) && posed[7]==3.0);
check(!model.setBonePose(0,2,0.0,0.0,0.0,0.0,0.0,0.0));
check(model.resetPose(0));
check(model.exportPosedVertices(0,posed));
check(posed[0]==0.0 && posed[3]==1.0 && posed[7]==1.0);
check(model.boneParent(0,1)==0);
check(model.setBonePose(0,0,0.0,0.0,0.0,0.0,0.0,90.0));
check(model.exportPosedVertices(0,posed));
check(Math.fabs(posed[3])<0.00001 && Math.fabs(posed[4]-1.0)<0.00001);
check(Math.fabs(posed[6]+1.0)<0.00001 && Math.fabs(posed[7])<0.00001);
check(model.setBoneParent(0,1,-1));
check(model.exportPosedVertices(0,posed));
check(Math.fabs(posed[3]-0.5)<0.00001 && Math.fabs(posed[4]-0.5)<0.00001);
check(model.setBoneParent(0,1,0));
check(model.resetPose(0));
check(model.save("hierarchical/model.gltf"));
""",36,p)
    hierarchy=json.loads((p/"hierarchical/model.gltf").read_text(encoding="utf-8"))
    nodes=hierarchy["nodes"]
    parent=next(i for i,n in enumerate(nodes) if n.get("name")=="Skin_0_0")
    child=next(i for i,n in enumerate(nodes) if n.get("name")=="Skin_0_1")
    assert child in nodes[parent]["children"]
    assert {parent,child}==set(hierarchy["skins"][0]["joints"])


    run("model", """
Model3D model;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[1.0,0.0,0.5,0.5,0.0,1.0] @=> float weights[];
[0.0,2.0] @=> float times[];
[0.0,0.0] @=> float badTimes[];
[0.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0,
 2.0,0.0,0.0,0.0,0.0,90.0, 0.0,0.0,0.0,0.0,0.0,0.0] @=> float poses[];
float out[9];
check(model.animations()==-1);
check(model.createMesh(xyz,tris));
check(model.animations()==0);
check(model.addAnimation(0,"walk",times,poses)==-1);
check(model.setSkin(0,2,weights));
check(model.setBoneParent(0,1,0));
check(model.addAnimation(0,"walk",badTimes,poses)==-1);
check(model.addAnimation(0,"walk",times,xyz)==-1);
check(model.addAnimation(0,"walk",times,poses)==0);
check(model.addAnimation(0,"walk",times,poses)==-1);
check(model.animations()==1);
check(model.animationDuration(0)==2.0);
check(model.animationDuration(1)==-1.0);
check(!model.sampleAnimation(1,1.0,0));
check(!model.sampleAnimation(0,1.0,2));
check(model.sampleAnimation(0,1.0,0));
check(model.exportPosedVertices(0,out));
check(Math.fabs(out[0]-1.0)<0.00001);
check(Math.fabs(out[3]-1.70710678)<0.00001 && Math.fabs(out[4]-0.70710678)<0.00001);
check(model.sampleAnimation(0,3.0,0));
check(model.exportPosedVertices(0,out) && Math.fabs(out[3]-2.0)<0.00001 && Math.fabs(out[4]-1.0)<0.00001);
check(model.sampleAnimation(0,-1.0,1));
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-1.0)<0.00001);
check(model.sampleAnimation(0,2.0,1));
check(model.exportPosedVertices(0,out) && out[0]==0.0 && out[3]==1.0);
check(model.sampleAnimation(0,-1.0,0));
check(model.exportPosedVertices(0,out) && out[3]==1.0);
check(model.vertexAt(0,1,0)==1.0);
check(model.resetPose(0));
check(model.save("animated/model.gltf"));
check(model.createMesh(xyz,tris));
check(model.animations()==0);
""",32,p)
    animated=json.loads((p/"animated/model.gltf").read_text(encoding="utf-8"))
    assert len(animated["animations"])==1
    clip=animated["animations"][0]
    assert clip["name"]=="walk"
    assert {c["target"]["path"] for c in clip["channels"]}>={"translation","rotation"}
    assert len({c["target"]["node"] for c in clip["channels"]})==2


    run("model", """
Model3D model;
float posed[9];
check(model.load("animated/model.gltf"));
check(model.animations()==1);
check(Math.fabs(model.animationDuration(0)-2.0)<0.00001);
check(model.exportPosedVertices(0,posed));
check(Math.fabs(posed[3]-1.0)<0.00001);
check(model.sampleAnimation(0,1.0,0));
check(model.exportPosedVertices(0,posed));
check(Math.fabs(posed[0]-1.0)<0.00001);
check(Math.fabs(posed[3]-1.70710678)<0.00001 && Math.fabs(posed[4]-0.70710678)<0.00001);
check(!model.sampleAnimation(1,0.0,0));
check(model.exportPosedVertices(0,posed) && Math.fabs(posed[0]-1.0)<0.00001);
check(model.sampleAnimation(0,-1.0,1));
check(model.exportPosedVertices(0,posed) && Math.fabs(posed[0]-1.0)<0.00001);
check(model.resetAnimation());
check(model.exportPosedVertices(0,posed) && Math.fabs(posed[3]-1.0)<0.00001);
check(model.load("triangle.obj"));
check(model.animations()==0);
check(!model.sampleAnimation(0,0.0,0));
""",18,p)


    run("model", """
Model3D model;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[1.0,1.0,1.0] @=> float weights[];
[0.0,2.0] @=> float times[];
[0.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0] @=> float a[];
[0.0,0.0,0.0,0.0,0.0,0.0, 4.0,0.0,0.0,0.0,0.0,90.0] @=> float b[];
float out[9];
check(model.createMesh(xyz,tris));
check(model.setSkin(0,1,weights));
check(model.addAnimation(0,"idle",times,a)==0);
check(model.addAnimation(0,"move",times,b)==1);
check(model.blendAnimations(0,0.0,1,2.0,0.0,0));
check(model.exportPosedVertices(0,out) && Math.fabs(out[3]-1.0)<0.00001);
check(model.blendAnimations(0,0.0,1,2.0,0.5,0));
check(model.exportPosedVertices(0,out));
check(Math.fabs(out[0]-2.0)<0.00001);
check(Math.fabs(out[3]-2.70710678)<0.00001 && Math.fabs(out[4]-0.70710678)<0.00001);
check(!model.blendAnimations(0,0.0,1,2.0,1.1,0));
check(!model.blendAnimations(0,0.0,2,2.0,0.5,0));
check(!model.blendAnimations(0,0.0,1,2.0,0.5,2));
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-2.0)<0.00001);
check(model.blendAnimations(0,0.0,1,2.0,1.0,0));
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-4.0)<0.00001 && Math.fabs(out[4]-1.0)<0.00001);
check(model.blendAnimations(0,0.0,1,-1.0,0.5,1));
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-1.0)<0.00001);
check(model.resetPose(0));
check(model.save("blended/model.gltf"));
Model3D imported;
check(imported.load("blended/model.gltf"));
check(imported.animations()==2);
check(imported.blendAnimations(0,0.0,1,2.0,0.5,0));
check(imported.exportPosedVertices(0,out));
check(Math.fabs(out[0]-2.0)<0.00001 && Math.fabs(out[3]-2.70710678)<0.00001);
check(imported.resetAnimation());
check(imported.exportPosedVertices(0,out) && Math.fabs(out[0])<0.00001);
""",27,p)


    run("model", """
Model3D model;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[1.0,0.0,0.5,0.5,0.0,1.0] @=> float weights[];
[0.0,2.0] @=> float times[];
[0.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0,
 3.0,0.0,0.0,90.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0] @=> float poses[];
float out[9];
float rest[9];
float small[3];
check(!model.exportPosedNormals(0,out));
check(model.createMesh(xyz,tris));
check(!model.exportPosedNormals(0,out));
check(model.setSkin(0,2,weights));
check(!model.exportPosedNormals(0,out));
check(model.computeNormals(0));
check(model.exportPosedNormals(0,out));
check(Math.fabs(out[2]-1.0)<0.00001 && Math.fabs(out[5]-1.0)<0.00001);
check(!model.exportPosedNormals(0,small));
check(model.setBonePose(0,0,3.0,0.0,0.0,90.0,0.0,0.0));
check(model.exportPosedNormals(0,out));
check(Math.fabs(out[1]+1.0)<0.00001 && Math.fabs(out[2])<0.00001);
check(Math.fabs(out[4]+0.70710678)<0.00001 && Math.fabs(out[5]-0.70710678)<0.00001);
check(Math.fabs(out[8]-1.0)<0.00001);
check(model.exportNormals(0,rest));
check(Math.fabs(rest[2]-1.0)<0.00001);
check(model.resetPose(0));
check(model.addAnimation(0,"tilt",times,poses)==0);
check(model.sampleAnimation(0,2.0,0));
check(model.exportPosedNormals(0,out) && Math.fabs(out[1]+1.0)<0.00001);
check(model.resetPose(0));
check(model.save("posednormals/model.gltf"));
Model3D imported;
check(imported.load("posednormals/model.gltf"));
check(imported.sampleAnimation(0,2.0,0));
check(imported.exportPosedNormals(0,out));
check(Math.fabs(out[1]+1.0)<0.00001 && Math.fabs(out[5]-0.70710678)<0.00001);
check(imported.resetAnimation());
check(imported.exportPosedNormals(0,out) && Math.fabs(out[2]-1.0)<0.00001);
""",28,p)


    run("model", """
Model3D model;
float xyz[9];
float nrm[9];
float separateXYZ[9];
float separateNrm[9];
float small[3];
check(!model.exportPosedGeometry(0,xyz,nrm));
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]));
check(model.setSkin(0,2,[1.0,0.0,0.5,0.5,0.0,1.0]));
check(!model.exportPosedGeometry(0,xyz,nrm));
check(model.computeNormals(0));
check(model.setBonePose(0,0,2.0,0.0,0.0,90.0,0.0,0.0));
check(model.exportPosedGeometry(0,xyz,nrm));
check(model.exportPosedVertices(0,separateXYZ));
check(model.exportPosedNormals(0,separateNrm));
1 => int equal;
for(0 => int i; i < 9; i++) {
    if(Math.fabs(xyz[i]-separateXYZ[i])>0.00001 ||
       Math.fabs(nrm[i]-separateNrm[i])>0.00001) 0 => equal;
}
check(equal);
check(!model.exportPosedGeometry(0,xyz,xyz));
check(!model.exportPosedGeometry(0,xyz,small));
check(!model.exportPosedGeometry(0,small,nrm));
check(Math.fabs(xyz[0]-2.0)<0.00001 && Math.fabs(nrm[1]+1.0)<0.00001);
check(model.resetPose(0));
check(model.exportPosedGeometry(0,xyz,nrm));
check(Math.fabs(xyz[0])<0.00001 && Math.fabs(nrm[2]-1.0)<0.00001);
Model3D imported;
check(imported.load("posednormals/model.gltf"));
check(imported.sampleAnimation(0,2.0,0));
check(imported.exportPosedGeometry(0,xyz,nrm));
check(Math.fabs(xyz[0]-3.0)<0.00001 && Math.fabs(nrm[1]+1.0)<0.00001);
""",21,p)


    run("model", """
Model3D model;
float localMat[16];
float worldMat[16];
float shortMat[3];
check(model.nodes()==-1);
check(model.nodeParent(0)==-2);
check(model.nodeMeshes(0)==-1);
check(!model.exportNodeWorldMatrix(0,worldMat));
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]));
check(model.nodes()==1);
check(model.nodeParent(0)==-1);
check(model.nodeMeshes(0)==1);
check(model.nodeMeshAt(0,0)==0);
check(model.nodeMeshAt(0,1)==-1);
check(model.exportNodeLocalMatrix(0,localMat));
check(localMat[0]==1.0 && localMat[5]==1.0 && localMat[10]==1.0 && localMat[15]==1.0);
check(!model.exportNodeWorldMatrix(0,shortMat));
check(model.setSkin(0,2,[1.0,0.0,0.5,0.5,0.0,1.0]));
check(model.nodes()==3);
check(model.setBoneParent(0,1,0));
check(model.nodeParent(1)==0 && model.nodeParent(2)==1);
check(model.nodeMeshes(2)==0);
check(model.setBonePose(0,0,2.0,0.0,0.0,0.0,0.0,0.0));
check(model.setBonePose(0,1,0.0,3.0,0.0,0.0,0.0,0.0));
check(model.exportNodeLocalMatrix(2,localMat));
check(Math.fabs(localMat[3])<0.00001 && Math.fabs(localMat[7]-3.0)<0.00001);
check(model.exportNodeWorldMatrix(2,worldMat));
check(Math.fabs(worldMat[3]-2.0)<0.00001 && Math.fabs(worldMat[7]-3.0)<0.00001);
check(!model.exportNodeWorldMatrix(3,worldMat));
check(Math.fabs(worldMat[3]-2.0)<0.00001);
check(model.resetPose(0));
check(model.save("scenehierarchy/model.gltf"));
Model3D imported;
check(imported.load("scenehierarchy/model.gltf"));
check(imported.nodes()>=3);
0 => int attached;
for(0 => int i; i<imported.nodes(); i++) {
    for(0 => int j; j<imported.nodeMeshes(i); j++) {
        if(imported.nodeMeshAt(i,j)==0) attached++;
    }
}
check(attached==1);
check(imported.exportNodeWorldMatrix(0,worldMat));
imported.clear();
check(imported.nodes()==-1);
""",33,p)


    run("model", """
Model3D model;
float props[6];
float small[3];
check(!model.exportMaterial(0,props));
check(model.baseColorTextures(0)==-1);
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]));
check(model.addMaterial("surface",0.2,0.4,0.6,0.75)==1);
check(model.assignMaterial(0,1));
check(model.exportMaterial(model.materialAt(0),props));
check(Math.fabs(props[0]-0.2)<0.00001 && Math.fabs(props[1]-0.4)<0.00001 && Math.fabs(props[2]-0.6)<0.00001);
check(Math.fabs(props[3]-0.75)<0.00001);
check(props[4]==0.0 && props[5]==1.0);
check(model.baseColorTextures(1)==0);
check(!model.exportMaterial(1,small));
check(!model.exportMaterial(999,props));
check(Math.fabs(props[0]-0.2)<0.00001);
check(model.baseColorTextures(-1)==-1);
check(model.save("materialprops/model.gltf"));
Model3D imported;
check(imported.load("materialprops/model.gltf"));
check(imported.exportMaterial(imported.materialAt(0),props));
check(Math.fabs(props[0]-0.2)<0.00001 && Math.fabs(props[2]-0.6)<0.00001);
check(imported.baseColorTextures(imported.materialAt(0))==0);
""",19,p)


    (p/"texmodel").mkdir()
    (p/"texmodel"/"images").mkdir()
    (p/"texmodel"/"images"/"albedo.ppm").write_bytes(b"P6\n1 1\n255\n\xff\x00\x00")
    (p/"texmodel"/"surface.mtl").write_text("newmtl surface\nKd 1 1 1\nmap_Kd images/albedo.ppm\n")
    (p/"texmodel"/"mesh.obj").write_text("mtllib surface.mtl\nv 0 0 0\nv 1 0 0\nv 0 1 0\nvt 0 0\nvt 1 0\nvt 0 1\nusemtl surface\nf 1/1 2/2 3/3\n")
    (p/"texmodel"/"missing.mtl").write_text("newmtl surface\nmap_Kd missing.png\n")
    (p/"texmodel"/"missing.obj").write_text((p/"texmodel"/"mesh.obj").read_text().replace("surface.mtl","missing.mtl"))
    (p/"texmodel"/"escape.mtl").write_text("newmtl surface\nmap_Kd ../triangle.obj\n")
    (p/"texmodel"/"escape.obj").write_text((p/"texmodel"/"mesh.obj").read_text().replace("surface.mtl","escape.mtl"))
    run("model", """
Model3D model;
check(model.baseColorTexturePath(0,0)=="");
check(model.load("texmodel/mesh.obj"));
model.materialAt(0) => int mat;
check(model.baseColorTextures(mat)==1);
model.baseColorTexturePath(mat,0) => string path;
check(path!="");
check(path.find("albedo.ppm")>=0);
check(model.baseColorTexturePath(mat,-1)=="");
check(model.baseColorTexturePath(mat,1)=="");
check(model.baseColorTexturePath(-1,0)=="");
check(!model.load("missing.obj"));
check(model.baseColorTexturePath(mat,0)==path);
check(model.load("texmodel/missing.obj"));
check(model.baseColorTextures(model.materialAt(0))==1);
check(model.baseColorTexturePath(model.materialAt(0),0)=="");
check(model.load("texmodel/escape.obj"));
check(model.baseColorTexturePath(model.materialAt(0),0)=="");
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]));
check(model.baseColorTexturePath(0,0)=="");
model.clear();
check(model.baseColorTexturePath(0,0)=="");
""",18,p)


    import base64, struct
    png=base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR9sAAAAASUVORK5CYII=")
    geom=struct.pack("<9f6f3H",0,0,0,1,0,0,0,1,0,0,0,1,0,0,1,0,1,2)
    embedded={"asset":{"version":"2.0"},"buffers":[{"byteLength":len(geom),"uri":"data:application/octet-stream;base64,"+base64.b64encode(geom).decode()}],
      "bufferViews":[{"buffer":0,"byteOffset":0,"byteLength":36,"target":34962},{"buffer":0,"byteOffset":36,"byteLength":24,"target":34962},{"buffer":0,"byteOffset":60,"byteLength":6,"target":34963}],
      "accessors":[{"bufferView":0,"componentType":5126,"count":3,"type":"VEC3","min":[0,0,0],"max":[1,1,0]},{"bufferView":1,"componentType":5126,"count":3,"type":"VEC2"},{"bufferView":2,"componentType":5123,"count":3,"type":"SCALAR"}],
      "images":[{"uri":"data:image/png;base64,"+base64.b64encode(png).decode()}],"textures":[{"source":0}],
      "materials":[{"pbrMetallicRoughness":{"baseColorTexture":{"index":0}}}],
      "meshes":[{"primitives":[{"attributes":{"POSITION":0,"TEXCOORD_0":1},"indices":2,"material":0}]}],"nodes":[{"mesh":0}],"scenes":[{"nodes":[0]}],"scene":0}
    (p/"embedded.gltf").write_text(json.dumps(embedded),encoding="utf-8")
    run("model", """
Model3D model;
check(model.embeddedBaseColorFormat(0,0)=="");
check(!model.exportEmbeddedBaseColor(0,0,"embedded.png"));
check(model.load("embedded.gltf"));
model.materialAt(0) => int mat;
check(model.baseColorTextures(mat)==1);
check(model.baseColorTexturePath(mat,0)=="");
check(model.embeddedBaseColorFormat(mat,0)=="png");
check(model.embeddedBaseColorFormat(mat,1)=="");
check(model.embeddedBaseColorFormat(-1,0)=="");
check(!model.exportEmbeddedBaseColor(mat,0,"embedded.jpg"));
check(!model.exportEmbeddedBaseColor(mat,1,"wrong.png"));
check(model.exportEmbeddedBaseColor(mat,0,"embedded.png"));
check(!model.exportEmbeddedBaseColor(mat,0,"embedded.png"));
check(!model.exportEmbeddedBaseColor(mat,0,"missing/embedded.png"));
check(model.load("triangle.obj"));
check(model.embeddedBaseColorFormat(model.materialAt(0),0)=="");
""",15,p)
    assert (p/"embedded.png").read_bytes()==png
    assert not (p/"embedded.jpg").exists()
    assert not (p/"wrong.png").exists()


    (p/"lighting.mtl").write_text("newmtl surface\nKd 0.2 0.4 0.6\nKs 0.1 0.3 0.5\nKe 0.1 0.2 0.3\nNs 32\nd 0.5\n")
    (p/"lighting.obj").write_text("mtllib lighting.mtl\nv 0 0 0\nv 1 0 0\nv 0 1 0\nusemtl surface\nf 1 2 3\n")
    run("model", """
Model3D model;
float lighting[8];
float props[6];
float small[3];
check(!model.exportMaterialLighting(0,lighting));
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]));
check(model.addMaterial("surface",0.2,0.4,0.6,0.5)==1);
check(model.exportMaterialLighting(1,lighting));
check(lighting[0]==0.0 && lighting[1]==0.0 && lighting[2]==0.0);
check(Math.fabs(lighting[3]-0.2)<0.00001 && lighting[6]==64.0 && lighting[7]==0.0);
check(!model.exportMaterialLighting(1,small));
check(!model.exportMaterialLighting(-1,lighting));
check(lighting[6]==64.0);
check(model.load("lighting.obj"));
model.materialAt(0) => int mat;
check(model.exportMaterialLighting(mat,lighting));
check(Math.fabs(lighting[0]-0.1)<0.00001 && Math.fabs(lighting[2]-0.3)<0.00001);
check(Math.fabs(lighting[3]-0.1)<0.00001 && Math.fabs(lighting[5]-0.5)<0.00001);
check(Math.fabs(lighting[6]-32.0)<0.00001);
check(model.exportMaterial(mat,props));
check(Math.fabs(props[3]-0.5)<0.00001);
""",16,p)


    run("model", """
Model3D model;
float values[10];
float small[3];
check(!model.exportNodeTRS(0,values));
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]));
check(model.exportNodeTRS(0,values));
check(values[0]==0.0 && values[6]==1.0 && values[7]==1.0 && values[8]==1.0 && values[9]==1.0);
check(!model.exportNodeTRS(0,small));
check(model.setSkin(0,1,[1.0,1.0,1.0]));
check(model.setBonePose(0,0,2.0,3.0,4.0,0.0,0.0,90.0));
check(model.exportNodeTRS(1,values));
check(Math.fabs(values[0]-2.0)<0.00001 && Math.fabs(values[1]-3.0)<0.00001 && Math.fabs(values[2]-4.0)<0.00001);
check(Math.fabs(Math.fabs(values[5])-0.70710678)<0.00001 && Math.fabs(Math.fabs(values[6])-0.70710678)<0.00001);
check(!model.exportNodeTRS(2,values));
check(Math.fabs(values[0]-2.0)<0.00001);
check(model.resetPose(0));
check(model.exportNodeTRS(1,values));
check(Math.fabs(values[0])<0.00001 && Math.fabs(values[6]-1.0)<0.00001);
check(model.load("scenehierarchy/model.gltf"));
check(model.exportNodeTRS(0,values));
""",17,p)


    run("model", """
Model3D model;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[0.0,2.0] @=> float times[];
[0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0] @=> float a[];
[0.0,0.0,0.0,0.0,0.0,0.0,4.0,0.0,0.0,0.0,0.0,0.0] @=> float b[];
float out[9];
check(model.playbackClip()==-1);
check(!model.advanceAnimation(1.0));
check(model.createMesh(xyz,tris));
check(model.setSkin(0,1,[1.0,1.0,1.0]));
check(model.addAnimation(0,"idle",times,a)==0);
check(model.addAnimation(0,"move",times,b)==1);
check(!model.playAnimation(2,0));
check(model.playAnimation(1,0));
check(model.playbackClip()==1 && model.playbackTime()==0.0);
check(model.playbackSpeed(2.0));
check(!model.playbackSpeed(0.0));
check(model.advanceAnimation(0.25));
check(Math.fabs(model.playbackTime()-0.5)<0.00001);
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-1.0)<0.00001);
check(model.pauseAnimation(1));
check(model.advanceAnimation(1.0) && Math.fabs(model.playbackTime()-0.5)<0.00001);
check(model.pauseAnimation(0));
check(!model.advanceAnimation(-1.0));
check(model.advanceAnimation(2.0) && model.playbackEnded());
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-4.0)<0.00001);
check(model.seekAnimation(0.5) && !model.playbackEnded());
check(model.playAnimation(1,1));
check(model.advanceAnimation(2.5) && Math.fabs(model.playbackTime()-0.5)<0.00001);
check(model.playAnimation(0,0));
check(model.fadeAnimation(1,1.0));
check(!model.fadeAnimation(1,1.0));
check(!model.seekAnimation(0.1));
check(model.advanceAnimation(0.5));
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-0.5)<0.00001);
check(model.advanceAnimation(0.5) && model.playbackClip()==1);
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-2.0)<0.00001);
model.stopAnimation();
check(model.playbackClip()==-1 && model.playbackTime()==-1.0);
check(model.exportPosedVertices(0,out) && Math.fabs(out[0]-2.0)<0.00001);
check(model.playAnimation(1,0));
check(model.load("triangle.obj") && model.playbackClip()==-1);
""",35,p)

    run("midi", """
MidiSequence seq;
float small[2];
check(seq.renderFrames(8000)==-1);
check(!seq.renderSamples(8000,small));
check(seq.create(480,120.0));
check(seq.addNote(0,0,480,0,69,127));
check(seq.renderFrames(8000)==4000);
float pcm[4000];
check(seq.renderSamples(8000,pcm));
check(pcm[0]==0.0 && pcm[3999]==0.0);
check(Math.fabs(pcm[100])<0.00001);
check(Math.fabs(pcm[105]-0.25*Math.sin(2.0*Math.pi*440.0*105.0/8000.0))<0.00001);
check(!seq.renderSamples(8000,small));
check(seq.renderFrames(7999)==-1);
check(seq.addTempo(240,60.0));
check(seq.renderFrames(8000)==6000);
float slow[6000];
check(seq.renderSamples(8000,slow));
check(seq.addNote(0,480,480,0,69,64));
check(seq.renderFrames(8000)==14000);
float combined[14000];
check(seq.renderSamples(8000,combined));
check(Math.fabs(combined[6105]-0.25*64.0/127.0*Math.sin(2.0*Math.pi*440.0*105.0/8000.0))<0.00001);
check(seq.addNote(0,960,480,9,36,100));
check(seq.renderFrames(8000)==-1);
check(!seq.renderSamples(8000,combined));
""",21,p)

    run("midi", """
MidiSequence seq;
check(seq.create(480,120.0));
check(seq.addNote(0,0,480,0,60,100));
check(seq.addNote(0,480,480,0,60,90));
check(seq.notes(0)==2);
check(seq.noteLength(0,0)==480 && seq.noteLength(0,1)==480);
check(seq.renderFrames(8000)==8000);
float pcm[8000];
check(seq.renderSamples(8000,pcm));
check(pcm[3999]==0.0 && pcm[4000]==0.0);
check(seq.addNote(0,240,480,0,60,80));
check(seq.notes(0)==-1);
check(seq.renderFrames(8000)==-1);
check(!seq.renderSamples(8000,pcm));
""",12,p)

    run("audio", """
AudioBuffer audio;
int pixels[4*5*4];
check(!audio.exportWaveform(0,4,5,pixels));
check(audio.importSamples(8000,1,[-1.0,1.0,0.0,0.0]));
check(audio.exportWaveform(0,4,5,pixels));
check(pixels[(4*4)*4]==255 && pixels[4]==255);
check(pixels[(2*4+2)*4]==255 && pixels[(2*4+3)*4]==255);
check(pixels[0]==0 && pixels[3]==255);
check(!audio.exportWaveform(1,4,5,pixels));
check(!audio.exportWaveform(0,3,5,pixels));
check(pixels[0]==0 && pixels[3]==255);
check(audio.create(64,8000,1));
int spec[17*4];
check(audio.exportSpectrogram(0,1,32,-80.0,spec));
check(spec[0]==0 && spec[3]==255 && spec[64]==0);
for(0=>int i;i<64;i++) audio.setSample(i,0,Math.sin(2.0*Math.pi*4.0*i/32.0));
check(audio.exportSpectrogram(0,1,32,-80.0,spec));
check(spec[(16-4)*4]>250);
check(spec[(16-4)*4]>spec[(16-8)*4]);
check(!audio.exportSpectrogram(0,1,31,-80.0,spec));
check(!audio.exportSpectrogram(0,1,32,0.0,spec));
check(!audio.exportSpectrogram(1,1,32,-80.0,spec));
check(spec[(16-4)*4]>250);
0.0=>audio.gain;
check(audio.exportSpectrogram(0,1,32,-80.0,spec));
check(spec[(16-4)*4]==0);
""",21,p)

    run("audio", """
AudioBuffer audio;
float bounds[4];
check(!audio.exportEnvelope(0,2,bounds));
check(audio.importSamples(8000,1,[-1.0,0.5,0.25,1.0]));
check(audio.exportEnvelope(0,2,bounds));
check(bounds[0]==-1.0 && bounds[1]==0.5);
check(bounds[2]==0.25 && bounds[3]==1.0);
check(!audio.exportEnvelope(1,2,bounds));
check(!audio.exportEnvelope(0,3,bounds));
check(!audio.exportEnvelope(0,0,bounds));
check(bounds[0]==-1.0 && bounds[3]==1.0);
0.5=>audio.gain;
check(audio.exportEnvelope(0,2,bounds));
check(bounds[0]==-0.5 && bounds[3]==0.5);
float repeated[16];
check(audio.exportEnvelope(0,8,repeated));
check(repeated[0]==-0.5 && repeated[3]==-0.5 && repeated[15]==0.5);
""",13,p)

    run("vector", """
VectorImage image;
[-1.0,1.0,0.0,0.0] @=> float bounds[];
check(image.importWaveform(4,5,bounds,0xff0000,1.0));
check(image.loaded() && image.shapes()==1);
int pixels[80];
check(image.exportPixels(4,5,pixels));
check(pixels[0]==255 && pixels[3]==255 && pixels[11]==0);
check(pixels[(2*4+2)*4]==255 && pixels[(2*4+2)*4+3]==255);
2.0=>image.x;
check(!image.importWaveform(0,5,bounds,0xff0000,1.0));
check(!image.importWaveform(4,5,[1.0,-1.0],0xff0000,1.0));
check(!image.importWaveform(4,5,[-2.0,1.0],0xff0000,1.0));
check(!image.importWaveform(4,5,[0.0],0xff0000,1.0));
check(!image.importWaveform(4,5,bounds,-1,1.0));
check(!image.importWaveform(4,5,bounds,0xff0000,2.0));
check(image.x()==2.0 && image.shapes()==1);
check(image.importWaveform(4,5,bounds,0xff0000,1.0));
check(image.x()==0.0 && image.shapes()==1);
check(image.removeShape(0) && image.shapes()==0);
""",15,p)

    run("raster", """
RasterImage image;
float mono[4];
float stereo[8];
check(!image.exportAudioSamples(1,mono));
check(image.importPixels(2,2,[0,0,0,255,255,255,255,255,255,0,0,255,0,255,0,0]));
check(image.exportAudioSamples(1,mono));
check(Math.fabs(mono[0]+1.0)<0.00001 && Math.fabs(mono[1]-1.0)<0.00001);
check(Math.fabs(mono[2]+0.5748)<0.00001 && mono[3]==0.0);
check(image.exportAudioSamples(2,stereo));
check(stereo[0]==-1.0 && stereo[1]==-1.0 && stereo[2]==1.0 && stereo[3]==1.0);
check(stereo[4]==0.0 && stereo[5]==-1.0 && stereo[6]==0.0 && stereo[7]==0.0);
check(!image.exportAudioSamples(0,mono));
check(!image.exportAudioSamples(3,mono));
check(!image.exportAudioSamples(2,mono));
check(mono[0]==-1.0 && mono[1]==1.0);
0.0=>image.opacity;
check(image.exportAudioSamples(1,mono));
check(mono[0]==0.0 && mono[1]==0.0 && mono[2]==0.0 && mono[3]==0.0);
image.reset();
0.0=>image.red;
check(image.exportAudioSamples(1,mono));
check(Math.fabs(mono[2]+1.0)<0.00001);
check(image.pixelAt(0,1,0)==255);
image.clear();
check(!image.exportAudioSamples(1,mono));
check(Math.fabs(mono[2]+1.0)<0.00001);
""",19,p)

    run("model", """
Model3D model;
check(!model.createSilhouette(0,1,[255],128,2.0));
check(!model.createSilhouette(1,1,[0],128,2.0));
check(!model.createSilhouette(1,1,[256],128,2.0));
check(!model.createSilhouette(1,1,[255],0,2.0));
check(!model.createSilhouette(1,1,[255],256,2.0));
check(!model.createSilhouette(1,1,[255],128,0.0));
check(!model.createSilhouette(2,1,[255],128,2.0));
check(model.createSilhouette(1,1,[255],128,2.0));
check(model.loaded() && model.meshVertices(0)==24 && model.faces(0)==12);
check(model.hasNormals(0));
check(model.vertexAt(0,0,0)==-0.5 && model.vertexAt(0,0,1)==-0.5);
check(model.vertexAt(0,0,2)==1.0);
float normals[72];
check(model.exportNormals(0,normals));
check(normals[0]==0.0 && normals[1]==0.0 && normals[2]==1.0);
check(normals[12]==0.0 && normals[13]==0.0 && normals[14]==-1.0);
check(!model.createSilhouette(1,1,[127],128,1.0));
check(model.meshVertices(0)==24 && model.faces(0)==12);
check(model.createSilhouette(2,1,[128,255],128,1.0));
check(model.meshVertices(0)==40 && model.faces(0)==20);
check(model.createSilhouette(3,3,[255,255,255,255,0,255,255,255,255],128,1.0));
check(model.faces(0)==64 && model.meshVertices(0)==128);
check(model.createSilhouette(2,2,[255,0,0,255],128,1.0));
check(model.faces(0)==24);
""",23,p)

    run("vector", """
VectorImage image;
int alpha[4];
check(!image.exportAlpha(2,2,alpha));
check(image.create(2,2));
check(image.addRect(0.0,0.0,1.0,2.0,0xffffff,1.0));
check(image.exportAlpha(2,2,alpha));
check(alpha[0]==255 && alpha[1]==0 && alpha[2]==255 && alpha[3]==0);
check(!image.exportAlpha(1,2,alpha));
check(alpha[0]==255 && alpha[1]==0);
0.0=>image.opacity;
check(image.exportAlpha(2,2,alpha));
check(alpha[0]==0 && alpha[2]==0);
""",9,p)

    run("vector", """
VectorImage image;
check(!image.importPixels(0,2,[0,0,0,255]));
check(image.importPixels(3,2,[255,0,0,255,255,0,0,255,0,0,255,255,0,0,0,0,0,255,0,255,0,255,0,255]));
check(image.shapes()==3);
int rgba[24];
check(image.exportPixels(3,2,rgba));
check(rgba[0]==255 && rgba[4]==255 && rgba[8]==0 && rgba[10]==255);
check(rgba[15]==0 && rgba[17]==255 && rgba[21]==255);
2.0=>image.x;
check(!image.importPixels(3,2,[0,0,0,255]));
check(!image.importPixels(1,1,[256,0,0,255]));
check(!image.importPixels(1,1,[0,0,0,-1]));
check(image.x()==2.0 && image.shapes()==3);
check(image.importPixels(1,1,[255,0,0,128]));
check(image.x()==0.0 && image.shapes()==1);
int one[4];
check(image.exportPixels(1,1,one));
check(one[0]==255 && one[3]==128);
check(image.importPixels(1,1,[255,0,0,0]));
check(image.loaded() && image.shapes()==0);
check(image.exportPixels(1,1,one));
check(one[0]==0 && one[3]==0);
""",18,p)

    run("raster", """
RasterImage image;
float heights[4];
check(!image.exportHeightmap(heights));
check(image.importPixels(2,2,[0,0,0,255,255,255,255,255,255,0,0,255,255,255,255,0]));
check(image.exportHeightmap(heights));
check(heights[0]==0.0 && Math.fabs(heights[1]-1.0)<0.00001);
check(Math.fabs(heights[2]-0.2126)<0.00001 && heights[3]==0.0);
float small[3];
check(!image.exportHeightmap(small));
check(Math.fabs(heights[2]-0.2126)<0.00001);
0.0=>image.opacity;
check(image.exportHeightmap(heights));
check(heights[0]==0.0 && heights[1]==0.0 && heights[2]==0.0 && heights[3]==0.0);
check(image.pixelAt(1,0,0)==255);
""",10,p)

    run("model", """
Model3D model;
check(!model.createHeightmap(1,2,[0.0,1.0],1.0,1.0));
check(!model.createHeightmap(2,2,[0.0,1.0],1.0,1.0));
check(!model.createHeightmap(2,2,[0.0,0.0,0.0,1.1],1.0,1.0));
check(!model.createHeightmap(2,2,[0.0,0.0,0.0,1.0],0.0,1.0));
check(!model.createHeightmap(2,2,[0.0,0.0,0.0,1.0],1.0,-1.0));
check(model.createHeightmap(2,2,[0.0,0.0,0.0,0.0],2.0,4.0));
check(model.meshVertices(0)==4 && model.faces(0)==2);
check(model.vertexAt(0,0,0)==-1.0 && model.vertexAt(0,0,1)==1.0);
check(model.vertexAt(0,3,0)==1.0 && model.vertexAt(0,3,1)==-1.0);
check(model.hasNormals(0));
float normals[12];
check(model.exportNormals(0,normals));
check(normals[0]==0.0 && normals[1]==0.0 && normals[2]==1.0);
float uv[8];
check(model.exportUV(0,uv));
check(uv[0]==0.0 && uv[1]==1.0 && uv[6]==1.0 && uv[7]==0.0);
check(model.createHeightmap(2,2,[0.0,1.0,0.0,1.0],2.0,4.0));
check(model.vertexAt(0,1,2)==4.0 && model.vertexAt(0,2,2)==0.0);
check(model.exportNormals(0,normals));
check(Math.fabs(normals[0]+0.89442719)<0.00001 && Math.fabs(normals[2]-0.44721359)<0.00001);
check(!model.createHeightmap(513,2,[0.0],1.0,1.0));
check(model.vertexAt(0,1,2)==4.0);
check(model.createHeightmap(3,2,[0.0,0.0,0.0,0.0,0.0,0.0],1.0,0.0));
check(model.meshVertices(0)==6 && model.faces(0)==4);
""",22,p)

    run("model", """
Model3D model;
int pixels[64];
check(!model.renderOrthographic(0,4,4,2.0,0xffffff,pixels));
check(model.createMesh([-1.0,-1.0,0.0,1.0,-1.0,0.0,1.0,1.0,0.0,-1.0,1.0,0.0],[0,1,2,0,2,3]));
check(model.renderOrthographic(0,4,4,2.0,0xff8040,pixels));
check(pixels[0]==255 && pixels[1]==128 && pixels[2]==64 && pixels[3]==255);
check(pixels[60]==255 && pixels[63]==255);
check(!model.renderOrthographic(-1,4,4,2.0,0xffffff,pixels));
check(!model.renderOrthographic(0,0,4,2.0,0xffffff,pixels));
check(!model.renderOrthographic(0,4,4,0.0,0xffffff,pixels));
check(!model.renderOrthographic(0,4,4,2.0,-1,pixels));
check(!model.renderOrthographic(0,2,2,2.0,0xffffff,pixels));
check(pixels[0]==255 && pixels[1]==128);
check(model.renderOrthographic(0,4,4,4.0,0xffffff,pixels));
check(pixels[3]==0 && pixels[23]==255 && pixels[63]==0);
4.0=>model.x;
check(model.renderOrthographic(0,4,4,2.0,0xffffff,pixels));
check(pixels[3]==0 && pixels[23]==0 && pixels[63]==0);
model.reset();
check(model.createMesh([-1.0,-1.0,1.0,1.0,-1.0,1.0,1.0,1.0,1.0,-1.0,1.0,1.0,-1.0,-1.0,0.0,1.0,-1.0,0.0,1.0,1.0,0.0,-1.0,1.0,0.0],[0,1,2,0,2,3,4,6,5,4,7,6]));
check(model.renderOrthographic(0,4,4,2.0,0xffffff,pixels));
check(pixels[20]==255 && pixels[23]==255);
check(model.createMesh([-1.0,-1.0,0.0,1.0,-1.0,0.0,1.0,1.0,0.0,-1.0,1.0,0.0],[0,2,1,0,3,2]));
check(model.renderOrthographic(0,4,4,2.0,0xffffff,pixels));
check(pixels[20]==64 && pixels[23]==255);
check(model.load("triangle.obj"));
check(model.renderOrthographic(0,4,4,2.0,0xffffff,pixels));
check(pixels[23]==0 && pixels[27]==255);
check(pixels[59]==0);
""",25,p)

    run("model", """
Model3D model;
float projected[14];
check(!model.projectTriangles(0,8,8,2.0,0xffffff,projected));
check(model.createMesh([-1.0,-1.0,1.0,1.0,-1.0,1.0,-1.0,1.0,1.0,-1.0,-1.0,0.0,-1.0,1.0,0.0,1.0,-1.0,0.0],[0,1,2,3,4,5]));
check(model.projectTriangles(0,8,8,2.0,0xffffff,projected));
check(projected[0]==0.0 && projected[1]==8.0 && projected[2]==0.0 && projected[3]==0.0);
check(projected[6]==4210752.0 && projected[13]==16777215.0);
check(projected[7]==0.0 && projected[8]==8.0 && projected[9]==8.0 && projected[10]==8.0);
check(!model.projectTriangles(-1,8,8,2.0,0xffffff,projected));
check(!model.projectTriangles(0,0,8,2.0,0xffffff,projected));
check(!model.projectTriangles(0,8,8,0.0,0xffffff,projected));
check(!model.projectTriangles(0,8,8,2.0,-1,projected));
float small[7];
check(!model.projectTriangles(0,8,8,2.0,0xffffff,small));
check(projected[6]==4210752.0 && projected[13]==16777215.0);
0.5=>model.x;
check(model.projectTriangles(0,8,8,2.0,0xff0000,projected));
check(projected[0]==2.0 && projected[7]==2.0 && projected[13]==16711680.0);
check(model.load("triangle.obj"));
check(model.projectTriangles(0,8,8,2.0,0xffffff,small));
check(small[0]==4.0 && small[1]==4.0 && small[2]==8.0 && small[3]==4.0);
""",17,p)

    run("vector", """
VectorImage image;
[0.0,0.0,8.0,0.0,0.0,8.0,16711680.0,0.0,0.0,8.0,0.0,0.0,8.0,255.0] @=> float projected[];
check(image.importTriangles(8,8,projected));
check(image.shapes()==2);
int pixels[256];
check(image.exportPixels(8,8,pixels));
check(pixels[0]==0 && pixels[2]==255 && pixels[3]==255);
check(pixels[255]==0);
check(image.removeShape(1));
check(image.exportPixels(8,8,pixels));
check(pixels[0]==255 && pixels[2]==0 && pixels[3]==255);
2.0=>image.x;
check(!image.importTriangles(0,8,projected));
check(!image.importTriangles(8,8,[0.0,0.0]));
check(!image.importTriangles(8,8,[0.0,0.0,8.0,0.0,0.0,8.0,-1.0]));
check(!image.importTriangles(8,8,[0.0,0.0,8.0,0.0,0.0,8.0,1.5]));
check(image.x()==2.0 && image.shapes()==1);
check(image.importTriangles(8,8,[0.0,0.0,1.0,1.0,2.0,2.0,255.0]));
check(image.shapes()==0 && image.x()==0.0);
check(image.exportPixels(8,8,pixels));
check(pixels[3]==0);
""",17,p)

    run("model", """
Model3D model;
float pcm[5];
check(!model.exportAudioSamples(0,0,pcm));
check(model.createMesh([-2.0,0.0,5.0,0.0,2.0,5.0,2.0,0.0,5.0],[0,1,2]));
check(model.exportAudioSamples(0,0,pcm));
check(pcm[0]==-1.0 && pcm[2]==0.0 && pcm[4]==1.0);
check(pcm[1]==-0.5 && pcm[3]==0.5);
check(model.exportAudioSamples(0,1,pcm));
check(pcm[0]==-1.0 && pcm[1]==0.0 && pcm[2]==1.0 && pcm[3]==0.0 && pcm[4]==-1.0);
check(model.exportAudioSamples(0,2,pcm));
check(pcm[0]==0.0 && pcm[2]==0.0 && pcm[4]==0.0);
check(!model.exportAudioSamples(-1,0,pcm));
check(!model.exportAudioSamples(0,-1,pcm));
check(!model.exportAudioSamples(0,3,pcm));
check(pcm[0]==0.0 && pcm[4]==0.0);
float exact[3];
check(model.exportAudioSamples(0,0,exact));
check(exact[0]==-1.0 && exact[1]==0.0 && exact[2]==1.0);
float shortPCM[2];
check(model.exportAudioSamples(0,0,shortPCM));
check(shortPCM[0]==-1.0 && shortPCM[1]==1.0);
float one[1];
check(model.exportAudioSamples(0,0,one));
check(one[0]==-1.0);
float empty[0];
check(!model.exportAudioSamples(0,0,empty));
30.0=>model.rotationY;
check(model.exportAudioSamples(0,0,exact));
check(exact[0]==-1.0 && exact[2]==1.0);
check(model.vertexAt(0,0,0)==-2.0);
check(model.load("triangle.obj"));
check(model.exportAudioSamples(0,0,exact));
check(exact[0]==-1.0 && exact[1]==1.0 && exact[2]==-1.0);
model.clear();
check(!model.exportAudioSamples(0,0,exact));
check(exact[0]==-1.0 && exact[1]==1.0);
""",28,p)

    run("audio", """
AudioBuffer audio;
int pitches[4];
check(!audio.detectPitches(0,1024,0.02,0.9,pitches));
float pcm[4096];
for(0=>int i;i<2048;i++) 0.5*Math.sin(2.0*Math.pi*440.0*i/8000.0)=>pcm[i];
for(3072=>int i;i<4096;i++) 0.5*Math.sin(2.0*Math.pi*523.251*i/8000.0)=>pcm[i];
check(audio.importSamples(8000,1,pcm));
check(audio.detectPitches(0,1024,0.02,0.9,pitches));
check(pitches[0]==69 && pitches[1]==69 && pitches[2]==-1 && pitches[3]==72);
check(!audio.detectPitches(1,1024,0.02,0.9,pitches));
check(!audio.detectPitches(0,128,0.02,0.9,pitches));
check(!audio.detectPitches(0,1024,0.0,0.9,pitches));
check(!audio.detectPitches(0,1024,0.02,0.4,pitches));
int wrong[3];
check(!audio.detectPitches(0,1024,0.02,0.9,wrong));
check(pitches[0]==69 && pitches[3]==72);
0.0=>audio.gain;
check(audio.detectPitches(0,1024,0.02,0.9,pitches));
check(pitches[0]==-1 && pitches[1]==-1 && pitches[2]==-1 && pitches[3]==-1);
audio.reset();
check(audio.detectPitches(0,1024,0.02,0.9,pitches));
check(pitches[0]==69 && pitches[3]==72);
""",14,p)

    run("midi", """
MidiSequence seq;
check(seq.importPitches(480,120.0,0.125,0,100,[69,69,-1,72]));
check(seq.loaded() && seq.ticksPerQuarter()==480);
check(seq.notes(0)==2);
check(seq.noteLength(0,0)==240 && seq.noteLength(0,1)==120);
check(seq.renderFrames(8000)==4000);
check(!seq.importPitches(480,120.0,0.125,0,100,[69,128]));
check(!seq.importPitches(480,120.0,0.125,0,100,[-2]));
check(!seq.importPitches(0,120.0,0.125,0,100,[69]));
check(!seq.importPitches(480,0.0,0.125,0,100,[69]));
check(!seq.importPitches(480,120.0,0.0,0,100,[69]));
check(!seq.importPitches(480,120.0,0.125,16,100,[69]));
check(!seq.importPitches(480,120.0,0.125,0,0,[69]));
check(seq.notes(0)==2 && seq.noteLength(0,0)==240);
check(seq.importPitches(480,120.0,0.125,0,100,[-1,-1]));
check(seq.notes(0)==0);
check(seq.importPitches(480,120.0,0.125,0,100,[60,62,60]));
check(seq.notes(0)==3 && seq.noteLength(0,2)==120);
""",17,p)

    run("raster", """
RasterImage image;
int pitches[6];
check(!image.exportPitches(48,60,128,0,pitches));
check(image.importPixels(3,2,[0,0,0,255,255,255,255,255,255,0,0,255,0,255,0,255,0,0,255,127,255,255,255,128]));
check(image.exportPitches(48,60,128,0,pitches));
check(pitches[0]==48 && pitches[1]==60 && pitches[2]==51);
check(pitches[3]==57 && pitches[4]==-1 && pitches[5]==60);
check(image.exportPitches(48,60,128,1,pitches));
check(pitches[0]==48 && pitches[1]==57 && pitches[2]==60 && pitches[3]==-1 && pitches[4]==51 && pitches[5]==60);
check(image.exportPitches(48,60,128,2,pitches));
check(pitches[0]==48 && pitches[2]==51 && pitches[3]==60 && pitches[4]==-1 && pitches[5]==57);
check(!image.exportPitches(-1,60,128,0,pitches));
check(!image.exportPitches(48,128,128,0,pitches));
check(!image.exportPitches(60,48,128,0,pitches));
check(!image.exportPitches(48,60,0,0,pitches));
check(!image.exportPitches(48,60,256,0,pitches));
check(!image.exportPitches(48,60,128,3,pitches));
int small[5];
check(!image.exportPitches(48,60,128,0,small));
check(pitches[3]==60 && pitches[4]==-1 && pitches[5]==57);
check(image.exportPitches(64,64,128,0,pitches));
check(pitches[0]==64 && pitches[4]==-1 && pitches[5]==64);
0.0=>image.opacity;
check(image.exportPitches(48,60,128,0,pitches));
check(pitches[0]==-1 && pitches[5]==-1);
image.reset();
0.0=>image.red;
check(image.exportPitches(48,60,128,0,pitches));
check(pitches[2]==48);
check(image.pixelAt(2,0,0)==255);
""",24,p)

    run("vector", """
VectorImage image;
int pitches[6];
check(!image.exportPitches(3,2,48,60,128,0,pitches));
check(image.create(3,2));
check(image.addRect(0.0,0.0,1.0,1.0,0x000000,1.0));
check(image.addRect(1.0,0.0,1.0,1.0,0xffffff,1.0));
check(image.addRect(2.0,0.0,1.0,1.0,0xff0000,1.0));
check(image.addRect(0.0,1.0,1.0,1.0,0x00ff00,1.0));
check(image.addRect(2.0,1.0,1.0,1.0,0xffffff,0.5));
check(image.exportPitches(3,2,48,60,100,0,pitches));
check(pitches[0]==48 && pitches[1]==60 && pitches[2]==51);
check(pitches[3]==57 && pitches[4]==-1 && pitches[5]==60);
check(image.exportPitches(3,2,48,60,200,1,pitches));
check(pitches[0]==48 && pitches[1]==57 && pitches[2]==60 && pitches[3]==-1 && pitches[4]==51 && pitches[5]==-1);
check(image.exportPitches(3,2,48,60,100,2,pitches));
check(pitches[3]==60 && pitches[4]==-1 && pitches[5]==57);
check(!image.exportPitches(0,2,48,60,100,0,pitches));
check(!image.exportPitches(4096,4096,48,60,100,0,pitches));
check(!image.exportPitches(3,2,-1,60,100,0,pitches));
check(!image.exportPitches(3,2,48,128,100,0,pitches));
check(!image.exportPitches(3,2,60,48,100,0,pitches));
check(!image.exportPitches(3,2,48,60,0,0,pitches));
check(!image.exportPitches(3,2,48,60,256,0,pitches));
check(!image.exportPitches(3,2,48,60,100,3,pitches));
check(!image.exportPitches(2,2,48,60,100,0,pitches));
check(pitches[3]==60 && pitches[5]==57);
0.0=>image.opacity;
check(image.exportPitches(3,2,48,60,100,0,pitches));
check(pitches[0]==-1 && pitches[5]==-1);
image.reset();
check(image.exportPitches(3,2,64,64,100,0,pitches));
check(pitches[0]==64 && pitches[4]==-1 && pitches[5]==64);
check(image.shapes()==5);
""",29,p)

    run("model", """
Model3D model;
int pitches[5];
check(!model.exportPitches(0,0,48,60,pitches));
check(model.createMesh([-2.0,0.0,5.0,0.0,2.0,5.0,2.0,0.0,5.0],[0,1,2]));
check(model.exportPitches(0,0,48,60,pitches));
check(pitches[0]==48 && pitches[1]==51 && pitches[2]==54 && pitches[3]==57 && pitches[4]==60);
check(model.exportPitches(0,1,48,60,pitches));
check(pitches[0]==48 && pitches[1]==54 && pitches[2]==60 && pitches[3]==54 && pitches[4]==48);
check(model.exportPitches(0,2,48,61,pitches));
check(pitches[0]==55 && pitches[2]==55 && pitches[4]==55);
check(!model.exportPitches(-1,0,48,60,pitches));
check(!model.exportPitches(0,-1,48,60,pitches));
check(!model.exportPitches(0,3,48,60,pitches));
check(!model.exportPitches(0,0,-1,60,pitches));
check(!model.exportPitches(0,0,48,128,pitches));
check(!model.exportPitches(0,0,60,48,pitches));
check(pitches[0]==55 && pitches[4]==55);
int empty[0];
check(!model.exportPitches(0,0,48,60,empty));
int one[1];
check(model.exportPitches(0,0,48,60,one));
check(one[0]==48);
int two[2];
check(model.exportPitches(0,0,48,60,two));
check(two[0]==48 && two[1]==60);
check(model.exportPitches(0,0,64,64,pitches));
check(pitches[0]==64 && pitches[4]==64);
30.0=>model.rotationY;
check(model.exportPitches(0,0,48,60,pitches));
check(pitches[0]==48 && pitches[4]==60);
check(model.load("triangle.obj"));
int exact[3];
check(model.exportPitches(0,0,48,60,exact));
check(exact[0]==48 && exact[1]==60 && exact[2]==48);
model.clear();
check(!model.exportPitches(0,0,48,60,exact));
check(exact[0]==48 && exact[1]==60 && exact[2]==48);
""",29,p)

    run("video", """
@import "RasterIO";
VideoClip clip;
RasterImage image;
int pixels[64];
check(!clip.exportPixels(4,4,pixels));
check(clip.load("generated.mkv"));
check(clip.exportPixels(4,4,pixels));
check(pixels[0]==255 && pixels[1]==0 && pixels[2]==0 && pixels[3]==255);
check(pixels[60]==255 && pixels[63]==255);
check(clip.frameIndex()==0 && clip.width()==16 && clip.height()==16);
check(!clip.exportPixels(0,4,pixels));
check(!clip.exportPixels(8193,4,pixels));
check(!clip.exportPixels(8192,8192,pixels));
check(!clip.exportPixels(2,2,pixels));
check(pixels[0]==255 && pixels[63]==255);
check(image.importPixels(4,4,pixels));
check(image.width()==4 && image.height()==4);
check(image.pixelAt(3,3,0)==255);
check(clip.next()==1);
check(clip.exportPixels(4,4,pixels));
check(pixels[0]==0 && pixels[2]==255 && pixels[3]==255);
0.5=>clip.blue;
check(clip.exportPixels(4,4,pixels));
check(pixels[2]==128 && pixels[62]==128);
int nativePixels[1024];
check(clip.exportPixels(nativePixels));
check(nativePixels[2]==pixels[2]);
check(clip.exportPixels(16,16,nativePixels));
check(nativePixels[2]==128 && nativePixels[1023]==255);
check(clip.frameIndex()==1);
clip.clear();
check(!clip.exportPixels(4,4,pixels));
check(pixels[2]==128);
""",26,p)

    run("audio", """
AudioBuffer audio;
int pixels[24];
check(!audio.exportWaveform(0,0,2,2,3,pixels));
check(audio.importSamples(8000,1,[-1.0,1.0,0.0,0.0]));
check(audio.exportWaveform(0,0,2,2,3,pixels));
check(pixels[0]==0 && pixels[4]==255 && pixels[16]==255 && pixels[20]==0);
check(pixels[3]==255 && pixels[23]==255);
check(audio.exportWaveform(0,2,2,2,3,pixels));
check(pixels[0]==0 && pixels[4]==0 && pixels[8]==255 && pixels[12]==255 && pixels[16]==0);
check(!audio.exportWaveform(0,-1,2,2,3,pixels));
check(!audio.exportWaveform(0,3,2,2,3,pixels));
check(!audio.exportWaveform(0,0,0,2,3,pixels));
check(!audio.exportWaveform(1,0,2,2,3,pixels));
check(!audio.exportWaveform(0,0,2,3,3,pixels));
check(pixels[8]==255 && pixels[0]==0);
check(audio.exportWaveform(0,1,1,2,3,pixels));
check(pixels[0]==255 && pixels[4]==255 && pixels[8]==0);
0.0=>audio.gain;
check(audio.exportWaveform(0,0,2,2,3,pixels));
check(pixels[8]==255 && pixels[12]==255 && pixels[0]==0);
audio.reset();
check(audio.exportWaveform(0,0,4,2,3,pixels));
int whole[24];
check(audio.exportWaveform(0,2,3,whole));
check(whole[0]==pixels[0] && whole[8]==pixels[8] && whole[20]==pixels[20]);
check(audio.frames()==4 && audio.sampleAt(0,0)==-1.0);
""",21,p)

    run("video", """
@import "AudioIO";
AudioBuffer audio;
VideoWriter writer;
VideoClip clip;
VideoAudio soundtrack;
float source[8000];
for(0=>int i;i<4000;i++) 0.5=>source[i];
for(4000=>int i;i<8000;i++) -0.5=>source[i];
check(audio.importSamples(8000,1,source));
check(writer.openAV("waveform-animation.mkv",16,16,2,8000,1));
int pixels[1024];
float samples[4000];
for(0=>int i;i<2;i++) {
    check(audio.exportWaveform(0,i*4000,4000,16,16,pixels));
    check(audio.readSamples(i*4000,samples));
    check(writer.appendAV(pixels,samples));
}
check(writer.audioFrames()==8000 && writer.frames()==2);
check(writer.finish());
check(clip.load("waveform-animation.mkv"));
check(clip.exportPixels(pixels));
check(pixels[4*16*4]==255 && pixels[11*16*4]==0);
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(pixels[4*16*4]==0 && pixels[11*16*4]==255);
check(soundtrack.load("waveform-animation.mkv",0));
check(soundtrack.frames()==8000 && soundtrack.sampleRate()==8000);
check(soundtrack.exportSamples(source));
check(source[0]==0.5 && source[7999]==-0.5);
""",20,p)

    run("midi", """
MidiSequence seq;
int pixels[4096];
check(!seq.exportPianoRoll(8000,0,8,128,pixels));
check(seq.create(480,120.0));
check(seq.addNote(0,0,480,0,60,100));
check(seq.addNote(0,480,480,0,64,100));
check(seq.renderFrames(8000)==8000);
check(seq.exportPianoRoll(8000,0,8,128,pixels));
check(pixels[(67*8+1)*4]==255 && pixels[(67*8+1)*4+1]==192);
check(pixels[(63*8+5)*4]==48 && pixels[(63*8+5)*4+2]==192);
check(pixels[0]==255 && pixels[3]==255 && pixels[7]==255);
check(seq.exportPianoRoll(8000,4000,8,128,pixels));
check(pixels[(67*8+1)*4]==48 && pixels[(63*8+5)*4]==255);
check(pixels[4*4]==255 && pixels[4*4+1]==255);
check(seq.exportPianoRoll(8000,8000,8,128,pixels));
check(pixels[(63*8+5)*4]==48 && pixels[7*4]==255);
check(!seq.exportPianoRoll(7999,0,8,128,pixels));
check(!seq.exportPianoRoll(8000,-1,8,128,pixels));
check(!seq.exportPianoRoll(8000,8001,8,128,pixels));
check(!seq.exportPianoRoll(8000,0,8,127,pixels));
check(!seq.exportPianoRoll(8000,0,9,128,pixels));
check(pixels[(63*8+5)*4]==48 && pixels[7*4]==255);
12=>seq.transpose;
check(seq.exportPianoRoll(8000,0,8,128,pixels));
check(pixels[(55*8+1)*4]==255 && pixels[(67*8+1)*4]==0);
seq.reset();
check(seq.addTempo(480,60.0));
check(seq.renderFrames(8000)==12000);
check(seq.exportPianoRoll(8000,4000,8,128,pixels));
check(pixels[(63*8+5)*4]==255 && pixels[(67*8+1)*4]==48);
""",26,p)

    run("video", """
@import "MidiFileIO";
MidiSequence seq;
VideoWriter writer;
VideoClip clip;
VideoAudio soundtrack;
check(seq.create(480,120.0));
check(seq.addNote(0,0,480,0,60,100));
check(seq.addNote(0,480,480,0,64,100));
check(seq.renderFrames(8000)==8000);
float pcm[8000];
check(seq.renderSamples(8000,pcm));
check(writer.openAV("piano-roll-animation.mkv",8,128,2,8000,1));
int pixels[4096];
float samples[4000];
for(0=>int i;i<2;i++) {
    check(seq.exportPianoRoll(8000,i*4000,8,128,pixels));
    for(0=>int j;j<4000;j++) pcm[i*4000+j]=>samples[j];
    check(writer.appendAV(pixels,samples));
}
check(writer.frames()==2 && writer.audioFrames()==8000);
check(writer.finish());
check(clip.load("piano-roll-animation.mkv"));
check(clip.exportPixels(pixels));
check(pixels[(67*8+1)*4]==255 && pixels[(63*8+5)*4]==48);
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(pixels[(67*8+1)*4]==48 && pixels[(63*8+5)*4]==255);
check(soundtrack.load("piano-roll-animation.mkv",0));
check(soundtrack.frames()==8000 && soundtrack.sampleRate()==8000);
check(soundtrack.exportSamples(pcm));
check(Math.fabs(pcm[100])>0.001);
""",22,p)

    run("raster", """
RasterImage image;
int other[8];
int pixels[8];
check(!image.exportBlend(other,0.0,0,pixels));
check(image.importPixels(2,1,[255,0,0,255,255,0,0,0]));
[0,0,255,255,0,255,0,255] @=> int target[];
check(image.exportBlend(target,0.0,0,pixels));
check(pixels[0]==255 && pixels[2]==0 && pixels[3]==255);
check(pixels[4]==0 && pixels[5]==0 && pixels[7]==255);
check(image.exportBlend(target,0.5,0,pixels));
check(pixels[0]==128 && pixels[2]==128 && pixels[5]==128);
check(image.exportBlend(target,1.0,0,pixels));
check(pixels[2]==255 && pixels[5]==255);
check(image.exportBlend(target,0.0,0xffffff,pixels));
check(pixels[4]==255 && pixels[5]==255 && pixels[6]==255);
check(!image.exportBlend(target,-0.1,0,pixels));
check(!image.exportBlend(target,1.1,0,pixels));
check(!image.exportBlend(target,0.5,-1,pixels));
check(!image.exportBlend(target,0.5,0x1000000,pixels));
check(!image.exportBlend([1,2,3,4],0.5,0,pixels));
256=>target[7];
check(!image.exportBlend(target,0.5,0,pixels));
check(pixels[4]==255 && pixels[6]==255);
255=>target[7];
0.5=>image.red;
check(image.exportBlend(target,0.0,0,pixels));
check(pixels[0]==128 && image.pixelAt(0,0,0)==255);
check(image.exportBlend(target,0.5,0,target));
check(target[0]==64 && target[2]==128 && target[5]==128 && target[7]==255);
""",22,p)

    run("video", """
@import "RasterIO";
RasterImage image;
VideoWriter writer;
VideoClip clip;
check(image.create(16,16));
check(image.fill(255,0,0,255));
int target[1024];
int pixels[1024];
for(0=>int i;i<256;i++) { 255=>target[i*4+2]; 255=>target[i*4+3]; }
check(writer.open("raster-dissolve.mkv",16,16,3));
for(0=>int i;i<3;i++) {
    check(image.exportBlend(target,i/2.0,0,pixels));
    check(writer.appendFrame(pixels));
}
check(writer.frames()==3);
check(writer.finish());
check(clip.load("raster-dissolve.mkv"));
check(clip.exportPixels(pixels));
check(pixels[0]==255 && pixels[2]==0);
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(pixels[0]==128 && pixels[2]==128);
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(pixels[0]==0 && pixels[2]==255);
""",20,p)

    run("vector", """
VectorImage image;
int pixels[64];
check(!image.exportFrame(4,4,0,pixels));
check(image.create(4,4));
check(image.addRect(0.0,0.0,2.0,2.0,0xff0000,1.0));
check(image.exportFrame(4,4,0x0000ff,pixels));
check(pixels[0]==255 && pixels[2]==0 && pixels[3]==255);
check(pixels[60]==0 && pixels[62]==255 && pixels[63]==255);
0.5=>image.opacity;
check(image.exportFrame(4,4,0x0000ff,pixels));
check(pixels[0]>=127 && pixels[0]<=128 && pixels[2]>=127 && pixels[2]<=128 && pixels[3]==255);
0.0=>image.opacity;
check(image.exportFrame(4,4,0x123456,pixels));
check(pixels[0]==18 && pixels[1]==52 && pixels[2]==86 && pixels[3]==255);
image.reset();
2.0=>image.x;
check(image.exportFrame(4,4,0,pixels));
check(pixels[0]==0 && pixels[8]==255);
check(image.x()==2.0 && image.shapes()==1);
check(!image.exportFrame(0,4,0,pixels));
check(!image.exportFrame(4,4097,0,pixels));
check(!image.exportFrame(4096,4096,0,pixels));
check(!image.exportFrame(4,4,-1,pixels));
check(!image.exportFrame(4,4,0x1000000,pixels));
check(!image.exportFrame(2,2,0,pixels));
check(pixels[8]==255 && pixels[3]==255);
image.reset();
check(image.exportPixels(4,4,pixels));
check(pixels[63]==0);
check(image.exportFrame(4,4,0,pixels));
check(pixels[63]==255);
""",24,p)

    run("video", """
@import "VectorIO";
VectorImage image;
VideoWriter writer;
VideoClip clip;
check(image.create(16,16));
check(image.addRect(0.0,0.0,4.0,4.0,0xff0000,1.0));
check(writer.open("svg-animation.mkv",16,16,3));
int pixels[1024];
for(0=>int i;i<3;i++) {
    i*4.0=>image.x;
    check(image.exportFrame(16,16,0x0000ff,pixels));
    check(writer.appendFrame(pixels));
}
check(writer.frames()==3);
check(writer.finish());
check(clip.load("svg-animation.mkv"));
check(clip.exportPixels(pixels));
check(pixels[0]==255 && pixels[18]==255);
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(pixels[2]==255 && pixels[16]==255);
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(pixels[18]==255 && pixels[32]==255);
""",20,p)

    run("model", """
Model3D model;
int pixels[256];
check(!model.renderOrthographic(0,8,8,2.0,0xffffff,0x123456,pixels));
check(model.load("triangle.obj"));
check(model.renderOrthographic(0,8,8,2.0,0xffffff,0x123456,pixels));
check(pixels[0]==18 && pixels[1]==52 && pixels[2]==86 && pixels[3]==255);
check(pixels[115]==255 && pixels[112]==255);
check(pixels[59]==255);
int transparent[256];
check(model.renderOrthographic(0,8,8,2.0,0xffffff,transparent));
check(transparent[3]==0 && transparent[115]==255);
check(!model.renderOrthographic(-1,8,8,2.0,0xffffff,0,pixels));
check(!model.renderOrthographic(0,0,8,2.0,0xffffff,0,pixels));
check(!model.renderOrthographic(0,8,2049,2.0,0xffffff,0,pixels));
check(!model.renderOrthographic(0,8,8,0.0,0xffffff,0,pixels));
check(!model.renderOrthographic(0,8,8,2.0,-1,0,pixels));
check(!model.renderOrthographic(0,8,8,2.0,0xffffff,-1,pixels));
check(!model.renderOrthographic(0,8,8,2.0,0xffffff,0x1000000,pixels));
check(!model.renderOrthographic(0,4,4,2.0,0xffffff,0,pixels));
check(pixels[0]==18 && pixels[112]==255);
10.0=>model.x;
check(model.renderOrthographic(0,8,8,2.0,0xffffff,0x123456,pixels));
check(pixels[112]==18 && pixels[113]==52 && pixels[114]==86 && pixels[115]==255);
check(model.x()==10.0);
model.reset();
check(model.renderOrthographic(0,8,8,2.0,0xffffff,0,pixels));
check(pixels[112]==255 && pixels[0]==0 && pixels[3]==255);
check(model.vertexAt(0,1,0)==1.0);
""",23,p)

    run("video", """
@import "ModelIO";
Model3D model;
VideoWriter writer;
VideoClip clip;
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]));
check(writer.open("model-animation.mkv",16,16,2));
int pixels[1024];
check(model.renderOrthographic(0,16,16,2.0,0xffffff,0x123456,pixels));
check(writer.appendFrame(pixels));
10.0=>model.x;
check(model.renderOrthographic(0,16,16,2.0,0xffffff,0x123456,pixels));
check(writer.appendFrame(pixels));
check(writer.frames()==2);
check(writer.finish());
check(clip.load("model-animation.mkv"));
check(clip.exportPixels(pixels));
check(pixels[0]==18 && pixels[1]==52 && pixels[2]==86);
check(pixels[(7*16+8)*4]==255);
check(clip.next()==1);
check(clip.exportPixels(pixels));
check(pixels[(7*16+8)*4]==18 && pixels[(7*16+8)*4+3]==255);
""",15,p)

    run("video", """
@import "AudioIO";
VideoAudio source;
AudioBuffer audio;
float block[4000];
float stats[4];
float bad[3];
check(!source.readChannel(0,0,block));
check(!source.analyze(0,0,1,stats));
check(source.load("avwriter.mkv",0));
check(source.readChannel(0,0,block));
check(block[0]==0.25 && block[3999]==0.25);
check(source.readChannel(1,4000,block));
check(block[0]==-0.25 && block[3999]==-0.25);
check(source.readChannel(-1,0,block));
check(block[0]==-0.125 && block[3999]==-0.125);
check(!source.readChannel(-2,0,block));
check(!source.readChannel(2,0,block));
check(!source.readChannel(0,-1,block));
check(!source.readChannel(0,4001,block));
check(block[0]==-0.125);
check(source.analyze(0,0,8000,stats));
check(stats[0]==0.125 && stats[1]==0.25 && stats[2]==0.1875);
check(Math.fabs(stats[3]-Math.sqrt(0.0390625))<0.000001);
check(source.analyze(1,0,4000,stats));
check(stats[0]==-0.5 && stats[1]==-0.5 && stats[2]==-0.5 && stats[3]==0.5);
check(source.analyze(-1,4000,4000,stats));
check(stats[0]==-0.0625 && stats[1]==-0.0625 && stats[3]==0.0625);
check(!source.analyze(2,0,1,stats));
check(!source.analyze(0,-1,1,stats));
check(!source.analyze(0,0,0,stats));
check(!source.analyze(0,7999,2,stats));
check(!source.analyze(0,0,1,bad));
check(stats[0]==-0.0625 && stats[3]==0.0625);
check(audio.importSamples(source.sampleRate(),1,block));
check(audio.channels()==1 && audio.frames()==4000 && audio.sampleAt(0,0)==-0.125);
check(audio.save("videoaudio-mono-analysis.wav"));
check(source.frames()==8000 && source.channels()==2);
source.clear();
check(!source.analyze(0,0,1,stats));
""",32,p)
    assert writer_pcm("videoaudio-mono-analysis.wav")==struct.pack("<h",-4096)*4000

    run("video", """
@import "MidiFileIO";
@import "AudioIO";
VideoClip clip;
MidiSequence seq;
check(clip.framePitch(48,60,0.0)==-1);
check(clip.load("generated.mkv"));
check(clip.framePitch(48,60,0.0)==51);
check(clip.framePitch(48,60,0.3)==-2);
check(clip.framePitch(-1,60,0.0)==-1);
check(clip.framePitch(60,48,0.0)==-1);
check(clip.framePitch(48,128,0.0)==-1);
check(clip.framePitch(48,60,-0.1)==-1);
check(clip.framePitch(48,60,1.1)==-1);
check(clip.framePitch(64,64,0.0)==64);
check(clip.frameIndex()==0);
int pitches[2];
clip.framePitch(48,60,0.0)=>pitches[0];
check(clip.next()==1);
clip.framePitch(48,60,0.0)=>pitches[1];
check(pitches[0]==51 && pitches[1]==49);
check(seq.importPitches(480,120.0,0.5,0,100,pitches));
check(seq.notes(0)==2 && seq.noteLength(0,0)==480);
check(seq.save("video-visual.mid"));
0.0=>clip.blue;
check(clip.framePitch(48,60,0.0)==48);
check(clip.framePitch(48,60,0.01)==-2);
1.0=>clip.brightness;
check(clip.framePitch(48,60,0.0)==60);
check(clip.frameIndex()==1);
clip.clear();
check(clip.framePitch(48,60,0.0)==-1);
VideoWriter writer;
VideoAudio source;
AudioBuffer audio;
int pixels[1024];
for(0=>int i;i<256;i++) 255=>pixels[i*4+3];
float samples[4096];
for(0=>int i;i<4096;i++) 0.5*Math.sin(2.0*Math.pi*440.0*i/8000.0)=>samples[i];
check(writer.openAV("video-pitch-audio.mkv",16,16,2,8000,1));
float block[4000];
for(0=>int i;i<4000;i++) samples[i]=>block[i];
check(writer.appendAV(pixels,block));
check(writer.finish());
check(source.load("video-pitch-audio.mkv",0));
check(source.readChannel(0,0,block));
check(audio.importSamples(8000,1,block));
int detected[3];
check(audio.detectPitches(0,1024,0.02,0.9,detected));
check(detected[0]==69 && detected[1]==69 && detected[2]==69);
check(seq.importPitches(480,120.0,0.128,0,100,detected));
check(seq.notes(0)==1);
check(seq.save("video-audio.mid"));
""",32,p)

    run("video", """
@import "VectorIO";
VideoClip clip;
VectorImage image;
int pixels[64];
int rendered[64];
check(!clip.exportQuantized(4,4,2,pixels));
check(clip.load("generated.mkv"));
check(clip.exportQuantized(4,4,2,pixels));
check(pixels[0]==255 && pixels[1]==0 && pixels[2]==0 && pixels[3]==255);
check(pixels[60]==255 && pixels[63]==255);
check(image.importPixels(4,4,pixels));
check(image.shapes()==4);
check(image.exportPixels(4,4,rendered));
check(rendered[0]==255 && rendered[62]==0 && rendered[63]==255);
check(image.save("video-red.svg"));
0.4=>clip.red;
check(clip.exportQuantized(4,4,2,pixels));
check(pixels[0]==0 && pixels[3]==255);
check(clip.exportQuantized(4,4,3,pixels));
check(pixels[0]==128 && pixels[60]==128);
check(clip.exportQuantized(4,4,256,pixels));
check(pixels[0]==102);
check(!clip.exportQuantized(4,4,1,pixels));
check(!clip.exportQuantized(4,4,257,pixels));
check(!clip.exportQuantized(0,4,2,pixels));
check(!clip.exportQuantized(65,65,2,pixels));
check(!clip.exportQuantized(2,2,2,pixels));
check(pixels[0]==102 && pixels[63]==255);
check(clip.frameIndex()==0);
check(clip.next()==1);
check(clip.exportQuantized(4,4,4,pixels));
check(pixels[0]==0 && pixels[2]==255 && pixels[63]==255);
check(image.importPixels(4,4,pixels));
check(image.shapes()==4);
check(image.exportPixels(4,4,rendered));
check(rendered[2]==255 && rendered[60]==0 && rendered[63]==255);
check(image.save("video-blue.svg"));
check(clip.frameIndex()==1 && clip.width()==16 && clip.height()==16);
clip.clear();
check(!clip.exportQuantized(4,4,2,pixels));
check(pixels[2]==255);
""",34,p)

    run("video", """
@import "ModelIO";
VideoClip clip;
Model3D model;
float heights[6];
check(!clip.exportHeightmap(3,2,heights));
check(clip.load("generated.mkv"));
check(clip.exportHeightmap(3,2,heights));
check(Math.fabs(heights[0]-0.2126)<0.000001 && Math.fabs(heights[5]-0.2126)<0.000001);
check(model.createHeightmap(3,2,heights,2.0,10.0));
check(model.meshVertices(0)==6 && model.faces(0)==4);
check(Math.fabs(model.vertexAt(0,0,2)-2.126)<0.00001);
check(model.vertexAt(0,0,0)==-2.0 && model.vertexAt(0,0,1)==1.0);
check(model.hasNormals(0));
float normals[18];
check(model.exportNormals(0,normals));
check(Math.fabs(normals[2]-1.0)<0.000001);
check(!clip.exportHeightmap(1,6,heights));
check(!clip.exportHeightmap(513,2,heights));
check(!clip.exportHeightmap(2,2,heights));
check(Math.fabs(heights[0]-0.2126)<0.000001);
check(clip.frameIndex()==0 && clip.width()==16 && clip.height()==16);
0.0=>clip.red;
check(clip.exportHeightmap(3,2,heights));
check(heights[0]==0.0 && heights[5]==0.0);
check(Math.fabs(model.vertexAt(0,0,2)-2.126)<0.00001);
check(clip.next()==1);
check(clip.exportHeightmap(3,2,heights));
check(Math.fabs(heights[0]-0.0722)<0.000001 && Math.fabs(heights[5]-0.0722)<0.000001);
check(model.createHeightmap(3,2,heights,2.0,10.0));
check(Math.fabs(model.vertexAt(0,5,2)-0.722)<0.00001);
check(model.meshVertices(0)==6 && model.faces(0)==4);
1.0=>clip.brightness;
check(clip.exportHeightmap(3,2,heights));
check(Math.fabs(heights[0]-1.0)<0.000001 && Math.fabs(heights[5]-1.0)<0.000001);
check(model.createHeightmap(3,2,heights,2.0,10.0));
check(Math.fabs(model.vertexAt(0,5,2)-10.0)<0.00001);
check(clip.frameIndex()==1);
clip.clear();
check(!clip.exportHeightmap(3,2,heights));
check(Math.fabs(heights[0]-1.0)<0.000001);
""",32,p)

    run("video", """
VideoClip clip;
VideoClip result;
VideoWriter writer;
int pixels[1024];
int original[1024];
[1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0,0.0] @=> float identity[];
[-1.0,0.0,0.0,1.0,0.0,-1.0,0.0,1.0,0.0,0.0,-1.0,1.0] @=> float negative[];
[0.2126,0.7152,0.0722,0.0,0.2126,0.7152,0.0722,0.0,0.2126,0.7152,0.0722,0.0] @=> float gray[];
check(!clip.exportColorMatrix(16,16,identity,pixels));
check(clip.load("generated.mkv"));
check(clip.exportPixels(original));
check(clip.exportColorMatrix(16,16,identity,pixels));
check(pixels[0]==original[0] && pixels[2]==original[2] && pixels[1023]==255);
check(clip.exportColorMatrix(16,16,negative,pixels));
check(pixels[0]==0 && pixels[1]==255 && pixels[2]==255 && pixels[3]==255);
check(clip.exportColorMatrix(16,16,gray,pixels));
check(pixels[0]==54 && pixels[1]==54 && pixels[2]==54 && pixels[1023]==255);
check(!clip.exportColorMatrix(16,16,[1.0],pixels));
check(!clip.exportColorMatrix(0,16,identity,pixels));
check(!clip.exportColorMatrix(4096,4096,identity,pixels));
check(!clip.exportColorMatrix(8,8,identity,pixels));
9.0=>identity[0];
check(!clip.exportColorMatrix(16,16,identity,pixels));
check(pixels[0]==54 && pixels[3]==255);
1.0=>identity[0];
0.5=>clip.red;
check(clip.exportColorMatrix(16,16,identity,pixels));
check(pixels[0]==128 && pixels[2]==0);
clip.reset();
check(clip.frameIndex()==0);
check(writer.open("matrix-video.mkv",16,16,2));
check(clip.exportColorMatrix(16,16,negative,pixels));
check(writer.appendFrame(pixels));
check(clip.next()==1);
check(clip.exportColorMatrix(16,16,gray,pixels));
check(pixels[0]==18 && pixels[1]==18 && pixels[2]==18);
check(writer.appendFrame(pixels));
check(writer.frames()==2);
check(writer.finish());
check(result.load("matrix-video.mkv"));
check(result.exportPixels(pixels));
check(pixels[0]==0 && pixels[1]==255 && pixels[2]==255);
check(result.next()==1);
check(result.exportPixels(pixels));
check(pixels[0]==18 && pixels[1]==18 && pixels[2]==18 && pixels[3]==255);
check(clip.frameIndex()==1);
clip.clear();
check(!clip.exportColorMatrix(16,16,identity,pixels));
check(pixels[0]==18);
""",36,p)

    run("audio", """
@import "ModelIO";
AudioBuffer audio;
Model3D model;
float heights[34];
float wave[4];
check(!audio.exportSpectralHeightmap(0,2,32,-60.0,heights));
check(!audio.exportWaveformHeightmap(0,2,wave));
float pcm[128];
check(audio.importSamples(8000,1,pcm));
check(audio.exportSpectralHeightmap(0,2,32,-60.0,heights));
check(heights[0]==0.0 && heights[33]==0.0);
check(audio.exportWaveformHeightmap(0,2,wave));
check(wave[0]==0.5 && wave[3]==0.5);
for(0=>int i;i<128;i++) 0.5*Math.sin(2.0*Math.pi*4*i/32.0)=>pcm[i];
check(audio.importSamples(8000,1,pcm));
check(audio.exportSpectralHeightmap(0,2,32,-60.0,heights));
check(heights[24]>0.89 && heights[24]<0.91);
check(heights[24]>heights[0] && heights[24]>heights[32]);
int rgba[136];
check(audio.exportSpectrogram(0,2,32,-60.0,rgba));
check(Math.fabs(heights[24]-rgba[96]/255.0)<0.002);
check(model.createHeightmap(2,17,heights,1.0,10.0));
check(model.meshVertices(0)==34 && model.faces(0)==32);
check(Math.fabs(model.vertexAt(0,24,2)-10.0*heights[24])<0.00001);
check(model.hasNormals(0));
check(!audio.exportSpectralHeightmap(1,2,32,-60.0,heights));
check(!audio.exportSpectralHeightmap(0,1,32,-60.0,heights));
check(!audio.exportSpectralHeightmap(0,2,64,-60.0,heights));
check(!audio.exportSpectralHeightmap(0,2,48,-60.0,heights));
check(!audio.exportSpectralHeightmap(0,2,1024,-60.0,heights));
check(!audio.exportSpectralHeightmap(0,2,32,-5.0,heights));
check(heights[24]>0.89);
0.0=>audio.gain;
check(audio.exportSpectralHeightmap(0,2,32,-60.0,heights));
check(heights[24]==0.0);
audio.reset();
check(audio.exportWaveformHeightmap(0,2,wave));
check(Math.fabs(wave[0]-0.75)<0.000001 && Math.fabs(wave[2]-0.25)<0.000001);
check(model.createHeightmap(2,2,wave,1.0,4.0));
check(model.vertexAt(0,0,2)==3.0 && model.vertexAt(0,2,2)==1.0);
check(!audio.exportWaveformHeightmap(1,2,wave));
check(!audio.exportWaveformHeightmap(0,1,wave));
check(!audio.exportWaveformHeightmap(0,3,wave));
check(wave[0]==0.75 && wave[2]==0.25);
check(audio.frames()==128 && Math.fabs(audio.sampleAt(2,0)-0.5)<0.000001);
""",35,p)

    run("midi", """
@import "RasterIO";
MidiSequence seq;
RasterImage image;
int pixels[2048];
check(!seq.exportStaticPianoRoll(4,128,0xffffff,0,pixels));
check(seq.create(480,120.0));
check(seq.addNote(0,0,480,0,60,127));
check(seq.addNote(0,480,480,9,64,64));
check(seq.exportStaticPianoRoll(4,128,0xffffff,0,pixels));
(127-60)*16=>int a;
(127-64)*16=>int b;
check(pixels[a]==255 && pixels[a+4]==255 && pixels[a+8]==0);
check(pixels[b]==0 && pixels[b+8]==129 && pixels[b+12]==129);
check(pixels[0]==0 && pixels[3]==255 && pixels[2047]==255);
check(image.importPixels(4,128,pixels));
check(image.pixelAt(0,67,0)==255 && image.pixelAt(3,63,0)==129);
check(image.save("static-piano-roll.png"));
check(seq.exportStaticPianoRoll(4,128,0xff0000,0x0000ff,pixels));
check(pixels[a]==255 && pixels[a+2]==0 && pixels[a+8+2]==255);
check(pixels[b+8]==129 && pixels[b+10]==126);
check(!seq.exportStaticPianoRoll(0,128,0xffffff,0,pixels));
check(!seq.exportStaticPianoRoll(4,127,0xffffff,0,pixels));
check(!seq.exportStaticPianoRoll(4,128,-1,0,pixels));
check(!seq.exportStaticPianoRoll(4,128,0xffffff,0x1000000,pixels));
check(!seq.exportStaticPianoRoll(2,128,0xffffff,0,pixels));
check(pixels[b+8]==129 && pixels[b+10]==126);
0.5=>seq.velocityGain;
check(seq.exportStaticPianoRoll(4,128,0xffffff,0,pixels));
check(pixels[a]==129 && pixels[b+8]==64);
1=>seq.transpose;
check(seq.exportStaticPianoRoll(4,128,0xffffff,0,pixels));
check(pixels[a]==0 && pixels[a-16]==129);
check(seq.noteLength(0,0)==480 && seq.notes(0)==2);
seq.reset();
check(seq.exportStaticPianoRoll(4,128,0xffffff,0,pixels));
check(pixels[a]==255 && pixels[b+8]==129);
seq.clear();
check(!seq.exportStaticPianoRoll(4,128,0xffffff,0,pixels));
""",28,p)

    run("midi", """
@import "VectorIO";
MidiSequence seq;
VectorImage image;
float rects[12];
check(seq.pianoRollRectCount()==-1);
check(!seq.exportPianoRollRects(8,128,0xff0000,rects));
check(seq.create(480,120.0));
check(seq.addNote(0,0,480,0,60,127));
check(seq.addNote(0,480,480,9,64,64));
check(seq.pianoRollRectCount()==2);
check(seq.exportPianoRollRects(8,128,0xff0000,rects));
check(rects[0]==0.0 && rects[1]==67.0 && rects[2]==4.0 && rects[3]==1.0);
check(rects[4]==16711680.0 && rects[5]==1.0);
check(rects[6]==4.0 && rects[7]==63.0 && rects[8]==4.0 && rects[9]==1.0);
check(Math.fabs(rects[11]-64.0/127.0)<0.000001);
check(!seq.exportPianoRollRects(0,128,0xff0000,rects));
check(!seq.exportPianoRollRects(8,127,0xff0000,rects));
check(!seq.exportPianoRollRects(8,128,-1,rects));
float bad[6];
check(!seq.exportPianoRollRects(8,128,0xff0000,bad));
check(rects[2]==4.0 && rects[4]==16711680.0);
check(image.importRects(8,128,rects));
check(image.shapes()==2);
int pixels[4096];
check(image.exportPixels(8,128,pixels));
check(pixels[67*32]==255 && pixels[67*32+3]==255);
check(pixels[63*32+16]==255 && pixels[63*32+19]>=128 && pixels[63*32+19]<=129);
check(pixels[3]==0);
check(image.save("vector-piano-roll.svg"));
1=>seq.transpose;
0.5=>seq.velocityGain;
check(seq.exportPianoRollRects(8,128,0x00ff00,rects));
check(rects[1]==66.0 && rects[4]==65280.0 && Math.fabs(rects[5]-64.0/127.0)<0.000001);
check(image.importRects(8,128,rects));
check(image.shapes()==2);
check(image.removeShape(0));
check(image.shapes()==1);
check(seq.notes(0)==2 && seq.noteLength(0,0)==480);
""",30,p)

    run("vector", """
VectorImage image;
float rects[6];
check(!image.importRects(8,8,rects));
check(image.importRects(8,8,[1.0,2.0,3.0,4.0,255.0,1.0]));
check(image.shapes()==1);
int pixels[256];
check(image.exportPixels(8,8,pixels));
check(pixels[(2*8+1)*4+2]==255 && pixels[(2*8+1)*4+3]==255);
check(pixels[3]==0);
2.0=>image.x;
check(!image.importRects(8,8,[1.0,2.0,0.0,4.0,255.0,1.0]));
check(!image.importRects(8,8,[1.0,2.0,3.0,4.0,255.5,1.0]));
check(!image.importRects(8,8,[1.0,2.0,3.0,4.0,255.0,1.1]));
check(!image.importRects(8,8,[1.0,2.0,3.0]));
check(!image.importRects(0,8,rects));
check(image.shapes()==1 && image.x()==2.0);
check(image.importRects(8,8,[0.0,0.0,2.0,2.0,16711680.0,0.5]));
check(image.x()==0.0 && image.shapes()==1);
check(image.exportPixels(8,8,pixels));
check(pixels[0]==255 && pixels[3]>=127 && pixels[3]<=128);
""",16,p)

    run("midi", """
@import "ModelIO";
MidiSequence seq;
Model3D model;
float boxes[12];
check(!seq.exportNoteBoxes(8.0,2.0,4.0,boxes));
check(seq.create(480,120.0));
check(seq.addNote(0,0,480,0,60,127));
check(seq.addNote(0,480,480,9,64,64));
check(seq.pianoRollRectCount()==2);
check(seq.exportNoteBoxes(8.0,2.0,4.0,boxes));
check(boxes[0]==-4.0 && boxes[3]==0.0 && boxes[2]==0.0 && boxes[5]==4.0);
check(Math.fabs(boxes[1]+7.8)<0.000001 && Math.fabs(boxes[4]+6.2)<0.000001);
check(boxes[6]==0.0 && boxes[9]==4.0 && Math.fabs(boxes[11]-256.0/127.0)<0.000001);
check(!seq.exportNoteBoxes(0.0,2.0,4.0,boxes));
check(!seq.exportNoteBoxes(8.0,-1.0,4.0,boxes));
check(!seq.exportNoteBoxes(8.0,2.0,0.0,boxes));
float wrong[6];
check(!seq.exportNoteBoxes(8.0,2.0,4.0,wrong));
check(boxes[0]==-4.0 && boxes[5]==4.0);
check(model.createBoxes(boxes));
check(model.meshVertices(0)==48 && model.faces(0)==24);
check(model.hasNormals(0));
check(model.vertexAt(0,0,0)==-4.0 && model.vertexAt(0,4,2)==4.0);
check(Math.fabs(model.vertexAt(0,28,2)-256.0/127.0)<0.00001);
1=>seq.transpose;
0.5=>seq.velocityGain;
check(seq.exportNoteBoxes(8.0,2.0,4.0,boxes));
check(Math.fabs(boxes[1]+5.8)<0.000001 && Math.fabs(boxes[5]-256.0/127.0)<0.000001);
check(model.createBoxes(boxes));
check(Math.fabs(model.vertexAt(0,4,2)-256.0/127.0)<0.00001);
check(seq.notes(0)==2 && seq.noteLength(0,0)==480);
seq.clear();
check(!seq.exportNoteBoxes(8.0,2.0,4.0,boxes));
""",25,p)

    run("model", """
Model3D model;
float boxes[6];
check(!model.createBoxes(boxes));
check(model.createBoxes([-1.0,-1.0,0.0,1.0,1.0,2.0]));
check(model.meshVertices(0)==24 && model.faces(0)==12);
check(model.hasNormals(0));
float normals[72];
check(model.exportNormals(0,normals));
check(normals[2]==-1.0 && normals[14]==1.0 && normals[25]==-1.0);
float uv[48];
check(model.exportUV(0,uv));
check(uv[0]==0.0 && uv[1]==0.0 && uv[2]==1.0 && uv[3]==0.0);
check(model.faceIndex(0,0,0)==0 && model.faceIndex(0,0,1)==1 && model.faceIndex(0,0,2)==2);
int pixels[64];
check(model.renderOrthographic(0,4,4,2.0,0xffffff,pixels));
check(pixels[0]==255 && pixels[3]==255 && pixels[63]==255);
check(!model.createBoxes([0.0,0.0,0.0,1.0,1.0,0.0]));
check(!model.createBoxes([2.0,0.0,0.0,1.0,1.0,1.0]));
check(!model.createBoxes([0.0,0.0,0.0,1.0,1.0,1000000001.0]));
check(!model.createBoxes([0.0,0.0,0.0]));
check(model.meshVertices(0)==24 && model.vertexAt(0,4,2)==2.0);
check(model.createBoxes([0.0,0.0,0.0,1.0,1.0,1.0,2.0,2.0,0.0,3.0,3.0,2.0]));
check(model.meshVertices(0)==48 && model.faces(0)==24);
check(model.vertexAt(0,28,2)==2.0);
""",19,p)

    run("vector", """
@import "AudioIO";
@import "RasterIO";
VectorImage image;
AudioBuffer audio;
RasterImage raster;
float mono[4];
float stereo[8];
float reference[8];
int pixels[16];
check(!image.exportAudioSamples(2,2,1,mono));
check(image.create(2,2));
check(image.addRect(0.0,0.0,1.0,1.0,0x000000,1.0));
check(image.addRect(1.0,0.0,1.0,1.0,0xffffff,1.0));
check(image.addRect(0.0,1.0,1.0,1.0,0xff0000,1.0));
check(image.exportAudioSamples(2,2,1,mono));
check(Math.fabs(mono[0]+1.0)<0.000001 && Math.fabs(mono[1]-1.0)<0.000001);
check(Math.fabs(mono[2]+0.5748)<0.000001 && mono[3]==0.0);
check(image.exportAudioSamples(2,2,2,stereo));
check(stereo[0]==-1.0 && stereo[1]==-1.0 && stereo[2]==1.0 && stereo[3]==1.0);
check(stereo[4]==0.0 && stereo[5]==-1.0 && stereo[6]==0.0 && stereo[7]==0.0);
check(image.exportPixels(2,2,pixels));
check(raster.importPixels(2,2,pixels));
check(raster.exportAudioSamples(2,reference));
check(reference[0]==stereo[0] && reference[5]==stereo[5] && reference[7]==stereo[7]);
check(!image.exportAudioSamples(0,2,1,mono));
check(!image.exportAudioSamples(2,4097,1,mono));
check(!image.exportAudioSamples(4096,4096,1,mono));
check(!image.exportAudioSamples(2,2,0,mono));
check(!image.exportAudioSamples(2,2,3,mono));
check(!image.exportAudioSamples(2,2,2,mono));
check(mono[0]==-1.0 && mono[1]==1.0);
0.5=>image.opacity;
check(image.exportAudioSamples(2,2,1,mono));
check(mono[0]< -0.49 && mono[0]> -0.51 && mono[1]>0.49 && mono[1]<0.51);
check(mono[3]==0.0);
0.0=>image.opacity;
check(image.exportAudioSamples(2,2,1,mono));
check(mono[0]==0.0 && mono[1]==0.0 && mono[2]==0.0 && mono[3]==0.0);
image.reset();
1.0=>image.x;
check(image.exportAudioSamples(2,2,1,mono));
check(mono[0]==0.0 && mono[1]==-1.0 && mono[2]==0.0 && Math.fabs(mono[3]+0.5748)<0.000001);
check(image.x()==1.0 && image.shapes()==3);
image.reset();
check(image.exportAudioSamples(2,2,2,stereo));
check(audio.importSamples(8000,2,stereo));
check(audio.frames()==4 && audio.channels()==2 && audio.sampleRate()==8000);
check(audio.sampleAt(2,1)==-1.0);
0.5=>audio.gain;
check(audio.save("svg-sonification.wav"));
image.clear();
check(!image.exportAudioSamples(2,2,1,mono));
check(mono[1]==-1.0);
""",37,p)

def text_core():
    directory = tempfile.TemporaryDirectory()
    p = pathlib.Path(directory.name)
    run("text", """
TextStyle base;
TextStyle title;
TextDocument doc;
check(base.font()=="Sans" && base.fontSize()==16.0);
check(base.bold()==0 && base.italic()==0 && base.underline()==0 && base.color()==0);
"Serif"=>base.font;
20.0=>base.fontSize;
0x123456=>base.color;
check(title.inherit(base));
check(title.font()=="Serif" && title.fontSize()==20.0 && title.color()==0x123456);
40.0=>title.fontSize;
1=>title.bold;
1=>title.italic;
1=>title.underline;
check(title.bold()==1 && title.italic()==1 && title.underline()==1);
check(base.fontSize()==20.0 && base.bold()==0);
check(title.fontSize(0.0)==-1.0 && title.fontSize()==40.0);
check(title.color(-1)==-1 && title.color()==0x123456);
check(title.bold(2)==-1 && title.bold()==1);
check(doc.paragraphCount()==0);
check(doc.addParagraph("Ciao <b>mondo</b> & testo",base));
check(doc.addParagraph("Titolo",title));
check(doc.paragraphCount()==2);
check(doc.paragraphText(0)=="Ciao <b>mondo</b> & testo");
check(doc.paragraphText(1)=="Titolo");
int dims[2];
check(!doc.measureParagraph(-1,500,dims));
check(doc.measureParagraph(1,500,dims));
check(dims[0]>0 && dims[1]>0);
dims[1]=>int tall;
10.0=>title.fontSize;
check(doc.measureParagraph(1,500,dims));
check(dims[1]==tall);
check(doc.setParagraphStyle(1,title));
check(doc.measureParagraph(1,500,dims));
check(dims[1]<tall);
check(doc.setParagraphText(0,"Testo lungo con molte parole da distribuire su righe"));
check(doc.measureParagraph(0,500,dims));
dims[1]=>int wide;
check(doc.measureParagraph(0,60,dims));
check(dims[1]>wide);
check(!doc.measureParagraph(0,0,dims));
check(!doc.setParagraphText(8,"invalid"));
check(!doc.setParagraphStyle(8,title));
check(!doc.removeParagraph(-1));
check(doc.removeParagraph(0));
check(doc.paragraphCount()==1 && doc.paragraphText(0)=="Titolo");
doc.clear();
check(doc.paragraphCount()==0);
check(!doc.measureParagraph(0,100,dims));
""",35,p)

    run("text", """
TextStyle style;
TextStyle copy;
TextDocument doc;
check(style.weight()==400 && style.bold()==0);
check(style.strikethrough()==0 && style.backgroundColor()==-1);
check(style.letterSpacing()==0.0 && style.baselineShift()==0.0 && style.script()==0 && style.opacity()==1.0);
check(style.weight(550)==550 && style.bold()==0);
check(style.weight(800)==800 && style.bold()==1);
check(style.bold(0)==0 && style.weight()==400);
check(style.bold(1)==1 && style.weight()==700);
check(style.weight(99)==-1 && style.weight()==700);
check(style.weight(1001)==-1 && style.weight()==700);
check(style.strikethrough(1)==1 && style.strikethrough()==1);
check(style.strikethrough(2)==-1 && style.strikethrough()==1);
check(style.backgroundColor(0xffcc00)==0xffcc00);
check(style.backgroundColor(-2)==-2 && style.backgroundColor()==0xffcc00);
check(style.backgroundColor(-1)==-1 && style.backgroundColor()==-1);
check(style.backgroundColor(0x102030)==0x102030);
check(style.letterSpacing(3.0)==3.0);
style.letterSpacing(129.0);
check(style.letterSpacing()==3.0);
check(style.baselineShift(-4.0)==-4.0);
style.baselineShift(-513.0);
check(style.baselineShift()==-4.0);
check(style.script(1)==1);
check(style.script(3)==-1 && style.script()==1);
check(style.opacity(0.5)==0.5);
style.opacity(1.1);
check(style.opacity()==0.5);
check(copy.inherit(style));
check(copy.weight()==700 && copy.strikethrough()==1 && copy.backgroundColor()==0x102030);
check(copy.letterSpacing()==3.0 && copy.baselineShift()==-4.0 && copy.script()==1 && copy.opacity()==0.5);
check(style.script(2)==2 && copy.script()==1);
TextStyle plain;
32.0=>plain.fontSize;
check(doc.addParagraph("MMMMMMMM",plain));
int dims[2];
check(doc.measureParagraph(0,1000,dims));
dims[0]=>int originalWidth;
8.0=>plain.letterSpacing;
check(doc.setParagraphStyle(0,plain));
check(doc.measureParagraph(0,1000,dims));
check(dims[0]>originalWidth);
0.0=>plain.letterSpacing;
1=>plain.script;
check(doc.setParagraphStyle(0,plain));
check(doc.measureParagraph(0,1000,dims));
check(dims[0]<originalWidth);
2=>plain.script;
check(doc.setParagraphStyle(0,plain));
check(doc.measureParagraph(0,1000,dims));
check(dims[0]<originalWidth);
check(doc.paragraphText(0)=="MMMMMMMM");
""",39,p)

    run("text", """
@import "KeyframeIO";
TextStyle base;
TextStyle accent;
TextRun first;
TextRun secondRun;
TextDocument doc;
check(first.text()=="");
check(first.set(" bold",accent));
check(first.text()==" bold");
check(secondRun.set(" italic",accent));
check(doc.addParagraph("Base",base));
check(doc.runCount(0)==0 && doc.runCount(1)==-1);
check(doc.appendRun(0,first));
check(doc.appendRun(0,secondRun));
check(doc.runCount(0)==2 && doc.paragraphText(0)=="Base bold italic");
check(doc.runText(0,0)==" bold" && doc.runText(0,1)==" italic");
check(first.setText(" changed"));
check(doc.runText(0,0)==" bold");
check(doc.setRun(0,0,first));
check(doc.paragraphText(0)=="Base changed italic");
check(!doc.setRun(0,2,first));
check(!doc.appendRun(1,first));
check(!doc.removeRun(0,-1));
check(!doc.setRunStyle(0,4,base));
check(doc.removeRun(0,0));
check(doc.paragraphText(0)=="Base italic" && doc.runCount(0)==1);
check(doc.setParagraphText(0,""));
check(doc.runCount(0)==0 && doc.paragraphText(0)=="");
check(first.set("MMMMMMMM",base));
check(doc.appendRun(0,first));
int dims[2];
check(doc.measureParagraph(0,1000,dims));
dims[0]=>int original;
KeyframeCurve curve;
check(curve.add(0.0,16.0,"linear"));
check(curve.add(2.0,48.0,"linear"));
curve.valueAt(1.0)=>accent.fontSize;
check(accent.fontSize()==32.0);
check(doc.setRunStyle(0,0,accent));
check(doc.measureParagraph(0,1000,dims));
check(dims[0]>original);
check(first.setStyle(accent));
check(doc.setRun(0,0,first));
check(doc.measureParagraph(0,1000,dims));
check(dims[0]>original);
check(doc.setParagraphStyle(0,base));
check(doc.measureParagraph(0,1000,dims));
check(dims[0]>original);
check(doc.removeParagraph(0));
check(doc.paragraphCount()==0);
check(doc.addParagraph("Unicode",base));
check(first.set(" café",accent));
check(doc.appendRun(0,first));
check(doc.paragraphText(0)=="Unicode café");
doc.clear();
check(doc.paragraphCount()==0 && doc.runCount(0)==-1);
""",45,p)

    run("text", """
@import "KeyframeIO";
TextStyle style;
TextParagraphStyle layout;
TextParagraphStyle saved;
TextDocument doc;
check(layout.alignment()==0 && layout.wrapMode()==0 && layout.direction()==0);
check(layout.lineSpacing()==0.0 && layout.indent()==0.0);
check(layout.marginLeft()==0.0 && layout.marginRight()==0.0 && layout.marginTop()==0.0 && layout.marginBottom()==0.0);
check(layout.alignment(3)==3);
check(layout.alignment(4)==-1 && layout.alignment()==3);
check(layout.wrapMode(1)==1 && layout.wrapMode(3)==-1);
check(layout.direction(2)==2 && layout.direction(3)==-1);
check(layout.indent(-10.0)==-10.0);
layout.indent(-1025.0);
check(layout.indent()==-10.0);
check(layout.lineSpacing(8.0)==8.0);
layout.lineSpacing(-1.0);
check(layout.lineSpacing()==8.0);
check(layout.marginLeft(12.0)==12.0 && layout.marginRight(14.0)==14.0);
check(layout.marginTop(5.0)==5.0 && layout.marginBottom(7.0)==7.0);
layout.marginLeft(2049.0);
check(layout.marginLeft()==12.0);
check(saved.inherit(layout));
check(saved.alignment()==3 && saved.wrapMode()==1 && saved.direction()==2);
check(saved.indent()==-10.0 && saved.lineSpacing()==8.0 && saved.marginRight()==14.0);
check(!doc.setParagraphLayout(0,layout));
check(doc.addParagraph("A long paragraph with multiple words for reliable line wrapping.",style));
int dims[2];
check(doc.measureParagraph(0,180,dims));
dims[1]=>int originalHeight;
TextParagraphStyle flow;
20.0=>flow.marginLeft;
20.0=>flow.marginRight;
10.0=>flow.marginTop;
15.0=>flow.marginBottom;
check(doc.setParagraphLayout(0,flow));
check(doc.measureParagraph(0,180,dims));
check(dims[1]>=originalHeight+25);
dims[1]=>int marginHeight;
check(doc.getParagraphLayout(0,saved));
check(saved.marginLeft()==20.0 && saved.marginBottom()==15.0);
KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear"));
check(curve.add(2.0,20.0,"linear"));
curve.valueAt(1.0)=>flow.lineSpacing;
check(flow.lineSpacing()==10.0);
check(doc.measureParagraph(0,180,dims));
check(dims[1]==marginHeight);
check(doc.setParagraphLayout(0,flow));
check(doc.measureParagraph(0,180,dims));
check(dims[1]>marginHeight);
dims[1]=>int firstHeight;
check(doc.addParagraph("Second",style));
check(doc.measureParagraph(1,180,dims));
dims[1]=>int secondHeight;
check(doc.measureDocument(180,dims));
check(dims[1]==firstHeight+secondHeight);
check(!doc.measureDocument(30,dims));
check(dims[1]==firstHeight+secondHeight);
check(!doc.getParagraphLayout(3,saved));
check(doc.setParagraphText(0,"Changed"));
check(doc.getParagraphLayout(0,saved));
check(saved.lineSpacing()==10.0 && saved.marginLeft()==20.0);
doc.clear();
check(doc.measureDocument(180,dims));
check(dims[0]==0 && dims[1]==0);
""",45,p)

    run("text", """
@import "RasterIO";
@import "KeyframeIO";
TextDocument doc;
TextStyle style;
TextStyle accent;
TextRun run;
TextParagraphStyle flow;
RasterImage raster;
int rgba[128*64*4];
int tiny[4];
check(doc.exportPixels(1,1,-1,tiny));
check(tiny[0]==0 && tiny[1]==0 && tiny[2]==0 && tiny[3]==0);
check(doc.exportPixels(1,1,0x123456,tiny));
check(tiny[0]==18 && tiny[1]==52 && tiny[2]==86 && tiny[3]==255);
check(!doc.exportPixels(0,1,-1,tiny));
check(!doc.exportPixels(1,4097,-1,tiny));
check(!doc.exportPixels(4096,4096,-1,tiny));
check(!doc.exportPixels(1,1,-2,tiny));
check(!doc.exportPixels(1,1,0x1000000,tiny));
check(!doc.exportPixels(2,1,-1,tiny));
check(tiny[0]==18 && tiny[3]==255);
24.0=>style.fontSize;
0xff0000=>style.color;
check(doc.addParagraph("M",style));
check(accent.inherit(style));
0x0000ff=>accent.color;
check(run.set("M",accent));
check(doc.appendRun(0,run));
8.0=>flow.marginLeft;
8.0=>flow.marginTop;
check(doc.setParagraphLayout(0,flow));
check(doc.exportPixels(128,64,-1,rgba));
check(rgba[3]==0);
0=>int redCount; 0=>int blueCount; 0=>int alphaCount; 0=>int outside;
for(0=>int i;i<128*64;i++) {
    if(rgba[4*i+3]>0) {
        alphaCount++;
        if(rgba[4*i]>200 && rgba[4*i+2]<30) redCount++;
        if(rgba[4*i+2]>200 && rgba[4*i]<30) blueCount++;
        if(i%128<8 || i/128<8) outside++;
    }
}
check(redCount>0 && blueCount>0 && alphaCount>0);
check(outside==0);
check(raster.importPixels(128,64,rgba));
check(raster.pixelAt(0,0,3)==0);
check(doc.exportPixels(128,64,0xffffff,rgba));
0=>int nonOpaque;
for(0=>int i;i<128*64;i++) if(rgba[4*i+3]!=255) nonOpaque++;
check(nonOpaque==0 && rgba[0]==255 && rgba[1]==255 && rgba[2]==255);
check(doc.savePNG("text-render.png",128,64,-1));
check(!doc.savePNG("text-render.png",128,64,-1));
check(!doc.savePNG("text-render.txt",128,64,-1));
check(raster.load("text-render.png"));
check(raster.width()==128 && raster.height()==64);
check(raster.pixelAt(0,0,3)==0);
KeyframeCurve curve;
check(curve.add(0.0,8.0,"linear"));
check(curve.add(2.0,48.0,"linear"));
curve.valueAt(2.0)=>flow.marginLeft;
check(doc.setParagraphLayout(0,flow));
check(doc.exportPixels(128,64,-1,rgba));
0=>int leftInk; 0=>int rightInk;
for(0=>int i;i<128*64;i++) if(rgba[4*i+3]>0) {
    if(i%128<48) leftInk++; else rightInk++;
}
check(leftInk==0 && rightInk>0);
check(doc.paragraphText(0)=="MM" && doc.runCount(0)==1);
128.0=>flow.marginLeft;
check(doc.setParagraphLayout(0,flow));
123=>rgba[0];
check(!doc.exportPixels(128,64,-1,rgba));
check(rgba[0]==123);
check(!doc.savePNG("invalid-layout.png",128,64,-1));
doc.clear();
check(doc.exportPixels(128,64,-1,rgba));
0=>int nonzero;
for(0=>int i;i<rgba.size();i++) if(rgba[i]!=0) nonzero++;
check(nonzero==0);
""",42,p)
    assert (p / "text-render.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
    assert not (p / "invalid-layout.png").exists()

    run("text", """
@import "KeyframeIO";
TextDocument doc;
TextStyle style;
TextParagraphStyle flow;
TextContainer box;
TextContainer copy;
check(box.paddingLeft()==0.0 && box.paddingRight()==0.0 && box.paddingTop()==0.0 && box.paddingBottom()==0.0);
check(box.borderWidth()==0.0 && box.borderColor()==0 && box.backgroundColor()==-1 && box.opacity()==1.0);
check(box.paddingLeft(8.0)==8.0 && box.paddingRight(10.0)==10.0);
check(box.paddingTop(6.0)==6.0 && box.paddingBottom(7.0)==7.0);
check(box.borderWidth(2.0)==2.0 && box.borderColor(0xff0000)==0xff0000);
check(box.backgroundColor(0x00ff00)==0x00ff00);
box.paddingLeft(-1.0);
check(box.paddingLeft()==8.0);
box.borderWidth(129.0);
check(box.borderWidth()==2.0);
check(box.backgroundColor(-2)==-2 && box.backgroundColor()==0x00ff00);
check(box.borderColor(-1)==-1 && box.borderColor()==0xff0000);
check(copy.inherit(box));
check(copy.paddingLeft()==8.0 && copy.borderWidth()==2.0 && copy.backgroundColor()==0x00ff00);
check(!doc.setParagraphContainer(0,box));
check(doc.addParagraph("M",style));
int dims[2];
check(doc.measureParagraph(0,96,dims));
dims[0]=>int plainW; dims[1]=>int plainH;
check(doc.setParagraphContainer(0,box));
check(doc.measureParagraph(0,96,dims));
check(dims[0]==plainW+22 && dims[1]==plainH+17);
check(doc.measureDocument(96,dims));
check(dims[0]==plainW+22 && dims[1]==plainH+17);
check(doc.getParagraphContainer(0,copy));
check(copy.paddingBottom()==7.0 && copy.borderColor()==0xff0000);
check(!doc.getParagraphContainer(3,copy));
4.0=>flow.marginLeft; 5.0=>flow.marginRight; 3.0=>flow.marginTop;
check(doc.setParagraphLayout(0,flow));
int rgba[96*64*4];
check(doc.exportPixels(96,64,-1,rgba));
check(rgba[3]==0);
(3*96+4)*4=>int edge;
check(rgba[edge]==255 && rgba[edge+1]==0 && rgba[edge+3]==255);
(7*96+8)*4=>int fill;
check(rgba[fill]==0 && rgba[fill+1]==255 && rgba[fill+3]==255);
0.0=>box.opacity;
check(doc.exportPixels(96,64,-1,rgba));
check(rgba[edge+3]==255);
check(doc.setParagraphContainer(0,box));
check(doc.exportPixels(96,64,-1,rgba));
0=>int ink;
for(0=>int i;i<96*64;i++) if(rgba[4*i+3]>0) ink++;
check(ink==0);
KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear"));
check(curve.add(2.0,1.0,"linear"));
curve.valueAt(1.0)=>box.opacity;
check(doc.setParagraphContainer(0,box));
check(doc.exportPixels(96,64,-1,rgba));
check(rgba[edge+3]>=126 && rgba[edge+3]<=129);
check(rgba[fill+3]>=126 && rgba[fill+3]<=129);
check(doc.paragraphText(0)=="M");
96.0=>box.paddingLeft;
check(doc.setParagraphContainer(0,box));
123=>rgba[0];
check(!doc.exportPixels(96,64,-1,rgba));
check(rgba[0]==123);
check(!doc.measureParagraph(0,96,dims));
check(doc.setParagraphText(0,"New"));
check(doc.getParagraphContainer(0,copy));
check(copy.paddingLeft()==96.0);
doc.clear();
check(doc.paragraphCount()==0);
""",48,p)

    run("text", """
@import "KeyframeIO";
TextDocument doc;
TextStyle style;
TextList items;
TextList saved;
check(items.mode()==0 && items.number()==1 && items.level()==0);
check(items.levelIndent()==20.0 && items.markerWidth()==32.0);
check(items.mode(4)==-1 && items.mode()==0);
check(items.number(0)==-1 && items.number()==1);
check(items.level(17)==-1 && items.level()==0);
items.markerWidth(0.0);
check(items.markerWidth()==32.0);
check(!doc.setParagraphList(0,items));
check(doc.addParagraph("M",style));
check(doc.paragraphListLabel(0)=="");
int dims[2];
check(doc.measureParagraph(0,160,dims));
dims[0]=>int plainWidth;
1=>items.mode;
check(doc.setParagraphList(0,items));
check(doc.paragraphListLabel(0)=="•");
check(doc.paragraphText(0)=="M");
check(doc.measureParagraph(0,160,dims));
check(dims[0]==plainWidth+32);
2=>items.mode;
7=>items.number;
check(doc.paragraphListLabel(0)=="•");
check(doc.setParagraphList(0,items));
check(doc.paragraphListLabel(0)=="7.");
check(doc.getParagraphList(0,saved));
check(saved.number()==7 && saved.mode()==2);
check(!doc.getParagraphList(3,saved));
3=>items.mode;
"++"=>items.marker;
check(items.marker()=="++");
items.marker("");
check(items.marker()=="++");
check(doc.setParagraphList(0,items));
check(doc.paragraphListLabel(0)=="++");
int pixels[160*64*4];
check(doc.exportPixels(160,64,-1,pixels));
0=>int markerInk; 0=>int bodyInk;
for(0=>int i;i<160*64;i++) if(pixels[i*4+3]>0) {
    if(i%160<32) markerInk++; else bodyInk++;
}
check(markerInk>0 && bodyInk>0);
1=>items.level;
check(doc.setParagraphList(0,items));
check(doc.measureParagraph(0,160,dims));
check(dims[0]==plainWidth+52);
check(doc.exportPixels(160,64,-1,pixels));
0=>int leftInk;
for(0=>int i;i<160*64;i++) if(i%160<20 && pixels[i*4+3]>0) leftInk++;
check(leftInk==0);
KeyframeCurve curve;
check(curve.add(0.0,20.0,"linear"));
check(curve.add(2.0,40.0,"linear"));
curve.valueAt(1.0)=>items.levelIndent;
check(doc.setParagraphList(0,items));
check(doc.measureParagraph(0,160,dims));
check(dims[0]==plainWidth+62);
check(doc.setParagraphText(0,"New"));
check(doc.paragraphListLabel(0)=="++");
check(!doc.measureParagraph(0,30,dims));
0=>items.mode;
check(doc.setParagraphList(0,items));
check(doc.paragraphListLabel(0)=="");
check(doc.measureParagraph(0,30,dims));
doc.clear();
check(doc.paragraphCount()==0);
""",44,p)

    run("text", """
@import "KeyframeIO";
TextTable tbl;
TextDocument doc;
TextStyle style;
TextContainer box;
TextParagraphStyle flow;
check(tbl.rows()==0 && tbl.columns()==0);
check(!tbl.create(0,2));
check(!tbl.create(256,32));
check(!doc.appendTable(tbl));
check(tbl.create(2,2));
check(tbl.rows()==2 && tbl.columns()==2);
check(tbl.columnWeight(0)==1.0 && tbl.columnWeight(1)==1.0);
check(tbl.columnWeight(2,1.0)==-1.0);
check(tbl.columnWeight(0,0.0)==-1.0);
check(tbl.setCell(0,0,"A",style));
check(tbl.setCell(0,1,"B",style));
check(tbl.cellText(0,0)=="A" && tbl.cellText(0,1)=="B");
check(!tbl.setCell(2,0,"X",style));
check(tbl.cellText(-1,0)=="");
0xff0000=>box.backgroundColor;
check(tbl.setCellContainer(0,0,box));
0x00ff00=>box.backgroundColor;
check(tbl.setCellContainer(0,1,box));
check(!tbl.setCellContainer(2,0,box));
1=>flow.alignment;
check(tbl.setCellLayout(0,1,flow));
check(!tbl.setCellLayout(0,2,flow));
check(doc.appendTable(tbl));
check(doc.tableCount()==1 && doc.paragraphCount()==0);
int dims[2];
check(doc.measureDocument(120,dims));
check(dims[0]==120 && dims[1]>0);
int pixels[120*96*4];
check(doc.exportPixels(120,96,-1,pixels));
check(pixels[0]==255 && pixels[1]==0 && pixels[3]==255);
check(pixels[4*60]==0 && pixels[4*60+1]==255 && pixels[4*60+3]==255);
check(tbl.columnWeight(0,3.0)==3.0);
check(doc.exportPixels(120,96,-1,pixels));
check(pixels[4*60+1]==255);
check(doc.setTable(0,tbl));
check(doc.exportPixels(120,96,-1,pixels));
check(pixels[4*60]==255 && pixels[4*60+1]==0);
check(pixels[4*90+1]==255);
KeyframeCurve curve;
check(curve.add(0.0,1.0,"linear"));
check(curve.add(2.0,3.0,"linear"));
check(tbl.columnWeight(0,curve.valueAt(1.0))==2.0);
check(doc.setTable(0,tbl));
check(doc.exportPixels(120,96,-1,pixels));
check(pixels[4*79]==255 && pixels[4*80+1]==255);
check(!doc.setTable(1,tbl));
check(!doc.measureDocument(1,dims));
check(doc.removeTable(0));
check(doc.tableCount()==0);
check(!doc.removeTable(0));
check(doc.addParagraph("Before",style));
check(doc.appendTable(tbl));
check(doc.addParagraph("After",style));
check(doc.measureDocument(120,dims));
check(dims[0]==120);
check(doc.removeParagraph(0));
check(doc.exportPixels(120,96,-1,pixels));
check(pixels[0]==255);
doc.clear();
check(doc.tableCount()==0 && doc.paragraphCount()==0);
""",53,p)

    run("text", """
@import "KeyframeIO";
TextGrid panels;
TextTable tbl;
TextDocument doc;
TextStyle style;
TextContainer box;
TextParagraphStyle flow;
check(panels.rows()==0 && panels.columns()==0);
check(!panels.create(0,2));
check(!doc.appendGrid(panels));
check(panels.create(2,2));
check(panels.rows()==2 && panels.columns()==2);
check(panels.columnGap()==0 && panels.rowGap()==0);
check(panels.columnGap(10)==10 && panels.rowGap(8)==8);
check(panels.columnGap(-1)==-1 && panels.columnGap()==10);
check(panels.rowGap(513)==-1 && panels.rowGap()==8);
check(panels.setPanel(0,0,"A",style));
check(panels.setPanel(0,1,"B",style));
check(panels.panelText(0,0)=="A");
check(!panels.setPanel(2,0,"X",style));
check(panels.panelText(-1,0)=="");
0xff0000=>box.backgroundColor;
check(panels.setPanelContainer(0,0,box));
0x00ff00=>box.backgroundColor;
check(panels.setPanelContainer(0,1,box));
check(!panels.setPanelContainer(2,0,box));
1=>flow.alignment;
check(panels.setPanelLayout(0,1,flow));
check(doc.appendGrid(panels));
check(doc.gridCount()==1 && doc.tableCount()==0);
int dims[2];
check(doc.measureDocument(110,dims));
check(dims[0]==110 && dims[1]>8);
dims[1]=>int oldHeight;
int pixels[110*96*4];
check(doc.exportPixels(110,96,-1,pixels));
check(pixels[0]==255 && pixels[3]==255);
check(pixels[4*49]==255 && pixels[4*49+3]==255);
check(pixels[4*50+3]==0 && pixels[4*59+3]==0);
check(pixels[4*60+1]==255 && pixels[4*60+3]==255);
check(panels.rowGap(18)==18);
check(doc.measureDocument(110,dims));
check(dims[1]==oldHeight);
check(doc.setGrid(0,panels));
check(doc.measureDocument(110,dims));
check(dims[1]==oldHeight+10);
KeyframeCurve curve;
check(curve.add(0.0,1.0,"linear"));
check(curve.add(2.0,3.0,"linear"));
check(panels.columnWeight(0,curve.valueAt(1.0))==2.0);
check(doc.setGrid(0,panels));
check(doc.exportPixels(110,96,-1,pixels));
check(pixels[4*66]==255 && pixels[4*67+3]==0 && pixels[4*77+1]==255);
check(tbl.create(1,1));
check(doc.appendTable(tbl));
check(doc.gridCount()==1 && doc.tableCount()==1);
check(!doc.setGrid(1,panels));
check(!doc.removeTable(1));
check(doc.removeTable(0));
check(doc.gridCount()==1 && doc.tableCount()==0);
check(!doc.measureDocument(10,dims));
check(doc.removeGrid(0));
check(!doc.removeGrid(0));
check(doc.gridCount()==0);
check(doc.appendGrid(panels));
doc.clear();
check(doc.gridCount()==0 && doc.tableCount()==0);
""",52,p)

    run("text", """
@import "KeyframeIO";
TextDocument doc;
TextPage sheet;
TextStyle style;
TextContainer box;
TextParagraphStyle flow;
check(sheet.width()==640 && sheet.height()==480 && sheet.backgroundColor()==0xffffff);
check(sheet.marginLeft()==0 && sheet.marginBottom()==0);
check(sheet.width(0)==-1 && sheet.width()==640);
check(sheet.backgroundColor(-2)==-2 && sheet.backgroundColor()==0xffffff);
check(sheet.width(100)==100 && sheet.height(80)==80);
check(sheet.marginLeft(10)==10 && sheet.marginRight(10)==10);
check(sheet.marginTop(10)==10 && sheet.marginBottom(10)==10);
check(sheet.backgroundColor(-1)==-1);
check(doc.pageCount(sheet)==1);
int pixels[100*80*4];
check(doc.exportPage(sheet,0,pixels));
check(pixels[3]==0);
check(!doc.exportPage(sheet,1,pixels));
check(!doc.exportPage(sheet,-1,pixels));
check(doc.addParagraph("M",style));
check(doc.addParagraph("M",style));
check(doc.addParagraph("M",style));
int dims[2];
check(doc.measureParagraph(0,80,dims));
dims[1]=>int glyphHeight;
check(glyphHeight>0 && glyphHeight<40);
(60-glyphHeight)$float=>flow.marginBottom;
check(doc.setParagraphLayout(0,flow));
check(doc.setParagraphLayout(1,flow));
check(doc.setParagraphLayout(2,flow));
0xff0000=>box.backgroundColor;
check(doc.setParagraphContainer(0,box));
0x00ff00=>box.backgroundColor;
check(doc.setParagraphContainer(1,box));
0x0000ff=>box.backgroundColor;
check(doc.setParagraphContainer(2,box));
check(doc.pageCount(sheet)==3);
check(doc.exportPage(sheet,0,pixels));
(10*100+10)*4=>int corner;
check(pixels[corner]==255 && pixels[corner+3]==255 && pixels[3]==0);
check(doc.exportPage(sheet,1,pixels));
check(pixels[corner+1]==255 && pixels[corner]==0);
check(doc.exportPage(sheet,2,pixels));
check(pixels[corner+2]==255 && pixels[corner+1]==0);
check(doc.savePagePNG("text-page.png",sheet,2));
check(!doc.savePagePNG("text-page.png",sheet,2));
check(!doc.savePagePNG("text-invalid-page.png",sheet,3));
KeyframeCurve curve;
check(curve.add(0.0,80.0,"linear"));
check(curve.add(2.0,140.0,"linear"));
curve.valueAt(2.0)$int=>sheet.height;
check(doc.pageCount(sheet)==2);
50=>sheet.height;
check(doc.pageCount(sheet)==-1);
80=>sheet.height;
100=>sheet.marginLeft;
check(doc.pageCount(sheet)==-1);
123=>pixels[0];
check(!doc.exportPage(sheet,0,pixels));
check(pixels[0]==123);
10=>sheet.marginLeft;
doc.clear();
TextTable tbl;
TextGrid panels;
check(tbl.create(1,1));
check(panels.create(1,1));
check(doc.appendTable(tbl));
check(doc.appendGrid(panels));
check(doc.pageCount(sheet)>=1);
check(doc.exportPage(sheet,0,pixels));
check(doc.tableCount()==1 && doc.gridCount()==1);
doc.clear();
check(doc.pageCount(sheet)==1);
""",49,p)
    assert (p / "text-page.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
    assert not (p / "text-invalid-page.png").exists()

    run("text", """
TextNode root;
TextNode leaf;
TextNode saved;
TextNode group;
TextStyle style;
check(root.kind()==0 && root.childCount()==0);
check(root.depth()==1 && root.nodeCount()==1 && root.textBytes()==0);
check(root.text()=="");
check(leaf.setParagraph("Hello",style));
check(leaf.kind()==1 && leaf.text()=="Hello" && leaf.textBytes()==5);
check(!leaf.appendChild(root));
check(!root.appendChild(root));
check(root.appendChild(leaf));
check(root.childCount()==1 && root.depth()==2 && root.nodeCount()==2);
check(root.textBytes()==5);
check(leaf.setParagraph("World!",style));
check(root.getChild(0,saved));
check(saved.text()=="Hello");
check(!root.getChild(0,root));
check(!root.getChild(1,saved));
check(saved.text()=="Hello");
check(root.insertChild(0,leaf));
check(root.childCount()==2 && root.textBytes()==11);
check(root.getChild(0,saved));
check(saved.text()=="World!");
check(root.getChild(1,saved));
check(saved.text()=="Hello");
check(!root.insertChild(-1,leaf));
check(!root.insertChild(3,leaf));
check(!root.setChild(2,leaf));
check(root.setChild(1,leaf));
check(root.textBytes()==12);
check(group.appendChild(root));
check(group.depth()==3 && group.nodeCount()==4);
check(group.copyFrom(group));
check(saved.copyFrom(group));
check(saved.depth()==3 && saved.textBytes()==12);
check(root.removeChild(0));
check(root.childCount()==1 && root.textBytes()==6);
check(group.textBytes()==12 && saved.textBytes()==12);
check(!root.removeChild(2));
check(saved.clear());
check(saved.kind()==0 && saved.nodeCount()==1);
check(root.setParagraph("Reset",style));
check(root.kind()==1 && root.childCount()==0 && root.text()=="Reset");
check(root.clear());
check(root.kind()==0 && root.depth()==1);
TextNode chain;
TextNode wrapper;
0=>int successCount;
for(0=>int i;i<31;i++) {
    wrapper.clear();
    if(wrapper.appendChild(chain) && chain.copyFrom(wrapper)) successCount++;
}
check(successCount==31 && chain.depth()==32 && chain.nodeCount()==32);
wrapper.clear();
check(!wrapper.appendChild(chain));
check(wrapper.depth()==1 && wrapper.childCount()==0);
TextNode wide;
0=>int added;
for(0=>int i;i<4095;i++) if(wide.appendChild(leaf)) added++;
check(added==4095 && wide.nodeCount()==4096);
check(!wide.appendChild(leaf));
check(wide.nodeCount()==4096);
check(wide.setChild(0,leaf));
check(wide.nodeCount()==4096);
check(wide.removeChild(0));
check(wide.appendChild(leaf));
check(wide.nodeCount()==4096);
""",53,p)

    run("text", """
@import "KeyframeIO";
TextNode root;
TextNode child;
TextNode leaf;
TextNode saved;
TextContainer box;
TextContainer outBox;
TextParagraphStyle flow;
TextParagraphStyle outFlow;
TextStyle style;
TextStyle outStyle;
check(root.gap()==0.0);
check(root.gap(12.0)==12.0);
check(root.gap(-1.0)==-1.0 && root.gap()==12.0);
check(root.gap(513.0)==-1.0);
check(root.getContainer(outBox));
check(outBox.borderWidth()==0.0 && outBox.backgroundColor()==-1);
check(leaf.setParagraph("First",style));
check(root.appendChild(leaf));
8.0=>box.paddingLeft;
2.0=>box.borderWidth;
0xff0000=>box.backgroundColor;
check(root.setContainer(box));
check(root.kind()==2 && root.childCount()==1 && root.gap()==12.0);
check(root.getContainer(outBox));
check(outBox.paddingLeft()==8.0 && outBox.borderWidth()==2.0 && outBox.backgroundColor()==0xff0000);
0x00ff00=>box.backgroundColor;
check(root.getContainer(outBox));
check(outBox.backgroundColor()==0xff0000);
check(child.setContainer(box));
check(child.kind()==2);
check(child.appendChild(leaf));
check(root.appendChild(child));
check(root.depth()==3 && root.nodeCount()==4);
check(root.getChild(1,saved));
check(saved.kind()==2 && saved.childCount()==1);
check(saved.getContainer(outBox));
check(outBox.backgroundColor()==0x00ff00);
check(!root.appendChild(root));
check(!leaf.appendChild(child));
check(leaf.gap(4.0)==-1.0);
check(!root.setStyle(style));
check(!root.getStyle(outStyle));
check(leaf.setContainer(box));
check(leaf.kind()==1 && leaf.childCount()==0);
check(leaf.getContainer(outBox));
check(outBox.backgroundColor()==0x00ff00);
20.0=>style.fontSize;
check(leaf.setStyle(style));
check(leaf.getStyle(outStyle));
check(outStyle.fontSize()==20.0);
1=>flow.alignment;
5.0=>flow.marginTop;
check(leaf.setLayout(flow));
check(leaf.getLayout(outFlow));
check(outFlow.alignment()==1 && outFlow.marginTop()==5.0);
check(leaf.setText("Updated"));
check(leaf.text()=="Updated");
check(leaf.getContainer(outBox));
check(outBox.backgroundColor()==0x00ff00);
check(leaf.getLayout(outFlow));
check(outFlow.marginTop()==5.0);
check(!root.setText("Invalid"));
check(root.setChild(0,leaf));
check(root.textBytes()==12);
check(root.getChild(0,saved));
check(saved.text()=="Updated");
check(saved.getStyle(outStyle));
check(outStyle.fontSize()==20.0);
KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear"));
check(curve.add(2.0,24.0,"linear"));
check(root.gap(curve.valueAt(1.0))==12.0);
check(saved.copyFrom(root));
check(root.gap(24.0)==24.0 && saved.gap()==12.0);
check(root.clear());
check(root.kind()==0 && root.gap()==0.0 && root.childCount()==0);
""",58,p)

    run("text", """
@import "KeyframeIO";
TextNode outer;
TextNode inner;
TextNode cell;
TextNode leaf;
TextNode saved;
TextNode root;
TextStyle style;
TextContainer box;
check(outer.rows()==0 && outer.columns()==0);
check(!outer.createTable(0,2));
check(!outer.createTable(256,32));
check(outer.createTable(2,2));
check(outer.kind()==3 && outer.rows()==2 && outer.columns()==2);
check(outer.childCount()==4 && outer.nodeCount()==5 && outer.depth()==2);
check(outer.textBytes()==0);
check(outer.columnWeight(0)==1.0 && outer.columnWeight(1)==1.0);
check(outer.columnWeight(2,1.0)==-1.0);
check(outer.columnWeight(0,0.0)==-1.0);
check(outer.getCellNode(0,0,cell));
check(cell.kind()==2 && cell.childCount()==0);
check(cell.getContainer(box));
check(box.borderWidth()==1.0 && box.paddingLeft()==4.0);
check(!outer.getCellNode(2,0,cell));
check(!outer.getCellNode(0,0,outer));
check(!outer.setCellNode(0,0,outer));
check(!outer.appendChild(cell));
check(!outer.insertChild(0,cell));
check(!outer.setChild(0,cell));
check(!outer.removeChild(0));
check(outer.gap(2.0)==-1.0);
check(leaf.setParagraph("A",style));
check(cell.appendChild(leaf));
check(leaf.setText("BB"));
check(cell.appendChild(leaf));
check(outer.setCellNode(0,0,cell));
check(outer.textBytes()==3 && outer.nodeCount()==7);
check(inner.createTable(1,2));
check(inner.setCellNode(0,0,leaf));
check(outer.setCellNode(1,1,inner));
check(outer.depth()==3 && outer.nodeCount()==9 && outer.textBytes()==5);
check(outer.getCellNode(1,1,saved));
check(saved.kind()==3 && saved.columns()==2 && saved.textBytes()==2);
check(saved.getCellNode(0,0,cell));
check(cell.text()=="BB");
check(inner.clear());
check(outer.getCellNode(1,1,saved));
check(saved.kind()==3);
check(root.appendChild(outer));
check(root.depth()==4 && root.nodeCount()==10);
KeyframeCurve curve;
check(curve.add(0.0,1.0,"linear"));
check(curve.add(2.0,3.0,"linear"));
check(outer.columnWeight(0,curve.valueAt(1.0))==2.0);
check(root.getChild(0,saved));
check(saved.columnWeight(0)==1.0);
check(root.setChild(0,outer));
check(root.getChild(0,saved));
check(saved.columnWeight(0)==2.0);
check(!outer.createTable(1024,1));
check(outer.kind()==3 && outer.columns()==2);
TextNode chain;
TextNode wrapNode;
for(0=>int i;i<31;i++) {
    wrapNode.clear();
    wrapNode.appendChild(chain);
    chain.copyFrom(wrapNode);
}
check(chain.depth()==32);
check(!outer.setCellNode(0,1,chain));
check(outer.nodeCount()==9);
check(outer.clear());
check(outer.kind()==0 && outer.rows()==0 && outer.childCount()==0);
""",56,p)

    run("text", """
@import "KeyframeIO";
TextNode root;
TextNode panels;
TextNode items;
TextNode nested;
TextNode leaf;
TextNode saved;
TextNode tbl;
TextStyle style;
TextList listStyle;
TextList outList;
check(panels.createGrid(2,2));
check(panels.kind()==4 && panels.rows()==2 && panels.columns()==2);
check(panels.nodeCount()==5 && panels.depth()==2);
check(panels.columnGap()==0 && panels.rowGap()==0);
check(panels.columnGap(12)==12 && panels.rowGap(8)==8);
check(panels.columnGap(-1)==-1 && panels.columnGap()==12);
check(panels.rowGap(513)==-1 && panels.rowGap()==8);
check(!panels.createGrid(256,32));
check(panels.kind()==4);
check(!panels.appendChild(leaf));
check(!panels.removeChild(0));
check(!panels.setChild(0,leaf));
check(!panels.setCellNode(0,0,panels));
check(panels.columnWeight(0,2.0)==2.0);
check(!items.createList(listStyle));
2=>listStyle.mode;
7=>listStyle.number;
check(items.createList(listStyle));
check(items.kind()==5 && items.childCount()==0);
check(items.itemLabel(0)=="");
check(leaf.setParagraph("One",style));
check(items.appendChild(leaf));
check(leaf.setText("Two"));
check(items.appendChild(leaf));
check(items.itemLabel(0)=="7." && items.itemLabel(1)=="8.");
check(items.itemLabel(-1)=="");
check(items.gap(4.0)==4.0);
check(items.getList(outList));
check(outList.mode()==2 && outList.number()==7);
1=>listStyle.mode;
check(nested.createList(listStyle));
check(nested.appendChild(leaf));
check(nested.itemLabel(0)=="•");
check(items.appendChild(nested));
check(items.depth()==3 && items.nodeCount()==5);
check(items.itemLabel(2)=="9.");
check(panels.setCellNode(0,0,items));
check(panels.nodeCount()==9 && panels.depth()==4);
check(panels.getCellNode(0,0,saved));
check(saved.kind()==5 && saved.itemLabel(2)=="9.");
check(items.removeChild(0));
check(items.itemLabel(0)=="7." && items.childCount()==2);
check(panels.getCellNode(0,0,saved));
check(saved.childCount()==3);
check(tbl.createTable(1,1));
check(tbl.setCellNode(0,0,panels));
check(tbl.depth()==5);
check(root.appendChild(tbl));
check(root.depth()==6);
check(tbl.columnGap(4)==-1);
check(tbl.columnGap()==-1);
check(leaf.setList(listStyle));
check(leaf.getList(outList));
check(outList.mode()==1);
0=>listStyle.mode;
check(!items.setList(listStyle));
check(leaf.setList(listStyle));
check(!panels.setList(listStyle));
KeyframeCurve curve;
check(curve.add(0.0,8.0,"linear"));
check(curve.add(2.0,24.0,"linear"));
check(panels.columnGap(curve.valueAt(1.0)$int)==16);
check(panels.clear());
check(panels.kind()==0 && panels.rows()==0 && panels.columnGap()==-1);
""",59,p)

    run("text", """
@import "KeyframeIO";
TextDocument doc;
TextNode root;
TextNode leaf;
TextNode saved;
TextNode panels;
TextNode items;
TextNode tbl;
TextStyle style;
TextContainer box;
TextList numbering;
TextPage sheet;
check(doc.nodeCount()==0);
check(!doc.getNode(0,saved));
check(leaf.setParagraph("M",style));
check(doc.addParagraph("M",style));
int dims[2];
check(doc.measureParagraph(0,120,dims));
dims[1]=>int glyphHeight;
doc.clear();
0xff0000=>box.backgroundColor;
check(root.setContainer(box));
check(root.appendChild(leaf));
check(root.appendChild(leaf));
check(root.gap(6.0)==6.0);
check(doc.appendNode(root));
check(doc.nodeCount()==1 && doc.paragraphCount()==0);
check(doc.measureDocument(120,dims));
check(dims[0]==120 && dims[1]==2*glyphHeight+6);
int pixels[120*120*4];
check(doc.exportPixels(120,120,-1,pixels));
check(pixels[0]==255 && pixels[3]==255);
check(pixels[(glyphHeight*120+119)*4]==255);
check(root.gap(12.0)==12.0);
check(doc.measureDocument(120,dims));
check(dims[1]==2*glyphHeight+6);
check(doc.setNode(0,root));
check(doc.measureDocument(120,dims));
check(dims[1]==2*glyphHeight+12);
check(doc.getNode(0,saved));
check(saved.gap()==12.0 && saved.childCount()==2);
0.0=>box.opacity;
check(root.setContainer(box));
check(doc.setNode(0,root));
check(doc.exportPixels(120,120,-1,pixels));
0=>int ink;
for(0=>int i;i<120*120;i++) if(pixels[4*i+3]>0) ink++;
check(ink==0);
check(doc.removeNode(0));
check(!doc.removeNode(0));
check(panels.createGrid(1,2));
check(panels.columnGap(10)==10);
1.0=>box.opacity;
0xff0000=>box.backgroundColor;
check(leaf.setContainer(box));
check(panels.setCellNode(0,0,leaf));
0x00ff00=>box.backgroundColor;
check(leaf.setContainer(box));
check(panels.setCellNode(0,1,leaf));
check(doc.appendNode(panels));
check(doc.exportPixels(120,120,-1,pixels));
check(pixels[4*54]==255 && pixels[4*55+3]==0 && pixels[4*64+3]==0 && pixels[4*65+1]==255);
check(tbl.createTable(1,1));
check(tbl.setCellNode(0,0,panels));
check(doc.setNode(0,tbl));
check(doc.exportPixels(120,120,-1,pixels));
check(pixels[4*65+1]==255);
2=>numbering.mode;
check(items.createList(numbering));
check(items.appendChild(leaf));
check(doc.setNode(0,items));
check(doc.exportPixels(120,120,-1,pixels));
0=>int markerInk;
for(0=>int i;i<120*120;i++) if(i%120<32 && pixels[i*4+3]>0) markerInk++;
check(markerInk>0);
check(pixels[4*119+1]==255);
120=>sheet.width; 120=>sheet.height;
-1=>sheet.backgroundColor;
check(doc.pageCount(sheet)==1);
check(doc.exportPage(sheet,0,pixels));
check(pixels[4*119+1]==255);
check(doc.savePagePNG("recursive-page.png",sheet,0));
check(!doc.measureDocument(20,dims));
123=>pixels[0];
check(!doc.exportPixels(20,120,-1,pixels));
check(pixels[0]==123);
doc.clear();
check(doc.nodeCount()==0);
check(doc.appendNode(panels));
TextTable legacy;
check(legacy.create(1,1));
check(doc.appendTable(legacy));
check(doc.appendNode(items));
check(doc.exportPixels(120,120,-1,pixels));
check(pixels[4*65+1]==255);
check(doc.pageCount(sheet)>=1);
check(doc.exportPage(sheet,0,pixels));
check(pixels[4*65+1]==255);
KeyframeCurve curve;
check(curve.add(0.0,10.0,"linear"));
check(curve.add(2.0,30.0,"linear"));
check(panels.columnGap(curve.valueAt(1.0)$int)==20);
check(doc.setNode(0,panels));
check(doc.exportPixels(120,120,-1,pixels));
check(pixels[4*50+3]==0 && pixels[4*69+3]==0 && pixels[4*70+1]==255);
doc.clear();
check(doc.nodeCount()==0 && doc.tableCount()==0);
""",74,p)
    assert (p / "recursive-page.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")

def text_recent():
    directory = tempfile.TemporaryDirectory()
    p = pathlib.Path(directory.name)
    run("text", """
TextDocument doc;
TextStyle style;
TextRun runItem;
TextParagraphStyle flow;
TextContainer box;
TextList numbering;
TextNode root;
TextNode leaf;
TextTable tbl;
TextGrid panels;
check(doc.saveNative("native-empty.cktxt"));
check(!doc.saveNative("native-empty.cktxt"));
check(!doc.saveNative("native-wrong.txt"));
check(!doc.saveNative(""));
check(doc.addParagraph("Native café",style));
check(runItem.set(" mixed",style));
check(doc.appendRun(0,runItem));
2=>flow.alignment;
check(doc.setParagraphLayout(0,flow));
0xff0000=>box.backgroundColor;
check(doc.setParagraphContainer(0,box));
2=>numbering.mode;
check(doc.setParagraphList(0,numbering));
check(root.createList(numbering));
check(leaf.setParagraph("Nested UTF8",style));
check(root.appendChild(leaf));
check(doc.appendNode(root));
check(tbl.create(1,1));
check(tbl.setCell(0,0,"Table cell",style));
check(doc.appendTable(tbl));
check(panels.create(1,1));
check(panels.setPanel(0,0,"Grid cell",style));
check(doc.appendGrid(panels));
check(doc.saveNative("native-full.cktxt"));
check(doc.saveNative("native-copy.cktxt"));
check(!doc.saveNative("native-full.cktxt"));
check(doc.paragraphCount()==1 && doc.nodeCount()==1 && doc.tableCount()==1 && doc.gridCount()==1);
check(doc.paragraphText(0)=="Native café mixed");
check(doc.removeNode(0));
check(doc.saveNative("native-changed.cktxt"));
doc.clear();
check(doc.saveNative("native-cleared.cktxt"));
""",28,p)
    import struct
    native_empty = (p / "native-empty.cktxt").read_bytes()
    native_full = (p / "native-full.cktxt").read_bytes()
    assert native_empty == b"CKTXTDOC" + struct.pack("<IIII", 4, 0, 0, 0)
    assert native_full[:24] == b"CKTXTDOC" + struct.pack("<IIII", 4, 1, 2, 1)
    assert native_full == (p / "native-copy.cktxt").read_bytes()
    assert native_empty == (p / "native-cleared.cktxt").read_bytes()
    assert native_full != (p / "native-changed.cktxt").read_bytes()
    assert "Native café mixed".encode("utf-8") in native_full
    assert b"Nested UTF8" in native_full and b"Table cell" in native_full and b"Grid cell" in native_full
    assert not (p / "native-wrong.txt").exists()

    # Invalid native fixtures use the writer's previous test output.
    native_good = (p / "native-full.cktxt").read_bytes()
    (p / "native-bad-magic.cktxt").write_bytes(b"BADMAGIC" + native_good[8:])
    (p / "native-bad-version.cktxt").write_bytes(native_good[:8] + struct.pack("<I", 5) + native_good[12:])
    (p / "native-truncated.cktxt").write_bytes(native_good[:-1])
    (p / "native-trailing.cktxt").write_bytes(native_good + b"x")
    (p / "native-bad-count.cktxt").write_bytes(native_good[:12] + struct.pack("<I", 0xffffffff) + native_good[16:])
    (p / "native-bad-string.cktxt").write_bytes(native_good[:24] + struct.pack("<I", 0xffffffff) + native_good[28:])
    run("text", """
TextDocument doc;
TextStyle style;
TextNode root;
TextContainer box;
TextParagraphStyle flow;
TextList numbering;
check(doc.addParagraph("Original",style));
check(!doc.loadNative("native-missing.cktxt"));
check(!doc.loadNative("native-wrong.txt"));
check(!doc.loadNative("native-bad-magic.cktxt"));
check(!doc.loadNative("native-bad-version.cktxt"));
check(!doc.loadNative("native-truncated.cktxt"));
check(!doc.loadNative("native-trailing.cktxt"));
check(!doc.loadNative("native-bad-count.cktxt"));
check(!doc.loadNative("native-bad-string.cktxt"));
check(doc.paragraphCount()==1 && doc.paragraphText(0)=="Original");
check(doc.loadNative("native-full.cktxt"));
check(doc.paragraphCount()==1 && doc.tableCount()==1 && doc.gridCount()==1 && doc.nodeCount()==1);
check(doc.paragraphText(0)=="Native café mixed");
check(doc.runCount(0)==1 && doc.runText(0,0)==" mixed");
check(doc.getParagraphLayout(0,flow));
check(flow.alignment()==2);
check(doc.getParagraphContainer(0,box));
check(box.backgroundColor()==0xff0000);
check(doc.getParagraphList(0,numbering));
check(numbering.mode()==2);
check(doc.getNode(0,root));
check(root.kind()==5 && root.childCount()==1);
check(root.itemLabel(0)=="1.");
check(doc.saveNative("native-roundtrip.cktxt"));
int dims[2];
check(doc.measureDocument(320,dims));
check(dims[0]==320 && dims[1]>0);
int pixels[320*240*4];
check(doc.exportPixels(320,240,-1,pixels));
check(doc.savePNG("native-restored.png",320,240,-1));
check(!doc.loadNative("native-truncated.cktxt"));
check(doc.nodeCount()==1 && doc.runCount(0)==1);
check(doc.saveNative("native-after-error.cktxt"));
check(doc.loadNative("native-empty.cktxt"));
check(doc.paragraphCount()==0 && doc.nodeCount()==0 && doc.tableCount()==0 && doc.gridCount()==0);
check(doc.saveNative("native-empty-roundtrip.cktxt"));
""",34,p)
    assert (p / "native-roundtrip.cktxt").read_bytes() == native_good
    assert (p / "native-after-error.cktxt").read_bytes() == native_good
    assert (p / "native-empty-roundtrip.cktxt").read_bytes() == (p / "native-empty.cktxt").read_bytes()

    # TXT import/export: exact UTF-8 bytes and transactional failures.
    (p / "plain-input.txt").write_bytes(b"\xef\xbb\xbf" + "café\r\n\rsecond\n".encode("utf-8"))
    (p / "plain-empty.txt").write_bytes(b"")
    (p / "plain-invalid.txt").write_bytes(b"\xff")
    (p / "plain-nul.txt").write_bytes(b"a\x00b")
    (p / "plain-long.txt").write_bytes(b"a" * 65537)
    (p / "plain-lines.txt").write_bytes(b"\n" * 4096)
    (p / "plain-budget.txt").write_bytes((b"a" * 65536 + b"\n") * 17)
    run("text", """
TextDocument doc;
TextStyle style;
TextTable table;
TextGrid grid;
TextNode root;
TextNode leaf;
TextList marker;
TextRun mixed;
check(doc.addParagraph("original",style));
check(!doc.loadTXT("plain-missing.txt"));
check(!doc.loadTXT("native-full.cktxt"));
check(!doc.loadTXT("plain-invalid.txt"));
check(!doc.loadTXT("plain-nul.txt"));
check(!doc.loadTXT("plain-long.txt"));
check(!doc.loadTXT("plain-lines.txt"));
check(!doc.loadTXT("plain-budget.txt"));
check(doc.paragraphCount()==1 && doc.paragraphText(0)=="original");
check(doc.loadTXT("plain-input.txt"));
check(doc.paragraphCount()==4);
check(doc.paragraphText(0)=="café");
check(doc.paragraphText(1)=="");
check(doc.paragraphText(2)=="second");
check(doc.paragraphText(3)=="");
check(doc.saveTXT("plain-output.txt"));
check(!doc.saveTXT("plain-output.txt"));
check(!doc.saveTXT("plain-wrong.cktxt"));
check(doc.loadTXT("plain-empty.txt"));
check(doc.paragraphCount()==0);
check(doc.saveTXT("plain-empty-out.txt"));
check(doc.addParagraph("first",style));
check(mixed.set(" mixed",style));
check(doc.appendRun(0,mixed));
check(table.create(1,2));
check(table.setCell(0,0,"left",style));
check(table.setCell(0,1,"right",style));
check(doc.appendTable(table));
check(grid.create(1,2));
check(grid.setPanel(0,0,"A",style));
check(grid.setPanel(0,1,"B",style));
check(doc.appendGrid(grid));
check(marker.mode(2)==2);
check(root.createList(marker));
check(leaf.setParagraph("nested",style));
check(root.appendChild(leaf));
check(doc.appendNode(root));
check(doc.addParagraph("last",style));
check(doc.saveTXT("plain-complex.txt"));
check(doc.loadTXT("plain-complex.txt"));
check(doc.tableCount()==0 && doc.gridCount()==0 && doc.nodeCount()==0);
check(doc.paragraphCount()==5);
check(doc.paragraphText(0)=="first mixed");
check(doc.paragraphText(3)=="1. nested");
check(doc.paragraphText(4)=="last");
check(doc.runCount(0)==0);
""",46,p)
    assert (p / "plain-output.txt").read_bytes() == "café\n\nsecond\n".encode("utf-8")
    assert (p / "plain-empty-out.txt").read_bytes() == b""
    assert (p / "plain-complex.txt").read_bytes() == b"first mixed\nleft\tright\nA\tB\n1. nested\nlast"
    assert not (p / "plain-wrong.cktxt").exists()

    # SVG uses the shared text renderer rather than embedding a PNG.
    run("text", """
TextDocument doc;
TextStyle style;
TextContainer box;
TextParagraphStyle flow;
TextNode root;
TextNode leaf;
TextTable table;
check(doc.saveSVG("text-svg-empty.svg",120,80,-1));
check(doc.saveSVG("text-svg-white.svg",120,80,0xffffff));
check(!doc.saveSVG("text-svg-empty.svg",120,80,0));
check(!doc.saveSVG("text-svg-wrong.png",120,80,0));
check(!doc.saveSVG("text-svg-zero.svg",0,80,0));
check(!doc.saveSVG("text-svg-large.svg",4096,4096,0));
check(!doc.saveSVG("text-svg-bg.svg",120,80,-2));
check(!doc.saveSVG("text-svg-color.svg",120,80,0x1000000));
check(style.color(0xff0000)==0xff0000);
check(doc.addParagraph("Vector café",style));
check(box.backgroundColor(0x00ff00)==0x00ff00);
check(doc.setParagraphContainer(0,box));
check(table.create(1,2));
check(table.setCell(0,0,"Left",style));
check(table.setCell(0,1,"Right",style));
check(doc.appendTable(table));
check(leaf.setParagraph("Nested",style));
check(root.appendChild(leaf));
check(doc.appendNode(root));
check(doc.saveSVG("text-svg-rich.svg",240,160,-1));
check(doc.savePNG("text-svg-reference.png",240,160,-1));
check(doc.paragraphCount()==1 && doc.tableCount()==1 && doc.nodeCount()==1);
check(flow.marginLeft(200)==200);
check(doc.setParagraphLayout(0,flow));
check(!doc.saveSVG("text-svg-invalid.svg",120,80,-1));
check(flow.marginLeft(0)==0);
check(doc.setParagraphLayout(0,flow));
check(doc.saveSVG("text-svg-invalid.svg",240,160,-1));
""",28,p)
    import xml.etree.ElementTree as ET
    svg_ns = "{http://www.w3.org/2000/svg}"
    for name, w, h in (("text-svg-empty.svg",120,80), ("text-svg-white.svg",120,80), ("text-svg-rich.svg",240,160), ("text-svg-invalid.svg",240,160)):
        svg = ET.parse(p / name).getroot()
        assert svg.tag == svg_ns + "svg"
        assert tuple(map(float, svg.attrib["viewBox"].split())) == (0,0,w,h)
        assert not list(svg.iter(svg_ns + "image")), name
    rich = ET.parse(p / "text-svg-rich.svg").getroot()
    assert list(rich.iter(svg_ns + "path"))
    assert not list(ET.parse(p / "text-svg-empty.svg").getroot().iter(svg_ns + "path"))
    for name in ("text-svg-wrong.png","text-svg-zero.svg","text-svg-large.svg","text-svg-bg.svg","text-svg-color.svg"):
        assert not (p / name).exists(), name

    # PDF pages are emitted by Cairo, not assembled from PNG snapshots.
    run("text", """
TextDocument doc;
TextPage page;
TextStyle style;
TextParagraphStyle flow;
TextNode root;
TextNode leaf;
TextTable table;
check(page.width(240)==240);
check(page.height(120)==120);
check(page.marginLeft(10)==10);
check(page.marginRight(10)==10);
check(page.marginTop(10)==10);
check(page.marginBottom(10)==10);
check(doc.pageCount(page)==1);
check(doc.savePDF("text-pdf-empty.pdf",page));
check(!doc.savePDF("text-pdf-empty.pdf",page));
check(!doc.savePDF("text-pdf-wrong.svg",page));
check(page.backgroundColor(-1)==-1);
check(doc.savePDF("text-pdf-transparent.pdf",page));
check(style.fontSize(16)==16);
check(doc.addParagraph("First café",style));
check(flow.marginBottom(75)==75);
check(doc.setParagraphLayout(0,flow));
check(doc.addParagraph("Second page",style));
check(doc.setParagraphLayout(1,flow));
check(doc.addParagraph("Third page",style));
check(doc.setParagraphLayout(2,flow));
check(doc.pageCount(page)==3);
check(doc.savePDF("text-pdf-three.pdf",page));
check(doc.paragraphCount()==3);
check(page.marginTop(110)==110);
check(doc.pageCount(page)==-1);
check(!doc.savePDF("text-pdf-invalid.pdf",page));
check(page.marginTop(10)==10);
check(page.height(40)==40);
check(doc.pageCount(page)==-1);
check(!doc.savePDF("text-pdf-oversize.pdf",page));
check(page.height(120)==120);
check(doc.savePDF("text-pdf-invalid.pdf",page));
doc.clear();
check(table.create(1,2));
check(table.setCell(0,0,"Left",style));
check(table.setCell(0,1,"Right",style));
check(doc.appendTable(table));
check(leaf.setParagraph("Nested",style));
check(root.appendChild(leaf));
check(doc.appendNode(root));
check(doc.pageCount(page)==1);
check(doc.savePDF("text-pdf-rich.pdf",page));
""",41,p)
    import re
    for name, pages in (("text-pdf-empty.pdf",1), ("text-pdf-transparent.pdf",1), ("text-pdf-three.pdf",3), ("text-pdf-invalid.pdf",3), ("text-pdf-rich.pdf",1)):
        pdf = (p / name).read_bytes()
        assert pdf.startswith(b"%PDF-") and pdf.rstrip().endswith(b"%%EOF"), name
        # Cairo 1.18+ may store page dictionaries in compressed PDF object streams.
        import zlib
        chunks = [pdf]
        for stream in re.finditer(rb"(?m)^\d+\s+\d+\s+obj\s*\r?\n<<\s*/Type\s*/ObjStm\b([^>]*?)>>\s*\r?\nstream\r?\n", pdf):
            assert re.search(rb"/Filter\s*/FlateDecode\b", stream.group(1)), name
            chunks.append(zlib.decompress(pdf[stream.end():]))
        objects = b"\n".join(chunks)
        assert len(re.findall(rb"/Type\s*/Page\b",objects)) == pages, name
        assert len(re.findall(rb"/MediaBox\s*\[\s*0\s+0\s+180\s+90\s*\]",objects)) == pages, name
    assert not (p / "text-pdf-wrong.svg").exists()
    assert not (p / "text-pdf-oversize.pdf").exists()


def text_page_breaks():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextPage page;
TextStyle style;
TextTable table;
TextNode leaf;
check(page.width(240)==240);
check(page.height(240)==240);
check(page.breakCount()==0);
check(page.breakAt(0)==-1);
check(!page.addBreak(0));
check(!page.addBreak(-1));
check(!page.addBreak(4608));
check(doc.addParagraph("First",style));
check(table.create(1,1));
check(table.setCell(0,0,"Table",style));
check(doc.appendTable(table));
check(leaf.setParagraph("Node",style));
check(doc.appendNode(leaf));
check(doc.addParagraph("Last",style));
check(doc.pageCount(page)==1);
check(page.addBreak(3));
check(page.addBreak(1));
check(!page.addBreak(1));
check(page.breakCount()==2);
check(page.breakAt(0)==1 && page.breakAt(1)==3);
check(page.breakAt(-1)==-1 && page.breakAt(2)==-1);
check(doc.pageCount(page)==3);
check(doc.savePDF("explicit.pdf",page));
check(doc.savePagePNG("explicit-page.png",page,2));
check(!doc.savePagePNG("explicit-bad.png",page,3));
check(!page.removeBreak(2));
check(page.removeBreak(1));
check(doc.pageCount(page)==2);
check(page.addBreak(4));
check(doc.pageCount(page)==-1);
check(!doc.savePDF("invalid-break.pdf",page));
check(page.removeBreak(4));
check(doc.pageCount(page)==2);
page.clearBreaks();
check(page.breakCount()==0);
check(doc.pageCount(page)==1);
check(doc.paragraphCount()==2 && doc.tableCount()==1 && doc.nodeCount()==1);
doc.clear();
check(page.addBreak(1));
check(doc.pageCount(page)==-1);
page.clearBreaks();
check(doc.pageCount(page)==1);
""",39,p)
        assert (p / "explicit.pdf").read_bytes().startswith(b"%PDF-")
        assert (p / "explicit-page.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert not (p / "explicit-bad.png").exists()
        assert not (p / "invalid-break.pdf").exists()



def text_page_furniture():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextPage page;
TextStyle style;
TextParagraphStyle flow;
check(page.width(160)==160);
check(page.height(120)==120);
check(page.headerHeight()==0 && page.footerHeight()==0);
check(page.backgroundColor(-1)==-1);
check(!page.setHeader("Header",style,0));
check(!page.setFooter("Footer",style,2049));
check(style.color(0xff0000)==0xff0000);
check(page.setHeader("Header",style,30));
check(style.color(0x0000ff)==0x0000ff);
check(page.setFooter("Footer",style,30));
check(page.headerHeight()==30 && page.footerHeight()==30);
check(style.color(0)==0);
check(doc.addParagraph("First",style));
check(doc.addParagraph("Second",style));
check(flow.marginBottom(25)==25);
check(doc.setParagraphLayout(0,flow));
check(doc.setParagraphLayout(1,flow));
check(doc.pageCount(page)==2);
int pixels[160*120*4];
for(0=>int j;j<2;j++) {
    check(doc.exportPage(page,j,pixels));
    0=>int redInk; 0=>int blueInk;
    for(0=>int i;i<160*120;i++) {
        if(pixels[4*i+3]>0 && i/160<30 && pixels[4*i]>200 && pixels[4*i+2]<20) redInk++;
        if(pixels[4*i+3]>0 && i/160>=90 && pixels[4*i+2]>200 && pixels[4*i]<20) blueInk++;
    }
    check(redInk>0 && blueInk>0);
}
check(doc.savePDF("bands.pdf",page));
check(doc.savePagePNG("bands.png",page,1));
check(!page.setHeader("Bad",style,-1));
check(page.headerHeight()==30);
check(page.setHeader("Too short",style,1));
check(doc.pageCount(page)==-1);
check(!doc.savePDF("bad-bands.pdf",page));
check(page.setHeader("Header",style,100));
check(doc.pageCount(page)==-1);
page.clearHeader();
page.clearFooter();
check(page.headerHeight()==0 && page.footerHeight()==0);
check(doc.pageCount(page)==1);
doc.clear();
check(page.setFooter("Footer",style,30));
check(doc.pageCount(page)==1);
check(doc.exportPage(page,0,pixels));
""",36,p)
        assert (p / "bands.pdf").read_bytes().startswith(b"%PDF-")
        assert (p / "bands.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert not (p / "bad-bands.pdf").exists()



def text_page_numbers():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextPage page;
TextPage reference;
TextStyle style;
check(page.width(240)==240);
check(page.height(120)==120);
check(reference.width(240)==240);
check(reference.height(120)==120);
check(page.numbering()==0 && page.firstNumber()==1);
check(page.numbering(2)==-1);
check(page.firstNumber(0)==-1);
check(page.firstNumber(1000000)==-1);
check(page.setFooter("Page {page} / {pages}",style,30));
check(reference.setFooter("Page {page} / {pages}",style,30));
check(doc.addParagraph("Same body",style));
check(doc.addParagraph("Same body",style));
check(page.addBreak(1));
check(reference.addBreak(1));
check(doc.pageCount(page)==2);
int a[240*120*4];
int b[240*120*4];
check(doc.exportPage(page,0,a));
check(doc.exportPage(reference,0,b));
0=>int difference;
for(0=>int i;i<a.size();i++) if(a[i]!=b[i]) difference++;
check(difference==0);
check(page.numbering(1)==1);
check(page.firstNumber(7)==7);
check(doc.pageCount(page)==2);
check(reference.setFooter("Page 7 / 2",style,30));
check(doc.exportPage(page,0,a));
check(doc.exportPage(reference,0,b));
0=>difference;
for(0=>int i;i<a.size();i++) if(a[i]!=b[i]) difference++;
check(difference==0);
check(reference.setFooter("Page 8 / 2",style,30));
check(doc.exportPage(page,1,a));
check(doc.exportPage(reference,1,b));
0=>difference;
for(0=>int i;i<a.size();i++) if(a[i]!=b[i]) difference++;
check(difference==0);
check(doc.savePDF("numbered.pdf",page));
check(doc.savePagePNG("numbered.png",page,1));
check(page.setFooter("{{page}} {unknown} }} {page}",style,30));
check(reference.setFooter("{page} {unknown} } 7",style,30));
check(doc.exportPage(page,0,a));
check(doc.exportPage(reference,0,b));
0=>difference;
for(0=>int i;i<a.size();i++) if(a[i]!=b[i]) difference++;
check(difference==0);
check(page.setHeader("{pages}",style,1));
check(doc.pageCount(page)==-1);
check(!doc.savePDF("invalid-numbered.pdf",page));
page.clearHeader();
// The unexpanded escape template can be wider than its rendered text.
// Restore a short template before checking the disabled numbering mode.
check(page.setFooter("Page {page}",style,30));
check(page.numbering(0)==0);
check(doc.pageCount(page)==2);
""",42,p)
        assert (p / "numbered.pdf").read_bytes().startswith(b"%PDF-")
        assert (p / "numbered.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert not (p / "invalid-numbered.pdf").exists()



def text_split_paragraphs():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextPage page;
TextStyle style;
TextRun mixed;
check(page.width(160)==160);
check(page.height(48)==48);
check(page.splitParagraphs()==0);
check(page.splitParagraphs(2)==-1);
check(style.fontSize(16)==16);
check(doc.addParagraph("One\\nTwo\\nThree\\nFour\\nFive\\nSix",style));
check(style.color(0xff0000)==0xff0000);
check(mixed.set("\\nSeven\\nEight",style));
check(doc.appendRun(0,mixed));
check(doc.pageCount(page)==-1);
check(page.splitParagraphs(1)==1);
doc.pageCount(page)=>int count;
check(count>=3 && count<=8);
int pixels[160*48*4];
check(doc.exportPage(page,0,pixels));
check(doc.exportPage(page,count-1,pixels));
check(!doc.exportPage(page,count,pixels));
0=>int redInk;
for(0=>int i;i<160*48;i++) {
    if(pixels[i*4]>200 && pixels[i*4+1]<100 && pixels[i*4+2]<100) redInk++;
}
check(redInk>0);
check(doc.savePDF("split.pdf",page));
check(doc.savePagePNG("split-last.png",page,count-1));
check(doc.paragraphCount()==1);
check(doc.paragraphText(0)=="One\\nTwo\\nThree\\nFour\\nFive\\nSix\\nSeven\\nEight");
check(doc.addParagraph("Next",style));
check(page.addBreak(1));
check(doc.pageCount(page)==count+1);
check(page.removeBreak(1));
check(doc.pageCount(page)>=count);
check(page.height(1)==1);
check(doc.pageCount(page)==-1);
check(!doc.savePDF("bad-split.pdf",page));
check(page.height(48)==48);
check(page.splitParagraphs(0)==0);
check(doc.pageCount(page)==-1);
""",31,p)
        assert (p / "split.pdf").read_bytes().startswith(b"%PDF-")
        assert (p / "split-last.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert not (p / "bad-split.pdf").exists()



def text_split_tables():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextPage page;
TextStyle style;
TextTable table;
TextContainer box;
check(page.width(160)==160);
check(page.height(48)==48);
check(page.splitTables()==0);
check(page.splitTables(2)==-1);
check(style.fontSize(16)==16);
check(table.create(6,1));
for(0=>int i;i<6;i++) {
    check(table.setCell(i,0,"Row "+Std.itoa(i),style));
    if(i<3) 0xff0000=>box.backgroundColor;
    else 0x0000ff=>box.backgroundColor;
    check(table.setCellContainer(i,0,box));
}
check(doc.appendTable(table));
check(doc.pageCount(page)==-1);
check(page.splitTables(1)==1);
doc.pageCount(page)=>int count;
check(count>=3 && count<=6);
int pixels[160*48*4];
check(doc.exportPage(page,0,pixels));
check(pixels[0]==255 && pixels[2]==0);
check(doc.exportPage(page,count-1,pixels));
check(pixels[0]==0 && pixels[2]==255);
check(!doc.exportPage(page,count,pixels));
check(doc.savePDF("table-split.pdf",page));
check(doc.savePagePNG("table-last.png",page,count-1));
check(table.rows()==6 && doc.tableCount()==1);
check(doc.addParagraph("After table",style));
check(page.addBreak(1));
check(doc.pageCount(page)==count+1);
check(page.removeBreak(1));
check(page.height(1)==1);
check(doc.pageCount(page)==-1);
check(!doc.savePDF("bad-table.pdf",page));
check(page.height(48)==48);
check(page.splitTables(0)==0);
check(doc.pageCount(page)==-1);
doc.clear();
TextGrid grid;
check(grid.create(6,1));
for(0=>int i;i<6;i++) check(grid.setPanel(i,0,"Panel",style));
check(doc.appendGrid(grid));
check(page.splitTables(1)==1);
check(doc.pageCount(page)==-1);
""",50,p)
        assert (p / "table-split.pdf").read_bytes().startswith(b"%PDF-")
        assert (p / "table-last.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert not (p / "bad-table.pdf").exists()



def text_frame_foundation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFrame frame;
TextFrame other;
TextContainer box;
TextContainer copy;
int dims[2];
int wrong[1];
check(frame.x()==0 && frame.y()==0);
check(frame.width()==320 && frame.height()==240);
check(frame.page()==0);
check(frame.contentSize(dims));
check(dims[0]==320 && dims[1]==240);
check(frame.setGeometry(10,20,100,80));
check(frame.x()==10 && frame.y()==20 && frame.width()==100 && frame.height()==80);
check(!frame.setGeometry(1,2,0,40));
check(frame.x()==10 && frame.y()==20 && frame.width()==100 && frame.height()==80);
check(frame.x(-1)==-1);
check(frame.y(4096)==-1);
check(frame.width(4097)==-1);
check(frame.height(0)==-1);
check(frame.page(-1)==-1);
check(frame.page(4096)==-1);
check(frame.page(3)==3);
check(frame.x(15)==15);
check(frame.y(25)==25);
check(frame.width(120)==120);
check(frame.height(90)==90);
check(other.width()==320 && other.page()==0);
5=>box.paddingLeft;
7=>box.paddingRight;
3=>box.paddingTop;
4=>box.paddingBottom;
2=>box.borderWidth;
0xff0000=>box.backgroundColor;
check(frame.setContainer(box));
check(frame.contentSize(dims));
check(dims[0]==104 && dims[1]==79);
20=>box.paddingLeft;
check(frame.getContainer(copy));
check(copy.paddingLeft()==5 && copy.backgroundColor()==0xff0000);
check(frame.contentSize(dims) && dims[0]==104);
check(!frame.contentSize(wrong));
check(frame.width(1)==1);
check(!frame.contentSize(dims));
check(dims[0]==104 && dims[1]==79);
frame.reset();
check(frame.x()==0 && frame.y()==0 && frame.page()==0);
check(frame.contentSize(dims) && dims[0]==320 && dims[1]==240);
check(frame.getContainer(copy));
check(copy.paddingLeft()==0 && copy.borderWidth()==0);
""",35,p)



def text_frame_flow():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFrame frame;
TextFrame copy;
TextStyle style;
check(flow.frameCount()==0);
check(flow.ready()==0);
check(flow.frameText(0)=="");
check(style.fontSize(16)==16);
check(frame.setGeometry(0,0,200,25));
check(flow.appendFrame(frame));
check(frame.page(1)==1);
check(flow.appendFrame(frame));
check(flow.frameCount()==2);
check(flow.getFrame(0,copy));
check(copy.page()==0);
check(flow.getFrame(1,copy));
check(copy.page()==1);
check(!flow.getFrame(2,copy));
check(flow.setText("First\\nSecond",style));
check(flow.layout());
check(flow.ready()==1);
check(flow.frameText(0)=="First\\n");
check(flow.frameText(1)=="Second");
check(flow.frameText(0)+flow.frameText(1)=="First\\nSecond");
check(flow.frameText(-1)=="");
check(frame.height(100)==100);
check(flow.setFrame(0,frame));
check(flow.ready()==0);
check(flow.frameText(0)=="");
check(flow.layout());
check(flow.frameText(0)=="First\\nSecond");
check(flow.frameText(1)=="");
check(!flow.setFrame(2,frame));
check(flow.ready()==1);
check(flow.setText("café",style));
check(flow.ready()==0);
check(flow.layout());
check(flow.frameText(0)=="café");
check(flow.removeFrame(1));
check(flow.frameCount()==1);
check(!flow.removeFrame(1));
check(flow.ready()==0);
check(flow.layout());
flow.clearFrames();
check(flow.frameCount()==0);
check(flow.ready()==0);
check(flow.layout());
check(flow.ready()==1);
""",43,p)



def text_frame_mixed():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFrame frame;
TextStyle base;
TextStyle large;
TextRun run;
check(flow.overflowBytes()==-1);
check(flow.overflowText()=="");
check(base.fontSize(16)==16);
check(large.fontSize(64)==64);
check(flow.setText("small\\n",base));
check(run.set("café",large));
check(flow.appendRun(run));
check(run.setText("changed"));
check(frame.setGeometry(0,0,200,25));
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.ready()==1);
check(flow.frameText(0)=="small\\n");
check(flow.overflowText()=="café");
check(flow.overflowBytes()==5);
check(frame.setGeometry(0,0,320,150));
check(flow.appendFrame(frame));
check(flow.overflowBytes()==-1);
check(flow.overflowText()=="");
check(flow.layout());
check(flow.frameText(1)=="café");
check(flow.overflowBytes()==0);
check(flow.overflowText()=="");
check(flow.setText("",base));
check(flow.overflowBytes()==-1);
check(run.set("MMMMMMMMMMMMMMMMMMMMMMMM",large));
check(flow.appendRun(run));
check(frame.setGeometry(0,0,100,100));
check(flow.setFrame(0,frame));
check(frame.setGeometry(0,0,2000,300));
check(flow.setFrame(1,frame));
check(flow.layout());
check(flow.frameText(0)!="");
check(flow.frameText(1)!="");
check(flow.frameText(0)+flow.frameText(1)+flow.overflowText()=="MMMMMMMMMMMMMMMMMMMMMMMM");
check(flow.overflowBytes()==0);
flow.clearFrames();
check(flow.layout());
check(flow.overflowBytes()==24);
check(flow.overflowText()=="MMMMMMMMMMMMMMMMMMMMMMMM");
check(flow.setText("reset",base));
check(flow.layout());
check(flow.overflowBytes()==5);
check(flow.overflowText()=="reset");
check(frame.setGeometry(0,0,200,1));
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.frameText(0)=="");
check(flow.overflowText()=="reset");
""",48,p)


def text_frame_render():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFrame frame;
TextContainer box;
TextStyle style;
TextStyle accent;
TextRun run;
int pixels[160*100*4];
int wrong[1];
check(flow.pageCount()==-1);
check(!flow.exportPage(0,160,100,-1,pixels));
check(flow.setText("A\\n",style));
check(accent.fontSize(20)==20);
check(run.set("B",accent));
check(flow.appendRun(run));
check(frame.setGeometry(10,10,60,25));
0xff0000=>box.backgroundColor;
check(frame.setContainer(box));
check(flow.appendFrame(frame));
check(frame.setGeometry(80,20,60,60));
check(frame.page(2)==2);
0x0000ff=>box.backgroundColor;
check(frame.setContainer(box));
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.pageCount()==3);
check(flow.frameText(0)=="A\\n");
check(flow.frameText(1)=="B");
check(flow.exportPage(0,160,100,-1,pixels));
check(pixels[3]==0);
check(pixels[(11*160+11)*4]==255);
check(pixels[(11*160+11)*4+3]==255);
check(pixels[(21*160+81)*4+3]==0);
check(flow.exportPage(1,160,100,0xffffff,pixels));
check(pixels[0]==255 && pixels[1]==255 && pixels[2]==255 && pixels[3]==255);
check(flow.exportPage(2,160,100,-1,pixels));
check(pixels[(21*160+81)*4+2]==255);
check(pixels[(11*160+11)*4+3]==0);
check(!flow.exportPage(3,160,100,-1,pixels));
check(!flow.exportPage(-1,160,100,-1,pixels));
check(!flow.exportPage(0,160,100,-2,pixels));
check(!flow.exportPage(0,160,100,-1,wrong));
check(!flow.savePagePNG("bad.png",0,100,100,-1));
check(flow.savePagePNG("flow.png",2,160,100,-1));
check(!flow.savePagePNG("flow.png",2,160,100,-1));
check(!flow.savePagePNG("flow.jpg",2,160,100,-1));
check(flow.setText("reset",style));
check(flow.pageCount()==-1);
check(!flow.exportPage(0,160,100,-1,pixels));
flow.clearFrames();
check(flow.layout());
check(flow.pageCount()==0);
check(!flow.exportPage(0,160,100,-1,pixels));
""",41,p)
        assert (p / "flow.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert not (p / "bad.png").exists()


def text_frame_native():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFlow restored;
TextFrame frame;
TextFrame copy;
TextContainer box;
TextContainer decoration;
TextStyle style;
TextStyle large;
TextRun run;
check(style.fontSize(16)==16);
check(large.fontSize(64)==64);
check(flow.setText("small\\n",style));
check(run.set("café",large));
check(flow.appendRun(run));
check(frame.setGeometry(10,20,200,25));
0xff0000=>box.backgroundColor;
2=>box.paddingLeft;
check(frame.setContainer(box));
check(flow.appendFrame(frame));
check(frame.setGeometry(30,40,300,150));
check(frame.page(2)==2);
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.frameText(0)=="small\\n");
check(flow.frameText(1)=="café");
check(flow.saveNative("flow.ckflow"));
check(!flow.saveNative("flow.ckflow"));
check(!flow.saveNative("flow.cktxt"));
check(restored.setText("old",style));
check(restored.loadNative("flow.ckflow"));
check(restored.ready()==0);
check(restored.pageCount()==-1);
check(restored.frameCount()==2);
check(restored.getFrame(0,copy));
check(copy.x()==10 && copy.y()==20 && copy.width()==200 && copy.height()==25);
check(copy.page()==0);
check(copy.getContainer(decoration));
check(decoration.backgroundColor()==0xff0000 && decoration.paddingLeft()==2);
check(restored.getFrame(1,copy));
check(copy.page()==2 && copy.width()==300 && copy.height()==150);
check(restored.layout());
check(restored.frameText(0)==flow.frameText(0));
check(restored.frameText(1)==flow.frameText(1));
check(restored.overflowBytes()==0);
check(restored.pageCount()==3);
check(restored.saveNative("roundtrip.ckflow"));
check(!restored.loadNative("missing.ckflow"));
check(!restored.loadNative("flow.cktxt"));
check(restored.ready()==1);
check(restored.frameText(1)=="café");
TextFlow empty;
check(empty.saveNative("empty.ckflow"));
check(restored.loadNative("empty.ckflow"));
check(restored.frameCount()==0);
check(restored.layout());
check(restored.overflowBytes()==0);
""",44,p)
        data = (p / "flow.ckflow").read_bytes()
        assert data.startswith(b"CKTXFLOW\x02\x00\x00\x00")
        assert data == (p / "roundtrip.ckflow").read_bytes()
        (p / "bad-magic.ckflow").write_bytes(b"X" + data[1:])
        (p / "bad-version.ckflow").write_bytes(data[:8] + b"\x03" + data[9:])
        (p / "truncated.ckflow").write_bytes(data[:-1])
        (p / "trailing.ckflow").write_bytes(data + b"x")
        # Final frame occupies 92 bytes: width begins eight bytes into it.
        offset = len(data) - 92 + 8
        (p / "bad-geometry.ckflow").write_bytes(data[:offset] + b"\x00"*4 + data[offset+4:])
        run("text", """
TextFlow flow;
TextStyle style;
TextFrame frame;
check(flow.setText("preserve",style));
check(flow.appendFrame(frame));
check(flow.layout());
check(!flow.loadNative("bad-magic.ckflow"));
check(!flow.loadNative("bad-version.ckflow"));
check(!flow.loadNative("truncated.ckflow"));
check(!flow.loadNative("trailing.ckflow"));
check(!flow.loadNative("bad-geometry.ckflow"));
check(flow.ready()==1);
check(flow.frameCount()==1);
check(flow.frameText(0)=="preserve");
""",11,p)


def text_accessibility():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextStyle style;
TextRun mixed;
TextTable table;
TextGrid grid;
TextNode root;
TextNode leaf;
TextList marker;
check(doc.plainText()=="");
check(doc.addParagraph("first",style));
check(mixed.set(" café",style));
check(doc.appendRun(0,mixed));
check(table.create(1,2));
check(table.setCell(0,0,"left",style));
check(table.setCell(0,1,"right",style));
check(doc.appendTable(table));
check(grid.create(1,2));
check(grid.setPanel(0,0,"A",style));
check(grid.setPanel(0,1,"B",style));
check(doc.appendGrid(grid));
check(marker.mode(2)==2);
check(root.createList(marker));
check(leaf.setParagraph("nested",style));
check(root.appendChild(leaf));
check(doc.appendNode(root));
check(doc.addParagraph("last",style));
check(doc.plainText()=="first café\\nleft\\tright\\nA\\tB\\n1. nested\\nlast");
check(doc.saveTXT("reading.txt"));
check(doc.removeNode(0));
check(doc.plainText()=="first café\\nleft\\tright\\nA\\tB\\nlast");
doc.clear();
check(doc.plainText()=="");
TextFlow flow;
TextFrame frame;
check(flow.sourceText()=="");
check(flow.frameStartByte(0)==-1);
check(flow.frameEndByte(0)==-1);
check(style.fontSize(16)==16);
check(flow.setText("café\\nsecond",style));
check(flow.sourceText()=="café\\nsecond");
check(frame.setGeometry(0,0,200,25));
check(flow.appendFrame(frame));
check(frame.height(1)==1);
check(flow.appendFrame(frame));
check(frame.height(100)==100);
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.frameText(0)=="café\\n");
check(flow.frameStartByte(0)==0 && flow.frameEndByte(0)==6);
check(flow.frameText(1)=="");
check(flow.frameStartByte(1)==6 && flow.frameEndByte(1)==6);
check(flow.frameText(2)=="second");
check(flow.frameStartByte(2)==6 && flow.frameEndByte(2)==12);
check(flow.frameStartByte(-1)==-1 && flow.frameEndByte(3)==-1);
check(flow.overflowBytes()==0);
check(mixed.set("!",style));
check(flow.appendRun(mixed));
check(flow.sourceText()=="café\\nsecond!");
check(flow.frameStartByte(0)==-1 && flow.frameEndByte(0)==-1);
check(flow.layout());
check(flow.frameEndByte(2)==13);
flow.clearFrames();
check(flow.sourceText()=="café\\nsecond!");
check(flow.frameEndByte(0)==-1);
check(flow.layout());
check(flow.overflowBytes()==13);
""",54,p)
        assert (p / "reading.txt").read_bytes() == "first café\nleft\tright\nA\tB\n1. nested\nlast".encode("utf-8")


def text_flow_txt():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "input.txt").write_bytes(b"\xef\xbb\xbf" + "café\r\n\rsecond\n".encode("utf-8"))
        (p / "invalid.txt").write_bytes(b"\xff")
        (p / "embedded-nul.txt").write_bytes(b"a\x00b")
        (p / "long.txt").write_bytes(b"a" * 65537)
        (p / "oversize.txt").write_bytes(b"a" * 131076)
        (p / "empty.txt").write_bytes(b"")
        (p / "boundary.txt").write_bytes(b"a" * 65536)
        (p / "crlf-boundary.txt").write_bytes(b"\xef\xbb\xbf" + b"\r\n" * 65536)
        run("text", """
TextFlow flow;
TextStyle style;
TextRun run;
TextFrame frame;
TextFrame copy;
check(style.fontSize(16)==16);
check(flow.setText("original",style));
check(run.set(" mixed",style));
check(flow.appendRun(run));
check(frame.setGeometry(10,20,200,25));
check(flow.appendFrame(frame));
check(flow.layout());
check(!flow.loadTXT("missing.txt",style));
check(!flow.loadTXT("invalid.txt",style));
check(!flow.loadTXT("embedded-nul.txt",style));
check(!flow.loadTXT("long.txt",style));
check(!flow.loadTXT("oversize.txt",style));
check(!flow.loadTXT("wrong.ckflow",style));
check(flow.ready()==1);
check(flow.sourceText()=="original mixed");
check(flow.loadTXT("input.txt",style));
check(flow.sourceText()=="café\\n\\nsecond\\n");
check(flow.ready()==0);
check(flow.frameCount()==1);
check(flow.getFrame(0,copy));
check(copy.x()==10 && copy.y()==20 && copy.width()==200 && copy.height()==25);
check(flow.layout());
check(flow.frameText(0)=="café\\n");
check(flow.overflowText()=="\\nsecond\\n");
check(flow.saveTXT("output.txt"));
check(!flow.saveTXT("output.txt"));
check(!flow.saveTXT("wrong.ckflow"));
check(flow.loadTXT("empty.txt",style));
check(flow.sourceText()=="");
check(flow.frameCount()==1);
check(flow.saveTXT("empty-out.txt"));
check(flow.layout());
check(flow.overflowBytes()==0);
check(flow.setText("A\\r",style));
check(run.set("\\nB\\rC",style));
check(flow.appendRun(run));
check(flow.saveTXT("mixed-out.txt"));
check(flow.sourceText()=="A\\r\\nB\\rC");
check(flow.loadTXT("boundary.txt",style));
check(flow.sourceText().length()==65536);
check(flow.saveTXT("boundary-out.txt"));
check(flow.loadTXT("crlf-boundary.txt",style));
check(flow.sourceText().length()==65536);
check(flow.saveTXT("crlf-out.txt"));
check(flow.frameCount()==1);
""",45,p)
        assert (p / "output.txt").read_bytes() == "café\n\nsecond\n".encode("utf-8")
        assert (p / "empty-out.txt").read_bytes() == b""
        assert (p / "mixed-out.txt").read_bytes() == b"A\nB\nC"
        assert (p / "boundary-out.txt").read_bytes() == b"a" * 65536
        assert (p / "crlf-out.txt").read_bytes() == b"\n" * 65536
        assert not (p / "wrong.ckflow").exists()


def text_flow_interop():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextDocument target;
TextFlow flow;
TextFrame frame;
TextStyle style;
TextStyle large;
TextRun run;
TextParagraphStyle layoutStyle;
TextContainer box;
TextList marker;
int dims[2];
check(style.fontSize(16)==16);
check(large.fontSize(64)==64);
check(doc.addParagraph("small\\n",style));
check(run.set("café",large));
check(doc.appendRun(0,run));
check(layoutStyle.marginLeft(10)==10);
check(doc.setParagraphLayout(0,layoutStyle));
check(box.paddingLeft(5)==5);
check(doc.setParagraphContainer(0,box));
check(marker.mode(2)==2);
check(doc.setParagraphList(0,marker));
check(frame.setGeometry(10,20,200,25));
check(flow.appendFrame(frame));
check(flow.setText("old",style));
check(flow.layout());
check(!doc.exportParagraphToFlow(-1,flow));
check(!doc.exportParagraphToFlow(1,flow));
check(flow.ready()==1 && flow.sourceText()=="old");
check(doc.exportParagraphToFlow(0,flow));
check(flow.ready()==0);
check(flow.sourceText()=="small\\ncafé");
check(flow.frameCount()==1);
check(flow.layout());
check(flow.frameText(0)=="small\\n");
check(flow.overflowText()=="café");
check(target.addParagraph("before",style));
check(target.appendFlow(flow));
check(target.paragraphCount()==2);
check(target.paragraphText(1)=="small\\ncafé");
check(target.runCount(1)==1);
check(target.runText(1,0)=="café");
check(target.getParagraphLayout(1,layoutStyle));
check(layoutStyle.marginLeft()==0);
check(target.getParagraphContainer(1,box));
check(box.paddingLeft()==0);
check(target.getParagraphList(1,marker));
check(marker.mode()==0);
check(target.measureParagraph(1,200,dims));
check(dims[1]>40);
check(doc.setParagraphText(0,"changed"));
check(flow.sourceText()=="small\\ncafé");
check(flow.setText("new",style));
check(target.paragraphText(1)=="small\\ncafé");
check(target.exportParagraphToFlow(1,flow));
check(flow.layout());
check(flow.overflowText()=="café");
check(flow.setText("",style));
check(target.appendFlow(flow));
check(target.paragraphCount()==3);
check(target.paragraphText(2)=="");
check(target.runCount(2)==0);
check(target.saveNative("interop.cktxt"));
check(flow.saveNative("interop.ckflow"));
""",53,p)
        assert (p / "interop.cktxt").read_bytes().startswith(b"CKTXTDOC")
        assert (p / "interop.ckflow").read_bytes().startswith(b"CKTXFLOW")


def text_flow_performance():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFrame frame;
TextStyle style;
TextRun run;
check(style.fontSize(16)==16);
check(flow.setText("café\\n",style));
check(run.set("second\\nthird",style));
check(flow.appendRun(run));
check(frame.setGeometry(0,0,200,25));
check(flow.appendFrame(frame));
check(frame.height(1)==1);
check(flow.appendFrame(frame));
check(frame.height(25)==25);
check(flow.appendFrame(frame));
check(flow.appendFrame(frame));
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.frameStartByte(0)==0 && flow.frameEndByte(0)==6);
check(flow.frameStartByte(1)==6 && flow.frameEndByte(1)==6);
check(flow.frameStartByte(2)==6 && flow.frameEndByte(2)==13);
check(flow.frameStartByte(3)==13 && flow.frameEndByte(3)==18);
check(flow.frameStartByte(4)==18 && flow.frameEndByte(4)==18);
check(flow.frameText(0)=="café\\n");
check(flow.frameText(1)=="");
check(flow.frameText(2)=="second\\n");
check(flow.frameText(3)=="third");
check(flow.frameText(4)=="");
check(flow.overflowBytes()==0);
check(flow.layout());
check(flow.frameEndByte(3)==18);
check(flow.removeFrame(2));
check(flow.ready()==0);
check(flow.frameStartByte(0)==-1 && flow.frameEndByte(0)==-1);
check(flow.frameText(0)=="");
check(flow.layout());
check(flow.frameText(2)=="second\\n");
check(flow.frameText(3)=="third");
flow.clearFrames();
check(flow.setText("x",style));
check(frame.setGeometry(0,0,200,1));
for(0=>int i;i<255;i++) flow.appendFrame(frame);
check(frame.height(100)==100);
check(flow.appendFrame(frame));
check(flow.frameCount()==256);
check(flow.layout());
check(flow.frameStartByte(254)==0 && flow.frameEndByte(254)==0);
check(flow.frameStartByte(255)==0 && flow.frameEndByte(255)==1);
check(flow.frameText(255)=="x");
check(flow.overflowBytes()==0);
check(flow.frameStartByte(256)==-1);
check(flow.setText("",style));
check(flow.layout());
check(flow.frameStartByte(255)==0 && flow.frameEndByte(255)==0);
check(flow.frameText(255)=="");
check(flow.overflowBytes()==0);
""",49,p)


def text_flow_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextDocument doc;
TextDocument copy;
TextStyle style;
TextStyle accent;
TextRun run;
TextFlow flow;
TextFlow restored;
TextFrame frame;
TextContainer box;
check(style.fontSize(16)==16);
check(accent.fontSize(20)==20);
check(doc.addParagraph("café\\n",style));
check(run.set("Second",accent));
check(doc.appendRun(0,run));
check(doc.exportParagraphToFlow(0,flow));
check(frame.setGeometry(10,10,200,25));
check(flow.appendFrame(frame));
check(frame.setGeometry(20,20,220,100));
check(frame.page(1)==1);
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.pageCount()==2);
check(flow.sourceText()=="café\\nSecond");
check(flow.frameText(0)=="café\\n");
check(flow.frameText(1)=="Second");
check(flow.frameStartByte(1)==6 && flow.frameEndByte(1)==12);
check(flow.overflowBytes()==0);
check(flow.saveNative("integrated.ckflow"));
check(flow.saveTXT("integrated.txt"));
check(restored.loadNative("integrated.ckflow"));
check(restored.ready()==0);
check(restored.layout());
check(restored.frameText(0)==flow.frameText(0));
check(restored.frameText(1)==flow.frameText(1));
int pixels[256*144*4];
int other[256*144*4];
check(flow.exportPage(1,256,144,-1,pixels));
check(restored.exportPage(1,256,144,-1,other));
1=>int pixelsMatch;
for(0=>int i;i<pixels.size();i++) if(pixels[i]!=other[i]) 0=>pixelsMatch;
check(pixelsMatch);
check(restored.savePagePNG("integrated.png",1,256,144,-1));
check(copy.appendFlow(restored));
check(copy.paragraphText(0)==doc.paragraphText(0));
check(copy.runCount(0)==1 && copy.runText(0,0)=="Second");
check(copy.plainText()==flow.sourceText());
check(copy.saveNative("integrated.cktxt"));
check(restored.loadTXT("integrated.txt",style));
check(restored.frameCount()==2);
check(restored.sourceText()==flow.sourceText());
check(restored.ready()==0);
check(restored.layout());
check(restored.overflowBytes()==0);
check(restored.frameStartByte(1)==6);
check(restored.saveTXT("integrated-copy.txt"));
check(frame.height(1)==1);
check(restored.setFrame(0,frame));
check(restored.setFrame(1,frame));
check(restored.layout());
check(restored.overflowText()==restored.sourceText());
check(restored.saveTXT("overflow.txt"));
""",48,p)
        assert (p / "integrated.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert (p / "integrated.cktxt").read_bytes().startswith(b"CKTXTDOC")
        assert (p / "integrated.txt").read_bytes() == (p / "integrated-copy.txt").read_bytes() == (p / "overflow.txt").read_bytes()


def text_flow_hit_test():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFrame frame;
TextStyle style;
TextContainer box;
check(flow.hitTest(0,0.0,0.0)==-1);
check(style.fontSize(16)==16);
check(flow.setText("abc\\ncafé",style));
check(frame.setGeometry(10,20,200,30));
check(box.paddingLeft(5)==5);
check(box.paddingTop(3)==3);
check(frame.setContainer(box));
check(flow.appendFrame(frame));
check(frame.height(80)==80);
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.frameText(0)=="abc\\n");
check(flow.frameText(1)=="café");
check(flow.hitTest(-1,5.0,4.0)==-1);
check(flow.hitTest(2,5.0,4.0)==-1);
check(flow.hitTest(0,-1.0,4.0)==-1);
check(flow.hitTest(0,4.0,4.0)==-1);
check(flow.hitTest(0,5.0,2.0)==-1);
check(flow.hitTest(0,200.0,4.0)==-1);
check(flow.hitTest(0,5.0,30.0)==-1);
check(flow.hitTest(0,5.0,4.0)==0);
check(flow.hitTest(1,5.0,4.0)==4);
check(flow.hitTest(0,190.0,4.0)>=3);
check(flow.hitTest(0,190.0,4.0)<=4);
check(flow.hitTest(1,190.0,4.0)==9);
0=>int invalidOffset;
for(5=>int x;x<195;x++) {
    flow.hitTest(1,x$float,4.0)=>int offset;
    if(offset<4 || offset>9 || offset==8) 1=>invalidOffset;
}
check(!invalidOffset);
check(flow.hitTest(1,5.0,70.0)==-1);
check(flow.setText("changed",style));
check(flow.hitTest(0,5.0,4.0)==-1);
check(flow.layout());
check(flow.hitTest(1,5.0,4.0)==-1);
check(flow.hitTest(0,5.0,4.0)==0);
check(flow.setText("",style));
check(flow.layout());
check(flow.hitTest(0,5.0,4.0)==-1);
""",35,p)


def text_flow_selection():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "input.txt").write_bytes("é".encode("utf-8"))
        run("text", """
TextFlow flow;
TextFlow restored;
TextFrame frame;
TextStyle style;
TextRun run;
TextDocument doc;
check(flow.selectionAnchor()==0);
check(flow.selectionFocus()==0);
check(flow.selectedText()=="");
check(flow.setText("A café\\nZ",style));
check(flow.setSelection(2,7));
check(flow.selectionAnchor()==2);
check(flow.selectionFocus()==7);
check(flow.selectionStart()==2);
check(flow.selectionEnd()==7);
check(flow.selectedText()=="café");
check(flow.setSelection(7,2));
check(flow.selectionAnchor()==7);
check(flow.selectionFocus()==2);
check(flow.selectionStart()==2);
check(flow.selectionEnd()==7);
check(flow.selectedText()=="café");
check(!flow.setSelection(6,7));
check(!flow.setSelection(-1,2));
check(!flow.setSelection(2,10));
check(flow.selectionAnchor()==7 && flow.selectionFocus()==2);
flow.clearSelection();
check(flow.selectionStart()==2 && flow.selectionEnd()==2);
check(flow.selectedText()=="");
check(flow.setSelection(0,9));
check(flow.selectedText()==flow.sourceText());
check(frame.setGeometry(0,0,200,25));
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.setSelection(7,9));
check(flow.ready()==1);
check(flow.selectedText()=="\\nZ");
check(run.set("!",style));
check(flow.appendRun(run));
check(flow.ready()==0);
check(flow.selectedText()=="\\nZ");
check(flow.setSelection(10,10));
check(flow.selectedText()=="");
check(flow.saveNative("selection.ckflow"));
check(restored.setText("old",style));
check(restored.setSelection(0,3));
check(restored.loadNative("selection.ckflow"));
check(restored.selectionAnchor()==0 && restored.selectionFocus()==0);
check(restored.sourceText()==flow.sourceText());
check(flow.setText("reset",style));
check(flow.selectionAnchor()==0 && flow.selectionFocus()==0);
check(flow.setSelection(0,5));
check(doc.addParagraph("new",style));
check(doc.exportParagraphToFlow(0,flow));
check(flow.selectionAnchor()==0 && flow.selectionFocus()==0);
check(flow.setSelection(0,3));
check(flow.loadTXT("input.txt",style));
check(flow.selectionAnchor()==0 && flow.selectionFocus()==0);
check(flow.sourceText()=="é");
check(!flow.setSelection(1,2));
check(flow.setSelection(0,2));
check(flow.selectedText()=="é");
check(!flow.loadTXT("missing.txt",style));
check(flow.selectedText()=="é");
""",57,p)


def text_flow_edit():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "limit.txt").write_bytes(b"a" * 65536)
        run("text", """
TextFlow flow;
TextFlow restored;
TextStyle style;
TextRun run;
TextFrame frame;
check(flow.insertText(0,"abc"));
check(flow.sourceText()=="abc");
check(flow.selectionFocus()==3);
check(flow.insertText(0,"é"));
check(flow.sourceText()=="éabc");
check(flow.selectionStart()==2);
check(!flow.insertText(1,"x"));
check(!flow.insertText(-1,"x"));
check(!flow.insertText(6,"x"));
check(flow.sourceText()=="éabc");
check(flow.deleteText(2,3));
check(flow.sourceText()=="ébc");
check(flow.selectionFocus()==2);
check(!flow.deleteText(3,2));
check(!flow.deleteText(1,2));
check(flow.replaceText(0,2,"猫"));
check(flow.sourceText()=="猫bc");
check(flow.selectionFocus()==3);
check(flow.setSelection(5,3));
check(flow.replaceSelection("é"));
check(flow.sourceText()=="猫é");
check(flow.selectionAnchor()==5 && flow.selectionFocus()==5);
check(flow.replaceSelection("!"));
check(flow.sourceText()=="猫é!");
check(flow.setSelection(0,6));
check(flow.replaceSelection(""));
check(flow.sourceText()=="");
check(flow.selectionFocus()==0);
check(flow.setText("base",style));
check(style.fontSize(22)==22);
check(run.set(" café",style));
check(flow.appendRun(run));
check(frame.setGeometry(0,0,200,80));
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.setSelection(4,10));
check(!flow.replaceText(9,10,"x"));
check(flow.ready()==1);
check(flow.selectedText()==" café");
check(flow.insertText(4,"!"));
check(flow.ready()==0);
check(flow.sourceText()=="base! café");
check(flow.frameCount()==1);
check(flow.replaceText(3,6,"X"));
check(flow.sourceText()=="basXcafé");
check(flow.selectionFocus()==4);
check(flow.layout());
check(flow.deleteText(4,4));
check(flow.ready()==1);
check(flow.saveNative("edited.ckflow"));
check(restored.loadNative("edited.ckflow"));
check(restored.sourceText()==flow.sourceText());
check(restored.frameCount()==1);
check(restored.loadTXT("limit.txt",style));
check(!restored.insertText(0,"x"));
check(restored.sourceText().length()==65536);
check(restored.replaceText(0,1,"z"));
check(restored.sourceText().length()==65536);
check(restored.deleteText(0,65536));
check(restored.sourceText()=="");
""",60,p)


def text_flow_styled_edit():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFlow restored;
TextStyle baseStyle;
TextStyle accent;
TextStyle other;
TextStyle found;
TextFrame frame;
check(baseStyle.fontSize(16)==16);
check(accent.fontSize(24)==24);
check(other.fontSize(30)==30);
check(flow.setText("abcd",baseStyle));
check(flow.insertText(2,"é",accent));
check(flow.sourceText()=="abécd");
check(flow.selectionFocus()==4);
check(flow.styleAt(0,found));
check(found.fontSize()==16);
check(flow.styleAt(2,found));
check(found.fontSize()==24);
check(!flow.styleAt(3,found));
check(found.fontSize()==24);
check(flow.styleAt(4,found));
check(found.fontSize()==16);
check(!flow.styleAt(6,found));
check(!flow.styleAt(-1,found));
check(accent.fontSize(26)==26);
check(flow.styleAt(2,found));
check(found.fontSize()==24);
check(flow.setSelection(5,1));
check(flow.applyStyle(1,5,other));
check(flow.sourceText()=="abécd");
check(flow.selectionAnchor()==5 && flow.selectionFocus()==1);
check(flow.styleAt(0,found));
check(found.fontSize()==16);
check(flow.styleAt(1,found));
check(found.fontSize()==30);
check(flow.styleAt(2,found));
check(found.fontSize()==30);
check(flow.styleAt(4,found));
check(found.fontSize()==30);
check(flow.styleAt(5,found));
check(found.fontSize()==16);
check(frame.setGeometry(0,0,220,100));
check(flow.appendFrame(frame));
check(flow.layout());
check(!flow.applyStyle(3,5,accent));
check(!flow.applyStyle(5,1,accent));
check(flow.ready()==1);
check(flow.applyStyle(2,2,accent));
check(flow.ready()==1);
check(flow.selectionAnchor()==5 && flow.selectionFocus()==1);
check(flow.replaceSelection("猫",accent));
check(flow.sourceText()=="a猫d");
check(flow.selectionFocus()==4);
check(flow.ready()==0);
check(flow.styleAt(1,found));
check(found.fontSize()==26);
check(flow.styleAt(4,found));
check(found.fontSize()==16);
check(flow.replaceText(1,4,"XY",other));
check(flow.sourceText()=="aXYd");
check(flow.styleAt(2,found));
check(found.fontSize()==30);
check(flow.insertText(2,"!"));
check(flow.sourceText()=="aX!Yd");
check(flow.styleAt(2,found));
check(found.fontSize()==16);
check(flow.styleAt(3,found));
check(found.fontSize()==30);
check(flow.saveNative("styled.ckflow"));
check(restored.loadNative("styled.ckflow"));
check(restored.sourceText()==flow.sourceText());
check(restored.styleAt(1,found));
check(found.fontSize()==30);
check(restored.styleAt(2,found));
check(found.fontSize()==16);
check(restored.styleAt(4,found));
check(found.fontSize()==16);
check(restored.applyStyle(0,5,accent));
check(restored.styleAt(4,found));
check(found.fontSize()==26);
check(restored.deleteText(0,5));
check(!restored.styleAt(0,found));
""",75,p)


def text_flow_edit_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", """
TextFlow flow;
TextFlow restored;
TextDocument doc;
TextStyle normal;
TextStyle accent;
TextStyle found;
TextFrame frame;
check(normal.fontSize(16)==16);
check(accent.fontSize(20)==20);
check(flow.setText("café\\nSecond",normal));
check(frame.setGeometry(10,10,200,25));
check(flow.appendFrame(frame));
check(frame.setGeometry(20,20,220,100));
check(frame.page(1)==1);
check(flow.appendFrame(frame));
check(flow.layout());
check(flow.frameText(0)=="café\\n");
check(flow.frameText(1)=="Second");
flow.hitTest(1,0.0,1.0)=>int leftByte;
flow.hitTest(1,210.0,1.0)=>int rightByte;
check(leftByte==6);
check(rightByte==12);
check(flow.setSelection(rightByte,leftByte));
check(flow.selectedText()=="Second");
check(flow.replaceSelection("World",accent));
check(flow.sourceText()=="café\\nWorld");
check(flow.selectionFocus()==11);
check(flow.ready()==0);
check(flow.hitTest(1,0.0,1.0)==-1);
check(flow.layout());
check(flow.frameText(0)=="café\\n");
check(flow.frameText(1)=="World");
check(flow.styleAt(6,found));
check(found.fontSize()==20);
check(flow.styleAt(0,found));
check(found.fontSize()==16);
check(flow.setSelection(0,5));
check(flow.applyStyle(0,5,normal));
check(flow.selectedText()=="café");
check(flow.insertText(11,"!",accent));
check(flow.sourceText()=="café\\nWorld!");
check(flow.layout());
check(flow.overflowBytes()==0);
check(flow.pageCount()==2);
check(flow.saveNative("edit.ckflow"));
check(flow.saveTXT("edit.txt"));
check(restored.loadNative("edit.ckflow"));
check(restored.selectionFocus()==0);
check(restored.sourceText()==flow.sourceText());
check(restored.layout());
check(restored.styleAt(11,found));
check(found.fontSize()==20);
int pixels[256*144*4];
int other[256*144*4];
check(flow.exportPage(1,256,144,-1,pixels));
check(restored.exportPage(1,256,144,-1,other));
1=>int pixelsMatch;
for(0=>int i;i<pixels.size();i++) if(pixels[i]!=other[i]) 0=>pixelsMatch;
check(pixelsMatch);
check(restored.savePagePNG("edit.png",1,256,144,-1));
check(doc.appendFlow(restored));
check(doc.plainText()==flow.sourceText());
check(doc.saveNative("edit.cktxt"));
check(restored.deleteText(6,12));
check(restored.sourceText()=="café\\n");
check(restored.frameCount()==2);
check(restored.layout());
check(restored.overflowBytes()==0);
check(flow.sourceText()=="café\\nWorld!");
""",56,p)
        assert (p / "edit.txt").read_bytes() == "café\nWorld!".encode("utf-8")
        assert (p / "edit.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert (p / "edit.cktxt").read_bytes().startswith(b"CKTXTDOC")


def vector_resource_recovery():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "bad.gpl").write_text("GIMP Palette\n255 0 0\n999 0 0\n", encoding="ascii")
        run("vector", """
VectorImage a;
check(a.create(16,16));
check(a.addRect(0,0,4,4,16711680,1.0));
check(a.addRect(8,0,4,4,255,1.0));
check(a.paletteSize()==2);
int colors[2];
check(a.getPalette(colors));
check(colors[0]==255 && colors[1]==16711680);
check(a.exportPalette("colors.gpl"));
check(!a.exportPalette("colors.gpl"));
a.createSharedColor(65280,1.0)=>int id;
check(id>=0);
check(a.linkPaint(0,0,id));
check(a.linkPaint(1,0,id));
check(a.updateSharedGradientStop(id,0,0.0,16711680,1.0));
float stops[6];
check(a.getGradientData(0,0,1,stops));
check(stops[1]==16711680);
check(a.getGradientData(1,0,1,stops));
check(stops[1]==16711680);
check(!a.updateSharedGradientStop(id,2,0.0,0,1.0));
check(a.gradientCount()==1);
check(!a.importPalette("bad.gpl"));
check(a.gradientCount()==1);
check(a.importPalette("colors.gpl")==2);
check(a.gradientCount()==3);
check(a.paletteSize()==3);
check(a.save("palette.svg"));
VectorImage b;
check(b.loadEditable("palette.svg"));
check(b.gradientCount()==3);
check(b.paletteSize()==3);
""",27,p)
        assert (p / "colors.gpl").read_text(encoding="ascii").startswith("GIMP Palette\n")


def vector_animated_raster():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "move.curve").write_text("0 0 linear\n0.2 16 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
[0] @=> int first[];
check(a.create(32,32));
check(a.addRect(0,0,8,8,16711680,1.0));
check(a.setNodeCurve(first,0,"move.curve"));
check(a.exportRasterAnimation("motion.gif",32,32,0.0,0.1,3,0,90));
check(a.exportRasterAnimation("motion.webp",32,32,0.0,0.1,3,0,90));
check(!a.exportRasterAnimation("motion.gif",32,32,0.0,0.1,3,0,90));
check(!a.exportRasterAnimation("motion.webp",32,32,0.0,0.1,3,0,90));
check(!a.exportRasterAnimation("bad.gif",32,32,0.0,0.001,3,0,90));
check(!a.exportRasterAnimation("bad.webp",32,32,0.0,0.0,3,0,90));
check(!a.exportRasterAnimation("bad.png",32,32,0.0,0.1,3,0,90));
check(!a.exportRasterAnimation("bad.gif",32,32,0.0,0.1,1,0,90));
check(!a.exportRasterAnimation("bad.gif",32,32,0.0,0.1,3,-1,90));
check(!a.exportRasterAnimation("bad.webp",32,32,0.0,0.1,3,0,101));
""",13,p)
        gif = (p / "motion.gif").read_bytes()
        webp = (p / "motion.webp").read_bytes()
        assert gif[:6] in (b"GIF87a", b"GIF89a")
        assert webp[:4] == b"RIFF" and webp[8:12] == b"WEBP"
        assert b"ANIM" in webp and webp.count(b"ANMF") >= 3


def vector_android_drawable():
    import xml.etree.ElementTree as ET
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "move.curve").write_text("0 0 linear\n1 16 linear\n", encoding="ascii")
        (p / "smooth.curve").write_text("0 0 smooth\n1 16 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
[0] @=> int first[];
check(a.create(32,32));
check(a.addRect(0,0,8,8,16711680,1.0));
check(a.exportAndroidVector("static.xml"));
check(!a.exportAndroidVector("static.xml"));
check(a.setNodeCurve(first,0,"move.curve"));
check(!a.exportAndroidVector("unsupported.xml"));
check(a.exportAndroidAnimatedVector("animated.xml",2.0));
check(!a.exportAndroidAnimatedVector("animated.xml",2.0));
check(!a.exportAndroidAnimatedVector("short.xml",0.5));
check(!a.exportAndroidAnimatedVector("bad.xml",0.0));
check(a.setNodeCurve(first,0,"smooth.curve"));
check(!a.exportAndroidAnimatedVector("smooth.xml",2.0));
""",12,p)
        ns = {"android": "http://schemas.android.com/apk/res/android", "aapt": "http://schemas.android.com/aapt"}
        root = ET.parse(p / "static.xml").getroot()
        assert root.tag == "vector"
        assert root.find("group/path").get("{" + ns["android"] + "}fillColor") == "#ff0000"
        animated = ET.parse(p / "animated.xml").getroot()
        assert animated.tag == "animated-vector"
        animator = animated.find(".//objectAnimator")
        assert animator.get("{" + ns["android"] + "}propertyName") == "translateX"
        keys = animator.findall(".//keyframe")
        assert [float(k.get("{" + ns["android"] + "}fraction")) for k in keys] == [0, 0.5, 1]
        assert [float(k.get("{" + ns["android"] + "}value")) for k in keys] == [0, 16, 16]


def vector_lottie_tgs():
    import gzip
    import json
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "move.curve").write_text("0 0 linear\n1 16 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
[0] @=> int first[];
check(a.create(512,512));
check(a.addRect(10,10,40,40,16711680,1.0));
check(a.setNodeCurve(first,0,"move.curve"));
check(a.exportLottie("animation.json",60.0,2.0));
check(a.exportTgs("animation.tgs",2.0));
check(!a.exportTgs("animation.tgs",2.0));
check(!a.exportTgs("long.tgs",4.0));
check(!a.exportLottie("bad.json",0.0,2.0));
check(a.create(32,32));
check(a.addRect(0,0,8,8,255,1.0));
check(!a.exportTgs("small.tgs",2.0));
check(a.exportLottie("small.json",24.0,1.0));
""",12,p)
        data = json.loads((p / "animation.json").read_text(encoding="utf-8"))
        assert data["w"] == data["h"] == 512 and data["fr"] == 60 and data["op"] == 120
        assert data["layers"][0]["ks"]["p"]["x"]["k"][1]["s"] == [16]
        assert json.loads(gzip.decompress((p / "animation.tgs").read_bytes())) == data


def vector_smil_export():
    import xml.etree.ElementTree as ET
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "move.curve").write_text("0 0 linear\n2 16 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
[0] @=> int first[];
check(a.create(32,32));
check(a.addRect(0,0,8,8,16711680,1.0));
check(a.setNodeCurve(first,0,"move.curve"));
check(a.exportSmil("animated.svg",0.0,1.0,3,1));
check(!a.exportSmil("animated.svg",0.0,1.0,3,1));
check(a.exportSmil("once.svg",0.0,1.0,3,0));
check(!a.exportSmil("bad.svg",0.0,0.0,3,1));
check(!a.exportSmil("bad.svg",-1.0,1.0,3,1));
check(!a.exportSmil("bad.svg",0.0,1.0,513,1));
check(!a.exportSmil("bad.svg",0.0,1.0,3,2));
check(a.exportSmil("single.svg",0.0,1.0,1,0));
check(a.shapes()==1);
""",12,p)
        ns = {"s": "http://www.w3.org/2000/svg"}
        root = ET.parse(p / "animated.svg").getroot()
        frames = root.findall("s:g", ns)
        assert len(frames) == 3
        assert [g.get("visibility") for g in frames] == ["visible", "hidden", "hidden"]
        assert all(g.find("s:animate", ns).get("repeatCount") == "indefinite" for g in frames)
        assert [g.find("s:rect", ns).get("transform") for g in frames] == ["translate(0 0) rotate(0) scale(1 1)", "translate(8 0) rotate(0) scale(1 1)", "translate(16 0) rotate(0) scale(1 1)"]
        assert ET.parse(p / "once.svg").getroot().find("s:g/s:animate", ns).get("repeatCount") == "1"
        assert len(ET.parse(p / "single.svg").getroot().findall("s:g", ns)) == 1


def vector_shared_resources():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int pixels[1024];
check(a.create(16,16));
check(a.addRect(0,0,4,4,16711680,1.0));
check(a.addRect(8,0,4,4,255,1.0));
a.createSharedColor(65280,1.0)=>int id;
check(id>=0);
check(a.linkPaint(0,0,id));
check(a.linkPaint(1,0,id));
check(a.paintResource(0,0)==id);
check(a.paintResource(1,0)==id);
check(a.exportPixels(16,16,pixels));
check(pixels[(16+1)*4+1]==255);
check(pixels[(16+9)*4+1]==255);
check(a.updateSharedColor(id,16711680,1.0));
check(a.exportPixels(16,16,pixels));
check(pixels[(16+1)*4]==255);
check(pixels[(16+9)*4]==255);
check(a.unlinkColor(0,0));
check(a.paintResource(0,0)==-1);
check(a.updateSharedColor(id,255,1.0));
check(a.exportPixels(16,16,pixels));
check(pixels[(16+1)*4]==255);
check(pixels[(16+9)*4+2]==255);
check(!a.linkPaint(0,0,999));
check(a.save("shared.svg"));
VectorImage b;
check(b.loadEditable("shared.svg"));
check(b.paintResource(1,0)==id);
check(b.updateSharedColor(id,65280,1.0));
check(b.exportPixels(16,16,pixels));
check(pixels[(16+9)*4+1]==255);
check(pixels[(16+1)*4]==255);
""",29,p)


def vector_raster_tracing():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int pixels[36];
int out[36];
[16711680] @=> int palette[];
int empty[0];
for(0=>int i;i<9;i++) {
    255=>pixels[4*i];
    if(i!=4) 255=>pixels[4*i+3];
}
check(a.tracePixels(3,3,pixels,empty,0,1,0,0,1,0));
check(a.shapes()==1);
check(a.shapeType(0)=="path");
check(a.exportPixels(3,3,out));
check(out[3]==255);
check(out[19]==0);
check(a.tracePixels(3,3,pixels,palette,0,1,0,0,1,0));
check(a.shapes()==1);
check(a.tracePixels(3,3,pixels,empty,1,1,1,0,1,65280));
check(a.shapes()==1);
check(a.exportPixels(3,3,out));
check(out[17]==255 && out[19]==255);
check(out[3]==0);
check(a.tracePixels(3,3,pixels,empty,1,1,0,0,9,0));
check(a.shapes()==0);
check(!a.tracePixels(3,3,pixels,empty,2,1,0,0,1,0));
check(a.tracePixels(3,3,pixels,empty,0,1,0,0,1,0));
check(a.save("trace.svg"));
VectorImage b;
check(b.loadEditable("trace.svg"));
check(b.shapes()==1);
check(b.exportPixels(3,3,out));
check(out[19]==0 && out[3]==255);
""",22,p)


def vector_layout_alignment():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[0] @=> int first[];
[1] @=> int secondNode[];
[2] @=> int third[];
[0,1,2] @=> int allNodes[];
[0,0] @=> int duplicate[];
float bounds[4];
check(a.create(100,100));
check(a.addRect(10,10,10,10,16711680,1.0));
check(a.addRect(30,30,20,10,65280,1.0));
check(a.addRect(70,50,10,10,255,1.0));
check(a.getNodeBounds(first,bounds));
check(Math.fabs(bounds[0]-10.0)<0.01 && Math.fabs(bounds[2]-10.0)<0.01);
check(a.alignNodes(allNodes,1,0,1));
check(a.getNodeBounds(third,bounds));
check(Math.fabs(bounds[1]-10.0)<0.01);
check(a.distributeNodes(allNodes,0,0));
check(a.getNodeBounds(first,bounds));
check(Math.fabs(bounds[0])<0.01);
check(a.getNodeBounds(secondNode,bounds));
check(Math.fabs(bounds[0]-40.0)<0.01);
check(a.getNodeBounds(third,bounds));
check(Math.fabs(bounds[0]-90.0)<0.01);
check(!a.alignNodes(duplicate,0,0,0));
check(a.alignNodes(allNodes,0,1,0));
check(a.getNodeBounds(secondNode,bounds));
check(Math.fabs(bounds[0]-40.0)<0.01);
check(a.translateShape(0,5.0,0.0));
check(a.getNodeBounds(first,bounds));
check(Math.fabs(bounds[0]-50.0)<0.01);
check(a.save("aligned.svg"));
VectorImage b;
check(b.loadEditable("aligned.svg"));
check(b.getNodeBounds(first,bounds));
check(Math.fabs(bounds[0]-50.0)<0.01);
""",27,p)


def vector_temporal_export():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "move.curve").write_text("0 0 linear\n2 8 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
[0] @=> int first[];
check(a.create(16,16));
check(a.addRect(0,0,4,4,16711680,1.0));
check(a.setNodeCurve(first,0,"move.curve"));
check(a.renderAt("frame.png",16,16,0.0));
check(!a.renderAt("frame.png",16,16,1.0));
check(!a.renderAt("invalid.png",16,16,-1.0));
check(a.renderSequence("seq-",16,16,0.0,1.0,3)==3);
check(a.renderSequence("seq-",16,16,0.0,1.0,3)==0);
check(a.renderSequence("bad-",16,16,0.0,0.0,3)==0);
check(a.renderSpritesheet("sheet.png",16,16,0.0,1.0,3,2));
check(!a.renderSpritesheet("sheet.png",16,16,0.0,1.0,3,2));
check(!a.renderSpritesheet("bad.png",16,16,0.0,1.0,3,4));
check(!a.renderSpritesheet("large.png",4096,16,0.0,1.0,3,2));
""",13,p)
        for name in ("frame.png", "seq-000000.png", "seq-000001.png", "seq-000002.png"):
            data = (p / name).read_bytes()
            assert data.startswith(b"\x89PNG\r\n\x1a\n") and data[16:24] == bytes.fromhex("0000001000000010")
        assert (p / "seq-000000.png").read_bytes() != (p / "seq-000002.png").read_bytes()
        assert (p / "sheet.png").read_bytes()[16:24] == bytes.fromhex("0000002000000020")


def vector_embedded_images():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int pixels[1024];
[255,0,0,255] @=> int red[];
[0,255,0,128] @=> int green[];
[0,0,0,0] @=> int clear[];
check(a.create(16,16));
check(a.addEmbeddedImage(1,1,red,2.0,2.0,4.0,4.0));
check(a.shapes()==1);
check(a.shapeType(0)=="image");
check(a.exportPixels(16,16,pixels));
check(pixels[(3*16+3)*4]==255);
check(pixels[(3*16+3)*4+3]==255);
check(pixels[3]==0);
check(a.replaceEmbeddedImage(0,1,1,green));
check(a.exportPixels(16,16,pixels));
check(pixels[(3*16+3)*4+1]==255);
check(pixels[(3*16+3)*4+3]==128);
check(!a.replaceEmbeddedImage(0,2,1,green));
check(a.translateShape(0,4.0,0.0));
check(a.save("embedded.svg"));
VectorImage b;
check(b.loadEditable("embedded.svg"));
check(b.shapeType(0)=="image");
check(b.exportPixels(16,16,pixels));
check(pixels[(3*16+7)*4+3]==128);
check(pixels[(3*16+3)*4+3]==0);
check(b.replaceEmbeddedImage(0,1,1,clear));
check(b.exportPixels(16,16,pixels));
check(pixels[(3*16+7)*4+3]==0);
""",23,p)


def vector_text_outlines():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
check(a.create(128,64));
check(a.addText("Hello","Sans",20.0,400,0,2.0,2.0,16711680,1.0));
check(a.getText(0)=="Hello");
check(a.getPath(0).length()>0);
check(a.editText(0,"World","Sans",24.0,700,1));
check(a.getText(0)=="World");
check(!a.editText(0,"Invalid","Sans",0.0,400,0));
check(a.getText(0)=="World");
check(a.translateShape(0,4.0,2.0));
check(a.save("text.svg"));
VectorImage b;
check(b.loadEditable("text.svg"));
check(b.getText(0)=="World");
check(b.getPath(0)==a.getPath(0));
check(b.textToPath(0));
check(b.getText(0)=="");
check(b.getPath(0)==a.getPath(0));
check(!b.textToPath(0));
check(!b.editText(0,"Again","Sans",20.0,400,0));
""",18,p)




def vector_trace_contour_recovery():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
int pixels[100];
int out[100];
int palette[0];
255 => pixels[48];
255 => pixels[51];
check(a.traceContours(5,5,pixels,palette,1,1,0,0,1,16711680,0,0.0));
check(a.exportPixels(5,5,out));
check(out[51]==255 && out[47]==0 && out[31]==0);
check(a.traceContours(5,5,pixels,palette,1,1,0,0,1,16711680,1,0.0));
check(a.exportPixels(5,5,out));
check(out[51]==255 && out[47]==255 && out[31]==255 && out[55]==255 && out[71]==255);
check(out[27]==0 && out[3]==0);
check(a.traceContours(5,5,pixels,palette,1,1,0,0,1,16711680,1,0.25));
check(a.shapes()==1);
check(a.save("rounded.svg"));
check(b.loadEditable("rounded.svg"));
check(b.exportPixels(5,5,out));
check(out[51]==255 && out[3]==0);
check(!a.traceContours(5,5,pixels,palette,1,1,0,0,1,16711680,17,0.0));
check(!a.traceContours(5,5,pixels,palette,1,1,0,0,1,16711680,0,0.6));
check(a.shapes()==1);
check(a.tracePixels(5,5,pixels,palette,1,1,0,0,1,16711680));
check(a.exportPixels(5,5,out));
check(out[51]==255 && out[47]==0);
""", 19, p)
        assert b" Q " in (p / "rounded.svg").read_bytes()


def vector_final_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[0] @=> int node[];
[0.0,0.0,0.5,0.0,16.0] @=> float mods[];
check(a.create(32,32));
check(a.addPath("M 0 0 L 16 0 L 16 16 Z",16711680,1.0));
check(a.checkExport("lottie",24.0,1.0));
check(a.checkExport("android",24.0,1.0));
check(a.checkExport("spritesheet",24.0,1.0));
check(a.checkExport("video",24.0,1.0));
check(a.exportDiagnostic("video",24.5,1.0)=="invalid-timing");
check(a.exportDiagnostic("video",121.0,1.0)=="invalid-timing");
check(a.setPathModifiers(node,mods));
check(!a.checkExport("lottie",24.0,1.0));
check(!a.checkExport("android",24.0,1.0));
check(!a.exportLottie("unsupported.json",24.0,1.0));
check(!a.exportAndroidVector("unsupported.xml"));
check(a.create(512,512));
check(a.addPath("M 0 0 L 16 0 L 16 16 Z",16711680,1.0));
check(a.checkExport("tgs",60.0,1.0));
check(a.setPathModifiers(node,mods));
check(!a.checkExport("tgs",60.0,1.0));
check(!a.exportTgs("unsupported.tgs",1.0));
check(a.exportDiagnostic("spritesheet",60.0,2.0)=="pixel-or-timing-limit");
check(a.create(8,8));
check(a.addRect(0,0,4,4,16711680,1.0));
check(a.render("source.png",8,8));
check(a.create(8,8));
check(a.importLinkedPng("source.png",0.0,0.0,4.0,4.0));
check(a.relinkPng(0,""));
check(a.linkedPngSource(0)=="");
check(!a.refreshLinkedPng(0));
check(a.save("detached.svg"));
VectorImage b;
check(b.loadEditable("detached.svg"));
check(b.linkedPngSource(0)=="");
check(b.relinkPng(0,"source.png"));
check(b.linkedPngSource(0)=="source.png");
check(b.replaceEmbeddedPng(0,"source.png"));
check(b.linkedPngSource(0)=="source.png");
""", 35, p)
        assert not any((p / name).exists() for name in ("unsupported.json", "unsupported.xml", "unsupported.tgs"))


def vector_font_interop_recovery():
    import json
    import gzip
    import xml.etree.ElementTree as ET
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "icon.svg").write_text('<svg xmlns="http://www.w3.org/2000/svg" width="4" height="4" viewBox="0 0 4 4"><rect x="0" y="0" width="4" height="4" fill="#ff0000"/></svg>', encoding="ascii")
        (p / "scale-x.curve").write_text("0 1 linear\n1 2 linear\n", encoding="ascii")
        (p / "scale-y.curve").write_text("0 1 linear\n2 3 linear\n", encoding="ascii")
        run("vector", """
@import "VideoIO";
VectorImage a;
VectorImage b;
VideoWriter writer;
[0] @=> int node[];
int pixels[256];
check(a.create(128,64));
check(a.addText("Hello","Sans",20.0,400,0,2.0,2.0,16711680,1.0));
check(a.replaceSharedFont("Sans","Serif")==1);
check(a.textFont(0)=="Serif");
check(a.getText(0)=="Hello");
check(a.replaceSharedFont("Sans","Serif")==0);
check(a.replaceSharedFont("Serif","")==-1);
check(a.save("font.svg"));
check(b.loadEditable("font.svg"));
check(b.textFont(0)=="Serif");
check(a.create(8,8));
check(a.addRect(0,0,2,2,255,1.0));
check(a.importVectorEmoji("icon.svg",4.0,0.0,4.0,4.0));
check(a.shapes()==2);
check(!a.importVectorEmoji("missing.svg",0.0,0.0,4.0,4.0));
check(a.exportPixels(8,8,pixels));
check(pixels[4*5]==255 && pixels[4*5+3]==255);
check(a.exportDiagnostic("svg",24.0,1.0)=="ok");
check(a.exportDiagnostic("png",24.0,1.0)=="ok");
check(a.checkExport("smil",24.0,1.0));
check(a.checkExport("gif",24.0,1.0));
check(a.checkExport("webp",24.0,1.0));
check(a.checkExport("sequence",24.0,1.0));
check(a.exportDiagnostic("gif",101.0,1.0)=="invalid-timing");
check(a.exportDiagnostic("smil",24.0,30.0)=="frame-limit");
check(a.exportFrameAt(8,8,65280,0.0,pixels));
check(pixels[4*63+1]==255 && pixels[4*63+3]==255);
check(!a.exportFrameAt(8,8,0,-1.0,pixels));
check(writer.open("vector.mkv",8,8,2));
check(writer.appendFrame(pixels));
check(writer.finish());
check(a.create(512,512));
check(a.addPath("M 0 0 Q 3 6 6 0 C 8 0 8 4 6 6 Z",16711680,1.0));
check(a.setNodeCurve(node,3,"scale-x.curve"));
check(a.setNodeCurve(node,4,"scale-y.curve"));
check(a.exportLottie("path.json",60.0,2.0));
check(a.exportTgs("path.tgs",2.0));
check(a.create(8,8));
check(a.addRect(0,0,4,4,16711680,0.8));
check(a.setShapeOpacity(0,0.5));
check(a.exportAndroidVector("opacity.xml"));
check(a.exportAndroidAnimatedVector("opacity-animated.xml",1.0));
""", 42, p)
        data = json.loads((p / "path.json").read_text(encoding="utf-8"))
        assert json.loads(gzip.decompress((p / "path.tgs").read_bytes())) == data
        layer = data["layers"][0]
        assert layer["ks"]["s"]["k"][1]["s"] == [200, 200]
        assert layer["shapes"][0]["ks"]["k"]["o"][0] == [2, 4]
        assert abs(float(ET.parse(p / "opacity.xml").find("group/path").get("{http://schemas.android.com/apk/res/android}fillAlpha")) - 0.4) < 1e-6
        assert (p / "vector.mkv").stat().st_size > 0


def vector_shared_linked_recovery():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
VectorImage source;
int root[0];
[1] @=> int inst[];
[1.0,0.0,0.0,1.0,4.0,0.0] @=> float shift[];
[0.0,0.0,1.0,0.0] @=> float linear[];
[0.0,0.0,0.0,1.0] @=> float vertical[];
[0.0,0.0,0.0,0.0] @=> float invalid[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
float geom[4];
int out[256];
check(a.create(8,8));
check(a.addRect(0,0,4,4,255,1));
check(a.addRect(4,0,4,4,255,1));
check(a.setGradient(0,0,0,linear,stops));
a.paintResource(0,0) => int id;
check(id>=0);
check(a.linkPaint(1,0,id));
check(a.updateSharedGradientGeometry(id,vertical));
check(a.getGradientData(0,0,0,geom));
check(geom[2]==0.0 && geom[3]==1.0);
check(a.getGradientData(1,0,0,geom));
check(geom[2]==0.0 && geom[3]==1.0);
check(a.paintResource(1,0)==id && a.gradientCount()==1);
check(!a.updateSharedGradientGeometry(id,invalid));
check(!a.updateSharedGradientGeometry(999,vertical));
check(source.create(4,4));
check(source.addRect(0,0,4,4,16711680,1));
check(source.render("red.png",4,4));
check(source.setShapeFill(0,255,1));
check(source.render("blue.png",4,4));
check(a.create(8,8));
check(a.createSharedPng("missing.png",4.0,4.0)==-1);
a.createSharedPng("red.png",4.0,4.0) => int resource;
check(resource==0);
check(a.addCompositionInstance(resource,root,0));
check(a.addCompositionInstance(resource,root,1));
check(a.transformNode(inst,shift));
check(a.exportPixels(8,8,out));
check(out[36]==255 && out[52]==255);
check(a.replaceSharedPng(resource,"blue.png"));
check(!a.replaceSharedPng(resource,"missing.png"));
check(a.exportPixels(8,8,out));
check(out[38]==255 && out[54]==255);
check(a.save("shared-png.svg"));
check(b.loadEditable("shared-png.svg"));
check(b.replaceSharedPng(resource,"red.png"));
check(b.exportPixels(8,8,out));
check(out[36]==255 && out[52]==255);
check(a.create(8,8));
check(a.importLinkedPng("red.png",0.0,0.0,4.0,4.0));
check(a.linkedPngSource(0)=="red.png");
check(a.refreshLinkedPng(0));
check(a.relinkPng(0,"blue.png"));
check(a.linkedPngSource(0)=="blue.png");
check(!a.relinkPng(0,"missing.png"));
check(a.linkedPngSource(0)=="blue.png");
check(a.exportPixels(8,8,out));
check(out[38]==255);
check(a.save("linked.svg"));
check(b.loadEditable("linked.svg"));
check(b.linkedPngSource(0)=="blue.png");
check(b.refreshLinkedPng(0));
check(b.relinkPng(0,""));
check(b.linkedPngSource(0)=="");
check(!b.refreshLinkedPng(0));
check(b.exportPixels(8,8,out));
check(out[38]==255);
check(b.linkedPngSource(999)=="");
""", 56, p)


def vector_integration_recovery_next():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
int red[4];
255 => red[0];
255 => red[3];
int blue[16];
for(0 => int j; j < 4; j++) {
    255 => blue[j*4+2];
    255 => blue[j*4+3];
}
int size[2];
int badSize[1];
float rect[4];
float badRect[3];
float shared[2];
float wrongShared[1];
int palette[3];
int sampled[256];
int wrongSample[4];
[0] @=> int selected[];
[0,0] @=> int duplicated[];
[9] @=> int invalid[];
check(a.create(8,8));
check(a.addEmbeddedImage(1,1,red,0.0,0.0,4.0,4.0));
check(a.getEmbeddedImageSize(0,size));
check(size[0]==1 && size[1]==1);
check(!a.getEmbeddedImageSize(0,badSize));
check(!a.getEmbeddedImageSize(1,size));
check(a.getImageRect(0,rect));
check(rect[2]==4.0 && rect[3]==4.0);
check(!a.getImageRect(0,badRect));
check(a.replaceEmbeddedImage(0,2,2,blue));
check(a.getEmbeddedImageSize(0,size));
check(size[0]==2 && size[1]==2);
check(a.getImageRect(0,rect));
check(rect[2]==4.0 && rect[3]==4.0);
check(a.exportPixels(8,8,sampled));
check(sampled[2]==255 && sampled[3]==255);
check(sampled[4*7+3]==0);
check(a.render("source.png",8,8));
check(b.create(8,8));
check(b.importEmbeddedPng("source.png",0.0,0.0,8.0,8.0));
check(b.getEmbeddedImageSize(0,size));
check(size[0]==8 && size[1]==8);
check(b.replaceEmbeddedPng(0,"source.png"));
check(!b.replaceEmbeddedPng(2,"source.png"));
check(!b.importEmbeddedPng("missing.png",0.0,0.0,2.0,2.0));
check(!b.replaceEmbeddedPng(0,"missing.png"));
check(b.getEmbeddedImageSize(0,size));
check(size[0]==8 && size[1]==8);
check(a.traceColorFrequency(red,16711680,1)==1);
check(a.traceColorFrequency(red,65280,1)==0);
check(a.traceColorFrequency(red,16711680,256)==-1);
check(a.traceColorFrequency(red,16711680,255)==1);
check(a.detectTracePalette(red,1,palette)==1);
check(palette[0]==16711680);
check(a.exportSelectionPixelsAt(8,8,0.0,selected,sampled));
check(sampled[3]==255 && sampled[2]==255);
check(!a.exportSelectionPixelsAt(8,8,-1.0,selected,sampled));
check(!a.exportSelectionPixelsAt(8,8,0.0,duplicated,sampled));
check(!a.exportSelectionPixelsAt(8,8,0.0,invalid,sampled));
check(!a.exportSelectionPixelsAt(8,8,0.0,selected,wrongSample));
check(a.renderSelectionAt("selected.png",8,8,0.0,selected));
check(a.create(8,8));
check(a.addRect(0.0,0.0,2.0,2.0,16711680,1.0));
a.createSharedColor(65280,0.5) => int resource;
check(resource>=0);
check(a.getSharedColor(resource,shared));
check(shared[0]==65280.0 && Math.fabs(shared[1]-0.5)<0.001);
check(!a.getSharedColor(resource,wrongShared));
check(!a.getSharedColor(999,shared));
check(a.updateSharedColor(resource,255,1.0));
check(a.getSharedColor(resource,shared));
check(shared[0]==255.0 && shared[1]==1.0);
check(a.exportDiagnostic("android",24.0,1.0)=="ok");
check(a.exportDiagnostic("nonsense",24.0,1.0)=="unknown-format");
check(a.exportDiagnostic("tgs",60.0,1.0)=="invalid-canvas");
check(!a.getEmbeddedImageSize(0,size));
check(a.save("roundtrip.svg"));
check(b.loadEditable("roundtrip.svg"));
check(b.getSharedColor(resource,shared));
check(shared[0]==255.0 && shared[1]==1.0);
""", 59, p)
        assert (p / "selected.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert (p / "source.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")


def vector_integration_recovery():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
float typography[5];
float wrong[4];
float bounds[4];
int colors[3];
[255,0,0,255,0,255,0,255,255,0,0,128,0,0,255,0] @=> int pixels[];
[255,0,0,255] @=> int red[];
[0] @=> int first[];
[1] @=> int imageNode[];
[0,1] @=> int both[];
[0,0] @=> int duplicate[];
[2] @=> int invalid[];
check(a.create(128,64));
check(a.addText("Hello","Sans",20.0,400,0,2.0,3.0,16711680,1.0));
check(a.textFont(0)=="Sans");
check(a.getTextTypography(0,typography));
check(typography[0]==20.0 && typography[1]==400.0 && typography[2]==0.0);
check(typography[3]==2.0 && typography[4]==3.0);
check(!a.getTextTypography(0,wrong));
check(a.setTextPosition(0,6.0,8.0));
check(a.getTextTypography(0,typography));
check(typography[3]==6.0 && typography[4]==8.0);
check(a.getText(0)=="Hello");
check(a.detectTracePalette(pixels,1,colors)==2);
check(colors[0]==16711680 && colors[1]==65280 && colors[2]==-1);
check(a.detectTracePalette(pixels,255,colors)==2);
check(colors[0]==65280 && colors[1]==16711680);
check(a.detectTracePalette(pixels,-1,colors)==-1);
check(a.addEmbeddedImage(1,1,red,2.0,2.0,4.0,4.0));
check(a.setImageRect(1,20.0,20.0,8.0,6.0));
check(!a.setImageRect(1,0.0,0.0,0.0,1.0));
check(!a.setImageRect(0,0.0,0.0,1.0,1.0));
check(a.getNodeBounds(imageNode,bounds));
check(Math.fabs(bounds[0]-20.0)<0.01 && Math.fabs(bounds[2]-8.0)<0.01);
check(a.shiftSelection(both,5.0,3.0));
check(!a.shiftSelection(duplicate,5.0,3.0));
check(!a.shiftSelection(invalid,5.0,3.0));
check(a.getNodeBounds(imageNode,bounds));
check(Math.fabs(bounds[0]-25.0)<0.01 && Math.fabs(bounds[1]-23.0)<0.01);
check(a.renderSelectionAt("selected.png",128,64,0.0,imageNode));
check(!a.renderSelectionAt("selected.png",128,64,0.0,imageNode));
check(!a.renderSelectionAt("duplicate.png",128,64,0.0,duplicate));
check(!a.renderSelectionAt("invalid.png",128,64,-1.0,imageNode));
check(a.shapes()==2);
check(a.save("recovery.svg"));
VectorImage b;
check(b.loadEditable("recovery.svg"));
check(b.textFont(0)=="Sans");
check(b.getTextTypography(0,typography));
check(typography[3]==6.0 && typography[4]==8.0);
check(b.getNodeBounds(imageNode,bounds));
check(Math.fabs(bounds[0]-25.0)<0.01);
check(b.textToPath(0));
check(b.textFont(0)=="");
check(!b.getTextTypography(0,typography));
VectorImage c;
check(c.create(32,32));
check(c.addRect(0,0,8,8,16711680,1.0));
check(c.checkExport("android",24.0,1.0));
check(c.checkExport("lottie",24.0,1.0));
check(!c.checkExport("tgs",60.0,1.0));
check(!c.checkExport("unknown",24.0,1.0));
""",48,p)
        assert (p / "selected.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert not (p / "duplicate.png").exists()
        assert not (p / "invalid.png").exists()


def vector_hierarchy_precompose():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
int root[0];
[2,0] @=> int selected[];
[0,0] @=> int duplicate[];
[3] @=> int invalid[];
[0] @=> int firstNode[];
[3] @=> int instancePath[];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(1,1,4,4,16711680,1));
check(a.addRect(9,1,4,4,65280,1));
check(a.addRect(17,1,4,4,255,1));
check(a.precomposeNodes(root,duplicate)==-1);
check(a.precomposeNodes(root,invalid)==-1);
check(a.precomposeNodes(firstNode,selected)==-1);
check(a.compositionCount()==0);
check(a.precomposeNodes(root,selected)==0);
check(a.compositionCount()==1);
check(a.addCompositionInstance(0,root,3));
check(a.instanceComposition(instancePath)==0);
check(a.setNodeTime(instancePath,1,1.0,2.0,3.0));
check(a.save("selection.svg"));
check(b.loadEditable("selection.svg"));
check(b.compositionCount()==1);
check(b.instanceComposition(instancePath)==0);
check(b.exportPixelsAt(32,32,2.0,pixels));
check(b.precomposeNodes(root,selected)==1);
check(b.compositionCount()==2);
""",20,p)


def vector_motion_path():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "motion.curve").write_text("0 0 linear\n2 1 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int nodePath[];
int pixels[4096];
int expected[4096];
check(a.create(32,32));
check(a.addRect(0,0,4,2,16711680,1));
check(a.setMotionPath(nodePath,"M 4 4 L 20 4 L 20 20","motion.curve",0,16));
check(!a.setMotionPath(nodePath,"M 4 4","motion.curve",0,16));
check(!a.setMotionPath(nodePath,"M 4 4 L 20 4","motion.curve",2,16));
check(!a.setMotionPath(nodePath,"M 4 4 L 20 4","motion.curve",0,1));
check(!a.setMotionPath(nodePath,"M 4 4 L 20 4","missing.curve",0,16));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(4*32+5)*4+3]==255);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(4*32+21)*4+3]==255);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(20*32+21)*4+3]==255);
check(a.setMotionPath(nodePath,"M 4 4 L 20 4 L 20 20","motion.curve",1,16));
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(22*32+19)*4+3]==255);
check(pixels[(20*32+21)*4+3]==0);
check(a.save("motion.svg"));
check(b.loadEditable("motion.svg"));
check(b.exportPixelsAt(32,32,2.0,expected));
1=>int samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(b.setMotionPath(nodePath,"","",0,16));
check(b.exportPixelsAt(32,32,2.0,expected));
check(expected[3]==255);
check(a.exportSmil("motion-smil.svg",0.0,1.0,3,0));
""",25,p)


def vector_bezier_curve_persistence():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "ease.curve").write_text("0 0 linear 0 0 0 1 0.3333333333333333 0\n2 24 linear 1 0.6666666666666667 0 0 0 0\n", encoding="ascii")
        (p / "bad.curve").write_text("0 0 linear 0 0 0 1 2 0\n2 24 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int nodePath[];
int pixels[4096];
int expected[4096];
check(a.create(32,32));
check(a.addRect(1,1,4,4,16711680,1));
check(a.setNodeCurve(nodePath,0,"ease.curve"));
check(!a.setNodeCurve(nodePath,0,"bad.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(2*32+2)*4+3]==255);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(2*32+5)*4+3]==255);
check(pixels[(2*32+14)*4+3]==0);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(2*32+26)*4+3]==255);
check(a.save("bezier.svg"));
check(b.loadEditable("bezier.svg"));
check(b.exportPixelsAt(32,32,1.0,expected));
check(expected[(2*32+5)*4+3]==255);
check(expected[(2*32+14)*4+3]==0);
check(b.exportSmil("bezier-smil.svg",0.0,1.0,3,0));
check(b.exportLottie("bezier.json",24.0,2.0));
check(!b.exportAndroidAnimatedVector("bezier-android.xml",2.0));
check(b.setNodeCurve(nodePath,0,""));
check(b.exportPixelsAt(32,32,1.0,expected));
check(expected[(2*32+2)*4+3]==255);
""",22,p)


def vector_path_morph_curves():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "morph.curve").write_text("0 0 linear\n2 1 linear\n", encoding="ascii")
        (p / "bad.curve").write_text("0 2 linear\n2 3 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int nodePath[];
int pixels[4096];
int expected[4096];
"M 0 0 L 8 0 L 8 32 L 0 32 Z" => string sourcePath;
"M 0 0 L 24 0 L 24 32 L 0 32 Z" => string targetPath;
check(a.create(32,32));
check(a.addPath(sourcePath,16711680,1));
a.getPath(0) => string originalPath;
check(a.setPathMorphCurve(nodePath,targetPath,"morph.curve"));
check(!a.setPathMorphCurve(nodePath,"M 0 0 L 8 8 Z","morph.curve"));
check(!a.setPathMorphCurve(nodePath,targetPath,"bad.curve"));
check(!a.setPathMorphCurve(nodePath,targetPath,""));
check(!a.setPathMorphCurve(nodePath,targetPath,"missing.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(8*32+12)*4+3]==0);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(8*32+12)*4+3]==255);
check(pixels[(8*32+20)*4+3]==0);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+20)*4+3]==255);
check(a.getPath(0)==originalPath);
check(a.exportPixels(32,32,expected));
check(expected[(8*32+20)*4+3]==0);
check(a.save("path-morph.svg"));
check(b.loadEditable("path-morph.svg"));
check(b.exportPixelsAt(32,32,2.0,expected));
1=>int samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(b.setPathMorphCurve(nodePath,"",""));
check(b.exportPixelsAt(32,32,2.0,expected));
check(expected[(8*32+20)*4+3]==0);
check(a.exportSmil("path-morph-smil.svg",0.0,1.0,3,0));
""",25,p)


def vector_repeater_curves():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "count.curve").write_text("0 0 linear\n2 2 linear\n", encoding="ascii")
        (p / "dx.curve").write_text("0 4 linear\n2 8 linear\n", encoding="ascii")
        (p / "bad.curve").write_text("0 256 linear\n2 256 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int nodePath[];
[8.0,0.0,0.0,1.0,1.0,0.0,0.0] @=> float params[];
float empty[0];
int pixels[4096];
int expected[4096];
check(a.create(32,32));
check(a.addRect(1,1,3,3,16711680,1));
check(!a.setRepeaterCurve(nodePath,0,"count.curve"));
check(a.setRepeater(nodePath,2,params));
check(a.setRepeaterCurve(nodePath,0,"count.curve"));
check(a.setRepeaterCurve(nodePath,1,"dx.curve"));
check(!a.setRepeaterCurve(nodePath,0,"bad.curve"));
check(!a.setRepeaterCurve(nodePath,8,"dx.curve"));
check(!a.setRepeaterCurve(nodePath,1,"missing.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(2*32+2)*4+3]==255);
check(pixels[(2*32+10)*4+3]==0);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(2*32+8)*4+3]==255);
check(pixels[(2*32+14)*4+3]==0);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(2*32+10)*4+3]==255);
check(pixels[(2*32+18)*4+3]==255);
check(a.save("repeater-curves.svg"));
check(b.loadEditable("repeater-curves.svg"));
check(b.exportPixelsAt(32,32,2.0,expected));
1=>int samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(b.setRepeaterCurve(nodePath,0,""));
check(b.exportPixelsAt(32,32,0.0,expected));
check(expected[(2*32+10)*4+3]==255);
check(b.setRepeater(nodePath,0,empty));
check(b.exportPixelsAt(32,32,2.0,expected));
check(expected[(2*32+10)*4+3]==0);
check(a.exportSmil("repeater-curves-smil.svg",0.0,1.0,3,0));
""",29,p)


def vector_live_repeater():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int nodePath[];
[1] @=> int invalidPath[];
[8.0,0.0,0.0,1.0,1.0,0.0,0.0] @=> float params[];
[8.0,0.0,0.0,0.0,1.0,0.0,0.0] @=> float invalid[];
float empty[0];
int pixels[4096];
int expected[4096];
check(a.create(32,32));
check(b.create(32,32));
check(a.addRect(1,1,4,4,16711680,1));
check(b.addRect(1,1,4,4,16711680,1));
check(a.setRepeater(nodePath,2,params));
check(!a.setRepeater(invalidPath,2,params));
check(!a.setRepeater(nodePath,256,params));
check(!a.setRepeater(nodePath,2,invalid));
check(!a.setRepeater(nodePath,0,params));
check(b.repeatShape(0,2,params)==2);
check(a.exportPixelsAt(32,32,0.0,pixels));
check(b.exportPixels(32,32,expected));
1=>int samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(a.exportPixels(32,32,expected));
check(expected[(2*32+10)*4+3]==0);
check(pixels[(2*32+10)*4+3]==255);
check(a.save("live-repeater.svg"));
check(b.loadEditable("live-repeater.svg"));
check(b.exportPixelsAt(32,32,0.0,expected));
1=>samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(b.setRepeater(nodePath,0,empty));
check(b.exportPixelsAt(32,32,0.0,expected));
check(expected[(2*32+10)*4+3]==0);
check(a.exportSmil("live-repeater-smil.svg",0.0,1.0,2,0));
""",24,p)


def vector_modifier_curves():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "amount.curve").write_text("0 0 linear\n2 4 linear\n", encoding="ascii")
        (p / "trim.curve").write_text("0 0.5 linear\n2 0.9 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int nodePath[];
[3.0,0.0,0.0,0.0,16.0] @=> float inflate[];
[0.0,0.0,0.5,0.0,16.0] @=> float trim[];
int pixels[4096];
int expected[4096];
check(a.create(32,32));
check(b.create(32,32));
check(a.addPath("M 8 8 L 24 8 L 24 24 L 8 24 Z",16711680,1));
check(b.addPath(a.getPath(0),16711680,1));
check(!a.setModifierCurve(nodePath,0,0,"amount.curve"));
check(a.setPathModifiers(nodePath,inflate));
check(a.setModifierCurve(nodePath,0,0,"amount.curve"));
check(!a.setModifierCurve(nodePath,1,0,"amount.curve"));
check(!a.setModifierCurve(nodePath,0,1,"amount.curve"));
check(!a.setModifierCurve(nodePath,0,0,"missing.curve"));
check(a.getPath(0)==b.getPath(0));
check(a.exportPixelsAt(32,32,2.0,pixels));
check(b.inflatePath(0,4,16));
check(b.exportPixels(32,32,expected));
1 => int samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(a.save("modifier-curves.svg"));
check(b.loadEditable("modifier-curves.svg"));
check(b.exportPixelsAt(32,32,2.0,expected));
1=>samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(b.setModifierCurve(nodePath,0,0,""));
check(b.exportPixelsAt(32,32,2.0,expected));
check(a.exportPixels(32,32,pixels));
1=>samePixels;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>samePixels;
check(samePixels);
check(a.setPathModifiers(nodePath,trim));
check(a.setModifierCurve(nodePath,0,1,"trim.curve"));
check(a.exportPixelsAt(32,32,2.0,pixels));
check(a.exportSmil("modifier-curves-smil.svg",0.0,1.0,3,0));
""",27,p)


def vector_modifier_chain():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int first[];
[0.0,0.0,0.5,0.0,16.0,1.0,2.0,2.0,0.0,16.0] @=> float chain[];
[0.0,0.75,0.25,0.0,16.0] @=> float invalid[];
float empty[0];
int pixels[4096];
int expected[4096];
check(a.create(32,32));
check(b.create(32,32));
check(a.addPath("M 4 8 L 28 8 L 28 24 L 4 24 Z",16711680,1));
check(b.addPath(a.getPath(0),16711680,1));
check(a.setPathModifiers(first,chain));
check(!a.setPathModifiers(first,invalid));
check(a.getPath(0)==b.getPath(0));
check(b.trimPath(0,0,0.5,0,16));
check(b.zigzagPath(0,2,2,16));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(b.exportPixels(32,32,expected));
1 => int equal;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>equal;
check(equal);
check(a.save("modifier-chain.svg"));
check(b.loadEditable("modifier-chain.svg"));
check(b.exportPixelsAt(32,32,0.0,expected));
1=>equal;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>equal;
check(equal);
check(b.setPathModifiers(first,empty));
check(a.getPath(0)==b.getPath(0));
check(b.exportPixelsAt(32,32,0.0,expected));
check(a.exportPixels(32,32,pixels));
1=>equal;
for(0=>int k;k<pixels.size();k++) if(pixels[k]!=expected[k]) 0=>equal;
check(equal);
check(a.exportSmil("modifier-chain-smil.svg",0.0,1.0,2,0));
""",22,p)


def vector_mask_morph_curves():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "morph.curve").write_text("0 0 linear\n2 1 linear\n", encoding="ascii")
        (p / "alpha.curve").write_text("0 1 linear\n2 0 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int first[];
int pixels[4096];
"M 0 0 L 8 0 L 8 32 L 0 32 Z" => string sourcePath;
"M 0 0 L 24 0 L 24 32 L 0 32 Z" => string targetPath;
check(a.create(32,32));
check(a.addRect(0,0,32,32,16711680,1));
check(a.setPathMask(0,0,sourcePath,16777215,1));
check(a.setMaskMorph(first,targetPath,"morph.curve"));
check(!a.setMaskMorph(first,"M 0 0 L 8 8 Z","morph.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(8*32+12)*4+3]==0);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(8*32+12)*4+3]==255);
check(pixels[(8*32+20)*4+3]==0);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+20)*4+3]==255);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+20)*4+3]==0);
check(a.maskCount()==1);
check(a.save("morph-mask.svg"));
check(b.loadEditable("morph-mask.svg"));
check(b.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+20)*4+3]==255);
check(b.invertPathMask(0));
check(b.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+20)*4+3]==0);
check(pixels[(8*32+28)*4+3]==255);
check(b.setMaskMorph(first,"",""));
check(b.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+20)*4+3]==255);
check(a.setPathMask(0,1,sourcePath,16777215,1));
check(a.setMaskMorph(first,targetPath,"morph.curve"));
check(a.setMaskCurve(first,0,"alpha.curve"));
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(8*32+12)*4+3]>=127 && pixels[(8*32+12)*4+3]<=128);
check(a.exportSmil("morph-mask-smil.svg",0.0,1.0,3,0));
check(a.clearPathMask(0));
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+28)*4+3]==255);
""",35,p)


def vector_mask_parameter_curves():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "alpha.curve").write_text("0 1 linear\n2 0 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int first[];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(0,0,32,32,16711680,1));
check(a.setPathMask(0,1,"M 0 0 L 16 0 L 16 32 L 0 32 Z",16777215,1));
check(a.setMaskCurve(first,0,"alpha.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(8*32+8)*4+3]==255);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(8*32+8)*4+3]>=127 && pixels[(8*32+8)*4+3]<=128);
check(pixels[(8*32+24)*4+3]==0);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+8)*4+3]==0);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==255);
check(a.maskCount()==1);
check(a.save("mask-curve.svg"));
check(b.loadEditable("mask-curve.svg"));
check(b.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+8)*4+3]==0);
check(b.setMaskCurve(first,0,""));
check(b.setMaskCurve(first,1,"alpha.curve"));
check(b.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(8*32+8)*4+3]==0);
check(!b.setMaskCurve(first,2,"alpha.curve"));
check(b.exportSmil("mask-smil.svg",0.0,1.0,3,0));
""",24,p)


def vector_radial_focus():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "focus.curve").write_text("0 0.25 linear\n1 0.75 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int first[];
[0.5,0.5,0.5] @=> float radial[];
[0.0,0.0,1.0,0.0] @=> float linear[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
[0.25,0.5] @=> float focal[];
[1.5,0.5] @=> float invalid[];
float f[2];
float empty[0];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(0,0,32,32,255,1));
check(a.setGradient(0,0,1,radial,stops));
check(a.getGradientFocus(0,0,f) && f[0]==0.5 && f[1]==0.5);
check(a.duplicateShape(0)==1);
check(a.setGradientFocus(0,0,focal));
check(a.gradientCount()==2);
check(a.getGradientFocus(0,0,f) && f[0]==0.25);
check(a.getGradientFocus(1,0,f) && f[0]==0.5);
check(!a.setGradientFocus(0,0,invalid));
check(a.getGradientFocus(0,0,f) && f[0]==0.25);
check(a.setGradientCurve(first,0,-1,3,"focus.curve"));
check(a.exportPixelsAt(32,32,1.0,pixels));
check(a.save("focus.svg"));
check(b.loadEditable("focus.svg"));
check(b.getGradientFocus(0,0,f) && f[0]==0.25);
check(b.exportPixelsAt(32,32,1.0,pixels));
check(b.setGradientCurve(first,0,-1,3,""));
check(b.setGradientFocus(0,0,empty));
check(b.getGradientFocus(0,0,f) && f[0]==0.5);
check(b.setGradient(0,0,0,linear,stops));
check(!b.getGradientFocus(0,0,f));
check(!b.setGradientFocus(0,0,focal));
""",23,p)


def vector_gradient_curves():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "up.curve").write_text("0 0 linear\n2 255 linear\n", encoding="ascii")
        (p / "down.curve").write_text("0 255 linear\n2 0 linear\n", encoding="ascii")
        (p / "geo.curve").write_text("0 1 linear\n2 0.5 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int first[];
[1] @=> int secondNode[];
[0.0,0.0,1.0,0.0] @=> float geometry[];
[0.0,16711680.0,1.0,1.0,16711680.0,1.0] @=> float stops[];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(0,0,8,8,255,1));
check(a.setGradient(0,0,0,geometry,stops));
check(a.duplicateShape(0)==1);
check(a.translateShape(1,12,0));
check(a.setGradientCurve(first,0,0,1,"down.curve"));
check(a.setGradientCurve(first,0,1,1,"down.curve"));
check(a.setGradientCurve(first,0,0,3,"up.curve"));
check(a.setGradientCurve(first,0,1,3,"up.curve"));
check(a.setGradientCurve(first,0,-1,2,"geo.curve"));
check(!a.setGradientCurve(first,0,2,1,"up.curve"));
check(!a.setGradientCurve(first,0,-1,0,"up.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(4*32+4)*4]==255);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(4*32+4)*4+2]==255 && pixels[(4*32+4)*4]==0);
check(pixels[(4*32+16)*4]==255 && pixels[(4*32+16)*4+2]==0);
check(a.gradientCount()==1);
check(a.exportPixels(32,32,pixels));
check(pixels[(4*32+4)*4]==255);
check(a.save("gradient-curves.svg"));
check(b.loadEditable("gradient-curves.svg"));
check(b.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(4*32+4)*4+2]==255);
check(b.setGradientCurve(first,0,0,3,""));
check(b.setGradientCurve(first,0,1,3,""));
check(b.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(4*32+4)*4+2]==0);
check(a.exportSmil("gradient-smil.svg",0.0,1.0,3,0));
check(a.gradientCount()==1);
""",30,p)


def vector_paint_curves():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "up.curve").write_text("0 0 linear\n2 255 linear\n", encoding="ascii")
        (p / "down.curve").write_text("0 255 linear\n2 0 linear\n", encoding="ascii")
        (p / "alpha.curve").write_text("0 1 linear\n2 0 linear\n", encoding="ascii")
        (p / "width.curve").write_text("0 2 linear\n2 10 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int first[];
[1] @=> int secondNode[];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(0,0,8,8,16711680,1));
check(a.setNodeCurve(first,6,"down.curve"));
check(a.setNodeCurve(first,8,"up.curve"));
check(a.setNodeCurve(first,9,"alpha.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(4*32+4)*4]==255 && pixels[(4*32+4)*4+2]==0);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(4*32+4)*4]>=126 && pixels[(4*32+4)*4]<=130);
check(pixels[(4*32+4)*4+2]>=126 && pixels[(4*32+4)*4+2]<=130);
check(pixels[(4*32+4)*4+3]>=127 && pixels[(4*32+4)*4+3]<=128);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(4*32+4)*4+3]==0);
check(!a.setNodeCurve(first,9,"up.curve"));
check(!a.setNodeCurve(first,14,"alpha.curve"));
check(a.addLine(12,16,24,16,2,255,1));
check(a.setNodeCurve(secondNode,10,"up.curve"));
check(a.setNodeCurve(secondNode,12,"down.curve"));
check(a.setNodeCurve(secondNode,13,"alpha.curve"));
check(a.setNodeCurve(secondNode,14,"width.curve"));
check(!a.setNodeCurve(secondNode,6,"up.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(16*32+18)*4+2]==255);
check(pixels[(18*32+18)*4+3]==0);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(18*32+18)*4+3]>=127 && pixels[(18*32+18)*4+3]<=128);
check(a.save("paint-curves.svg"));
check(b.loadEditable("paint-curves.svg"));
check(b.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(4*32+4)*4+3]>=127 && pixels[(4*32+4)*4+3]<=128);
check(b.setNodeCurve(first,6,""));
check(b.setNodeCurve(first,8,""));
check(b.setNodeCurve(first,9,""));
check(b.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(4*32+4)*4]==255 && pixels[(4*32+4)*4+3]==255);
""",35,p)


def vector_keyframe_integration():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        (p / "move.curve").write_text("0 0 linear\n2 16 linear\n", encoding="ascii")
        (p / "alpha.curve").write_text("0 1 linear\n2 0 linear\n", encoding="ascii")
        (p / "invalid.curve").write_text("0 0 linear\n0 1 linear\n", encoding="ascii")
        run("vector", """
VectorImage a;
int root[0];
[0] @=> int first[];
[1] @=> int secondNode[];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(0,0,8,8,16711680,1));
check(a.setNodeCurve(first,0,"move.curve"));
check(a.setNodeCurve(first,5,"alpha.curve"));
check(!a.setNodeCurve(first,15,"move.curve"));
check(!a.setNodeCurve(first,0,"invalid.curve"));
check(a.exportPixelsAt(32,32,0.0,pixels));
check(pixels[(4*32+4)*4+3]==255);
check(a.exportPixelsAt(32,32,1.0,pixels));
check(pixels[(4*32+4)*4+3]==0);
check(pixels[(4*32+12)*4+3]>=127 && pixels[(4*32+12)*4+3]<=128);
check(a.exportPixelsAt(32,32,2.0,pixels));
check(pixels[(4*32+20)*4+3]==0);
check(a.exportPixels(32,32,pixels));
check(pixels[(4*32+4)*4+3]==255);
check(a.createComposition(first)==0);
check(a.editNode(first,0,0));
check(a.addCompositionInstance(0,root,0));
check(a.setNodeTime(first,1,4.0,2.0,3.0));
check(a.exportPixelsAt(32,32,4.5,pixels));
check(pixels[(4*32+12)*4+3]>=127 && pixels[(4*32+12)*4+3]<=128);
check(a.save("animated.svg"));
VectorImage b;
check(b.loadEditable("animated.svg"));
check(b.exportPixelsAt(32,32,4.5,pixels));
check(pixels[(4*32+12)*4+3]>=127 && pixels[(4*32+12)*4+3]<=128);
check(b.setNodeCurve(first,0,"move.curve"));
check(b.setNodeCurve(first,0,""));
check(b.exportPixelsAt(32,32,4.5,pixels));
check(pixels[(4*32+12)*4+3]>=127 && pixels[(4*32+12)*4+3]<=128);
""",29,p)


def vector_temporal_sampling():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int root[0];
[0] @=> int layer[];
[1] @=> int instance[];
[2] @=> int repeated[];
float values[3];
int pixels[4096];
check(a.create(32,32));
check(a.createLayer(root,0));
check(a.addRect(0,0,8,8,16711680,1));
check(a.transferNode(instance,layer,0,0));
check(a.setNodeTime(layer,0,1.0,3.0,0.0));
check(a.getNodeTime(layer,0,values));
check(values[0]==1.0 && values[1]==3.0);
check(!a.setNodeTime(layer,0,4.0,3.0,0.0));
check(a.createComposition(layer)==0);
check(a.addCompositionInstance(0,root,1));
check(a.setNodeTime(instance,1,4.0,2.0,4.0));
check(a.getNodeTime(instance,1,values));
check(values[0]==4.0 && values[1]==2.0 && values[2]==4.0);
check(!a.setNodeTime(instance,1,0.0,0.0,1.0));
check(a.editNode(layer,0,0));
check(a.exportPixelsAt(32,32,4.0,pixels));
check(pixels[(4*32+4)*4+3]==0);
check(a.exportPixelsAt(32,32,4.5,pixels));
check(pixels[(4*32+4)*4+3]==255);
check(a.exportPixelsAt(32,32,5.5,pixels));
check(pixels[(4*32+4)*4+3]==0);
check(a.exportPixels(32,32,pixels));
check(pixels[(4*32+4)*4+3]==255);
check(a.repeatTimedInstance(layer,2,4.0)==2);
check(a.getNodeTime(repeated,1,values));
check(values[0]==12.0);
check(a.exportPixelsAt(32,32,8.5,pixels));
check(pixels[(4*32+4)*4+3]==255);
check(a.save("timed.svg"));
VectorImage b;
check(b.loadEditable("timed.svg"));
check(b.getNodeTime(layer,1,values));
check(values[0]==4.0 && values[1]==2.0);
check(b.exportPixelsAt(32,32,4.5,pixels));
check(pixels[(4*32+4)*4+3]==255);
check(!b.exportPixelsAt(32,32,-1.0,pixels));
""",35,p)


def vector_composition_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int root[0];
[0] @=> int first[];
[1] @=> int secondNode[];
[2] @=> int instance[];
[0.0,0.0,1.0,0.0] @=> float geom[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
[1.0,0.0,0.0,1.0,8.0,0.0] @=> float matrix[];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(0,0,8,8,16711680,1));
check(a.setGradient(0,0,0,geom,stops));
check(a.setGradient(0,0,0,geom,stops));
check(a.setPathMask(0,0,"M 0 0 L 8 0 L 8 8 L 0 8 Z",16777215,1));
check(a.createLayer(root,0));
check(a.transferNode(secondNode,first,0,0));
check(a.createLayer(root,1));
check(a.precomposeLayers(0,2)==0);
check(a.addCompositionInstance(0,root,2));
check(a.instanceComposition(instance)==0);
check(a.instanceComposition(first)==-1);
check(a.transformNode(instance,matrix));
check(a.editNode(first,0,0));
check(a.editNode(first,0,0));
check(a.gradientCount()==2);
check(a.compactGradients()==1);
check(a.gradientCount()==1);
check(a.compactMasks()==0);
check(a.exportPixels(32,32,pixels));
check(pixels[(4*32+12)*4+3]==255);
check(a.save("composition-edit.svg"));
VectorImage b;
check(b.loadEditable("composition-edit.svg"));
check(b.compositionCount()==1);
check(b.instanceComposition(first)==0);
check(b.gradientCount()==1 && b.maskCount()==1);
check(b.exportPixels(32,32,pixels));
check(pixels[(4*32+12)*4+3]==255);
check(b.createComposition(first)==1);
check(b.addCompositionInstance(1,root,1));
check(b.save("nested-composition.svg"));
check(a.loadEditable("nested-composition.svg"));
check(a.compositionCount()==2);
check(a.instanceComposition(secondNode)==1);
check(!a.updateComposition(0,secondNode));
check(a.compositionCount()==2);
check(!a.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' xmlns:xlink='http://www.w3.org/1999/xlink' width='32' height='32' viewBox='0 0 32 32'><defs><g id='ckc0'><use xlink:href='#ckc0'/></g></defs><use xlink:href='#ckc0'/></svg>"));
check(a.compositionCount()==2);
""",38,p)


def vector_compositions():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int root[0];
[0] @=> int src[];
[1] @=> int inst[];
[2] @=> int secondNode[];
[1.0,0.0,0.0,1.0,16.0,0.0] @=> float shift[];
int pixels[4096];
check(a.compositionCount()==-1);
check(a.create(32,32));
check(a.compositionCount()==0);
check(a.addRect(0,0,8,8,16711680,1));
check(a.createComposition(src)==0);
check(a.compositionCount()==1);
check(a.addCompositionInstance(0,root,1));
check(a.nodeType(inst)=="use");
check(a.transformNode(inst,shift));
check(a.exportPixels(32,32,pixels));
check(pixels[(4*32+20)*4+3]==255);
check(a.editNode(inst,1,0));
check(a.nodeType(secondNode)=="use");
check(a.setShapeFill(0,255,1));
check(a.updateComposition(0,src));
check(a.exportPixels(32,32,pixels));
check(pixels[(4*32+20)*4+2]==255);
check(!a.updateComposition(0,inst));
check(a.createComposition(inst)==1);
check(a.addCompositionInstance(1,root,3));
check(a.compositionCount()==2);
check(!a.addCompositionInstance(9,root,0));
check(a.save("composition.svg"));
VectorImage b;
check(b.copyFrom(a));
check(b.compositionCount()==2);
check(b.exportPixels(32,32,pixels));
check(pixels[(4*32+20)*4+3]==255);
check(b.create(32,32));
check(b.compositionCount()==0);
check(a.compositionCount()==2);
""",30,p)


def vector_hierarchy_names():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int root[];
[0,0] @=> int child[];
[0,1] @=> int copyPath[];
check(a.create(32,32));
check(a.addRect(0,0,8,8,255,1));
check(a.addCircle(16,16,4,65280,1));
check(a.groupShapes(0,2)==0);
check(a.nodeName(root)=="");
check(a.setNodeName(root,"Scene & layer"));
check(a.setNodeName(child,"First < item"));
check(a.nodeName(root)=="Scene & layer");
check(a.nodeName(child)=="First < item");
check(a.changeLayer(root,1));
check(a.nodeName(root)=="Scene & layer");
check(a.changeLayer(root,2));
check(a.nodeName(root)=="Scene & layer");
check(a.changeLayer(root,3));
check(a.changeLayer(root,4));
check(!a.setNodeName(child,"blocked"));
check(!a.setNodeName(root,"blocked"));
check(a.changeLayer(root,5));
check(a.editNode(child,1,0));
check(a.nodeName(copyPath)=="First < item");
check(a.setNodeName(copyPath,"copy"));
check(a.nodeName(child)=="First < item");
check(a.changeLayer(root,0));
check(a.nodeName(root)=="Scene & layer");
check(a.save("hierarchy-names.svg"));
check(b.loadEditable("hierarchy-names.svg"));
check(b.nodeName(root)=="Scene & layer");
check(b.nodeName(child)=="First < item");
check(b.nodeName(copyPath)=="copy");
check(b.setNodeName(root,""));
check(b.nodeName(root)=="");
check(a.nodeName(root)=="Scene & layer");
check(!b.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' width='8' height='8' viewBox='0 0 8 8'><g data-ck-layer='1' data-ck-name='zz'></g></svg>"));
check(b.nodeName(child)=="First < item");
""",34,p)


def vector_layer_foundation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int root[0];
[0] @=> int layer[];
[0,0] @=> int child[];
[1] @=> int other[];
[0,0,0] @=> int leaf[];
[1.0,0.0,0.0,1.0,1.0,0.0] @=> float matrix[];
int pixels[4096];
check(a.create(32,32));
check(a.createLayer(root,0));
check(a.layerState(layer)==2);
check(a.nodeChildren(layer)==0);
check(a.addRect(0,0,16,16,16711680,1));
check(a.transferNode(other,layer,0,0));
check(a.nodeChildren(layer)==1);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==255);
check(a.changeLayer(layer,2));
check(a.layerState(layer)==1);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==0);
check(a.changeLayer(layer,4));
check(a.layerState(layer)==3);
check(!a.editNode(child,0,0));
check(!a.transformNode(child,matrix));
check(!a.createLayer(layer,1));
check(!a.editNode(layer,0,0));
check(!a.changeLayer(layer,0));
check(a.save("layers.svg"));
VectorImage b;
check(b.loadEditable("layers.svg"));
check(b.layerState(layer)==3);
check(b.changeLayer(layer,5));
check(b.changeLayer(layer,3));
check(b.layerState(layer)==2);
check(b.createLayer(layer,0));
check(b.transferNode([0,1],child,0,0));
check(b.nodeChildren(child)==1);
check(b.nodeType(leaf)=="rect");
check(b.changeLayer(child,0));
check(b.layerState(child)==0);
check(b.changeLayer(child,1));
check(b.layerState(child)==2);
check(b.transformNode(leaf,matrix));
check(b.layerState(child)==2);
check(b.editNode(leaf,0,0));
check(b.nodeChildren(child)==0);
check(!b.changeLayer(child,0));
check(b.editNode(child,0,0));
check(b.nodeChildren(layer)==0);
check(b.editNode(layer,0,0));
check(b.shapes()==0);
""",43,p)


def vector_editable_masks():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
"M 0 0 L 16 0 L 16 32 L 0 32 Z" => string mask;
[0.0,0.0,1.0,0.0] @=> float geom[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
int pixels[4096];
check(a.create(32,32));
check(a.addRect(0,0,32,32,16711680,1));
check(a.setGradient(0,0,0,geom,stops));
check(a.setPathMask(0,0,mask,16777215,1));
check(a.save("clip-edit.svg"));
VectorImage b;
check(b.loadEditable("clip-edit.svg"));
check(b.maskCount()==1 && b.gradientCount()==1);
check(b.hasPathMask(0));
check(b.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==255 && pixels[(8*32+24)*4+3]==0);
check(b.invertPathMask(0));
check(b.compactMasks()==1);
check(b.save("inverse-edit.svg"));
check(a.loadEditable("inverse-edit.svg"));
check(a.maskCount()==1 && a.gradientCount()==1);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==0 && pixels[(8*32+24)*4+3]==255);
check(a.setPathMask(0,1,mask,0,0.5));
check(a.compactMasks()==1);
check(a.save("alpha-edit.svg"));
check(b.loadEditable("alpha-edit.svg"));
check(b.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]>=126 && pixels[(8*32+8)*4+3]<=129);
check(b.clearPathMask(0));
check(b.compactMasks()==1);
check(b.maskCount()==0 && b.gradientCount()==1);
check(!b.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32'><rect x='0' y='0' width='32' height='32' mask='url(#ckm9)'/></svg>"));
check(b.gradientCount()==1);
check(!b.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32'><defs><clipPath id='ckm0' clipPathUnits='userSpaceOnUse'><path d='M 0 0 L 16 0 L 16 32 Z'/></clipPath></defs><rect x='0' y='0' width='32' height='32' mask='url(#ckm0)'/></svg>"));
check(b.gradientCount()==1);
""",30,p)


def vector_mask_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
"M 0 0 L 16 0 L 16 32 L 0 32 Z" => string mask;
int pixels[4096];
check(a.maskCount()==-1);
check(a.compactMasks()==-1);
check(!a.invertPathMask(0));
check(a.create(32,32));
check(a.maskCount()==0);
check(a.addRect(0,0,32,32,16711680,1));
check(!a.invertPathMask(0));
check(a.setPathMask(0,0,mask,16777215,1));
check(a.maskCount()==1);
check(a.invertPathMask(0));
check(a.maskCount()==2);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==0);
check(pixels[(8*32+24)*4+3]==255);
check(!a.invertPathMask(0));
check(a.compactMasks()==1);
check(a.maskCount()==1);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+24)*4+3]==255);
check(a.setPathMask(0,1,mask,0,0.5));
check(a.invertPathMask(0));
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]>=126 && pixels[(8*32+8)*4+3]<=129);
check(pixels[(8*32+24)*4+3]==255);
check(a.duplicateShape(0)==1);
check(a.clearPathMask(1));
check(a.compactMasks()==2);
check(a.maskCount()==1);
check(a.hasPathMask(0));
check(!a.hasPathMask(1));
check(a.clearPathMask(0));
check(a.compactMasks()==1);
check(a.maskCount()==0);
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==255);
""",35,p)


def vector_path_masks():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
"M 0 0 L 16 0 L 16 32 L 0 32 Z" => string mask;
int pixels[4096];
check(!a.setPathMask(0,0,mask,16777215,1));
check(a.create(32,32));
check(a.addRect(0,0,32,32,16711680,1));
check(!a.hasPathMask(0));
check(a.setPathMask(0,0,mask,16777215,1));
check(a.hasPathMask(0));
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==255);
check(pixels[(8*32+24)*4+3]==0);
check(a.setPathMask(0,1,mask,0,0.5));
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]>=126 && pixels[(8*32+8)*4+3]<=129);
check(pixels[(8*32+24)*4+3]==0);
check(a.setPathMask(0,2,mask,0,1));
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==0);
check(a.setPathMask(0,2,mask,16777215,1));
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+8)*4+3]==255);
check(!a.setPathMask(0,3,mask,16777215,1));
check(!a.setPathMask(0,0,"bad",16777215,1));
check(!a.setPathMask(0,1,mask,0,2));
check(a.hasPathMask(0));
check(a.duplicateShape(0)==1);
check(a.clearPathMask(1));
check(!a.hasPathMask(1));
check(a.hasPathMask(0));
check(a.removeShape(1));
VectorImage b;
check(b.copyFrom(a));
check(b.hasPathMask(0));
check(b.exportPixels(32,32,pixels));
check(pixels[(8*32+24)*4+3]==0);
check(a.save("masked.svg"));
check(b.load("masked.svg"));
check(b.exportPixels(32,32,pixels));
check(pixels[(8*32+24)*4+3]==0);
check(a.clearPathMask(0));
check(a.exportPixels(32,32,pixels));
check(pixels[(8*32+24)*4+3]==255);
""",39,p)


def vector_path_morphing():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
check(!a.pathsCompatible(0,1));
check(a.create(64,64));
check(a.addPath("M 0 0 C 2 4 6 4 8 0 L 8 8 Z",255,1));
check(a.addPath("M 4 4 C 6 12 10 12 12 4 L 12 12 Z",16711680,1));
check(a.addPath("M 0 0 L 1 1",65280,1));
check(a.pathsCompatible(0,1));
check(a.pathsCompatible(0,0));
check(!a.pathsCompatible(0,2));
check(!a.pathsCompatible(0,99));
check(a.morphPath(2,0,1,0.5));
check(a.getPath(2)=="M 2 2 C 4 8 8 8 10 2 L 10 10 Z");
check(a.getPath(0)=="M 0 0 C 2 4 6 4 8 0 L 8 8 Z");
check(a.getPath(1)=="M 4 4 C 6 12 10 12 12 4 L 12 12 Z");
float paint[6];
check(a.getShapeStyle(2,paint));
check(paint[0]==65280);
check(a.morphPath(2,0,1,0));
check(a.getPath(2)==a.getPath(0));
check(a.morphPath(2,0,1,1));
check(a.getPath(2)==a.getPath(1));
check(!a.morphPath(2,0,1,-0.1));
check(!a.morphPath(2,0,1,1.1));
check(!a.morphPath(99,0,1,0.5));
check(a.setPath(1,"M 4 4 C 6 12 10 12 12 4 L 12 12"));
check(!a.pathsCompatible(0,1));
check(!a.morphPath(2,0,1,0.5));
check(a.getPath(2)=="M 4 4 C 6 12 10 12 12 4 L 12 12 Z");
check(a.setPath(0,"M 0 0 Q 4 8 8 0 M 0 8 L 8 8"));
check(a.setPath(1,"M 2 2 Q 6 10 10 2 M 2 10 L 10 10"));
check(a.pathsCompatible(0,1));
check(a.morphPath(2,0,1,0.5));
check(a.getPath(2)=="M 1 1 Q 5 9 9 1 M 1 9 L 9 9");
check(a.morphPath(0,0,1,0.5));
check(a.getPath(0)==a.getPath(2));
check(a.addCircle(10,10,4,255,1));
check(!a.pathsCompatible(0,3));
check(!a.morphPath(3,0,1,0.5));
check(a.save("morph.svg"));
VectorImage b;
check(b.loadEditable("morph.svg"));
check(b.getPath(2)==a.getPath(2));
""",39,p)


def vector_offset_inflate():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
check(!a.offsetPath(0,2,4,16));
check(a.create(32,32));
check(a.addPath("M 4 4 L 12 4 L 12 12 L 4 12 Z",255,1));
check(a.offsetPath(0,2,4,16));
check(a.getPath(0)=="M 2 2 L 14 2 L 14 14 L 2 14 Z");
check(a.offsetPath(0,-2,4,16));
check(a.getPath(0)=="M 4 4 L 12 4 L 12 12 L 4 12 Z");
check(a.setPath(0,"M 4 4 L 4 12 L 12 12 L 12 4 Z"));
check(a.offsetPath(0,2,4,16));
check(a.getPath(0)=="M 2 2 L 2 14 L 14 14 L 14 2 Z");
check(a.setPath(0,"M 0 0 L 8 0"));
check(a.offsetPath(0,2,4,16));
check(a.getPath(0)=="M 0 2 L 8 2");
check(!a.offsetPath(0,2,0,16));
check(!a.offsetPath(0,2,4,1));
check(a.setPath(0,"M 0 0 L 8 0 L 8 8"));
check(a.offsetPath(0,2,1,16));
check(a.pathSegments(0,0)==3);
check(a.setPath(0,"M 0 0 L 8 0"));
check(a.inflatePath(0,2,16));
check(a.getPath(0)=="M -2 0 L 10 0");
check(a.inflatePath(0,-2,16));
check(a.getPath(0)=="M 0 0 L 8 0");
check(!a.inflatePath(0,-5,16));
check(a.getPath(0)=="M 0 0 L 8 0");
check(!a.inflatePath(0,2,129));
check(a.setPath(0,"M 0 0 Q 4 8 8 0"));
check(a.inflatePath(0,1,16));
check(a.pathSegments(0,0)==16);
check(a.save("offset.svg"));
VectorImage b;
check(b.loadEditable("offset.svg"));
check(b.getPath(0)==a.getPath(0));
""",32,p)


def vector_path_modifiers():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
check(!a.trimPath(0,0.25,0.75,0,16));
check(a.create(32,32));
check(a.addPath("M 0 0 L 8 0 L 8 8",255,1));
check(a.trimPath(0,0.25,0.75,0,16));
check(a.getPath(0)=="M 4 0 L 8 0 L 8 4");
check(!a.trimPath(0,0.75,0.25,0,16));
check(!a.trimPath(0,0,1,0,1));
check(a.setPath(0,"M 0 0 L 16 0"));
check(a.trimPath(0,0,0.5,0.75,16));
check(a.getPath(0)=="M 12 0 L 16 0 M 0 0 L 4 0");
check(a.pathSubpaths(0)==2);
check(a.setPath(0,"M 0 0 L 8 0 L 8 8 L 0 8 Z"));
check(a.trimPath(0,0.5,0.75,0,16));
check(a.getPath(0)=="M 8 8 L 0 8");
check(a.setPath(0,"M 0 0 Q 8 8 16 0"));
check(a.trimPath(0,0.25,0.75,0,16));
check(a.pathSegments(0,0)>1);
check(a.setPath(0,"M 0 0 L 16 0"));
check(a.zigzagPath(0,2,2,16));
check(a.getPath(0)=="M 0 0 L 4 2 L 8 -2 L 12 2 L 16 0");
check(!a.zigzagPath(0,-1,2,16));
check(!a.zigzagPath(0,2,0,16));
check(!a.zigzagPath(0,2,1025,16));
check(a.setPath(0,"M 0 0 L 16 0 M 0 8 L 16 8"));
check(a.zigzagPath(0,2,2,16));
check(a.pathSubpaths(0)==2);
check(a.pathSegments(0,1)==4);
check(a.save("modifiers.svg"));
VectorImage b;
check(b.loadEditable("modifiers.svg"));
check(b.getPath(0)==a.getPath(0));
""",30,p)


def vector_progressive_repeater():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[2.0,3.0,0.0,2.0,1.0,0.0,0.0] @=> float progression[];
[0.0,0.0,90.0,1.0,1.0,5.0,5.0] @=> float rotation[];
[0.0,0.0,0.0,0.0,1.0,0.0,0.0] @=> float invalid[];
float m[6];
float shortParams[6];
check(a.repeatShape(0,2,progression)==-1);
check(a.create(32,32));
check(a.addRect(1,1,2,2,255,1));
check(a.repeatShape(0,2,progression)==2);
check(a.shapes()==3);
check(a.getShapeTransform(0,m));
check(m[0]==1 && m[4]==0);
check(a.getShapeTransform(1,m));
check(m[0]==2 && m[3]==1 && m[4]==2 && m[5]==3);
check(a.getShapeTransform(2,m));
check(m[0]==4 && m[4]==4 && m[5]==6);
check(a.repeatShape(0,0,progression)==-1);
check(a.repeatShape(0,4096,progression)==-1);
check(a.repeatShape(0,2,invalid)==-1);
check(a.repeatShape(0,2,shortParams)==-1);
check(a.shapes()==3);
check(a.repeatShape(0,1,rotation)==1);
check(a.getShapeTransform(1,m));
check(Math.fabs(m[0])<0.000001 && Math.fabs(m[1]-1)<0.000001);
check(Math.fabs(m[4]-10)<0.000001 && Math.fabs(m[5])<0.000001);
check(a.groupShapes(0,2)==0);
check(a.repeatShape(0,1,progression)==1);
check(a.groupSize(0)==2 && a.groupSize(1)==2);
[1,0] @=> int leaf[];
check(a.getNodeTransform(leaf,m));
check(m[0]==2 && m[4]==2 && m[5]==3);
check(a.save("repeated.svg"));
VectorImage b;
check(b.loadEditable("repeated.svg"));
check(b.shapes()==a.shapes());
check(b.getNodeTransform(leaf,m));
check(m[0]==2 && m[4]==2);
""",30,p)


def vector_gradient_editing():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[0.0,0.0,1.0,0.0] @=> float linear[];
[0.0,1.0,1.0,0.0] @=> float diagonal[];
[0.5,0.5,0.5] @=> float radial[];
[0.0,16711680.0,1.0,0.5,65280.0,1.0,1.0,255.0,1.0] @=> float stops[];
float g[4];
float r[3];
float s[9];
check(a.gradientKind(0,0)==-1);
check(a.create(32,32));
check(a.addRect(0,0,32,32,255,1));
check(a.gradientStopCount(0,0)==-1);
check(a.setGradient(0,0,0,linear,stops));
check(a.gradientKind(0,0)==0);
check(a.gradientStopCount(0,0)==3);
check(a.getGradientData(0,0,0,g));
check(g[0]==0 && g[2]==1);
check(a.getGradientData(0,0,1,s));
check(s[4]==65280 && s[3]==0.5);
check(!a.getGradientData(0,0,0,r));
check(!a.getGradientData(0,0,2,g));
check(a.duplicateShape(0)==1);
check(a.gradientCount()==1);
check(a.setGradientStop(1,0,1,0.75,16777215,0.5));
check(a.gradientCount()==2);
check(a.getGradientData(0,0,1,s));
check(s[3]==0.5 && s[4]==65280);
check(a.getGradientData(1,0,1,s));
check(s[3]==0.75 && s[4]==16777215 && s[5]==0.5);
check(a.setGradientGeometry(1,0,diagonal));
check(a.gradientCount()==2);
check(a.getGradientData(1,0,0,g));
check(g[1]==1);
check(!a.setGradientStop(1,0,0,0.9,255,1));
check(!a.setGradientStop(1,0,3,1,255,1));
check(!a.setGradientStop(1,0,1,0.5,-1,1));
check(!a.setGradientGeometry(1,0,radial));
check(a.setGradient(0,0,1,radial,stops));
check(a.gradientKind(0,0)==1);
check(a.getGradientData(0,0,0,r));
check(r[2]==0.5);
check(a.compactGradients()==1);
check(a.gradientCount()==2);
check(a.save("gradient-data.svg"));
VectorImage b;
check(b.loadEditable("gradient-data.svg"));
check(b.gradientKind(0,0)==1);
check(b.getGradientData(1,0,1,s));
check(s[3]==0.75 && s[5]==0.5);
""",40,p)


def vector_gradient_resources():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[0.0,0.0,1.0,0.0] @=> float linear[];
[0.5,0.5,0.5] @=> float radial[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
float paint[6];
int pixels[4096];
check(a.gradientCount()==-1);
check(a.compactGradients()==-1);
check(a.create(32,32));
check(a.gradientCount()==0);
check(a.addRect(0,0,32,32,255,1));
check(a.setGradient(0,0,0,linear,stops));
check(a.setGradient(0,0,1,radial,stops));
check(a.gradientCount()==2);
check(a.duplicateShape(0)==1);
check(a.groupShapes(0,2)==0);
check(a.compactGradients()==1);
check(a.gradientCount()==1);
check(a.save("gradient-edit.svg"));
VectorImage b;
check(b.loadEditable("gradient-edit.svg"));
check(b.gradientCount()==1);
check(b.shapes()==1);
check(b.groupSize(0)==2);
check(b.exportPixels(32,32,pixels));
check(pixels[(16*32+16)*4]>pixels[(16*32+16)*4+2]);
check(b.ungroupShape(0)==2);
check(b.getShapeStyle(0,paint));
check(paint[0]==-2);
check(b.setShapeFill(0,255,1));
check(b.compactGradients()==0);
check(b.removeShape(1));
check(b.compactGradients()==1);
check(b.gradientCount()==0);
check(b.setGradient(0,0,0,linear,stops));
check(b.gradientCount()==1);
check(b.exportPixels(32,32,pixels));
check(pixels[(16*32+2)*4]>pixels[(16*32+2)*4+2]);
check(!b.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32'><rect x='0' y='0' width='32' height='32' fill='url(#ckg9)'/></svg>"));
check(b.gradientCount()==1);
check(!b.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32'><defs><linearGradient id='ckg0' x1='0' y1='0' x2='1' y2='0'><stop offset='0' stop-color='#ff0000' stop-opacity='1'/></linearGradient></defs></svg>"));
check(b.gradientCount()==1);
check(b.copyFrom(a));
check(b.gradientCount()==1);
check(b.create(32,32));
check(b.gradientCount()==0);
""",39,p)


def vector_gradient_paint():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[0.0,0.0,1.0,0.0] @=> float linear[];
[0.5,0.5,0.5] @=> float radial[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
[1.0,16711680.0,1.0,0.0,255.0,1.0] @=> float invalid[];
float paint[6];
int pixels[4096];
check(!a.setGradient(0,0,0,linear,stops));
check(a.create(32,32));
check(a.addRect(0,0,32,32,16711680,1));
check(a.setGradient(0,0,0,linear,stops));
check(a.getShapeStyle(0,paint));
check(paint[0]==-2);
check(a.exportPixels(32,32,pixels));
check(pixels[(16*32+2)*4]>pixels[(16*32+2)*4+2]);
check(pixels[(16*32+29)*4]<pixels[(16*32+29)*4+2]);
check(!a.setGradient(0,0,0,linear,invalid));
check(!a.setGradient(0,2,0,linear,stops));
check(!a.setGradient(0,0,2,linear,stops));
check(!a.setGradient(0,0,0,radial,stops));
check(a.setShapeOpacity(0,0.5));
check(a.getShapeStyle(0,paint));
check(paint[0]==-2 && paint[5]==0.5);
check(a.setShapeOpacity(0,1));
check(a.setGradient(0,0,1,radial,stops));
check(a.exportPixels(32,32,pixels));
check(pixels[(16*32+16)*4]>pixels[(16*32+16)*4+2]);
check(pixels[0]<pixels[2]);
check(a.duplicateShape(0)==1);
check(a.getShapeStyle(1,paint));
check(paint[0]==-2);
check(a.setShapeFill(1,255,1));
check(a.getShapeStyle(1,paint));
check(paint[0]==255);
check(a.removeShape(1));
VectorImage b;
check(b.copyFrom(a));
check(b.exportPixels(32,32,pixels));
check(pixels[(16*32+16)*4]>pixels[(16*32+16)*4+2]);
check(a.save("gradients.svg"));
check(b.load("gradients.svg"));
check(b.exportPixels(32,32,pixels));
check(pixels[0]<pixels[2]);
check(a.create(32,32));
check(a.addRect(0,0,32,32,255,1));
check(a.getShapeStyle(0,paint));
check(paint[0]==255);
""",39,p)


def vector_advanced_paint():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
float v[4];
float bad[3];
check(!a.getAdvancedPaint(0,v));
check(a.create(32,32));
check(a.addPath("M 2 2 L 30 2 L 30 30 L 2 30 Z M 8 8 L 24 8 L 24 24 L 8 24 Z",16711680,1));
check(a.getAdvancedPaint(0,v));
check(v[0]==0 && v[1]==0 && v[2]==0 && v[3]==4);
int pixels[4096];
check(a.exportPixels(32,32,pixels));
check(pixels[(16*32+16)*4+3]==255);
check(a.setAdvancedPaint(0,1,1,2,7));
check(a.getAdvancedPaint(0,v));
check(v[0]==1 && v[1]==1 && v[2]==2 && v[3]==7);
check(a.exportPixels(32,32,pixels));
check(pixels[(16*32+16)*4+3]==0);
check(!a.setAdvancedPaint(0,2,1,2,7));
check(!a.setAdvancedPaint(0,1,3,2,7));
check(!a.setAdvancedPaint(0,1,1,3,7));
check(!a.setAdvancedPaint(0,1,1,2,0.5));
check(!a.getAdvancedPaint(0,bad));
check(a.getAdvancedPaint(0,v));
check(v[0]==1 && v[3]==7);
check(a.addRect(2,2,4,4,255,1));
check(a.setAdvancedPaint(1,0,2,1,5));
check(a.setShapeStroke(1,16711680,1,2));
check(a.primitiveToPath(1));
check(a.getAdvancedPaint(1,v));
check(v[0]==0 && v[1]==2 && v[2]==1 && v[3]==5);
check(a.save("paint.svg"));
VectorImage b;
check(b.loadEditable("paint.svg"));
check(b.getAdvancedPaint(0,v));
check(v[0]==1 && v[1]==1 && v[2]==2 && v[3]==7);
check(b.getAdvancedPaint(1,v));
check(v[1]==2 && v[2]==1 && v[3]==5);
check(b.groupShapes(0,2)==0);
check(!b.setAdvancedPaint(0,0,0,0,4));
check(!b.getAdvancedPaint(0,v));
""",34,p)


def vector_parametric_primitives():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
float e[4];
float r[6];
float v[6];
float paint[6];
check(a.create(64,64));
check(a.addEllipse(20,20,8,5,255,1));
check(a.primitiveKind(0)==0);
check(a.getPrimitive(0,e));
check(e[2]==8 && e[3]==5);
12.0=>e[2];
check(a.setPrimitive(0,e));
check(a.getPrimitive(0,e) && e[2]==12);
check(a.setShapeFill(0,65280,0.5));
check(a.translateShape(0,2,3));
check(a.addRoundedRect(0,0,20,12,2,3,255,1));
check(a.primitiveKind(1)==1);
check(a.getPrimitive(1,r) && r[4]==2);
4.0=>r[4];
check(a.setPrimitive(1,r));
check(a.addRadialPolygon(32,32,10,5,5,0,255,1));
check(a.primitiveKind(2)==2);
check(a.getPrimitive(2,v) && v[4]==5);
6.0=>v[4];
check(a.setPrimitive(2,v));
check(a.shapeGeometrySize(2)==24);
2.0=>v[4];
check(!a.setPrimitive(2,v));
check(a.getPrimitive(2,v) && v[4]==6);
check(a.save("parametric.svg"));
check(b.loadEditable("parametric.svg"));
check(b.getPrimitive(0,e) && e[2]==12);
check(b.getPrimitive(1,r) && r[4]==4);
check(b.getPrimitive(2,v) && v[4]==6);
check(b.getShapeStyle(0,paint) && paint[0]==65280);
check(b.primitiveToPath(0));
check(b.primitiveKind(0)==-1);
check(b.primitiveToPath(2));
check(b.primitiveKind(2)==-1);
check(b.setPath(1,"M 0 0 L 4 0 L 4 4 Z"));
check(b.primitiveKind(1)==-1);
check(a.primitiveKind(0)==0);
""",33,p)


def vector_primitive_paths():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
check(!a.addEllipse(8,8,4,2,255,1));
check(a.create(32,32));
check(a.addEllipse(8,8,4,2,255,1));
check(a.shapeType(0)=="path");
check(a.pathSegments(0,0)==4);
check(!a.addEllipse(8,8,0,2,255,1));
check(a.addRoundedRect(0,0,8,6,2,1,255,1));
check(a.pathSegments(1,0)==8);
check(!a.addRoundedRect(0,0,8,6,5,1,255,1));
check(!a.addRoundedRect(0,0,8,6,0,1,255,1));
check(a.addRoundedRect(0,0,8,6,0,0,255,1));
check(a.pathSegments(2,0)==4);
check(a.addRadialPolygon(12,12,5,5,6,0,255,1));
check(a.shapeType(3)=="polygon");
check(a.shapeGeometrySize(3)==12);
check(a.addRadialPolygon(12,12,5,2,5,0,255,1));
check(a.shapeGeometrySize(4)==20);
check(!a.addRadialPolygon(12,12,5,6,5,0,255,1));
check(!a.addRadialPolygon(12,12,5,2,2,0,255,1));
check(a.primitiveToPath(3));
check(a.pathSegments(3,0)==5);
check(a.primitiveToPath(4));
check(a.pathSegments(4,0)==9);
check(a.addRect(1,2,3,4,16711680,1));
check(a.translateShape(5,2,3));
check(a.primitiveToPath(5));
check(a.getPath(5)=="M 1 2 L 4 2 L 4 6 L 1 6 Z");
float m[6];
check(a.getShapeTransform(5,m));
check(m[4]==2 && m[5]==3);
check(a.addCircle(5,5,2,255,1));
check(a.primitiveToPath(6));
check(a.pathSegments(6,0)==4);
check(a.addLine(1,2,3,4,2,255,1));
check(a.primitiveToPath(7));
check(a.getPath(7)=="M 1 2 L 3 4");
float paint[6];
check(a.getShapeStyle(7,paint));
check(paint[0]==-1 && paint[2]==255 && paint[4]==2);
check(a.primitiveToPath(7));
check(!a.primitiveToPath(99));
check(a.save("primitives.svg"));
VectorImage b;
check(b.loadEditable("primitives.svg"));
check(b.shapes()==8);
check(b.getPath(5)==a.getPath(5));
""",43,p)


def vector_bezier_tangents():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
check(!a.setPathTangent(0,0,0,1,2,2));
check(a.create(32,32));
check(a.addPath("M 0 0 C 2 0 6 0 8 0 C 8 4 14 4 16 0",16711680,1));
check(a.applyPathNodeMode(0,0,1,0));
check(a.getPath(0)=="M 0 0 C 2 0 6 0 8 0 C 8 4 14 4 16 0");
check(a.applyPathNodeMode(0,0,1,1));
check(a.getPath(0)=="M 0 0 C 2 0 6 0 8 0 C 12 0 14 4 16 0");
check(a.applyPathNodeMode(0,0,1,2));
check(a.getPath(0)=="M 0 0 C 2 0 6 0 8 0 C 10 0 14 4 16 0");
check(a.setPathTangent(0,0,1,0,6,2));
check(a.getPath(0)=="M 0 0 C 2 0 6 2 8 0 C 10 0 14 4 16 0");
check(a.applyPathNodeMode(0,0,1,2));
check(a.getPath(0)=="M 0 0 C 2 0 6 2 8 0 C 10 -2 14 4 16 0");
check(a.removePathTangent(0,0,1,0));
check(a.getPath(0)=="M 0 0 C 2 0 8 0 8 0 C 10 -2 14 4 16 0");
check(!a.applyPathNodeMode(0,0,1,2));
check(!a.applyPathNodeMode(0,0,1,3));
check(!a.applyPathNodeMode(0,0,0,1));
check(!a.setPathTangent(0,0,0,0,1,1));
check(!a.setPathTangent(0,0,2,1,1,1));
check(!a.setPathTangent(0,0,1,2,1,1));
check(!a.removePathTangent(0,0,3,0));
check(a.removePathTangent(0,0,1,1));
check(a.getPath(0)=="M 0 0 C 2 0 8 0 8 0 C 8 0 14 4 16 0");
check(a.addPath("M 0 0 L 9 0 Q 12 6 15 0",255,1));
check(a.setPathTangent(1,0,0,1,3,2));
check(a.getPath(1)=="M 0 0 C 3 2 6 0 9 0 Q 12 6 15 0");
check(a.setPathTangent(1,0,1,1,11,4));
check(a.getPath(1)=="M 0 0 C 3 2 6 0 9 0 C 11 4 13 4 15 0");
check(a.save("tangents.svg"));
VectorImage b;
check(b.loadEditable("tangents.svg"));
check(b.getPath(0)==a.getPath(0));
check(b.getPath(1)==a.getPath(1));
""",33,p)


def vector_persistent_node_modes():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
check(a.create(32,32));
check(a.addPath("M 0 0 C 2 0 6 0 8 0 C 8 4 14 4 16 0",255,1));
check(a.pathNodeMode(0,0,1)==0);
check(a.setPathNodeMode(0,0,1,2));
check(a.pathNodeMode(0,0,1)==2);
check(a.setPathTangent(0,0,1,0,6,2));
check(a.getPath(0)=="M 0 0 C 2 0 6 2 8 0 C 10 -2 14 4 16 0");
check(a.movePathNode(0,0,1,9,1));
check(a.getPath(0)=="M 0 0 C 2 0 7 3 9 1 C 11 -1 14 4 16 0");
check(a.save("node-modes.svg"));
check(b.loadEditable("node-modes.svg"));
check(b.pathNodeMode(0,0,1)==2);
check(b.setPathTangent(0,0,1,1,12,2));
check(b.getPath(0)=="M 0 0 C 2 0 6 0 9 1 C 12 2 14 4 16 0");
check(b.setPathNodeMode(0,0,1,0));
check(b.pathNodeMode(0,0,1)==0);
check(a.pathNodeMode(0,0,1)==2);
check(!a.setPathNodeMode(0,0,0,2));
check(a.splitPathSegment(0,0,0,0.5));
check(a.pathNodeMode(0,0,1)==0);
check(a.addPath("M 0 0 L 8 0 L 8 8 L 0 0 Z",255,1));
check(a.movePathNode(1,0,0,1,2));
check(a.getPath(1)=="M 1 2 L 8 0 L 8 8 L 1 2 Z");
check(a.setPathNodeMode(1,0,0,2));
check(a.pathNodeMode(1,0,3)==2);
check(a.removePathTangent(1,0,0,0));
check(a.pathNodeMode(1,0,0)==2);
check(!a.setPathNodeMode(1,0,0,3));
check(a.pathNodeMode(1,0,0)==2);
""",29,p)


def vector_closed_path_nodes():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
check(a.create(32,32));
check(a.addPath("M 0 0 L 8 0 L 8 8 Z",255,1));
check(a.splitPathSegment(0,0,2,0.5));
check(a.getPath(0)=="M 0 0 L 8 0 L 8 8 L 4 4 Z");
check(a.pathSegments(0,0)==3);
check(a.removePathNode(0,0,0));
check(a.getPath(0)=="M 8 0 L 8 8 L 4 4 Z");
check(a.addPath("M 0 0 L 8 0 L 8 8",255,1));
check(a.removePathNode(1,0,0));
check(a.getPath(1)=="M 8 0 L 8 8");
check(!a.removePathNode(1,0,0));
check(!a.splitPathSegment(1,0,1,0.5));
check(!a.setPathTangent(1,0,0,0,1,1));
check(a.addPath("M 0 0 L 9 0 L 9 9 Z",255,1));
check(a.setPathTangent(2,0,0,0,1,2));
check(a.getPath(2)=="M 0 0 L 9 0 L 9 9 C 6 6 1 2 0 0 Z");
check(a.setPathTangent(2,0,3,1,2,3));
check(a.getPath(2)=="M 0 0 C 2 3 6 0 9 0 L 9 9 C 6 6 1 2 0 0 Z");
check(a.applyPathNodeMode(2,0,0,2));
check(a.getPath(2)=="M 0 0 C -1 -2 6 0 9 0 L 9 9 C 6 6 1 2 0 0 Z");
check(a.removePathTangent(2,0,0,0));
check(a.getPath(2)=="M 0 0 C -1 -2 6 0 9 0 L 9 9 C 6 6 0 0 0 0 Z");
check(!a.splitPathSegment(2,0,3,0.5));
check(a.save("closed-nodes.svg"));
check(b.loadEditable("closed-nodes.svg"));
check(b.getPath(2)==a.getPath(2));
check(a.addPath("M 0 0 L 9 0 L 9 9 Z",255,1));
check(a.applyPathNodeMode(3,0,0,2));
check(a.pathSegments(3,0)==3);
""",29,p)


def vector_path_segments():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
check(a.pathSubpaths(0)==-1);
check(a.create(32,32));
check(a.addPath("M 0 0 L 8 0 Q 12 4 16 0 C 20 0 24 4 28 0 Z M 1 1 L 2 2",16711680,1));
check(a.pathSubpaths(0)==2);
check(a.pathSegments(0,0)==3);
check(a.pathSegments(0,1)==1);
check(a.pathSegments(0,2)==-1);
check(a.splitPathSegment(0,0,0,0.5));
check(a.pathSegments(0,0)==4);
check(a.getPath(0)=="M 0 0 L 4 0 L 8 0 Q 12 4 16 0 C 20 0 24 4 28 0 Z M 1 1 L 2 2");
check(a.splitPathSegment(0,0,2,0.5));
check(a.getPath(0)=="M 0 0 L 4 0 L 8 0 Q 10 2 12 2 Q 14 2 16 0 C 20 0 24 4 28 0 Z M 1 1 L 2 2");
check(a.splitPathSegment(0,0,4,0.5));
check(a.getPath(0)=="M 0 0 L 4 0 L 8 0 Q 10 2 12 2 Q 14 2 16 0 C 18 0 20 1 22 1.5 C 24 2 26 2 28 0 Z M 1 1 L 2 2");
check(a.pathSegments(0,0)==6);
check(!a.splitPathSegment(0,0,0,0));
check(!a.splitPathSegment(0,0,0,1));
check(!a.splitPathSegment(0,0,8,0.5));
check(a.movePathNode(0,1,0,3,3));
check(a.movePathNode(0,1,1,5,6));
check(!a.movePathNode(0,1,2,1,1));
check(!a.movePathNode(0,1,0,1000001,0));
check(!a.removePathNode(0,1,1));
check(!a.removePathNode(0,0,-1));
check(a.removePathNode(0,0,1));
check(a.pathSegments(0,0)==5);
check(a.getPath(0)=="M 0 0 L 8 0 Q 10 2 12 2 Q 14 2 16 0 C 18 0 20 1 22 1.5 C 24 2 26 2 28 0 Z M 3 3 L 5 6");
check(a.save("segments.svg"));
VectorImage b;
check(b.loadEditable("segments.svg"));
check(b.getPath(0)==a.getPath(0));
check(b.reversePath(0));
check(b.pathSubpaths(0)==2);
check(b.pathSegments(0,0)==5);
""",33,p)


def vector_local_hierarchy_transforms():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
[0] @=> int root[];
[0,0] @=> int child[];
[0,1] @=> int secondNode[];
[2.0,0.0,0.0,3.0,4.0,5.0] @=> float groupMatrix[];
[1.0,0.0,0.0,1.0,2.0,3.0] @=> float leafMatrix[];
[0.0,0.0,0.0,0.0,0.0,0.0] @=> float singular[];
float m[6];
check(a.create(32,32));
check(a.addRect(0,0,4,4,255,1));
check(a.addCircle(8,8,2,65280,1));
check(a.groupShapes(0,2)==0);
check(a.getNodeLocalTransform(root,m));
check(m[0]==1 && m[3]==1 && m[4]==0);
check(a.setNodeLocalTransform(root,groupMatrix));
check(a.setNodeLocalTransform(child,leafMatrix));
check(a.getNodeLocalTransform(child,m));
check(m[0]==1 && m[4]==2 && m[5]==3);
check(a.getNodeWorldTransform(child,m));
check(m[0]==2 && m[3]==3 && m[4]==8 && m[5]==14);
check(a.getNodeWorldTransform(secondNode,m));
check(m[0]==2 && m[3]==3 && m[4]==4 && m[5]==5);
check(!a.setNodeLocalTransform(root,singular));
check(a.changeLayer(root,1));
check(a.changeLayer(root,4));
check(!a.setNodeLocalTransform(child,groupMatrix));
check(!a.setNodeLocalTransform(root,leafMatrix));
check(a.changeLayer(root,5));
check(a.changeLayer(root,0));
check(a.getNodeLocalTransform(root,m) && m[0]==2);
check(a.save("local-transform.svg"));
check(b.loadEditable("local-transform.svg"));
check(b.getNodeWorldTransform(child,m) && m[4]==8 && m[5]==14);
int before[4096];
int after[4096];
check(b.exportPixels(32,32,before));
check(b.ungroupShape(0)==2);
check(b.getShapeTransform(0,m) && m[4]==8 && m[5]==14);
check(b.exportPixels(32,32,after));
1 => int equal;
for(0=>int i;i<4096;i++) if(before[i]!=after[i]) 0=>equal;
check(equal);
check(a.resizeContent(64,64));
check(a.getNodeWorldTransform(child,m));
check(m[0]==4 && m[3]==6 && m[4]==16 && m[5]==28);
check(a.getNodeLocalTransform(child,m) && m[4]==2);
""",34,p)


def vector_hierarchy_transform():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[0] @=> int root[];
[0,0] @=> int group[];
[0,0,0] @=> int leaf[];
[0,0,1] @=> int circle[];
[0,1] @=> int other[];
[9] @=> int bad[];
[1.0,0.0,0.0,1.0,2.0,3.0] @=> float translate[];
[2.0,0.0,0.0,3.0,0.0,0.0] @=> float scale[];
[0.0,0.0,0.0,0.0,0.0,0.0] @=> float singular[];
float m[6];
float wrong[5];
check(!a.transformNode(root,translate));
check(a.create(16,16));
check(a.addRect(0,0,2,2,16711680,1));
check(a.addCircle(6,6,2,65280,1));
check(a.addRect(10,10,2,2,255,1));
check(a.groupShapes(0,2)==0);
check(a.groupShapes(0,2)==0);
check(a.getNodeTransform(leaf,m));
check(m[0]==1 && m[3]==1 && m[4]==0);
check(a.transformNode(group,translate));
check(a.getNodeTransform(leaf,m));
check(m[4]==2 && m[5]==3);
check(a.getNodeTransform(circle,m));
check(m[4]==2 && m[5]==3);
check(a.getNodeTransform(other,m));
check(m[4]==0 && m[5]==0);
check(a.transformNode(root,scale));
check(a.getNodeTransform(leaf,m));
check(m[0]==2 && m[3]==3 && m[4]==4 && m[5]==9);
check(a.getNodeTransform(other,m));
check(m[0]==2 && m[3]==3 && m[4]==0);
check(!a.transformNode(root,singular));
check(!a.transformNode(bad,scale));
check(!a.transformNode(root,wrong));
check(!a.getNodeTransform(root,m));
check(a.getNodeTransform(leaf,m));
check(m[4]==4 && m[5]==9);
check(a.resizeContent(32,16));
check(a.width()==32 && a.height()==16);
check(a.getNodeTransform(leaf,m));
check(m[0]==4 && m[3]==3 && m[4]==8 && m[5]==9);
check(a.nodeChildren(root)==2);
check(a.save("transformed.svg"));
VectorImage b;
check(b.loadEditable("transformed.svg"));
check(b.getNodeTransform(leaf,m));
check(m[0]==4 && m[4]==8);
check(b.ungroupShape(0)==2);
check(b.ungroupShape(0)==2);
check(b.getShapeTransform(0,m));
check(m[0]==4 && m[4]==8);
""",40,p)


def vector_node_transfer():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
int root[0];
[0] @=> int zero[];
[1] @=> int one[];
[2] @=> int two[];
[0,0] @=> int child0[];
[0,1] @=> int child1[];
[0,2] @=> int child2[];
[1,0] @=> int other0[];
[1,1] @=> int other1[];
[9] @=> int invalid[];
check(!a.transferNode(zero,root,0,0));
check(a.create(16,16));
check(a.addRect(0,0,2,2,16711680,1));
check(a.addCircle(6,6,2,65280,1));
check(a.addRect(10,10,2,2,255,1));
check(a.addCircle(12,12,1,255,1));
check(a.groupShapes(0,2)==0);
check(a.groupShapes(1,2)==1);
check(a.nodeChildren(zero)==2);
check(a.nodeChildren(one)==2);
check(!a.transferNode(zero,child0,0,0));
check(!a.transferNode(zero,zero,0,1));
check(!a.transferNode(child0,other0,0,0));
check(!a.transferNode(invalid,root,0,0));
check(!a.transferNode(child0,one,3,0));
check(!a.transferNode(child0,one,0,2));
check(a.transferNode(child0,one,1,0));
check(a.nodeChildren(zero)==1);
check(a.nodeChildren(one)==3);
check(a.nodeType(other1)=="rect");
check(!a.transferNode(child0,one,0,0));
check(a.transferNode(child0,one,0,1));
check(a.nodeChildren(zero)==1);
check(a.nodeChildren(one)==4);
check(a.nodeType(other0)=="circle");
check(a.transferNode(other0,root,0,0));
check(a.shapes()==3);
check(a.nodeType(zero)=="circle");
check(a.nodeChildren(two)==3);
check(a.transferNode(zero,two,3,0));
check(a.shapes()==2);
check(a.nodeChildren(one)==4);
check(a.transferNode(one,root,0,0));
check(a.nodeChildren(zero)==4);
check(a.transferNode(child0,zero,4,0));
check(a.nodeChildren(zero)==4);
check(a.transferNode(child2,root,2,1));
check(a.shapes()==3);
check(a.save("transfer.svg"));
VectorImage b;
check(b.loadEditable("transfer.svg"));
check(b.shapes()==3 && b.nodeChildren(zero)==4);
""",41,p)


def vector_object_hierarchy():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
[0] @=> int root[];
[0,0] @=> int first[];
[0,1] @=> int secondNode[];
[0,0,1] @=> int nested[];
[0,0,0] @=> int deepest[];
[0,5] @=> int missing[];
[-1] @=> int negative[];
int empty[0];
check(a.nodeType(root)=="");
check(a.nodeChildren(root)==-1);
check(!a.editNode(root,0,0));
check(a.create(16,16));
check(a.addRect(0,0,2,2,16711680,1));
check(a.addCircle(6,6,2,65280,1));
check(a.addRect(10,10,2,2,255,1));
check(a.groupShapes(0,2)==0);
check(a.groupShapes(0,2)==0);
check(a.nodeType(root)=="g");
check(a.nodeChildren(root)==2);
check(a.nodeType(first)=="g");
check(a.nodeChildren(first)==2);
check(a.nodeType(nested)=="circle");
check(a.nodeChildren(nested)==0);
check(a.nodeType(deepest)=="rect");
check(a.nodeType(missing)=="");
check(a.nodeChildren(negative)==-1);
check(a.nodeType(empty)=="");
check(a.editNode(nested,1,0));
check(a.nodeChildren(first)==3);
check(a.editNode(nested,2,0));
check(a.nodeType(deepest)=="circle");
check(!a.editNode(nested,2,9));
check(!a.editNode(missing,0,0));
check(!a.editNode(first,3,0));
check(a.nodeChildren(first)==3);
check(a.editNode(nested,0,0));
check(a.nodeChildren(first)==2);
check(a.editNode(nested,0,0));
check(a.nodeChildren(first)==1);
check(!a.editNode(deepest,0,0));
check(a.nodeChildren(first)==1);
check(a.nodeType(secondNode)=="rect");
check(a.save("tree.svg"));
VectorImage b;
check(b.loadEditable("tree.svg"));
check(b.nodeType(deepest)=="circle");
check(b.nodeChildren(root)==2);
check(b.editNode(first,0,0));
check(b.nodeChildren(root)==1 && a.nodeChildren(root)==2);
""",40,p)


def vector_document_persistence():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
check(a.create(16,16));
check(a.addRect(0,0,4,4,16711680,1));
check(a.setMetadata("A & B","C < D"));
check(a.setTiming(29.97,2.5));
check(a.save("document-meta.svg"));
check(!a.save("document-meta.svg"));
check(b.loadEditable("document-meta.svg"));
check(b.title()=="A & B" && b.description()=="C < D");
check(Math.fabs(b.fps()-29.97)<0.0001 && b.durationSeconds()==2.5);
check(b.width()==16 && b.height()==16 && b.shapes()==1);
check(b.resizeCanvas(32,16));
check(b.save("document-meta-resized.svg"));
check(a.loadEditable("document-meta-resized.svg"));
check(a.width()==32 && a.title()=="A & B" && a.durationSeconds()==2.5);
check(!a.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' width='8' height='8' viewBox='0 0 8 8' data-ck-title='zz'></svg>"));
check(a.title()=="A & B" && a.width()==32);
check(!a.setEditableSvg("<svg xmlns='http://www.w3.org/2000/svg' width='8' height='8' viewBox='0 0 8 8' data-ck-timing='0 1'></svg>"));
check(a.durationSeconds()==2.5);
check(a.setMetadata("",""));
check(a.setTiming(24,0));
check(a.save("document-default.svg"));
check(b.loadEditable("document-default.svg"));
check(b.title()=="" && b.description()=="" && b.fps()==24 && b.durationSeconds()==0);
""",23,p)


def vector_document_properties():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
check(a.fps()==-1 && a.durationSeconds()==-1);
check(!a.setTiming(24,1));
check(!a.setMetadata("x","y"));
check(a.title()=="" && a.description()=="");
check(a.create(16,16));
check(a.fps()==24 && a.durationSeconds()==0);
check(a.setTiming(30,2.5));
check(a.fps()==30 && a.durationSeconds()==2.5);
check(!a.setTiming(0,2));
check(!a.setTiming(30,-1));
check(!a.setTiming(1001,2));
check(!a.setTiming(30,86401));
check(a.fps()==30 && a.durationSeconds()==2.5);
check(a.setMetadata("scene","A & B"));
check(a.title()=="scene" && a.description()=="A & B");
check(a.addRect(0,0,4,4,16711680,1));
check(a.resizeCanvas(32,16));
check(a.title()=="scene" && a.fps()==30);
check(a.resizeContent(64,32));
check(a.description()=="A & B" && a.durationSeconds()==2.5);
check(b.copyFrom(a));
check(b.title()=="scene" && b.fps()==30);
check(b.setMetadata("copy",""));
check(b.setTiming(60,1));
check(a.title()=="scene" && a.fps()==30);
check(b.create(8,8));
check(b.title()=="" && b.fps()==24 && b.durationSeconds()==0);
check(!a.setSvg("invalid"));
check(a.title()=="scene" && a.fps()==30);
check(a.setSvg("<svg xmlns='http://www.w3.org/2000/svg' width='8' height='8'/>"));
check(a.title()=="" && a.fps()==24 && a.durationSeconds()==0);
check(a.setMetadata("opaque","test"));
check(a.setTiming(25,1));
check(b.copyFrom(a));
check(b.title()=="opaque" && b.fps()==25);
b.clear();
check(b.title()=="" && b.fps()==-1);
""",36,p)


def vector_document_foundation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage a;
VectorImage b;
check(a.width()==-1 && a.height()==-1);
check(!a.resizeCanvas(16,16));
check(!a.resizeContent(16,16));
check(!b.copyFrom(a));
check(a.create(16,8));
check(a.width()==16 && a.height()==8);
check(a.addRect(0,0,4,4,16711680,1));
check(a.resizeCanvas(32,16));
check(a.width()==32 && a.height()==16);
float g[4];
check(a.getShapeGeometry(0,g));
check(g[2]==4 && g[3]==4);
check(!a.resizeCanvas(0,16));
check(a.width()==32 && a.shapes()==1);
check(a.resizeContent(64,16));
float m[6];
check(a.getShapeTransform(0,m));
check(m[0]==2 && m[3]==1);
check(a.width()==64 && a.height()==16);
check(!a.resizeContent(4097,16));
check(a.width()==64);
a.x(3);
check(b.copyFrom(a));
check(b.width()==64 && b.shapes()==1 && b.x()==3);
check(b.removeShape(0));
check(a.shapes()==1 && b.shapes()==0);
check(a.copyFrom(a));
check(a.addCircle(8,8,2,65280,1));
check(a.groupShapes(0,2)==0);
check(a.resizeContent(32,16));
check(a.width()==32 && a.groupSize(0)==2);
check(b.copyFrom(a));
check(b.groupSize(0)==2);
check(b.resizeCanvas(32,16));
check(a.width()==32 && b.width()==32);
check(b.setSvg("<svg xmlns='http://www.w3.org/2000/svg' width='4' height='4'/>"));
check(b.width()==-1 && b.shapes()==-1);
check(a.copyFrom(b));
check(a.loaded() && a.shapes()==-1);
check(!a.resizeCanvas(16,16));
""",37,p)


def vector_shape_edit():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage image;
check(image.shapeType(0)=="");
check(image.shapeGeometrySize(0)==-1);
check(image.create(16,16));
check(image.addRect(0,0,4,4,16711680,1));
check(image.addCircle(10,10,2,65280,1));
check(image.addLine(0,12,5,12,2,255,1));
[1.0,8.0,4.0,8.0,4.0,10.0] @=> float points[];
check(image.addPolygon(points,16777215,1));
check(image.shapes()==4);
check(image.shapeType(0)=="rect");
check(image.shapeType(1)=="circle");
check(image.shapeType(2)=="line");
check(image.shapeType(3)=="polygon");
check(image.shapeGeometrySize(0)==4);
check(image.shapeGeometrySize(1)==3);
check(image.shapeGeometrySize(2)==5);
check(image.shapeGeometrySize(3)==6);
float rect[4];
float circle[3];
float lineValues[5];
float polygon[6];
check(image.getShapeGeometry(0,rect));
check(rect[0]==0 && rect[1]==0 && rect[2]==4 && rect[3]==4);
check(image.getShapeGeometry(1,circle));
check(circle[0]==10 && circle[1]==10 && circle[2]==2);
check(image.getShapeGeometry(2,lineValues));
check(lineValues[0]==0 && lineValues[1]==12 && lineValues[2]==5 && lineValues[3]==12 && lineValues[4]==2);
check(image.getShapeGeometry(3,polygon));
check(polygon[0]==1 && polygon[5]==10);
check(!image.getShapeGeometry(0,circle));
check(circle[0]==10);
check(!image.setShapeGeometry(0,circle));
-1.0=>rect[2];
check(!image.setShapeGeometry(0,rect));
check(image.getShapeGeometry(0,rect));
check(rect[2]==4);
int pixels[1024];
check(image.exportPixels(16,16,pixels));
check(pixels[0]==255 && pixels[3]==255);
5.0=>rect[0];
check(image.setShapeGeometry(0,rect));
check(image.exportPixels(16,16,pixels));
check(pixels[3]==0);
check(pixels[20]==255 && pixels[23]==255);
3.0=>circle[2];
check(image.setShapeGeometry(1,circle));
check(image.getShapeGeometry(1,circle));
check(circle[2]==3);
3.0=>lineValues[4];
check(image.setShapeGeometry(2,lineValues));
check(image.getShapeGeometry(2,lineValues));
check(lineValues[4]==3);
[1.0,8.0,4.0,8.0,4.0,10.0,1.0,10.0] @=> float quad[];
check(image.setShapeGeometry(3,quad));
check(image.shapeGeometrySize(3)==8);
check(image.removeShape(0));
check(image.shapeType(0)=="circle");
check(image.shapes()==3);
check(image.save("edited.svg"));
check(image.load("edited.svg"));
check(image.shapes()==-1);
check(image.shapeType(0)=="");
check(!image.setShapeGeometry(0,circle));
check(image.exportPixels(16,16,pixels));
[0.0,1.0] @=> float bounds[];
check(image.importWaveform(16,16,bounds,255,1));
check(image.shapeType(0)=="path");
check(image.shapeGeometrySize(0)==-1);
check(!image.setShapeGeometry(0,rect));
""",57,p)
        import xml.etree.ElementTree as ET
        root = ET.parse(p / "edited.svg").getroot()
        assert [e.tag.split("}")[-1] for e in root] == ["circle", "line", "polygon"]
        assert float(root[0].get("r")) == 3
        assert float(root[1].get("stroke-width")) == 3


def vector_shape_transform():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage image;
float matrix[6];
float geometry[4];
float wrong[5];
check(!image.getShapeTransform(0,matrix));
check(image.create(16,16));
check(image.addRect(0,0,2,2,16711680,1));
check(image.addCircle(12,12,2,65280,1));
check(image.getShapeTransform(0,matrix));
check(matrix[0]==1 && matrix[1]==0 && matrix[2]==0 && matrix[3]==1 && matrix[4]==0 && matrix[5]==0);
check(!image.getShapeTransform(0,wrong));
check(!image.setShapeTransform(0,wrong));
check(!image.translateShape(-1,1,1));
check(image.translateShape(0,4,2));
check(image.getShapeTransform(0,matrix));
check(matrix[4]==4 && matrix[5]==2);
check(image.getShapeGeometry(0,geometry));
check(geometry[0]==0 && geometry[1]==0 && geometry[2]==2 && geometry[3]==2);
int pixels[1024];
check(image.exportPixels(16,16,pixels));
check(pixels[3]==0);
check(pixels[(2*16+4)*4]==255 && pixels[(2*16+4)*4+3]==255);
check(pixels[(12*16+12)*4+1]==255);
check(image.scaleShape(0,2,3,4,2));
check(image.getShapeTransform(0,matrix));
check(matrix[0]==2 && matrix[3]==3 && matrix[4]==4 && matrix[5]==2);
check(image.rotateShape(0,90,4,2));
check(image.getShapeTransform(0,matrix));
check(Math.fabs(matrix[0])<0.000001 && Math.fabs(matrix[1]-2)<0.000001);
check(Math.fabs(matrix[2]+3)<0.000001 && Math.fabs(matrix[3])<0.000001);
check(Math.fabs(matrix[4]-4)<0.000001 && Math.fabs(matrix[5]-2)<0.000001);
check(!image.scaleShape(0,0,1,0,0));
check(!image.translateShape(0,1000001,0));
check(image.getShapeTransform(0,matrix));
check(Math.fabs(matrix[1]-2)<0.000001);
[1.0,0.0,0.0,0.0,0.0,0.0] @=> float singular[];
check(!image.setShapeTransform(0,singular));
check(image.getShapeTransform(0,matrix));
check(Math.fabs(matrix[1]-2)<0.000001);
check(image.resetShapeTransform(0));
check(image.getShapeTransform(0,matrix));
check(matrix[0]==1 && matrix[3]==1 && matrix[4]==0 && matrix[5]==0);
check(image.scaleShape(0,-1,1,4,0));
check(image.getShapeTransform(0,matrix));
check(matrix[0]==-1 && matrix[4]==8);
check(image.resetShapeTransform(0));
[1.0,0.0,0.5,1.0,3.0,4.0] @=> float shear[];
check(image.setShapeTransform(0,shear));
check(image.getShapeTransform(0,matrix));
check(matrix[2]==0.5 && matrix[4]==3 && matrix[5]==4);
3.0=>geometry[2];
check(image.setShapeGeometry(0,geometry));
check(image.getShapeTransform(0,matrix));
check(matrix[2]==0.5 && matrix[4]==3);
check(image.x(2)==2);
check(image.getShapeTransform(0,matrix));
check(matrix[4]==3);
image.reset();
check(image.x()==0);
check(image.getShapeTransform(0,matrix));
check(matrix[4]==3);
check(image.getShapeTransform(1,matrix));
check(matrix[0]==1 && matrix[4]==0);
check(image.save("transformed.svg"));
check(image.load("transformed.svg"));
check(!image.getShapeTransform(0,matrix));
check(image.exportPixels(16,16,pixels));
""",58,p)
        import xml.etree.ElementTree as ET
        root = ET.parse(p / "transformed.svg").getroot()
        assert root[0].get("transform") == "matrix(1 0 0.5 1 3 4)"
        assert float(root[0].get("width")) == 3
        assert root[1].get("transform") is None


def vector_shape_style():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage image;
float paint[6];
float wrong[5];
check(!image.getShapeStyle(0,paint));
check(image.create(16,16));
check(image.addRect(4,4,8,8,16711680,1));
check(image.addLine(1,1,3,1,2,255,0.5));
check(image.getShapeStyle(0,paint));
check(paint[0]==16711680 && paint[1]==1 && paint[2]==-1);
check(paint[3]==1 && paint[4]==1 && paint[5]==1);
check(image.getShapeStyle(1,paint));
check(paint[0]==-1 && paint[2]==255 && paint[3]==0.5 && paint[4]==2);
check(!image.getShapeStyle(0,wrong));
check(!image.setShapeStyle(0,wrong));
check(!image.setShapeFill(1,0,1));
check(image.setShapeFill(0,65280,1));
check(image.setShapeStroke(0,255,1,2));
check(image.getShapeStyle(0,paint));
check(paint[0]==65280 && paint[2]==255 && paint[4]==2);
int pixels[1024];
check(image.exportPixels(16,16,pixels));
check(pixels[(8*16+8)*4+1]==255 && pixels[(8*16+8)*4+3]==255);
check(pixels[(4*16+8)*4+2]==255 && pixels[(4*16+8)*4+3]==255);
check(image.setShapeOpacity(0,0.5));
check(image.exportPixels(16,16,pixels));
check(pixels[(8*16+8)*4+1]==255);
check(pixels[(8*16+8)*4+3]>=127 && pixels[(8*16+8)*4+3]<=128);
check(image.setShapeFill(0,-1,1));
check(image.exportPixels(16,16,pixels));
check(pixels[(8*16+8)*4+3]==0);
check(pixels[(4*16+8)*4+2]==255);
check(image.setShapeStroke(0,-1,1,2));
check(image.exportPixels(16,16,pixels));
check(pixels[(4*16+8)*4+3]==0);
check(!image.setShapeFill(0,16777216,1));
check(!image.setShapeStroke(0,0,1,0));
check(!image.setShapeOpacity(0,1.1));
check(image.getShapeStyle(0,paint));
check(paint[0]==-1 && paint[2]==-1 && paint[5]==0.5);
[16711680.0,0.75,255.0,0.5,2.0,1.0] @=> float newPaint[];
check(image.setShapeStyle(0,newPaint));
check(image.getShapeStyle(0,paint));
check(paint[0]==16711680 && paint[1]==0.75 && paint[2]==255 && paint[3]==0.5 && paint[4]==2 && paint[5]==1);
0.5=>newPaint[0];
check(!image.setShapeStyle(0,newPaint));
check(image.getShapeStyle(0,paint));
check(paint[0]==16711680);
check(image.translateShape(0,1,0));
check(image.setShapeOpacity(0,0.8));
float matrix[6];
check(image.getShapeTransform(0,matrix));
check(matrix[4]==1);
float geometry[4];
check(image.getShapeGeometry(0,geometry));
check(geometry[0]==4 && geometry[2]==8);
check(image.setShapeStroke(1,65280,1,3));
float lineValues[5];
check(image.getShapeGeometry(1,lineValues));
check(lineValues[4]==3);
4.0=>lineValues[4];
check(image.setShapeGeometry(1,lineValues));
check(image.getShapeStyle(1,paint));
check(paint[4]==4 && paint[2]==65280);
check(image.save("styled.svg"));
check(image.load("styled.svg"));
check(!image.getShapeStyle(0,paint));
check(image.exportPixels(16,16,pixels));
""",57,p)
        import xml.etree.ElementTree as ET
        root = ET.parse(p / "styled.svg").getroot()
        assert root[0].get("fill") == "#ff0000"
        assert root[0].get("stroke") == "#0000ff"
        assert float(root[0].get("opacity")) == 0.8
        assert root[0].get("transform") == "matrix(1 0 0 1 1 0)"
        assert root[1].get("fill") == "none"
        assert float(root[1].get("stroke-width")) == 4


def vector_shape_group():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage image;
check(image.duplicateShape(0)==-1);
check(image.groupShapes(0,2)==-1);
check(image.create(16,16));
check(image.addRect(0,0,8,8,16711680,1));
check(image.addRect(0,0,8,8,255,1));
check(image.addCircle(12,12,2,65280,1));
int pixels[1024];
check(image.exportPixels(16,16,pixels));
check(pixels[2]==255 && pixels[0]==0);
check(image.moveShape(0,1));
check(image.exportPixels(16,16,pixels));
check(pixels[0]==255 && pixels[2]==0);
check(image.moveShape(1,1));
check(!image.moveShape(0,3));
check(!image.moveShape(-1,0));
check(image.duplicateShape(1)==2);
check(image.shapes()==4);
check(image.shapeType(2)=="rect");
check(image.translateShape(2,4,0));
float matrix[6];
check(image.getShapeTransform(1,matrix));
check(matrix[4]==0);
check(image.getShapeTransform(2,matrix));
check(matrix[4]==4);
check(image.setShapeFill(2,65280,1));
check(image.groupShapes(0,1)==-1);
check(image.groupShapes(2,3)==-1);
check(image.groupShapes(0,2)==0);
check(image.shapes()==3);
check(image.shapeType(0)=="g");
check(image.groupSize(0)==2);
check(image.groupSize(1)==-1);
check(image.shapeGeometrySize(0)==-1);
check(!image.getShapeTransform(0,matrix));
check(!image.translateShape(0,1,1));
float paint[6];
check(!image.getShapeStyle(0,paint));
check(!image.setShapeFill(0,0,1));
check(image.ungroupShape(1)==-1);
check(image.groupShapes(0,2)==0);
check(image.shapes()==2);
check(image.groupSize(0)==2);
check(image.duplicateShape(0)==1);
check(image.shapes()==3);
check(image.groupSize(1)==2);
check(image.removeShape(1));
check(image.shapes()==2);
check(image.save("grouped.svg"));
check(image.ungroupShape(0)==2);
check(image.shapes()==3);
check(image.shapeType(0)=="g");
check(image.ungroupShape(0)==2);
check(image.shapes()==4);
check(image.shapeType(0)=="rect");
check(image.shapeType(3)=="circle");
check(image.getShapeStyle(2,paint));
check(paint[0]==65280);
check(image.getShapeTransform(2,matrix));
check(matrix[4]==4);
check(image.exportPixels(16,16,pixels));
check(pixels[0]==255 && pixels[2]==0);
check(pixels[4*5+1]==255);
check(image.load("grouped.svg"));
check(image.shapes()==-1);
check(image.ungroupShape(0)==-1);
check(image.exportPixels(16,16,pixels));
check(pixels[0]==255 && pixels[2]==0);
check(pixels[4*5+1]==255);
""",65,p)
        import xml.etree.ElementTree as ET
        root = ET.parse(p / "grouped.svg").getroot()
        assert [e.tag.split("}")[-1] for e in root] == ["g", "circle"]
        assert [e.tag.split("}")[-1] for e in root[0]] == ["g", "rect"]
        assert len(root[0][0]) == 2
        assert root[0][1].get("transform") == "matrix(1 0 0 1 4 0)"
        assert root[0][1].get("fill") == "#00ff00"


def vector_editable_svg():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("vector", """
VectorImage image;
VectorImage restored;
check(image.create(16,16));
check(image.addRect(0,0,4,4,16711680,1));
check(image.addCircle(12,12,2,65280,1));
check(image.translateShape(0,4,2));
check(image.setShapeStroke(0,255,1,2));
check(image.setShapeOpacity(0,0.75));
check(image.groupShapes(0,2)==0);
check(image.duplicateShape(0)==1);
check(image.groupShapes(0,2)==0);
check(image.save("editable.svg"));
check(restored.loadEditable("editable.svg"));
check(restored.shapes()==1);
check(restored.shapeType(0)=="g");
check(restored.groupSize(0)==2);
int beforePixels[1024];
int afterPixels[1024];
check(image.exportPixels(16,16,beforePixels));
check(restored.exportPixels(16,16,afterPixels));
1=>int equalPixels;
for(0=>int k;k<1024;k++) if(beforePixels[k]!=afterPixels[k]) 0=>equalPixels;
check(equalPixels);
check(restored.ungroupShape(0)==2);
check(restored.ungroupShape(0)==2);
check(restored.shapeType(0)=="rect");
float matrix[6];
float paint[6];
float geometry[4];
check(restored.getShapeTransform(0,matrix));
check(matrix[4]==4 && matrix[5]==2);
check(restored.getShapeStyle(0,paint));
check(paint[0]==16711680 && paint[2]==255 && paint[4]==2 && paint[5]==0.75);
check(restored.getShapeGeometry(0,geometry));
check(geometry[2]==4);
6.0=>geometry[2];
check(restored.setShapeGeometry(0,geometry));
check(restored.setShapeFill(0,65280,1));
check(restored.save("edited.svg"));
check(!restored.loadEditable("missing.svg"));
check(restored.shapes()==3);
check(restored.getShapeGeometry(0,geometry));
check(geometry[2]==6);
"<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16' viewBox='0 0 16 16'>" => string prefix;
check(!restored.setEditableSvg(prefix+"<rect x='0' y='0' width='2' height='2' onclick='bad'/></svg>"));
check(!restored.setEditableSvg(prefix+"<image href='external.png'/></svg>"));
check(!restored.setEditableSvg(prefix+"<rect x='0' y='0' width='-2' height='2'/></svg>"));
check(!restored.setEditableSvg(prefix+"<rect x='0' y='0' width='2' height='2' fill='url(#a)'/></svg>"));
check(!restored.setEditableSvg(prefix+"<g opacity='0.5'><circle cx='2' cy='2' r='1'/></g></svg>"));
check(!restored.setEditableSvg(prefix+"<rect x='0' x='1' y='0' width='2' height='2'/></svg>"));
check(!restored.setEditableSvg(prefix+"<rect x='0' y='0' width='2' height='2' transform='matrix(1 0 0 0 0 0)'/></svg>"));
check(restored.shapes()==3);
check(restored.setEditableSvg(prefix+"<rect x='0' y='0' width='2' height='2' fill='#ff0000'/></svg>"));
check(restored.shapes()==1);
check(restored.getShapeGeometry(0,geometry));
check(geometry[2]==2);
check(restored.load("editable.svg"));
check(restored.shapes()==-1);
check(restored.loadEditable("editable.svg"));
check(restored.shapes()==1);
[0.0,1.0] @=> float bounds[];
check(image.importWaveform(16,16,bounds,255,1));
check(image.save("wave.svg"));
check(restored.loadEditable("wave.svg"));
check(restored.shapeType(0)=="path");
check(restored.translateShape(0,1,0));
check(restored.setShapeFill(0,16711680,1));
check(restored.save("wave-edited.svg"));
check(restored.loadEditable("wave-edited.svg"));
check(restored.getShapeTransform(0,matrix));
check(matrix[4]==1);
check(restored.create(16,16));
check(restored.save("empty.svg"));
check(restored.loadEditable("empty.svg"));
check(restored.shapes()==0);
""",63,p)
        import xml.etree.ElementTree as ET
        root = ET.parse(p / "edited.svg").getroot()
        assert float(root[0].get("width")) == 6
        assert root[0].get("fill") == "#00ff00"
        assert root[0].get("transform") == "matrix(1 0 0 1 4 2)"


def midi_capture_events():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("midi", """
MidiCapture capture;
check(capture.count()==0);
check(!capture.append(0,144,60,100));
check(!capture.create(0,120));
check(!capture.create(480,0));
check(capture.create(480,120));
check(capture.append(0,144,60,100));
check(capture.append(0.125,176,64,127));
check(capture.append(0.25,192,5,0));
check(capture.append(0.25,208,70,0));
check(capture.append(0.5,128,60,0));
check(capture.count()==5);
check(capture.tickAt(0)==0);
check(capture.tickAt(1)==120);
check(capture.tickAt(2)==240);
check(capture.tickAt(3)==240);
check(capture.tickAt(4)==480);
check(capture.secondsAt(1)==0.125);
check(capture.secondsAt(4)==0.5);
check(capture.sizeAt(0)==3);
check(capture.sizeAt(2)==2);
check(capture.sizeAt(3)==2);
check(capture.byteAt(0,0)==144);
check(capture.byteAt(0,1)==60);
check(capture.byteAt(0,2)==100);
check(capture.byteAt(2,0)==192);
check(capture.byteAt(2,1)==5);
check(capture.byteAt(2,2)==-1);
check(!capture.append(0.4,144,60,100));
check(!capture.append(0.5,240,0,0));
check(!capture.append(0.5,127,0,0));
check(!capture.append(0.5,144,128,0));
check(!capture.append(0.5,144,60,-1));
check(!capture.append(0.5,192,5,1));
check(!capture.append(1000000000.0,144,60,100));
check(capture.count()==5);
check(capture.tickAt(-1)==-1);
check(capture.secondsAt(5)==-1);
check(capture.sizeAt(5)==-1);
check(capture.byteAt(0,-1)==-1);
check(capture.byteAt(5,0)==-1);
check(!capture.create(32768,120));
check(capture.count()==5);
MidiCapture other;
check(other.create(960,60));
check(other.append(0.5,239,0,127));
check(other.tickAt(0)==480);
check(other.sizeAt(0)==3);
check(other.byteAt(0,0)==239);
check(capture.count()==5);
capture.clear();
check(capture.count()==0);
check(capture.append(0.001,160,60,20));
check(capture.tickAt(0)==1);
check(capture.create(100,60));
check(capture.count()==0);
check(capture.append(0.125,144,64,0));
check(capture.tickAt(0)==13);
check(capture.byteAt(0,2)==0);
check(capture.append(0.125,128,64,12));
check(capture.tickAt(1)==13);
""",58,p)


def midi_capture_save():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("midi", """
MidiCapture capture;
check(!capture.save("unconfigured.mid"));
check(capture.create(480,120));
MidiMsg msg;
144=>msg.data1; 60=>msg.data2; 100=>msg.data3;
check(capture.appendMessage(0,msg.data1,msg.data2,msg.data3));
192=>msg.data1; 7=>msg.data2; 99=>msg.data3;
check(capture.appendMessage(0.25,msg.data1,msg.data2,msg.data3));
check(capture.sizeAt(1)==2);
check(capture.byteAt(1,2)==-1);
check(capture.appendMessage(0.5,128,60,40));
check(capture.appendMessage(0.5,144,60,80));
check(capture.appendMessage(0.75,176,64,127));
check(capture.appendMessage(1,144,60,0));
check(!capture.appendMessage(1,248,0,0));
check(capture.count()==6);
check(capture.save("captured.mid"));
check(!capture.save("captured.mid"));
check(capture.count()==6);
MidiSequence seq;
check(seq.load("captured.mid"));
check(seq.ticksPerQuarter()==480);
check(seq.tracks()==1);
check(seq.events(0)>=7);
check(seq.byteAt(0,0,0)==255);
check(seq.tickAt(0,1)==0);
check(seq.byteAt(0,1,0)==144);
check(seq.byteAt(0,1,1)==60);
check(seq.byteAt(0,1,2)==100);
check(seq.tickAt(0,2)==240);
check(seq.sizeAt(0,2)==2);
check(seq.byteAt(0,2,0)==192);
check(seq.byteAt(0,2,1)==7);
check(seq.tickAt(0,3)==480);
check(seq.tickAt(0,4)==480);
check(seq.byteAt(0,3,0)==128);
check(seq.byteAt(0,3,2)==40);
check(seq.byteAt(0,4,0)==144);
check(seq.byteAt(0,4,2)==80);
check(seq.tickAt(0,5)==720);
check(seq.byteAt(0,5,0)==176);
check(seq.tickAt(0,6)==960);
check(seq.byteAt(0,6,2)==0);
capture.clear();
check(capture.save("empty.mid"));
check(seq.load("empty.mid"));
check(seq.ticksPerQuarter()==480);
check(seq.events(0)>=1);
""",42,p)
        assert not (p / "unconfigured.mid").exists()
        assert (p / "captured.mid").read_bytes().startswith(b"MThd")


def midi_capture_session():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("midi", """
MidiCapture recorder;
check(!recorder.start(0));
check(recorder.create(480,120));
check(recorder.sessionState()==0);
check(recorder.durationAt(0)==-1);
check(!recorder.pause(0));
check(recorder.start(10));
check(recorder.sessionState()==1);
check(!recorder.start(10));
check(!recorder.append(0,144,60,90));
check(!recorder.appendMessage(0,144,60,90));
check(recorder.recordMessage(10,144,60,90));
check(recorder.recordMessage(10.25,176,64,127));
check(recorder.tickAt(1)==240);
check(recorder.durationAt(10.5)==0.5);
check(!recorder.pause(10.125));
check(recorder.pause(10.5));
check(recorder.sessionState()==2);
check(!recorder.recordMessage(11,128,60,0));
check(recorder.durationAt(12)==0.5);
check(!recorder.resume(10.25));
check(recorder.resume(15));
check(recorder.sessionState()==1);
check(recorder.recordMessage(15.25,128,60,0));
check(recorder.secondsAt(2)==0.75);
check(recorder.tickAt(2)==720);
check(!recorder.recordMessage(15.5,248,0,0));
check(recorder.recordMessage(15.375,192,7,99));
check(recorder.sizeAt(3)==2);
check(recorder.secondsAt(3)==0.875);
check(recorder.stop(15.5));
check(recorder.sessionState()==3);
check(recorder.durationAt(20)==1);
check(!recorder.recordMessage(20,144,60,90));
check(!recorder.resume(20));
check(!recorder.stop(20));
check(recorder.count()==4);
check(recorder.save("session.mid"));
MidiSequence seq;
check(seq.load("session.mid"));
check(seq.tickAt(0,3)==720);
check(seq.tickAt(0,4)==840);
check(recorder.start(30));
check(recorder.count()==0);
check(recorder.pause(31));
check(recorder.stop(40));
check(recorder.durationAt(40)==1);
check(recorder.sessionState()==3);
recorder.clear();
check(recorder.sessionState()==0);
check(recorder.count()==0);
check(recorder.append(0,144,64,100));
check(recorder.create(960,60));
check(recorder.count()==0);
check(recorder.sessionState()==0);
check(recorder.start(0));
check(!recorder.stop(1000000000.0));
check(recorder.sessionState()==1);
check(recorder.stop(1));
check(recorder.durationAt(1)==1);
""",57,p)


def text_capture_unicode():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", r"""
TextCapture buffer;
check(buffer.text()=="");
check(buffer.bytes()==0);
check(buffer.characters()==0);
check(buffer.lines()==1);
check(buffer.cursor()==0);
check(!buffer.backspace());
check(!buffer.deleteForward());
check(!buffer.seek(-1));
check(buffer.insert("A"));
check(buffer.insertCodepoint(233));
check(buffer.insertCodepoint(128512));
check(buffer.text()=="Aé😀");
check(buffer.bytes()==7);
check(buffer.characters()==3);
check(buffer.cursor()==7);
check(!buffer.seek(2));
check(!buffer.seek(4));
check(!buffer.seek(8));
check(buffer.cursor()==7);
check(buffer.backspace());
check(buffer.text()=="Aé");
check(buffer.cursor()==3);
check(buffer.seek(1));
check(buffer.deleteForward());
check(buffer.text()=="A");
check(buffer.cursor()==1);
check(buffer.newline());
check(buffer.lines()==2);
check(buffer.insert("second"));
check(buffer.lines()==2);
check(buffer.characters()==8);
check(buffer.seek(0));
check(buffer.insertCodepoint(937));
check(buffer.text()=="ΩA\nsecond");
check(buffer.cursor()==2);
check(buffer.bytes()==10);
check(buffer.seek(4));
check(buffer.backspace());
check(buffer.text()=="ΩAsecond");
check(buffer.lines()==1);
check(!buffer.insertCodepoint(0));
check(!buffer.insertCodepoint(-1));
check(!buffer.insertCodepoint(55296));
check(!buffer.insertCodepoint(1114112));
check(buffer.text()=="ΩAsecond");
check(buffer.cursor()==3);
check(buffer.insert(""));
check(buffer.cursor()==3);
TextCapture other;
check(other.insert("independent"));
check(buffer.text()=="ΩAsecond");
buffer.clear();
check(buffer.text()=="");
check(buffer.cursor()==0);
check(buffer.lines()==1);
check(other.text()=="independent");
check(buffer.insertCodepoint(101));
check(buffer.insertCodepoint(769));
check(buffer.characters()==2);
check(buffer.bytes()==3);
check(buffer.backspace());
check(buffer.text()=="e");
check(buffer.seek(0));
check(buffer.deleteForward());
check(buffer.bytes()==0);
check(!buffer.deleteForward());
""",64,p)


def text_capture_integration():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("text", r"""
TextCapture capture;
TextStyle style;
TextDocument doc;
TextFlow flow;
check(!capture.inputKey(8));
check(!capture.inputKey(27));
check(!capture.inputKey(233));
check(capture.inputKey(65));
check(capture.insertCodepoint(233));
check(capture.inputKey(127));
check(capture.text()=="A");
check(capture.inputKey(13));
check(capture.insert("Ω😀"));
check(capture.inputKey(10));
check(capture.inputKey(9));
check(capture.inputKey(66));
check(capture.text()=="A\nΩ😀\n\tB");
check(capture.lines()==3);
check(capture.seek(2));
check(flow.importCapture(capture,style));
check(flow.sourceText()==capture.text());
check(flow.selectionAnchor()==2);
check(flow.selectionFocus()==2);
check(doc.addParagraph("prefix",style));
check(doc.appendCapture(capture,style));
check(doc.paragraphCount()==4);
check(doc.paragraphText(0)=="prefix");
check(doc.paragraphText(1)=="A");
check(doc.paragraphText(2)=="Ω😀");
check(doc.paragraphText(3)=="\tB");
check(capture.insert("X"));
check(flow.sourceText()=="A\nΩ😀\n\tB");
check(doc.paragraphText(2)=="Ω😀");
check(doc.saveTXT("capture.txt"));
TextDocument loaded;
check(loaded.loadTXT("capture.txt"));
check(loaded.paragraphCount()==4);
check(loaded.paragraphText(2)=="Ω😀");
capture.clear();
check(capture.insert("one\r\ntwo\rthree\n"));
check(doc.appendCapture(capture,style));
check(doc.paragraphCount()==8);
check(doc.paragraphText(4)=="one");
check(doc.paragraphText(5)=="two");
check(doc.paragraphText(6)=="three");
check(doc.paragraphText(7)=="");
capture.clear();
check(flow.importCapture(capture,style));
check(flow.sourceText()=="");
check(flow.selectionFocus()==0);
check(doc.appendCapture(capture,style));
check(doc.paragraphCount()==9);
check(doc.paragraphText(8)=="");
check(capture.insert("ok"));
check(flow.importCapture(capture,style));
check(flow.selectionFocus()==2);
check(capture.inputKey(8));
check(capture.text()=="o");
check(flow.sourceText()=="ok");
check(!capture.inputKey(-1));
check(capture.cursor()==1);
check(capture.inputKey(32));
check(capture.text()=="o ");
""",56,p)
        assert (p / "capture.txt").read_text(encoding="utf-8") == "prefix\nA\nΩ😀\n\tB"


def raster_capture_foundation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("raster", """
RasterCapture cap;
check(cap.platform()>=0 && cap.platform()<=3);
check(cap.supported(1)==0 || cap.supported(1)==1);
check(cap.supported(2)==0 || cap.supported(2)==1);
check(!cap.supported(-1));
check(cap.deviceName(1,-1)=="");
check(cap.deviceName(2,-1)=="");
check(cap.deviceCount(0)==-1);
check(!cap.ready());
check(cap.width()==-1);
check(cap.height()==-1);
check(cap.timestamp()==-1);
[255,0,0,255,0,128,255,64] @=> int data[];
int out[8];
int wrong[7];
check(!cap.exportPixels(out));
check(!cap.ingestFrame(0,1,0,data));
check(!cap.ingestFrame(8192,8192,0,data));
check(!cap.ingestFrame(2,1,-1,data));
check(!cap.ingestFrame(2,1,0,wrong));
check(cap.ingestFrame(2,1,0.25,data));
check(cap.ready());
check(cap.width()==2);
check(cap.height()==1);
check(cap.timestamp()==0.25);
check(cap.exportPixels(out));
check(out[0]==255 && out[1]==0 && out[2]==0 && out[3]==255);
check(out[4]==0 && out[5]==128 && out[6]==255 && out[7]==64);
check(!cap.exportPixels(wrong));
256=>data[0];
check(!cap.ingestFrame(2,1,1,data));
check(cap.timestamp()==0.25);
check(cap.exportPixels(out));
check(out[0]==255);
0=>data[0];
check(cap.exportPixels(out));
check(out[0]==255);
check(cap.ingestFrame(1,2,1,data));
check(cap.width()==1 && cap.height()==2);
check(cap.timestamp()==1);
check(cap.exportPixels(out));
check(out[0]==0);
RasterCapture other;
check(!other.ready());
cap.clear();
check(!cap.ready());
check(cap.width()==-1);
check(cap.timestamp()==-1);
check(!cap.exportPixels(out));
check(cap.ingestFrame(2,1,0,data));
check(cap.ready());
""",43,p)


def raster_camera_capture():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("raster", """
RasterCapture cap;
check(cap.supported(1)==0 || cap.supported(1)==1);
check(cap.deviceName(0,0)=="");
check(cap.deviceName(1,-1)=="");
check(cap.deviceName(2,1)=="");
check(!cap.captureCamera("",2,2));
check(!cap.captureCamera("invalid",0,2));
check(!cap.captureCamera("invalid",8192,8192));
check(!cap.ready());
[1,2,3,255] @=> int data[];
int pixels[4];
check(cap.ingestFrame(1,1,0.5,data));
check(!cap.captureCamera("",1,1));
check(!cap.captureCamera("invalid",1,-1));
check(cap.ready());
check(cap.width()==1 && cap.height()==1);
check(cap.timestamp()==0.5);
check(cap.exportPixels(pixels));
check(pixels[0]==1 && pixels[1]==2 && pixels[2]==3 && pixels[3]==255);
cap.clear();
check(!cap.ready());
""",17,p)


def raster_screen_capture():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("raster", """
RasterCapture cap;
check(cap.supported(2)==0 || cap.supported(2)==1);
check(cap.deviceName(2,-1)=="");
check(cap.deviceName(2,1)=="");
check(cap.screenWidth()==-1 || cap.screenWidth()>0);
check(cap.screenHeight()==-1 || cap.screenHeight()>0);
check(!cap.captureScreen(-1,0,1,1));
check(!cap.captureScreen(0,-1,1,1));
check(!cap.captureScreen(0,0,0,1));
check(!cap.captureScreen(0,0,1,0));
check(!cap.captureScreen(0,0,8192,8192));
check(!cap.ready());
[12,34,56,78] @=> int data[];
int pixels[4];
check(cap.ingestFrame(1,1,0.25,data));
check(!cap.captureScreen(2147483647,0,1,1));
check(!cap.captureScreen(0,2147483647,1,1));
check(!cap.captureScreen(0,0,-1,1));
check(cap.ready());
check(cap.width()==1);
check(cap.height()==1);
check(cap.timestamp()==0.25);
check(cap.exportPixels(pixels));
check(pixels[0]==12 && pixels[1]==34 && pixels[2]==56 && pixels[3]==78);
cap.clear();
check(!cap.ready());
""",22,p)


def raster_capture_image():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("raster", """
RasterCapture capture;
RasterImage img;
check(!img.importCapture(capture));
check(!img.loaded());
check(img.create(1,1));
check(img.setPixel(0,0,20,40,60,80));
img.red(0.5);
check(!img.importCapture(capture));
check(img.pixelAt(0,0,0)==20);
check(img.red()==0.5);
[255,0,0,255,0,128,255,128,10,20,30,255,40,50,60,64] @=> int data[];
check(capture.ingestFrame(2,2,0.25,data));
check(img.importCapture(capture));
check(img.loaded());
check(img.width()==2);
check(img.height()==2);
check(img.red()==1);
check(img.green()==1);
check(img.blue()==1);
check(img.opacity()==1);
check(img.brightness()==0);
check(img.pixelAt(0,0,0)==255);
check(img.pixelAt(1,0,1)==128);
check(img.pixelAt(1,0,3)==128);
check(img.pixelAt(0,1,2)==30);
check(img.pixelAt(1,1,3)==64);
int pixels[16];
check(img.exportPixels(pixels));
check(pixels[0]==255 && pixels[15]==64);
check(img.setPixel(0,0,1,2,3,255));
check(capture.exportPixels(pixels));
check(pixels[0]==255);
check(capture.timestamp()==0.25);
check(img.importCapture(capture));
check(img.pixelAt(0,0,0)==255);
capture.clear();
check(img.loaded());
check(!img.importCapture(capture));
check(img.width()==2 && img.height()==2);
check(img.pixelAt(1,0,1)==128);
check(img.save("snapshot.png"));
check(!img.save("snapshot.png"));
RasterImage restored;
check(restored.load("snapshot.png"));
check(restored.width()==2 && restored.height()==2);
check(restored.pixelAt(1,0,1)==128);
check(restored.pixelAt(1,0,3)==128);
check(img.crop(1,0,1,2));
check(img.width()==1 && img.height()==2);
check(img.pixelAt(0,0,2)==255);
check(img.resize(2,4));
check(img.width()==2 && img.height()==4);
check(img.save("edited.png"));
check(capture.ingestFrame(1,1,1,[12,34,56,255]));
check(img.importCapture(capture));
check(img.width()==1 && img.height()==1);
check(img.pixelAt(0,0,0)==12);
check(restored.width()==2);
check(capture.ready());
""",52,p)
        assert (p / "snapshot.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        assert (p / "edited.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")


def raster_capture_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("raster", """
RasterCapture cap;
RasterImage image;
check(!cap.save("empty.png"));
[20,40,60,255,100,120,140,128,160,180,200,255,220,230,240,64] @=> int data[];
check(cap.ingestFrame(2,2,2.5,data));
check(!cap.save("invalid.xyz"));
check(cap.save("original.png"));
check(!cap.save("original.png"));
check(cap.ready());
check(cap.timestamp()==2.5);
check(image.load("original.png"));
check(image.width()==2);
check(image.height()==2);
check(image.pixelAt(0,0,0)==20);
check(image.pixelAt(1,0,1)==120);
check(image.pixelAt(1,0,3)==128);
check(image.pixelAt(0,1,2)==200);
check(image.pixelAt(1,1,3)==64);
check(image.importCapture(cap));
check(image.setPixel(0,0,255,255,255,255));
check(image.save("changed.png"));
check(cap.save("copy.png"));
RasterImage copy;
check(copy.load("copy.png"));
check(copy.pixelAt(0,0,0)==20);
check(copy.pixelAt(1,1,3)==64);
check(cap.timestamp()==2.5);
check(!cap.captureScreen(-1,0,2,2));
check(!cap.captureCamera("",2,2));
check(cap.ready());
check(cap.save("preserved.png"));
check(cap.ingestFrame(1,1,3,[1,2,3,255]));
check(cap.save("next.png"));
check(copy.load("next.png"));
check(copy.width()==1 && copy.height()==1);
check(copy.pixelAt(0,0,0)==1);
check(copy.pixelAt(0,0,1)==2);
check(copy.pixelAt(0,0,2)==3);
check(cap.timestamp()==3);
cap.clear();
check(!cap.save("cleared.png"));
check(!cap.ready());
check(image.loaded());
check(image.width()==2 && image.height()==2);
check(image.pixelAt(0,0,0)==255);
""",40,p)
        for name in ("original.png", "changed.png", "copy.png", "preserved.png", "next.png"):
            assert (p / name).read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        for name in ("empty.png", "invalid.xyz", "cleared.png"):
            assert not (p / name).exists()

def video_camera_session():
    with tempfile.TemporaryDirectory() as directory:
        run("video", """
VideoCapture cap;
VideoCapture other;
[1,2,3,255,4,5,6,128] @=> int data[];
int out[8];
[99] @=> int wrong[];
check(!cap.active());
check(!cap.ready());
check(cap.frames()==0);
check(cap.width()==-1);
check(cap.height()==-1);
check(cap.timestamp()==-1);
check(!cap.next());
check(!cap.exportPixels(out));
check(!cap.ingestFrame(0,data));
check(cap.cameraSupported()==0 || cap.cameraSupported()==1);
check(cap.cameraName(-1)=="");
check(!cap.openCamera("",2,1,30));
check(!cap.openCamera("invalid",2,1,0));
check(!cap.openCamera("invalid",0,1,30));
check(!cap.openSynthetic(0,1));
check(!cap.openSynthetic(8192,8192));
check(cap.openSynthetic(2,1));
check(cap.active());
check(!cap.ready());
check(cap.width()==2);
check(cap.height()==1);
check(!cap.openSynthetic(1,1));
check(!cap.openCamera("",2,1,30));
check(!cap.next());
check(!cap.ingestFrame(-1,data));
check(!cap.ingestFrame(0,wrong));
check(cap.ingestFrame(0,data));
check(cap.frames()==1);
check(cap.ready());
check(cap.timestamp()==0);
check(cap.exportPixels(out));
check(out[0]==1 && out[7]==128);
check(!cap.exportPixels(wrong));
check(wrong[0]==99);
check(!other.ready());
99 => data[0];
check(cap.exportPixels(out));
check(out[0]==1);
256 => data[1];
check(!cap.ingestFrame(1,data));
check(cap.frames()==1);
2 => data[1];
check(cap.ingestFrame(1,data));
check(cap.frames()==2);
check(cap.timestamp()==1);
check(!cap.ingestFrame(0.5,data));
check(cap.timestamp()==1);
check(cap.exportPixels(out));
check(out[0]==99);
check(cap.ingestFrame(1,data));
check(cap.frames()==3);
cap.close();
check(!cap.active());
check(cap.ready());
check(cap.frames()==3);
check(!cap.ingestFrame(2,data));
check(cap.exportPixels(out));
cap.close();
check(cap.openSynthetic(1,1));
check(cap.frames()==0);
check(!cap.ready());
check(cap.timestamp()==-1);
check(cap.width()==1 && cap.height()==1);
check(cap.ingestFrame(0,[8,9,10,255]));
check(cap.frames()==1);
cap.close();
check(other.openSynthetic(2,1));
check(other.frames()==0);
check(other.ingestFrame(0,data));
check(other.frames()==1);
check(cap.frames()==1);
other.close();
""",65,pathlib.Path(directory))

def video_screen_recording():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
[10,20,30,255,40,50,60,255] @=> int pixels[];
int out[8];
check(!cap.recording());
check(cap.recordedFrames()==0);
check(!cap.recordFrame());
check(!cap.finishRecording());
check(!cap.startRecording("idle.mkv",25));
check(cap.screenSupported()==0 || cap.screenSupported()==1);
check(!cap.openScreen(-1,0,2,1));
check(!cap.openScreen(0,-1,2,1));
check(!cap.openScreen(0,0,0,1));
check(!cap.openScreen(0,0,8192,8192));
check(cap.openSynthetic(2,1));
check(!cap.openScreen(0,0,2,1));
check(!cap.startRecording("bad.mp4",25));
check(!cap.startRecording("bad.mkv",0));
check(!cap.startRecording("bad.mkv",121));
check(cap.startRecording("screen.mkv",25));
check(cap.recording());
check(!cap.startRecording("other.mkv",25));
check(!cap.recordFrame());
check(cap.ingestFrame(0,pixels));
check(cap.recordFrame());
check(cap.recordedFrames()==1);
check(!cap.recordFrame());
128 => pixels[3];
check(cap.ingestFrame(0.04,pixels));
check(!cap.recordFrame());
check(cap.recording());
check(cap.recordedFrames()==1);
255 => pixels[3];
90 => pixels[0];
check(cap.ingestFrame(0.08,pixels));
check(cap.recordFrame());
check(cap.recordedFrames()==2);
cap.close();
check(!cap.active());
check(cap.recording());
check(!cap.openSynthetic(2,1));
check(cap.finishRecording());
check(!cap.recording());
check(cap.recordedFrames()==2);
check(!cap.finishRecording());
check(clip.load("screen.mkv"));
check(clip.frameIndex()==0);
check(clip.exportPixels(out));
check(out[0]==10 && out[1]==20 && out[2]==30 && out[3]==255);
check(clip.next());
check(clip.exportPixels(out));
check(out[0]==90 && out[7]==255);
check(clip.next()==0);
check(cap.openSynthetic(2,1));
check(cap.recordedFrames()==0);
check(!cap.startRecording("screen.mkv",25));
check(cap.startRecording("abort.mkv",25));
check(cap.ingestFrame(0,pixels));
check(cap.recordFrame());
cap.abortRecording();
check(!cap.recording());
check(!cap.finishRecording());
check(cap.startRecording("empty.mkv",25));
check(!cap.finishRecording());
check(!cap.recording());
cap.close();
""",56,p)
        assert (p / "screen.mkv").is_file()
        for name in ("idle.mkv", "bad.mp4", "bad.mkv", "other.mkv", "abort.mkv", "empty.mkv"):
            assert not (p / name).exists()

def video_audio_capture():
    with tempfile.TemporaryDirectory() as directory:
        run("video", """
VideoCapture cap;
VideoCapture other;
[0.25,-0.5,1.0,-1.0] @=> float block[];
float out[4];
[77.0] @=> float odd[];
[0.0,2.0] @=> float bad[];
check(!cap.audioActive());
check(cap.audioFrames()==0);
check(cap.audioSampleRate()==0);
check(cap.audioChannels()==0);
check(cap.audioStart()==-1);
check(cap.audioEnd()==-1);
check(!cap.openAudio(8000,2));
check(!cap.ingestAudio(0,block));
check(!cap.readAudio(0,out));
check(cap.openSynthetic(1,1));
check(!cap.openAudio(7999,2));
check(!cap.openAudio(192001,2));
check(!cap.openAudio(8000,0));
check(!cap.openAudio(8000,9));
check(cap.openAudio(8000,2));
check(cap.audioActive());
check(cap.audioSampleRate()==8000);
check(cap.audioChannels()==2);
check(!cap.openAudio(16000,1));
check(!cap.ingestAudio(-1,block));
check(!cap.ingestAudio(86401,block));
check(!cap.ingestAudio(0,odd));
check(!cap.ingestAudio(0,bad));
check(cap.audioFrames()==0);
check(cap.ingestAudio(0.5,block));
check(cap.audioFrames()==2);
check(cap.audioStart()==0.5);
check(Math.fabs(cap.audioEnd()-0.50025)<0.0000001);
check(cap.readAudio(0,out));
check(out[0]==0.25 && out[1]==-0.5 && out[2]==1.0 && out[3]==-1.0);
check(!cap.readAudio(-1,out));
check(!cap.readAudio(1,out));
check(!cap.readAudio(0,odd));
check(odd[0]==77.0);
check(!cap.ingestAudio(0.5,block));
check(!cap.ingestAudio(0.501,block));
check(!cap.ingestAudio(0.50025,bad));
check(cap.audioFrames()==2);
0.75 => block[0];
check(cap.ingestAudio(0.50025,block));
check(cap.audioFrames()==4);
check(cap.readAudio(2,out));
check(out[0]==0.75);
check(cap.readAudio(0,out));
check(out[0]==0.25);
check(cap.ingestFrame(0.5,[1,2,3,255]));
check(cap.timestamp()==cap.audioStart());
check(other.audioFrames()==0);
cap.closeAudio();
check(!cap.audioActive());
check(!cap.ingestAudio(0.5005,block));
check(cap.readAudio(2,out));
check(!cap.openAudio(8000,2));
cap.close();
check(cap.audioFrames()==4);
check(cap.openSynthetic(1,1));
check(cap.audioFrames()==0);
check(cap.audioStart()==-1);
check(cap.openAudio(48000,1));
check(cap.ingestAudio(0,[0.0,0.5]));
check(cap.audioFrames()==2);
cap.close();
check(!cap.audioActive());
check(cap.audioFrames()==2);
""",60,pathlib.Path(directory))

def video_av_recording():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
VideoAudio audio;
[10,20,30,255,40,50,60,255] @=> int pixels[];
int out[8];
float block[640];
float readback[640];
check(!cap.startRecordingAV("idle.mkv",25,0));
check(!cap.recordAV());
check(cap.recordedAudioFrames()==0);
check(cap.nextRecordingAudioFrames()==0);
check(cap.openSynthetic(2,1));
check(!cap.startRecordingAV("noaudio.mkv",25,0));
check(cap.openAudio(8000,2));
check(!cap.startRecordingAV("bad.mkv",0,0));
check(!cap.startRecordingAV("bad.mkv",25,-1));
check(!cap.startRecordingAV("bad.mp4",25,0));
check(cap.startRecordingAV("av.mkv",25,0.5));
check(cap.recording());
check(cap.nextRecordingAudioFrames()==320);
check(!cap.startRecordingAV("other.mkv",25,0.5));
check(!cap.recordAV());
check(cap.ingestFrame(0.5,pixels));
check(!cap.recordFrame());
check(!cap.recordAV());
check(cap.recordedFrames()==0);
check(cap.recordedAudioFrames()==0);
for(0=>int i;i<640;i++) 0.25=>block[i];
check(cap.ingestAudio(0.5,block));
check(cap.recordAV());
check(cap.recordedFrames()==1);
check(cap.recordedAudioFrames()==320);
check(!cap.recordAV());
check(cap.nextRecordingAudioFrames()==320);
90=>pixels[0];
check(cap.ingestFrame(0.51,pixels));
check(!cap.recordAV());
for(0=>int i;i<640;i++) -0.5=>block[i];
check(cap.ingestAudio(0.54,block));
check(cap.ingestFrame(0.54,pixels));
check(cap.recordAV());
check(cap.recordedFrames()==2);
check(cap.recordedAudioFrames()==640);
cap.close();
check(cap.recording());
check(cap.finishRecording());
check(!cap.recording());
check(cap.recordedAudioFrames()==640);
check(cap.nextRecordingAudioFrames()==0);
check(clip.load("av.mkv"));
check(clip.exportPixels(out));
check(out[0]==10 && out[3]==255);
check(clip.next()==1);
check(clip.exportPixels(out));
check(out[0]==90);
check(clip.next()==0);
check(audio.load("av.mkv",0));
check(audio.sampleRate()==8000);
check(audio.channels()==2);
check(audio.frames()==640);
check(audio.readSamples(0,readback));
check(Math.fabs(readback[0]-0.25)<0.0001);
check(audio.readSamples(320,readback));
check(Math.fabs(readback[639]+0.5)<0.0001);
check(cap.openSynthetic(2,1));
check(cap.recordedAudioFrames()==0);
check(cap.openAudio(8000,2));
check(!cap.startRecordingAV("av.mkv",25,0));
check(cap.startRecordingAV("abort.mkv",25,0));
cap.abortRecording();
check(!cap.recording());
check(!cap.finishRecording());
cap.close();
""",60,p)
        assert (p / "av.mkv").is_file()
        for name in ("idle.mkv", "noaudio.mkv", "bad.mkv", "bad.mp4", "other.mkv", "abort.mkv"):
            assert not (p / name).exists()

def video_capture_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
VideoAudio audio;
int pixel[4];
[1,2,3,255] @=> int data[];
float samples[320];
float small[2];
check(cap.sourceMode()==0);
check(cap.clear());
check(!cap.discardAudio(0));
check(cap.openSynthetic(1,1));
check(cap.sourceMode()==2);
check(!cap.clear());
check(cap.openAudio(8000,1));
check(cap.discardAudio(0));
check(!cap.discardAudio(-1));
check(!cap.discardAudio(1));
check(cap.startRecordingAV("rolling.mkv",25,0));
check(cap.ingestAudio(0,samples));
check(!cap.discardAudio(1));
check(cap.ingestFrame(0,data));
check(cap.recordAV());
check(cap.recordedAudioFrames()==320);
check(cap.discardAudio(318));
check(cap.audioFrames()==2);
check(cap.readAudio(0,small));
check(cap.discardAudio(2));
check(cap.audioFrames()==0);
check(cap.audioStart()==-1);
check(!cap.ingestAudio(0,samples));
check(!cap.ingestAudio(0.08,samples));
for(0=>int i;i<320;i++) 0.5=>samples[i];
check(cap.ingestAudio(0.04,samples));
check(Math.fabs(cap.audioStart()-0.04)<0.000001);
check(cap.audioFrames()==320);
check(!cap.discardAudio(1));
9=>data[0];
check(cap.ingestFrame(0.04,data));
check(cap.recordAV());
check(cap.recordedFrames()==2);
check(cap.recordedAudioFrames()==640);
check(cap.discardAudio(320));
check(cap.audioFrames()==0);
cap.close();
check(cap.sourceMode()==0);
check(!cap.audioActive());
check(cap.ready());
check(!cap.clear());
check(cap.finishRecording());
check(cap.recordedFrames()==2);
check(cap.recordedAudioFrames()==640);
check(cap.clear());
check(!cap.ready());
check(cap.frames()==0);
check(cap.recordedFrames()==0);
check(cap.recordedAudioFrames()==0);
check(cap.audioSampleRate()==0);
check(cap.width()==-1);
check(cap.timestamp()==-1);
check(!cap.exportPixels(pixel));
check(clip.load("rolling.mkv"));
check(clip.exportPixels(pixel));
check(pixel[0]==1);
check(clip.next()==1);
check(clip.exportPixels(pixel));
check(pixel[0]==9);
check(clip.next()==0);
check(audio.load("rolling.mkv",0));
check(audio.frames()==640);
check(audio.readSamples(0,small));
check(small[0]==0.0);
check(audio.readSamples(320,small));
check(Math.fabs(small[0]-0.5)<0.0001);
check(cap.openSynthetic(1,1));
check(cap.openAudio(8000,1));
check(cap.ingestAudio(0,samples));
check(cap.discardAudio(320));
check(!cap.ingestAudio(0,samples));
check(cap.ingestAudio(0.04,samples));
cap.close();
check(cap.clear());
check(cap.sourceMode()==0);
""",71,p)
        assert (p / "rolling.mkv").is_file()

def video_opengl_framebuffer():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
[1,2,3,4,5,6,7,8,11,12,13,14,15,16,17,18] @=> int data[];
int out[16];
int wrong[4];
check(cap.openGLSupported()==0 || cap.openGLSupported()==1);
check(!cap.openGLCurrent());
check(!cap.openGL(2,2));
check(!cap.openGL(0,2));
check(!cap.readGL(0,0,0));
check(!cap.ingestGLPixels(0,data));
check(cap.openSynthetic(2,2));
check(!cap.openGL(2,2));
check(!cap.readGL(0,0,0));
check(!cap.ingestGLPixels(-1,data));
check(!cap.ingestGLPixels(0,wrong));
check(cap.ingestGLPixels(0,data));
check(cap.sourceMode()==2);
check(cap.ready());
check(cap.frames()==1);
check(cap.timestamp()==0);
check(cap.exportPixels(out));
check(out[0]==11 && out[1]==12 && out[2]==13 && out[3]==255);
check(out[4]==15 && out[5]==16 && out[6]==17 && out[7]==255);
check(out[8]==1 && out[9]==2 && out[10]==3 && out[11]==255);
check(out[12]==5 && out[13]==6 && out[14]==7 && out[15]==255);
check(data[3]==4 && data[15]==18);
256=>data[15];
check(!cap.ingestGLPixels(1,data));
check(cap.frames()==1);
18=>data[15];
check(cap.startRecording("graphics.mkv",25));
check(cap.recordFrame());
check(!cap.recordFrame());
99=>data[8];
check(cap.ingestGLPixels(0.04,data));
check(!cap.ingestGLPixels(0.01,data));
check(cap.recordFrame());
check(cap.recordedFrames()==2);
cap.close();
check(cap.finishRecording());
check(clip.load("graphics.mkv"));
check(clip.exportPixels(out));
check(out[0]==11 && out[8]==1);
check(clip.next()==1);
check(clip.exportPixels(out));
check(out[0]==99 && out[8]==1);
check(clip.next()==0);
check(cap.clear());
check(cap.openSynthetic(1,3));
check(cap.ingestGLPixels(0,[1,2,3,0,4,5,6,0,7,8,9,0]));
int odd[12];
check(cap.exportPixels(odd));
check(odd[0]==7 && odd[4]==4 && odd[8]==1);
check(odd[3]==255 && odd[7]==255 && odd[11]==255);
cap.close();
check(cap.clear());
check(cap.openSynthetic(1,1));
check(cap.ingestGLPixels(0,[3,4,5,0]));
check(cap.exportPixels(wrong));
check(wrong[0]==3 && wrong[3]==255);
cap.close();
""",50,p)
        assert (p / "graphics.mkv").is_file()

def video_chugl_texture():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
[1.0,0.0,0.5,0.0,0.0,1.0,0.0,0.5,0.0,0.0,1.0,1.0,0.25,0.75,0.0,1.0] @=> float data[];
int out[16];
float wrong[4];
check(!cap.ingestTexture(0,data));
check(!cap.openTexture(0,2));
check(!cap.openTexture(8192,8192));
check(cap.openTexture(2,2));
check(cap.sourceMode()==5);
check(cap.active());
check(!cap.ready());
check(!cap.openTexture(2,2));
check(!cap.openSynthetic(2,2));
check(!cap.next());
check(!cap.readGL(0,0,0));
check(!cap.ingestTexture(-1,data));
check(!cap.ingestTexture(0,wrong));
check(cap.ingestTexture(0,data));
check(cap.frames()==1);
check(cap.timestamp()==0);
check(cap.exportPixels(out));
check(out[0]==255 && out[1]==0 && out[2]==128 && out[3]==255);
check(out[4]==0 && out[5]==255 && out[6]==0 && out[7]==255);
check(out[8]==0 && out[9]==0 && out[10]==255 && out[11]==255);
check(out[12]==64 && out[13]==191 && out[14]==0 && out[15]==255);
check(data[3]==0.0 && data[7]==0.5);
1.1=>data[15];
check(!cap.ingestTexture(1,data));
check(cap.frames()==1);
1.0=>data[15];
-0.1=>data[0];
check(!cap.ingestTexture(1,data));
1.0=>data[0];
check(cap.startRecording("texture.mkv",25));
check(cap.recordFrame());
check(!cap.recordFrame());
0.0=>data[0];
check(cap.ingestTexture(0.04,data));
check(!cap.ingestTexture(0.01,data));
check(cap.recordFrame());
check(cap.recordedFrames()==2);
cap.close();
check(!cap.active());
check(cap.ready());
check(cap.finishRecording());
check(clip.load("texture.mkv"));
check(clip.exportPixels(out));
check(out[0]==255 && out[8]==0 && out[10]==255);
check(clip.next()==1);
check(clip.exportPixels(out));
check(out[0]==0 && out[2]==128);
check(clip.next()==0);
check(cap.clear());
check(cap.openSynthetic(2,2));
check(!cap.ingestTexture(0,data));
cap.close();
check(cap.openTexture(2,2));
check(cap.frames()==0);
check(cap.openAudio(8000,1));
check(cap.ingestAudio(0,[0.0,0.5]));
check(cap.audioFrames()==2);
check(cap.ingestTexture(0,data));
check(cap.timestamp()==cap.audioStart());
cap.close();
check(cap.clear());
""",53,p)
        assert (p / "texture.mkv").is_file()

def video_offscreen_render():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
int out[24];
check(cap.offscreenSupported()==0 || cap.offscreenSupported()==1);
check(!cap.openOffscreen(0,2));
check(!cap.openOffscreen(8192,8192));
check(!cap.renderOffscreen(0,1,2,3));
check(cap.openSynthetic(3,2));
check(!cap.openOffscreen(3,2));
check(!cap.renderOffscreen(0,1,2,3));
cap.close();
check(cap.clear());
if(cap.offscreenSupported()) {
    check(cap.openOffscreen(3,2));
    check(cap.sourceMode()==6);
    check(!cap.ready());
    check(!cap.next());
    check(!cap.renderOffscreen(-1,1,2,3));
    check(!cap.renderOffscreen(0,-1,2,3));
    check(!cap.renderOffscreen(0,1,256,3));
    check(cap.renderOffscreen(0,10,20,30));
    check(cap.frames()==1);
    check(cap.exportPixels(out));
    check(out[0]==10 && out[1]==20 && out[2]==30 && out[3]==255);
    check(out[20]==10 && out[23]==255);
    check(cap.startRecording("offscreen.mkv",25));
    check(cap.recordFrame());
    check(cap.renderOffscreen(0.04,90,80,70));
    check(!cap.renderOffscreen(0.01,1,2,3));
    check(cap.recordFrame());
    cap.close();
    check(cap.finishRecording());
    check(clip.load("offscreen.mkv"));
    check(clip.exportPixels(out));
    check(out[0]==10);
    check(clip.next()==1);
    check(clip.exportPixels(out));
    check(out[0]==90 && out[1]==80 && out[2]==70);
    check(clip.next()==0);
    check(cap.clear());
} else {
    check(!cap.openOffscreen(3,2));
    check(!cap.active());
    check(!cap.ready());
    check(!cap.renderOffscreen(0,1,2,3));
    check(cap.sourceMode()==0);
    check(cap.openTexture(3,2));
    check(cap.sourceMode()==5);
    check(!cap.openOffscreen(3,2));
    float pixels[24];
    for(0=>int i;i<24;i++) 0.5=>pixels[i];
    check(cap.ingestTexture(0,pixels));
    check(cap.exportPixels(out));
    check(out[0]==128 && out[3]==255);
    check(cap.startRecording("offscreen.mkv",25));
    check(cap.recordFrame());
    1.0=>pixels[0];
    check(cap.ingestTexture(0.04,pixels));
    check(!cap.ingestTexture(0.01,pixels));
    check(cap.recordFrame());
    cap.close();
    check(cap.finishRecording());
    check(clip.load("offscreen.mkv"));
    check(clip.exportPixels(out));
    check(out[0]==128);
    check(clip.next()==1);
    check(clip.exportPixels(out));
    check(out[0]==255);
    check(clip.next()==0);
    check(cap.clear());
    check(!cap.ready());
}
""",34,p)
        assert (p / "offscreen.mkv").is_file()

def video_indexed_av():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
VideoAudio audio;
[1.0,0.0,0.0,1.0] @=> float pixels[];
int out[4];
float a[267];
float b[266];
float sample[1];
check(!cap.indexedRecording());
check(cap.nextRecordingIndex()==-1);
check(cap.nextRecordingAudioStart()==-1);
check(!cap.startRecordingIndexed("idle.mkv",30,0));
check(!cap.ingestAudioAt(0,a));
check(cap.openTexture(1,1));
check(!cap.startRecordingIndexed("noaudio.mkv",30,0));
check(cap.openAudio(8000,1));
check(!cap.startRecordingIndexed("bad.mkv",0,0));
check(!cap.startRecordingIndexed("bad.mkv",30,-1));
check(!cap.startRecordingIndexed("bad.mp4",30,0));
check(cap.ingestTexture(1,pixels));
check(cap.startRecordingIndexed("indexed.mkv",30,100));
check(cap.indexedRecording());
check(cap.nextRecordingIndex()==0);
check(cap.nextRecordingAudioStart()==100);
check(cap.nextRecordingAudioFrames()==267);
check(!cap.recordIndexed(0));
check(!cap.ingestAudioAt(-1,a));
for(0=>int i;i<267;i++) 0.25=>a[i];
check(cap.ingestAudioAt(100,a));
check(!cap.ingestAudioAt(100,a));
check(!cap.ingestAudioAt(368,b));
check(!cap.discardAudio(1));
check(cap.ingestTexture(10,pixels));
check(!cap.recordAV());
check(!cap.recordFrame());
check(!cap.recordIndexed(1));
check(cap.recordIndexed(0));
check(!cap.recordIndexed(0));
check(cap.recordedFrames()==1);
check(cap.recordedAudioFrames()==267);
check(cap.nextRecordingIndex()==1);
check(cap.nextRecordingAudioStart()==367);
check(cap.nextRecordingAudioFrames()==266);
check(cap.discardAudio(267));
check(!cap.ingestAudioAt(366,b));
for(0=>int i;i<266;i++) -0.5=>b[i];
check(cap.ingestAudioAt(367,b));
0.0=>pixels[0];1.0=>pixels[1];
check(cap.ingestTexture(100,pixels));
check(cap.recordIndexed(1));
check(cap.recordedAudioFrames()==533);
check(cap.nextRecordingAudioStart()==633);
check(cap.nextRecordingAudioFrames()==267);
check(cap.discardAudio(266));
check(cap.ingestTexture(200,pixels));
check(!cap.recordIndexed(2));
check(cap.ingestAudioAt(633,a));
check(cap.recordIndexed(2));
check(cap.recordedAudioFrames()==800);
check(cap.nextRecordingIndex()==3);
cap.close();
check(cap.finishRecording());
check(!cap.indexedRecording());
check(cap.nextRecordingIndex()==-1);
check(cap.recordedAudioFrames()==800);
check(clip.load("indexed.mkv"));
check(clip.exportPixels(out));
check(out[0]==255 && out[1]==0);
check(clip.next()==1);
check(clip.exportPixels(out));
check(out[0]==0 && out[1]==255);
check(clip.next()==1);
check(clip.next()==0);
check(audio.load("indexed.mkv",0));
check(audio.frames()==800);
check(audio.sampleRate()==8000);
check(audio.readSamples(266,sample));
check(Math.fabs(sample[0]-0.25)<0.0001);
check(audio.readSamples(267,sample));
check(Math.fabs(sample[0]+0.5)<0.0001);
check(audio.readSamples(533,sample));
check(Math.fabs(sample[0]-0.25)<0.0001);
check(cap.clear());
check(cap.openSynthetic(1,1));
check(cap.openAudio(8000,1));
check(cap.startRecordingIndexed("skip.mkv",30,0));
check(cap.ingestAudioAt(0,a));
check(cap.ingestFrame(0,[1,2,3,255]));
check(cap.ingestFrame(1,[4,5,6,255]));
check(!cap.recordIndexed(0));
check(cap.recordedFrames()==0);
cap.abortRecording();
check(!cap.indexedRecording());
cap.close();
""",80,p)
        assert (p / "indexed.mkv").is_file()
        for name in ("idle.mkv","noaudio.mkv","bad.mkv","bad.mp4","skip.mkv"):
            assert not (p / name).exists()

def video_graphics_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("video", """
VideoCapture cap;
VideoClip clip;
VideoAudio audio;
int out[8];
float block[320];
check(!cap.indexedPending());
check(!cap.indexedReady());
check(!cap.indexedLost());
check(cap.openSynthetic(2,1));
check(cap.openAudio(8000,1));
check(cap.startRecordingIndexed("graphics-av.mkv",25,0));
check(!cap.indexedPending());
check(!cap.indexedReady());
check(cap.ingestGLPixels(0,[10,20,30,0,40,50,60,128]));
check(cap.indexedPending());
check(!cap.indexedReady());
check(!cap.indexedLost());
check(!cap.recordIndexed(0));
for(0=>int i;i<320;i++) 0.25=>block[i];
check(cap.ingestAudioAt(0,block));
check(cap.indexedReady());
check(cap.recordIndexed(0));
check(!cap.indexedPending());
check(!cap.indexedReady());
check(cap.discardAudio(320));
check(cap.ingestFrame(100,[90,80,70,255,1,2,3,255]));
check(cap.indexedPending());
check(!cap.indexedReady());
for(0=>int i;i<320;i++) -0.25=>block[i];
check(cap.ingestAudioAt(320,block));
check(cap.indexedReady());
check(cap.recordIndexed(1));
check(cap.recordedFrames()==2);
check(cap.recordedAudioFrames()==640);
cap.close();
check(!cap.indexedPending());
check(cap.finishRecording());
check(!cap.indexedReady());
check(!cap.indexedLost());
check(clip.load("graphics-av.mkv"));
check(clip.exportPixels(out));
check(out[0]==10 && out[3]==255 && out[7]==255);
check(clip.next()==1);
check(clip.exportPixels(out));
check(out[0]==90 && out[4]==1);
check(clip.next()==0);
check(audio.load("graphics-av.mkv",0));
check(audio.frames()==640);
check(audio.readSamples(320,block));
check(Math.fabs(block[0]+0.25)<0.0001);
check(cap.clear());
check(cap.openTexture(2,1));
check(cap.openAudio(8000,1));
check(cap.startRecordingIndexed("lost.mkv",25,0));
check(cap.ingestAudioAt(0,block));
check(cap.ingestTexture(0,[1.0,0.0,0.0,1.0,0.0,1.0,0.0,1.0]));
check(cap.indexedReady());
check(cap.ingestTexture(1,[0.0,0.0,1.0,1.0,1.0,1.0,1.0,1.0]));
check(cap.indexedLost());
check(!cap.indexedPending());
check(!cap.indexedReady());
check(!cap.recordIndexed(0));
cap.abortRecording();
check(!cap.indexedLost());
check(!cap.indexedPending());
check(!cap.indexedReady());
cap.close();
check(cap.clear());
check(cap.openSynthetic(2,1));
check(cap.openAudio(8000,1));
check(cap.startRecordingIndexed("alpha.mkv",25,0));
check(cap.ingestAudioAt(0,block));
check(cap.ingestFrame(0,[1,2,3,0,4,5,6,255]));
check(cap.indexedPending());
check(!cap.indexedReady());
check(!cap.indexedLost());
check(!cap.recordIndexed(0));
cap.abortRecording();
cap.close();
check(cap.clear());
""",68,p)
        assert (p / "graphics-av.mkv").is_file()
        for name in ("lost.mkv", "alpha.mkv"):
            assert not (p / name).exists()

def transport_framing():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
check(MediaTransport.headerSize()==32);
check(MediaTransport.maxPayload()==1048576);
int packet[36];
int meta[4];
int out[4];
[0,127,128,255] @=> int data[];
for(1=>int t;t<=7;t++) {
    check(MediaTransport.encode(t,42,9,1234567,data,packet));
    check(MediaTransport.decode(packet,meta,out));
    check(meta[0]==t && meta[1]==42 && meta[2]==9 && meta[3]==1234567);
    check(out[0]==0 && out[1]==127 && out[2]==128 && out[3]==255);
}
check(packet[0]==67 && packet[1]==75 && packet[2]==77 && packet[3]==80);
check(packet[4]==1 && packet[5]==7 && packet[6]==0 && packet[7]==0);
check(packet[8]==0 && packet[11]==42 && packet[15]==9 && packet[27]==4);
check(!MediaTransport.encode(0,42,9,0,data,packet));
check(!MediaTransport.encode(8,42,9,0,data,packet));
check(!MediaTransport.encode(7,0,9,0,data,packet));
check(!MediaTransport.encode(7,-1,9,0,data,packet));
check(!MediaTransport.encode(7,42,-1,0,data,packet));
check(!MediaTransport.encode(7,42,9,-1,data,packet));
check(!MediaTransport.encode(7,42,9,0,[-1,0,0,0],packet));
check(!MediaTransport.encode(7,42,9,0,[256,0,0,0],packet));
check(!MediaTransport.encode(7,42,9,0,[1],packet));
check(MediaTransport.decode(packet,meta,out));
check(meta[3]==1234567 && out[3]==255);
for(0=>int i;i<packet.size();i++) {
    packet[i]=>int old;
    (old+1)%256=>packet[i];
    check(!MediaTransport.decode(packet,meta,out));
    old=>packet[i];
}
check(meta[0]==7 && meta[3]==1234567 && out[3]==255);
check(!MediaTransport.decode(packet,meta,meta));
check(!MediaTransport.decode(packet,[0,0,0],out));
check(!MediaTransport.decode(packet,meta,[0]));
check(!MediaTransport.decode([1,2,3],meta,out));
int empty[0];
int emptyPacket[32];
check(MediaTransport.encode(1,1,0,0,empty,emptyPacket));
check(MediaTransport.decode(emptyPacket,meta,empty));
check(meta[0]==1 && meta[1]==1 && meta[2]==0 && meta[3]==0);
int huge[1048577];
check(!MediaTransport.encode(1,1,0,0,huge,packet));
int limit[1048576];
int limitPacket[1048608];
int limitOut[1048576];
255=>limit[1048575];
check(MediaTransport.encode(6,1,0,0,limit,limitPacket));
check(MediaTransport.decode(limitPacket,meta,limitOut));
check(limitOut[0]==0 && limitOut[1048575]==255);
""",92,p)


def transport_loopback():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaLoopback server;
MediaLoopback client;
int packet[36];
int reply[35];
int got[36];
int back[35];
int meta[4];
int payload[4];
int response[3];
check(!server.connected());
check(server.port()==0);
check(server.poll()==-1);
check(server.accept()==-1);
check(!server.listen(-1));
check(!server.listen(65536));
check(!client.connect(0));
check(!client.connect(65536));
check(server.listen(0));
check(server.port()>0 && server.port()<=65535);
check(!server.listen(0));
check(server.accept()==0);
check(client.connect(server.port()));
check(client.connected());
check(!client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
check(server.connected());
check(server.accept()==-1);
check(!client.sendPending());
check(client.packetSize()==0);
check(!client.receivePacket(got));
check(!client.sendPacket([1,2,3]));
check(MediaTransport.encode(7,1,2,99,[0,127,128,255],packet));
check(MediaTransport.encode(5,2,3,100,[144,60,127],reply));
check(client.sendPacket(packet));
check(client.sendPending());
check(!client.sendPacket(packet));
check(server.sendPacket(reply));
for(0=>int i;i<100000 && (!server.packetSize() || !client.packetSize());i++) {
    client.poll();
    server.poll();
}
check(server.packetSize()==36);
check(client.packetSize()==35);
check(!client.sendPending());
check(!server.sendPending());
check(!server.receivePacket([0]));
check(server.packetSize()==36);
check(server.receivePacket(got));
check(server.packetSize()==0);
check(client.receivePacket(back));
check(client.packetSize()==0);
check(MediaTransport.decode(got,meta,payload));
check(meta[0]==7 && meta[1]==1 && meta[2]==2 && meta[3]==99);
check(payload[0]==0 && payload[3]==255);
check(MediaTransport.decode(back,meta,response));
check(meta[0]==5 && meta[1]==2 && meta[2]==3 && meta[3]==100);
check(response[0]==144 && response[2]==127);
int large[131072];
int wire[131104];
int received[131104];
int decoded[131072];
42=>large[0];
255=>large[131071];
check(MediaTransport.encode(6,3,4,101,large,wire));
check(client.sendPacket(wire));
for(0=>int i;i<100000 && !server.packetSize();i++) {
    client.poll();
    server.poll();
}
check(server.packetSize()==131104);
check(server.receivePacket(received));
check(MediaTransport.decode(received,meta,decoded));
check(decoded[0]==42 && decoded[131071]==255 && decoded[65536]==0);
check(meta[0]==6 && meta[2]==4);
client.disconnect();
check(!client.connected());
check(!client.sendPacket(packet));
for(0=>int i;i<100000 && server.connected();i++) server.poll();
check(!server.connected());
check(server.port()>0);
check(client.connect(server.port()));
0=>accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++) {
    client.poll();
    server.poll();
}
check(server.receivePacket(got));
check(MediaTransport.decode(got,meta,payload));
check(meta[2]==2 && payload[3]==255);
server.close();
client.close();
check(!server.connected() && server.port()==0);
check(!client.connected());
check(server.packetSize()==0 && !server.sendPending());
check(server.listen(0));
server.close();
check(server.port()==0);
""",66,p)


def transport_session():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaSession server;
MediaSession client;
int packet[36];
int got[36];
int meta[4];
int data[4];
check(server.state()==0);
check(server.error()==0);
check(server.mediaMask()==0);
check(server.payloadLimit()==0);
check(!server.connected());
check(!server.configure(0,100));
check(!server.configure(128,100));
check(!server.configure(1,0));
check(!server.configure(1,1048577));
check(server.configure(80,64));
check(client.configure(96,32));
check(server.listen(0));
check(server.port()>0);
check(client.connect(server.port()));
check(client.state()==1);
check(!client.connected());
check(!client.configure(127,100));
check(MediaTransport.encode(7,1,2,99,[1,2,3,4],packet));
check(!client.sendPacket(packet));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
check(server.state()==1);
check(!server.connected());
for(0=>int i;i<100000 && (!server.connected() || !client.connected());i++) {
    client.poll();
    server.poll();
}
check(server.state()==2);
check(client.state()==2);
check(server.mediaMask()==64);
check(client.mediaMask()==64);
check(server.payloadLimit()==32);
check(client.payloadLimit()==32);
check(server.error()==0 && client.error()==0);
check(server.packetSize()==0 && client.packetSize()==0);
check(MediaTransport.encode(5,1,2,99,[1,2,3,4],packet));
check(!client.sendPacket(packet));
int oversized[33];
int bigPacket[65];
check(MediaTransport.encode(7,1,2,99,oversized,bigPacket));
check(!client.sendPacket(bigPacket));
check(MediaTransport.encode(7,1,2,99,[1,2,3,4],packet));
check(client.sendPacket(packet));
check(server.sendPacket(packet));
for(0=>int i;i<100000 && (!server.packetSize() || !client.packetSize());i++) {
    client.poll();
    server.poll();
}
check(server.packetSize()==36);
check(client.packetSize()==36);
check(server.receivePacket(got));
check(MediaTransport.decode(got,meta,data));
check(meta[0]==7 && meta[2]==2 && data[3]==4);
check(client.receivePacket(got));
check(client.packetSize()==0);
client.disconnect();
check(client.state()==0);
check(client.mediaMask()==0 && client.payloadLimit()==0);
for(0=>int i;i<100000 && server.connected();i++) server.poll();
check(server.state()==3);
check(server.error()==1);
check(server.port()>0);
check(client.configure(1,100));
check(client.connect(server.port()));
0=>accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (server.state()==1 || client.state()==1);i++) {
    client.poll();
    server.poll();
}
check(server.state()==3);
check(client.state()==3);
check(server.error()==3 || client.error()==3);
check(!server.connected() && !client.connected());
check(server.mediaMask()==0 && client.mediaMask()==0);
client.close();
check(client.state()==0 && client.error()==0);
MediaLoopback raw;
check(raw.connect(server.port()));
0=>accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
check(raw.sendPacket(packet));
for(0=>int i;i<100000 && server.state()==1;i++) {
    raw.poll();
    server.poll();
}
check(server.state()==3);
check(server.error()==2);
check(server.packetSize()==0);
raw.close();
server.close();
check(server.state()==0 && server.error()==0);
check(server.port()==0);
""",66,p)


def transport_endpoints():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaLoopback server;
MediaLoopback client;
check(!server.remoteEnabled());
check(!client.remoteEnabled());
check(server.peerAddress()=="");
check(!server.allowRemote(2));
check(!server.listenAt("0.0.0.0",0,"127.0.0.1"));
check(!server.listenAt("localhost",0,"127.0.0.1"));
check(!server.listenAt("127.0.0.1",0,""));
check(!server.listenAt("127.0.0.1",0,"192.0.2.1"));
check(!client.connectAt("192.0.2.1",12345,10));
check(!client.connectAt("127.0.0.1",0,10));
check(!client.connectAt("127.0.0.1",12345,0));
check(!client.connectAt("127.0.0.1",12345,5001));
check(!client.connectAt("127.0.0.1",65536,10));
check(!client.connectAt("127.0.0.256",12345,10));
check(server.allowRemote(1));
check(server.remoteEnabled());
check(!server.listenAt("0.0.0.0",0,"127.0.0.1"));
check(!server.listenAt("127.0.0.1",0,"255.255.255.255"));
check(!server.listenAt("127.0.0.1",0,"224.0.0.1"));
check(!server.listenAt("127.0.0.1",0,"127.0.0.255"));
check(server.listenAt("127.0.0.1",0,"192.0.2.1"));
check(!server.allowRemote(0));
check(client.connectAt("127.0.0.1",server.port(),1000));
check(client.peerAddress()=="127.0.0.1");
check(!client.allowRemote(1));
for(0=>int i;i<100000 && client.connected();i++) {
    server.accept();
    client.poll();
}
check(!server.connected());
check(!client.connected());
check(client.peerAddress()=="");
check(server.peerAddress()=="");
server.close();
check(server.allowRemote(0));
check(!server.remoteEnabled());
check(server.listenAt("127.0.0.1",0,"127.0.0.1"));
check(client.connectAt("127.0.0.1",server.port(),1000));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
check(server.peerAddress()=="127.0.0.1");
check(client.peerAddress()=="127.0.0.1");
int wire[34];
int got[34];
check(MediaTransport.encode(7,1,0,0,[1,2],wire));
check(client.sendPacket(wire));
for(0=>int i;i<100000 && !server.packetSize();i++) {
    client.poll();
    server.poll();
}
check(server.receivePacket(got));
check(got[32]==1 && got[33]==2);
server.close();
client.close();
check(server.peerAddress()=="" && client.peerAddress()=="");
MediaSession s;
MediaSession c;
check(!s.remoteEnabled());
check(!s.listenAt("127.0.0.1",0,"192.0.2.1"));
check(s.allowRemote(1));
check(s.remoteEnabled());
check(s.listenAt("127.0.0.1",0,"127.0.0.1"));
check(c.connectAt("127.0.0.1",s.port(),1000));
0=>accepted;
for(0=>int i;i<100000 && !accepted;i++) s.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!s.connected()||!c.connected());i++) {
    c.poll();
    s.poll();
}
check(s.connected() && c.connected());
check(s.peerAddress()=="127.0.0.1");
check(c.peerAddress()=="127.0.0.1");
check(!s.allowRemote(0));
check(c.sendPacket(wire));
for(0=>int i;i<100000 && !s.packetSize();i++) {
    c.poll();
    s.poll();
}
check(s.receivePacket(got));
check(got[32]==1 && got[33]==2);
s.close();
c.close();
check(s.peerAddress()=="" && c.peerAddress()=="");
check(s.allowRemote(0));
check(!s.remoteEnabled());
""",58,p)


def transport_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaSession s;
MediaSession c;
check(s.sentPackets()==0 && s.receivedPackets()==0);
check(c.sentBytes()==0 && c.receivedBytes()==0);
check(s.transportError()==0);
check(s.listen(0));
check(c.connect(s.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) s.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!s.connected()||!c.connected());i++) {
    c.poll();
    s.poll();
}
check(s.connected() && c.connected());
check(s.sentPackets()==1 && s.receivedPackets()==1);
check(c.sentPackets()==1 && c.receivedPackets()==1);
check(s.sentBytes()==44 && s.receivedBytes()==44);
check(c.sentBytes()==44 && c.receivedBytes()==44);
int packet[35];
int got[35];
int meta[4];
int data[3];
for(1=>int t;t<=7;t++) {
    check(MediaTransport.encode(t,10+t,t,t*100,[t,0,255],packet));
    check(c.sendPacket(packet));
    for(0=>int i;i<100000 && !s.packetSize();i++) {
        c.poll();
        s.poll();
    }
    check(s.packetSize()==35);
    check(s.receivedPackets()==t+1);
    s.poll();
    check(s.receivedPackets()==t+1);
    check(!s.receivePacket([0]));
    check(s.receivePacket(got));
    check(MediaTransport.decode(got,meta,data));
    check(meta[0]==t && meta[1]==10+t && meta[2]==t && meta[3]==t*100);
    check(data[0]==t && data[1]==0 && data[2]==255);
    check(s.sendPacket(got));
    for(0=>int i;i<100000 && !c.packetSize();i++) {
        s.poll();
        c.poll();
    }
    check(c.receivePacket(got));
    check(got[32]==t);
}
check(s.sentPackets()==8 && s.receivedPackets()==8);
check(c.sentPackets()==8 && c.receivedPackets()==8);
check(s.sentBytes()==289 && s.receivedBytes()==289);
check(c.sentBytes()==289 && c.receivedBytes()==289);
check(s.transportError()==0 && c.transportError()==0);
c.disconnect();
for(0=>int i;i<100000 && s.connected();i++) s.poll();
check(s.state()==3);
check(s.transportError()==1 || s.transportError()==2);
check(s.receivedPackets()==8);
check(c.connect(s.port()));
0=>accepted;
for(0=>int i;i<100000 && !accepted;i++) s.accept()=>accepted;
check(accepted==1);
check(s.sentPackets()==0 && s.receivedPackets()==0);
check(s.transportError()==0);
for(0=>int i;i<100000 && (!s.connected()||!c.connected());i++) {
    c.poll();
    s.poll();
}
check(s.connected() && c.connected());
check(s.sentPackets()==1 && s.receivedPackets()==1);
check(c.sentPackets()==1 && c.receivedPackets()==1);
s.close();
c.close();
check(s.state()==0 && c.state()==0);
MediaLoopback a;
MediaLoopback b;
check(a.listen(0));
check(b.connect(a.port()));
0=>accepted;
for(0=>int i;i<100000 && !accepted;i++) a.accept()=>accepted;
check(accepted==1);
check(b.sendPacket(packet));
for(0=>int i;i<100000 && !a.packetSize();i++) {
    b.poll();
    a.poll();
}
check(a.receivedPackets()==1 && a.receivedBytes()==35);
check(b.sentPackets()==1 && b.sentBytes()==35);
check(a.receivePacket(got));
a.close();
b.close();
""",125,p)


def transport_pcm():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int packet[60];
int meta[6];
float out[6];
[-1.0,-0.5,0.0,0.25,0.5,1.0] @=> float samples[];
check(MediaPCM.packetSize(48000,2,3)==60);
check(MediaPCM.packetSize(8000,1,1)==50);
check(MediaPCM.packetSize(192000,8,1)==64);
check(MediaPCM.packetSize(7999,1,1)==0);
check(MediaPCM.packetSize(192001,1,1)==0);
check(MediaPCM.packetSize(48000,0,1)==0);
check(MediaPCM.packetSize(48000,9,1)==0);
check(MediaPCM.packetSize(48000,2,0)==0);
check(MediaPCM.packetSize(48000,2,-1)==0);
check(MediaPCM.packetSize(48000,1,524280)==1048608);
check(MediaPCM.packetSize(48000,1,524281)==0);
check(MediaPCM.encode(42,3,123456,48000,2,samples,packet));
check(packet[5]==4);
check(packet[32]==67 && packet[33]==75 && packet[34]==65 && packet[35]==80);
check(packet[36]==1 && packet[37]==1 && packet[38]==2 && packet[39]==0);
check(packet[42]==187 && packet[43]==128);
check(packet[47]==3);
check(packet[48]==128 && packet[49]==0);
check(packet[50]==192 && packet[51]==0);
check(packet[52]==0 && packet[53]==0);
check(packet[54]==32 && packet[55]==0);
check(packet[56]==64 && packet[57]==0);
check(packet[58]==127 && packet[59]==255);
check(MediaPCM.inspect(packet,meta));
check(meta[0]==42 && meta[1]==3 && meta[2]==123456);
check(meta[3]==48000 && meta[4]==2 && meta[5]==3);
check(MediaPCM.decode(packet,out));
for(0=>int i;i<6;i++) check(Math.fabs(samples[i]-out[i])<0.00004);
check(out[0]==-1.0 && out[5]==1.0);
check(!MediaPCM.encode(0,3,0,48000,2,samples,packet));
check(!MediaPCM.encode(-1,3,0,48000,2,samples,packet));
check(!MediaPCM.encode(42,-1,0,48000,2,samples,packet));
check(!MediaPCM.encode(42,3,-1,48000,2,samples,packet));
check(!MediaPCM.encode(42,3,0,7999,2,samples,packet));
check(!MediaPCM.encode(42,3,0,48000,4,samples,packet));
check(!MediaPCM.encode(42,3,0,48000,2,[1.1,0.0,0.0,0.0,0.0,0.0],packet));
check(!MediaPCM.encode(42,3,0,48000,2,[-1.1,0.0,0.0,0.0,0.0,0.0],packet));
check(!MediaPCM.encode(42,3,0,48000,2,samples,[0]));
check(!MediaPCM.inspect(packet,[0]));
check(!MediaPCM.decode(packet,[0.0]));
check(MediaPCM.inspect(packet,meta));
check(meta[2]==123456);
48=>int pos;
packet[pos]=>int old;
(old+1)%256=>packet[pos];
check(!MediaPCM.inspect(packet,meta));
check(!MediaPCM.decode(packet,out));
check(meta[0]==42 && out[0]==-1.0);
old=>packet[pos];
int raw[28];
int genericMeta[4];
check(MediaTransport.decode(packet,genericMeta,raw));
check(genericMeta[0]==4);
int bad[60];
check(MediaTransport.encode(7,42,3,0,raw,bad));
check(!MediaPCM.inspect(bad,meta));
0=>raw[0];
check(MediaTransport.encode(4,42,3,0,raw,bad));
check(!MediaPCM.inspect(bad,meta));
67=>raw[0];
2=>raw[4];
check(MediaTransport.encode(4,42,3,0,raw,bad));
check(!MediaPCM.decode(bad,out));
1=>raw[4];
4=>raw[15];
check(MediaTransport.encode(4,42,3,0,raw,bad));
check(!MediaPCM.inspect(bad,meta));
MediaSession server;
MediaSession client;
check(server.configure(8,64));
check(client.configure(8,64));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected() || !client.connected());i++) {
    client.poll();
    server.poll();
}
check(server.connected() && client.connected());
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++) {
    client.poll();
    server.poll();
}
check(server.packetSize()==60);
int got[60];
check(server.receivePacket(got));
check(MediaPCM.inspect(got,meta));
check(meta[0]==42 && meta[3]==48000);
check(MediaPCM.decode(got,out));
for(0=>int i;i<6;i++) check(Math.fabs(samples[i]-out[i])<0.00004);
check(server.sendPacket(got));
for(0=>int i;i<100000 && !client.packetSize();i++) {
    server.poll();
    client.poll();
}
check(client.receivePacket(got));
check(MediaPCM.decode(got,out));
check(out[0]==-1.0 && out[5]==1.0);
server.close();
client.close();
""",82,p)


def transport_pcm_stream():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaPCMStream tx;
MediaPCMStream rx;
int p[54];
int q[52];
int meta[6];
float out[3];
float shortOut[2];
check(!tx.configured());
check(tx.frames()==0 && tx.blocks()==0);
check(tx.packetSize(3)==0);
check(!tx.encodeBlock([0.0,0.5,1.0],p));
check(tx.error()==1);
check(!tx.configure(0,44100,1,1000,9));
check(!tx.configure(1,7999,1,1000,9));
check(!tx.configure(1,44100,0,1000,9));
check(!tx.configure(1,44100,1,-1,9));
check(!tx.configure(1,44100,1,1000,-1));
check(tx.configure(1,44100,1,1000,9));
check(rx.configure(1,44100,1,1000,9));
check(tx.configured() && tx.rate()==44100 && tx.channels()==1);
check(tx.nextTimestamp()==1000 && tx.nextSequence()==9);
check(tx.packetSize(3)==54);
check(!tx.encodeBlock([0.0,0.5,1.0],[0]));
check(tx.error()==2 && tx.frames()==0);
check(!tx.encodeBlock([0.0,2.0,1.0],p));
check(tx.frames()==0 && tx.nextSequence()==9);
check(tx.encodeBlock([0.0,0.5,1.0],p));
check(tx.frames()==3 && tx.blocks()==1);
check(tx.nextSequence()==10 && tx.nextTimestamp()==1068);
check(MediaPCM.inspect(p,meta));
check(meta[0]==1 && meta[1]==9 && meta[2]==1000 && meta[5]==3);
check(tx.encodeBlock([-1.0,-0.5],q));
check(tx.frames()==5 && tx.blocks()==2);
check(tx.nextTimestamp()==1113 && tx.nextSequence()==11);
check(!rx.decodeBlock(q,shortOut));
check(rx.error()==4 && rx.frames()==0);
check(!rx.decodeBlock(p,shortOut));
check(rx.error()==2 && rx.frames()==0);
check(rx.decodeBlock(p,out));
check(rx.error()==0 && rx.frames()==3);
check(out[0]==0.0 && out[2]==1.0);
check(!rx.decodeBlock(p,out));
check(rx.error()==4 && rx.frames()==3);
int bad[52];
check(MediaPCM.encode(2,10,1068,44100,1,[-1.0,-0.5],bad));
check(!rx.decodeBlock(bad,shortOut));
check(rx.error()==3 && rx.frames()==3);
check(MediaPCM.encode(1,10,1069,44100,1,[-1.0,-0.5],bad));
check(!rx.decodeBlock(bad,shortOut));
check(rx.error()==5 && rx.frames()==3);
check(MediaPCM.encode(1,10,1068,48000,1,[-1.0,-0.5],bad));
check(!rx.decodeBlock(bad,shortOut));
check(rx.error()==3);
check(rx.decodeBlock(q,shortOut));
check(shortOut[0]==-1.0 && Math.fabs(shortOut[1]+0.5)<0.00004);
check(rx.frames()==5 && rx.blocks()==2);
check(rx.nextTimestamp()==tx.nextTimestamp());
check(rx.nextSequence()==tx.nextSequence());
check(!rx.configure(0,44100,1,0,0));
check(rx.frames()==5);
rx.clear();
check(!rx.configured() && rx.frames()==0 && rx.error()==0);
MediaSession server;
MediaSession client;
check(server.configure(8,64));
check(client.configure(8,64));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected() || !client.connected());i++) {
    client.poll();
    server.poll();
}
check(server.connected() && client.connected());
check(tx.configure(5,44100,1,0,0));
check(rx.configure(5,44100,1,0,0));
int got[54];
for(0=>int b;b<5;b++) {
    check(tx.encodeBlock([0.0,0.5,1.0],p));
    check(client.sendPacket(p));
    for(0=>int i;i<100000 && !server.packetSize();i++) {
        client.poll();
        server.poll();
    }
    check(server.packetSize()==54);
    check(server.receivePacket(got));
    check(rx.decodeBlock(got,out));
    check(rx.frames()==3*(b+1));
    check(rx.nextSequence()==b+1);
    check(out[0]==0.0 && out[2]==1.0);
}
check(tx.frames()==15 && rx.frames()==15);
check(tx.nextTimestamp()==340 && rx.nextTimestamp()==340);
server.close();
client.close();
""",103,p)


def transport_pcm_buffer():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaPCMStream tx;
MediaPCMBuffer rx;
int p[56];
int q[56];
int r[56];
float out[4];
float pair[2];
check(!rx.configured());
check(!rx.ready());
check(!rx.push(p));
check(rx.error()==1);
check(!rx.pull(out));
check(!rx.configure(1,48000,2,1000,0,0,1));
check(!rx.configure(1,48000,2,1000,0,4,5));
check(!rx.configure(1,48000,2,1000,0,524289,1));
check(rx.configure(1,48000,2,1000,0,4,3));
check(tx.configure(1,48000,2,1000,0));
check(rx.configured() && rx.channels()==2);
check(rx.capacity()==4 && rx.threshold()==3);
check(rx.available()==0 && rx.freeFrames()==4);
check(rx.playTimestamp()==1000 && rx.nextTimestamp()==1000);
check(tx.encodeBlock([0.0,1.0,-1.0,0.5],p));
check(tx.encodeBlock([0.25,-0.25,0.0,-1.0],q));
check(tx.encodeBlock([1.0,0.0,0.5,-0.5],r));
check(rx.push(p));
check(rx.available()==2 && !rx.ready());
check(rx.bufferedUs()==41);
check(!rx.pull(pair));
check(rx.error()==8 && rx.underruns()==0);
check(rx.push(q));
check(rx.ready() && rx.available()==4);
check(rx.nextSequence()==2 && rx.receivedFrames()==4);
check(!rx.push(r));
check(rx.error()==7 && rx.overruns()==1);
check(rx.nextSequence()==2 && rx.available()==4);
check(rx.pull(out));
check(out[0]==0.0 && out[1]==1.0 && out[2]==-1.0);
check(Math.fabs(out[3]-0.5)<0.00004);
check(rx.consumedFrames()==2 && rx.playTimestamp()==1041);
check(rx.push(r));
check(rx.available()==4 && rx.nextSequence()==3);
check(rx.pull(out));
check(Math.fabs(out[0]-0.25)<0.00004 && Math.fabs(out[1]+0.25)<0.00004);
check(out[2]==0.0 && out[3]==-1.0);
check(rx.pull(pair));
check(pair[0]==1.0 && pair[1]==0.0);
check(rx.available()==1 && rx.ready());
check(!rx.pull(out));
check(rx.error()==9 && rx.underruns()==1 && !rx.ready());
check(rx.available()==1 && rx.consumedFrames()==5);
check(!rx.pull(pair));
check(rx.error()==8 && rx.underruns()==1);
check(!rx.push(r));
check(rx.error()==4 && rx.available()==1);
check(tx.encodeBlock([0.0,0.0,1.0,1.0],p));
check(rx.push(p));
check(rx.ready() && rx.available()==3);
check(rx.pull(pair));
check(Math.fabs(pair[0]-0.5)<0.00004 && Math.fabs(pair[1]+0.5)<0.00004);
check(rx.playTimestamp()==1125 && rx.nextTimestamp()==1166);
check(rx.receivedFrames()==8 && rx.consumedFrames()==6);
check(rx.pull(out));
check(out[0]==0.0 && out[1]==0.0 && out[2]==1.0 && out[3]==1.0);
check(rx.available()==0 && rx.bufferedUs()==0);
check(!rx.pull(pair));
check(rx.underruns()==2 && !rx.ready());
rx.clear();
check(!rx.configured() && rx.capacity()==0 && rx.overruns()==0);
MediaSession server;
MediaSession client;
check(server.configure(8,64));
check(client.configure(8,64));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected() || !client.connected());i++) {
    client.poll();
    server.poll();
}
check(server.connected() && client.connected());
check(tx.configure(5,44100,2,0,0));
check(rx.configure(5,44100,2,0,0,6,4));
int got[56];
for(0=>int b;b<3;b++) {
    check(tx.encodeBlock([0.0,1.0,-1.0,0.0],p));
    check(client.sendPacket(p));
    for(0=>int i;i<100000 && !server.packetSize();i++) {
        client.poll();
        server.poll();
    }
    check(server.receivePacket(got));
    check(rx.push(got));
    check(rx.available()==2*(b+1));
}
check(rx.ready() && rx.bufferedUs()==136);
for(0=>int b;b<3;b++) {
    check(rx.pull(out));
    check(out[0]==0.0 && out[1]==1.0 && out[2]==-1.0 && out[3]==0.0);
}
check(rx.playTimestamp()==136 && rx.nextTimestamp()==136);
check(rx.consumedFrames()==6 && rx.available()==0);
server.close();
client.close();
""",92,p)


def transport_midi():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int packet[40];
int event[6];
check(MediaMIDI.packetSize()==40);
for(0=>int i;i<7;i++) {
    128+i*16+15=>int status;
    0=>int d2;
    if(i!=4 && i!=5) 127=>d2;
    check(MediaMIDI.encode(7,i,100+i,status,60,d2,packet));
    check(MediaMIDI.decode(packet,event));
    check(event[0]==7 && event[1]==i && event[2]==100+i);
    check(event[3]==status && event[4]==60 && event[5]==d2);
}
check(packet[5]==5 && packet[32]==67 && packet[33]==75 && packet[34]==77 && packet[35]==73);
check(packet[36]==1 && packet[37]==239);
check(!MediaMIDI.encode(0,0,0,144,60,100,packet));
check(!MediaMIDI.encode(-1,0,0,144,60,100,packet));
check(!MediaMIDI.encode(7,-1,0,144,60,100,packet));
check(!MediaMIDI.encode(7,0,-1,144,60,100,packet));
check(!MediaMIDI.encode(7,0,0,127,60,100,packet));
check(!MediaMIDI.encode(7,0,0,240,60,100,packet));
check(!MediaMIDI.encode(7,0,0,144,-1,100,packet));
check(!MediaMIDI.encode(7,0,0,144,128,100,packet));
check(!MediaMIDI.encode(7,0,0,144,60,128,packet));
check(!MediaMIDI.encode(7,0,0,192,60,1,packet));
check(!MediaMIDI.encode(7,0,0,208,60,1,packet));
check(!MediaMIDI.encode(7,0,0,144,60,100,[0]));
check(!MediaMIDI.decode(packet,[0]));
check(MediaMIDI.decode(packet,event));
check(event[1]==6 && event[3]==239);
packet[39]=>int saved;
0=>packet[39];
check(!MediaMIDI.decode(packet,event));
check(event[3]==239 && event[5]==127);
saved=>packet[39];
int raw[8];
int meta[4];
int bad[40];
check(MediaTransport.decode(packet,meta,raw));
check(MediaTransport.encode(4,7,0,0,raw,bad));
check(!MediaMIDI.decode(bad,event));
2=>raw[4];
check(MediaTransport.encode(5,7,0,0,raw,bad));
check(!MediaMIDI.decode(bad,event));
1=>raw[4];
240=>raw[5];
check(MediaTransport.encode(5,7,0,0,raw,bad));
check(!MediaMIDI.decode(bad,event));
MediaMIDIStream tx;
MediaMIDIStream rx;
check(!tx.configured());
check(!tx.encodeEvent(100,144,60,100,packet));
check(tx.error()==1);
check(!tx.configure(0,0,100));
check(!tx.configure(7,-1,100));
check(!tx.configure(7,0,-1));
check(tx.configure(7,9,100));
check(rx.configure(7,9,100));
check(tx.nextSequence()==9 && tx.lastTimestamp()==100);
check(!tx.encodeEvent(99,144,60,100,packet));
check(tx.error()==4 && tx.events()==0);
check(tx.encodeEvent(100,144,60,100,packet));
check(tx.nextSequence()==10 && tx.events()==1);
int secondPacket[40];
check(tx.encodeEvent(100,128,60,0,secondPacket));
check(!rx.decodeEvent(secondPacket,event));
check(rx.error()==3 && rx.events()==0);
check(rx.decodeEvent(packet,event));
check(event[1]==9 && event[3]==144);
check(!rx.decodeEvent(packet,event));
check(rx.error()==3 && rx.events()==1);
check(MediaMIDI.encode(7,10,99,128,60,0,bad));
check(!rx.decodeEvent(bad,event));
check(rx.error()==4 && rx.nextSequence()==10);
check(rx.decodeEvent(secondPacket,event));
check(rx.events()==2 && rx.lastTimestamp()==100);
check(rx.nextSequence()==11 && rx.error()==0);
rx.clear();
check(!rx.configured() && rx.events()==0);
MediaSession server;
MediaSession client;
check(server.configure(24,64));
check(client.configure(24,64));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) {
    server.poll(); client.poll();
}
check(server.connected() && client.connected());
check(client.sendPacket(packet));
int audio[52];
check(MediaPCM.encode(8,0,100,48000,1,[0.0,1.0],audio));
check(server.sendPacket(audio));
for(0=>int i;i<100000 && (!server.packetSize()||!client.packetSize());i++) {
    server.poll(); client.poll();
}
check(server.receivePacket(bad));
check(MediaMIDI.decode(bad,event));
check(event[3]==144 && event[2]==100);
check(client.receivePacket(audio));
float samples[2];
check(MediaPCM.decode(audio,samples));
check(samples[0]==0.0 && samples[1]==1.0);
server.close(); client.close();
""",97,p)


def transport_audio_midi():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaAudioMidi rx;
MediaPCMStream audio;
MediaMIDIStream midi;
int p[56];
int m[40];
int n[40];
int event[6];
float pair[2];
float block[4];
check(!rx.configured());
check(!rx.push(p));
check(rx.error()==1);
check(!rx.configure(1,1,48000,2,1000,0,0,4,2,2));
check(!rx.configure(1,2,48000,2,1000,0,0,4,2,0));
check(rx.configure(1,2,48000,2,1000,0,0,4,2,2));
check(audio.configure(1,48000,2,1000,0));
check(midi.configure(2,0,1000));
check(rx.configured() && rx.channels()==2);
check(!rx.ready() && rx.available()==0);
check(rx.playTimestamp()==1000 && rx.consumedFrames()==0);
check(midi.encodeEvent(1000,144,60,100,m));
check(rx.push(m));
check(rx.pendingMidi()==1 && !rx.midiDue());
check(!rx.popMidi(event));
check(rx.error()==8);
check(audio.encodeBlock([0.0,1.0,-1.0,0.0],p));
check(rx.push(p));
check(rx.ready() && rx.midiDue());
check(!rx.pullAudio(pair));
check(rx.error()==7 && rx.consumedFrames()==0);
check(rx.popMidi(event));
check(event[0]==2 && event[1]==0 && event[2]==1000 && event[3]==144);
check(!rx.midiDue());
check(midi.encodeEvent(1020,128,60,0,m));
check(midi.encodeEvent(1020,144,64,100,n));
check(rx.push(m));
check(rx.push(n));
check(rx.pendingMidi()==2);
check(midi.encodeEvent(1041,128,64,0,m));
check(!rx.push(m));
check(rx.error()==6 && rx.pendingMidi()==2);
check(rx.pullAudio(pair));
check(pair[0]==0.0 && pair[1]==1.0);
check(rx.playTimestamp()==1020 && rx.midiDue());
check(rx.popMidi(event));
check(event[1]==1 && event[3]==128);
check(rx.push(m));
check(rx.popMidi(event));
check(event[1]==2 && event[4]==64);
check(!rx.midiDue());
check(rx.pullAudio(pair));
check(pair[0]==-1.0 && pair[1]==0.0);
check(rx.playTimestamp()==1041 && rx.midiDue());
check(rx.popMidi(event));
check(event[1]==3 && event[2]==1041);
check(!rx.pullAudio(pair));
check(rx.error()==3 && rx.audioError()==9);
check(!rx.ready());
check(rx.playTimestamp()==1041);
check(MediaMIDI.encode(2,4,1040,144,65,100,m));
check(!rx.push(m));
check(rx.error()==4);
check(midi.encodeEvent(1041,144,65,100,m));
check(rx.push(m));
check(!rx.midiDue());
check(audio.encodeBlock([1.0,0.0,0.0,-1.0],p));
check(rx.push(p));
check(rx.midiDue());
check(rx.popMidi(event));
check(event[1]==4 && event[4]==65);
check(rx.pullAudio(block));
check(block[0]==1.0 && block[3]==-1.0);
check(rx.consumedFrames()==4 && rx.pendingMidi()==0);
check(MediaMIDI.encode(2,5,1042,144,65,100,m));
check(!rx.push(m));
check(rx.error()==5);
rx.clear();
check(!rx.configured());
check(rx.pendingMidi()==0 && rx.consumedFrames()==0);
MediaSession server;
MediaSession client;
check(server.configure(24,64));
check(client.configure(24,64));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) {
    server.poll(); client.poll();
}
check(server.connected() && client.connected());
check(rx.configure(3,4,48000,2,0,0,0,4,2,4));
check(audio.configure(3,48000,2,0,0));
check(midi.configure(4,0,0));
check(midi.encodeEvent(0,144,60,100,m));
check(client.sendPacket(m));
for(0=>int i;i<100000 && !server.packetSize();i++) {
    client.poll(); server.poll();
}
check(server.receivePacket(n));
check(rx.push(n));
check(audio.encodeBlock([0.0,1.0,-1.0,0.0],p));
check(client.sendPacket(p));
for(0=>int i;i<100000 && !server.packetSize();i++) {
    client.poll(); server.poll();
}
check(server.receivePacket(p));
check(rx.push(p));
check(rx.midiDue());
check(rx.popMidi(event));
check(event[0]==4 && event[2]==0 && event[3]==144);
check(rx.pullAudio(block));
check(block[1]==1.0 && block[2]==-1.0);
check(rx.playTimestamp()==41);
server.close(); client.close();
""",92,p)


def transport_raster():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
@import "RasterIO";
RasterImage source;
RasterImage target;
[255,0,0,255,0,255,0,128,0,0,255,0,12,34,56,78] @=> int pixels[];
int exported[16];
int recovered[16];
int packet[64];
int metadata[5];
check(source.importPixels(2,2,pixels));
check(source.exportPixels(exported));
check(MediaRaster.packetSize(2,2)==64);
check(MediaRaster.packetSize(1,1)==52);
check(MediaRaster.packetSize(0,2)==0);
check(MediaRaster.packetSize(-1,2)==0);
check(MediaRaster.packetSize(2,0)==0);
check(MediaRaster.packetSize(262140,1)==1048608);
check(MediaRaster.packetSize(262141,1)==0);
check(MediaRaster.packetSize(512,512)==0);
check(MediaRaster.encode(9,12,34567,2,2,exported,packet));
check(packet[5]==1);
check(packet[32]==67 && packet[33]==75 && packet[34]==82 && packet[35]==65);
check(packet[36]==1 && packet[37]==1 && packet[38]==0 && packet[39]==0);
check(packet[43]==2 && packet[47]==2);
check(MediaRaster.inspect(packet,metadata));
check(metadata[0]==9 && metadata[1]==12 && metadata[2]==34567);
check(metadata[3]==2 && metadata[4]==2);
check(MediaRaster.decode(packet,recovered));
for(0=>int i;i<16;i++) check(recovered[i]==pixels[i]);
check(target.importPixels(metadata[3],metadata[4],recovered));
check(target.width()==2 && target.height()==2);
check(target.pixelAt(1,0,3)==128);
check(target.pixelAt(0,1,2)==255 && target.pixelAt(0,1,3)==0);
check(!MediaRaster.encode(0,12,34567,2,2,pixels,packet));
check(!MediaRaster.encode(9,-1,34567,2,2,pixels,packet));
check(!MediaRaster.encode(9,12,-1,2,2,pixels,packet));
check(!MediaRaster.encode(9,12,34567,2,3,pixels,packet));
check(!MediaRaster.encode(9,12,34567,2,2,pixels,[0]));
check(!MediaRaster.encode(9,12,34567,2,2,[0],packet));
256=>pixels[0];
check(!MediaRaster.encode(9,12,34567,2,2,pixels,packet));
255=>pixels[0];
check(!MediaRaster.inspect(packet,[0]));
check(!MediaRaster.decode(packet,[0]));
check(MediaRaster.inspect(packet,metadata));
check(metadata[1]==12);
0=>packet[48];
check(!MediaRaster.inspect(packet,metadata));
check(!MediaRaster.decode(packet,recovered));
check(recovered[0]==255 && metadata[0]==9);
255=>packet[48];
int raw[32];
int genericMeta[4];
int malformed[64];
check(MediaTransport.decode(packet,genericMeta,raw));
check(MediaTransport.encode(2,9,12,34567,raw,malformed));
check(!MediaRaster.inspect(malformed,metadata));
2=>raw[4];
check(MediaTransport.encode(1,9,12,34567,raw,malformed));
check(!MediaRaster.decode(malformed,recovered));
1=>raw[4];
1=>raw[6];
check(MediaTransport.encode(1,9,12,34567,raw,malformed));
check(!MediaRaster.inspect(malformed,metadata));
0=>raw[6];
3=>raw[15];
check(MediaTransport.encode(1,9,12,34567,raw,malformed));
check(!MediaRaster.inspect(malformed,metadata));
MediaSession server;
MediaSession client;
check(server.configure(1,32));
check(client.configure(1,32));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) {
    server.poll(); client.poll();
}
check(server.connected() && client.connected());
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++) {
    client.poll(); server.poll();
}
check(server.packetSize()==64);
int got[64];
check(server.receivePacket(got));
check(MediaRaster.inspect(got,metadata));
check(MediaRaster.decode(got,recovered));
for(0=>int i;i<16;i++) check(recovered[i]==pixels[i]);
check(server.sendPacket(got));
for(0=>int i;i<100000 && !client.packetSize();i++) {
    server.poll(); client.poll();
}
check(client.receivePacket(got));
check(MediaRaster.decode(got,recovered));
check(recovered[7]==128 && recovered[11]==0);
server.close(); client.close();
""",93,p)


def transport_raster_stream():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaRasterStream rx;
int fragA[72];
int fragB[72];
int nextFrag[68];
int recovered[16];
check(!rx.configured());
check(!rx.push(fragA));
check(rx.error()==1);
check(!rx.configure(0,0,0,0));
check(!rx.configure(9,-1,0,0));
check(!rx.configure(9,0,-1,0));
check(!rx.configure(9,0,0,-1));
check(rx.configure(9,3,7,100));
check(rx.configured() && !rx.ready());
check(rx.nextSequence()==3 && rx.nextImage()==7);
check(MediaRasterFragment.packetSize(2)==72);
check(MediaRasterFragment.packetSize(0)==0);
check(MediaRasterFragment.packetSize(262136)==1048608);
check(MediaRasterFragment.packetSize(262137)==0);
check(MediaRasterFragment.encode(9,3,100,2,2,7,0,[255,0,0,255,0,255,0,128],fragA));
check(MediaRasterFragment.encode(9,4,100,2,2,7,2,[0,0,255,0,12,34,56,78],fragB));
check(fragA[32]==67 && fragA[33]==75 && fragA[34]==82 && fragA[35]==70);
check(!MediaRasterFragment.encode(9,3,100,2,2,7,3,[0,0,0,0,0,0,0,0],fragA));
check(!MediaRasterFragment.encode(9,3,100,4096,4096,7,0,[0,0,0,0,0,0,0,0],fragA));
check(!MediaRasterFragment.encode(9,3,100,2,2,7,0,[256,0,0,0,0,0,0,0],fragA));
check(!rx.push(fragB));
check(rx.error()==3 && rx.receivedPixels()==0);
check(rx.push(fragA));
check(rx.receivedPixels()==2 && !rx.ready());
check(rx.width()==2 && rx.height()==2 && rx.timestamp()==100);
check(rx.nextSequence()==4);
check(!rx.push(fragA));
check(rx.error()==3 && rx.receivedPixels()==2);
int wrong[72];
check(MediaRasterFragment.encode(9,4,101,2,2,7,2,[0,0,0,0,0,0,0,0],wrong));
check(!rx.push(wrong));
check(rx.error()==4);
check(rx.push(fragB));
check(rx.ready() && rx.pixelBytes()==16 && rx.completed()==1);
check(!rx.take([0]));
check(rx.ready() && rx.error()==5);
check(MediaRasterFragment.encode(9,5,200,1,1,8,0,[1,2,3,4],nextFrag));
check(!rx.push(nextFrag));
check(rx.error()==5 && rx.nextSequence()==5);
check(rx.take(recovered));
check(recovered[0]==255 && recovered[7]==128 && recovered[10]==255 && recovered[15]==78);
check(!rx.ready() && rx.nextImage()==8 && rx.receivedPixels()==0);
check(rx.push(nextFrag));
check(rx.ready() && rx.width()==1 && rx.height()==1 && rx.timestamp()==200);
int tiny[4];
check(rx.take(tiny));
check(tiny[0]==1 && tiny[1]==2 && tiny[2]==3 && tiny[3]==4);
check(rx.completed()==2 && rx.nextImage()==9 && rx.nextSequence()==6);
rx.clear();
check(!rx.configured() && rx.completed()==0);
MediaSession server;
MediaSession client;
check(server.configure(1,64));
check(client.configure(1,64));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
check(rx.configure(9,3,7,100));
check(client.sendPacket(fragA));
for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
check(server.receivePacket(wrong));
check(rx.push(wrong));
check(client.sendPacket(fragB));
for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
check(server.receivePacket(wrong));
check(rx.push(wrong));
check(rx.take(recovered));
check(recovered[0]==255 && recovered[15]==78);
server.close();client.close();
check(rx.configure(11,0,0,0));
int largePart[524288];
int largePacket[524352];
int largeImage[1048576];
123=>largePart[0];
77=>largePart[524287];
check(MediaRasterFragment.encode(11,0,0,512,512,0,0,largePart,largePacket));
check(rx.push(largePacket));
check(!rx.ready() && rx.receivedPixels()==131072);
45=>largePart[0];
99=>largePart[524287];
check(MediaRasterFragment.encode(11,1,0,512,512,0,131072,largePart,largePacket));
check(rx.push(largePacket));
check(rx.ready() && rx.pixelBytes()==1048576);
check(rx.take(largeImage));
check(largeImage[0]==123 && largeImage[524287]==77 && largeImage[524288]==45 && largeImage[1048575]==99);
""",71,p)


def transport_vector():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
@import "VectorIO";
"<svg xmlns='http://www.w3.org/2000/svg' width='4' height='4'><rect width='4' height='4' fill='red'/></svg>" => string markup;
int packet[MediaVector.packetSize(markup.length())];
int meta[4];
check(MediaVector.packetSize(0)==0);
check(MediaVector.packetSize(-1)==0);
check(MediaVector.packetSize(1048564)==1048608);
check(MediaVector.packetSize(1048565)==0);
check(packet.size()==44+markup.length());
check(MediaVector.encode(3,7,123,markup,packet));
check(packet[5]==2);
check(packet[32]==67 && packet[33]==75 && packet[34]==86 && packet[35]==71);
check(MediaVector.inspect(packet,meta));
check(meta[0]==3 && meta[1]==7 && meta[2]==123 && meta[3]==markup.length());
check(MediaVector.decode(packet)==markup);
VectorImage img;
check(img.setSvg(MediaVector.decode(packet)));
check(img.loaded());
check(!MediaVector.encode(0,7,123,markup,packet));
check(!MediaVector.encode(3,-1,123,markup,packet));
check(!MediaVector.encode(3,7,-1,markup,packet));
check(!MediaVector.encode(3,7,123,"",packet));
check(!MediaVector.encode(3,7,123,markup,[0]));
check(!MediaVector.inspect(packet,[0]));
check(MediaVector.decode(packet)==markup);
packet[44]=>int saved;
0=>packet[44];
check(!MediaVector.inspect(packet,meta));
check(MediaVector.decode(packet)=="");
check(meta[0]==3 && meta[1]==7);
saved=>packet[44];
int raw[12+markup.length()];
int genericMeta[4];
int malformed[packet.size()];
check(MediaTransport.decode(packet,genericMeta,raw));
check(MediaTransport.encode(1,3,7,123,raw,malformed));
check(MediaVector.decode(malformed)=="");
2=>raw[4];
check(MediaTransport.encode(2,3,7,123,raw,malformed));
check(!MediaVector.inspect(malformed,meta));
1=>raw[4];
0=>raw[12];
check(MediaTransport.encode(2,3,7,123,raw,malformed));
check(MediaVector.decode(malformed)=="");
192=>raw[12];
128=>raw[13];
check(MediaTransport.encode(2,3,7,123,raw,malformed));
check(MediaVector.decode(malformed)=="");
int unicodePayload[14];
[67,75,86,71,1,1,0,0,0,0,0,2,195,169] @=> int unicodeBytes[];
int unicodePacket[46];
check(MediaTransport.encode(2,3,8,124,unicodeBytes,unicodePacket));
check(MediaVector.inspect(unicodePacket,meta));
check(meta[3]==2);
check(MediaVector.decode(unicodePacket)=="é");
MediaSession server;
MediaSession client;
check(server.configure(2,1024));
check(client.configure(2,1024));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
int got[packet.size()];
check(server.receivePacket(got));
check(MediaVector.decode(got)==markup);
check(img.setSvg(MediaVector.decode(got)));
check(server.sendPacket(got));
for(0=>int i;i<100000 && !client.packetSize();i++) { server.poll(); client.poll(); }
check(client.receivePacket(got));
check(MediaVector.decode(got)==markup);
server.close();client.close();
""",49,p)


def transport_model():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
@import "ModelIO";
Model3D source;
Model3D target;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,-0.5] @=> float coords[];
[0,1,2] @=> int indices[];
float xyz[9];
int tris[3];
int packet[96];
int meta[5];
check(source.createMesh(coords,indices));
check(source.exportVertices(0,xyz));
check(source.exportTriangles(0,tris));
check(MediaModel.packetSize(3,1)==96);
check(MediaModel.packetSize(2,1)==0);
check(MediaModel.packetSize(3,0)==0);
check(MediaModel.packetSize(-1,1)==0);
check(MediaModel.packetSize(87379,1)==1048608);
check(MediaModel.packetSize(87380,1)==0);
check(MediaModel.encode(7,4,100,xyz,tris,packet));
check(packet[5]==3);
check(packet[32]==67 && packet[33]==75 && packet[34]==77 && packet[35]==68);
check(packet[36]==1 && packet[37]==1);
check(packet[43]==3 && packet[47]==1);
check(packet[60]==63 && packet[61]==128);
check(MediaModel.inspect(packet,meta));
check(meta[0]==7 && meta[1]==4 && meta[2]==100);
check(meta[3]==3 && meta[4]==1);
check(MediaModel.decode(packet,xyz,tris));
for(0=>int i;i<9;i++) check(xyz[i]==coords[i]);
for(0=>int i;i<3;i++) check(tris[i]==indices[i]);
check(target.createMesh(xyz,tris));
check(target.meshes()==1 && target.vertices()==3);
check(target.faces(0)==1 && target.faceIndex(0,0,2)==2);
check(!MediaModel.encode(0,4,100,xyz,tris,packet));
check(!MediaModel.encode(7,-1,100,xyz,tris,packet));
check(!MediaModel.encode(7,4,-1,xyz,tris,packet));
check(!MediaModel.encode(7,4,100,xyz,[0,1,3],packet));
check(!MediaModel.encode(7,4,100,xyz,[0,-1,2],packet));
check(!MediaModel.encode(7,4,100,[0.0,1.0],tris,packet));
check(!MediaModel.encode(7,4,100,xyz,tris,[0]));
check(!MediaModel.inspect(packet,[0]));
check(!MediaModel.decode(packet,[0.0],tris));
check(!MediaModel.decode(packet,xyz,[0]));
check(MediaModel.inspect(packet,meta));
check(meta[1]==4);
int raw[64];
int genericMeta[4];
int malformed[96];
check(MediaTransport.decode(packet,genericMeta,raw));
check(MediaTransport.encode(2,7,4,100,raw,malformed));
check(!MediaModel.decode(malformed,xyz,tris));
2=>raw[4];
check(MediaTransport.encode(3,7,4,100,raw,malformed));
check(!MediaModel.inspect(malformed,meta));
1=>raw[4];
127=>raw[16];
128=>raw[17];
check(MediaTransport.encode(3,7,4,100,raw,malformed));
check(!MediaModel.decode(malformed,xyz,tris));
0=>raw[16];
0=>raw[17];
3=>raw[63];
check(MediaTransport.encode(3,7,4,100,raw,malformed));
check(!MediaModel.inspect(malformed,meta));
check(xyz[0]==0.0 && tris[2]==2);
MediaSession server;
MediaSession client;
check(server.configure(4,128));
check(client.configure(4,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
int got[96];
check(server.receivePacket(got));
check(MediaModel.decode(got,xyz,tris));
check(target.createMesh(xyz,tris));
check(target.vertexAt(0,2,2)==-0.5);
check(server.sendPacket(got));
for(0=>int i;i<100000 && !client.packetSize();i++) { server.poll(); client.poll(); }
check(client.receivePacket(got));
check(MediaModel.inspect(got,meta));
check(meta[0]==7 && meta[3]==3);
server.close();client.close();
""",71,p)


def transport_graphics():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int rasterPacket[52];
int fragPacket[68];
int modelPacket[96];
"<svg xmlns='http://www.w3.org/2000/svg'/>" => string markup;
int vectorPacket[MediaVector.packetSize(markup.length())];
int metadata[6];
check(MediaRaster.encode(1,0,100,1,1,[1,2,3,4],rasterPacket));
check(MediaRasterFragment.encode(2,0,100,1,1,0,0,[5,6,7,8],fragPacket));
check(MediaVector.encode(3,0,100,markup,vectorPacket));
check(MediaModel.encode(4,0,100,[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2],modelPacket));
check(MediaGraphics.inspect(rasterPacket,metadata)==1);
check(metadata[0]==1 && metadata[1]==1 && metadata[2]==0 && metadata[3]==100 && metadata[4]==1 && metadata[5]==1);
check(MediaGraphics.inspect(fragPacket,metadata)==2);
check(metadata[0]==2 && metadata[1]==2 && metadata[4]==1 && metadata[5]==1);
check(MediaGraphics.inspect(vectorPacket,metadata)==3);
check(metadata[0]==3 && metadata[1]==3 && metadata[4]==markup.length() && metadata[5]==0);
check(MediaGraphics.inspect(modelPacket,metadata)==4);
check(metadata[0]==4 && metadata[1]==4 && metadata[4]==3 && metadata[5]==1);
check(!MediaGraphics.inspect(modelPacket,[0]));
int midiPacket[40];
check(MediaMIDI.encode(8,0,100,144,60,100,midiPacket));
check(!MediaGraphics.inspect(midiPacket,metadata));
check(metadata[0]==4 && metadata[1]==4);
int malformed[52];
check(MediaTransport.encode(1,1,0,100,[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],malformed));
check(!MediaGraphics.inspect(malformed,metadata));
check(metadata[0]==4);
// Construct uint32 boundaries at runtime: ChucK decimal tokens use atoi.
65536 * 65536 => int exhausted;
exhausted - 1 => int lastIndex;
MediaRasterStream rx;
check(rx.configure(2,lastIndex,lastIndex,0));
int lastFrag[68];
check(MediaRasterFragment.encode(2,lastIndex,100,2,1,lastIndex,0,[5,6,7,8],lastFrag));
check(!rx.push(lastFrag));
check(rx.error()==6 && rx.receivedPixels()==0);
check(MediaRasterFragment.encode(2,lastIndex,100,1,1,lastIndex,0,[5,6,7,8],lastFrag));
check(rx.push(lastFrag));
int pixels[4];
check(rx.take(pixels));
check(rx.nextSequence()==exhausted && rx.nextImage()==exhausted);
check(!rx.push(fragPacket));
check(rx.error()==6);
check(rx.configure(2,0,0,0));
MediaSession server;
MediaSession client;
check(server.configure(7,256));
check(client.configure(7,256));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
check(server.mediaMask()==7 && client.mediaMask()==7);
check(!client.sendPacket(midiPacket));
[rasterPacket,fragPacket,vectorPacket,modelPacket] @=> int packets[][];
for(0=>int j;j<4;j++) {
    check(client.sendPacket(packets[j]));
    for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
    check(server.packetSize()==packets[j].size());
    int got[packets[j].size()];
    check(server.receivePacket(got));
    check(MediaGraphics.inspect(got,metadata)==j+1);
    check(metadata[1]==j+1 && metadata[3]==100);
    if(j==0) {
        check(MediaRaster.decode(got,pixels));
        check(pixels[0]==1 && pixels[3]==4);
    } else if(j==1) {
        check(rx.push(got));
        check(rx.take(pixels));
        check(pixels[0]==5 && pixels[3]==8);
    } else if(j==2) {
        check(MediaVector.decode(got)==markup);
    } else {
        float xyz[9]; int tris[3];
        check(MediaModel.decode(got,xyz,tris));
        check(xyz[3]==1.0 && tris[2]==2);
    }
    check(server.sendPacket(got));
    for(0=>int i;i<100000 && !client.packetSize();i++) { server.poll(); client.poll(); }
    check(client.receivePacket(got));
    check(MediaGraphics.inspect(got,metadata)==j+1);
}
server.close();client.close();
""",78,p)


def transport_video_frame():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
check(MediaVideoFrame.packetSize(1,1)==52);
check(MediaVideoFrame.packetSize(2,2)==64);
check(MediaVideoFrame.packetSize(0,1)==0);
check(MediaVideoFrame.packetSize(1,0)==0);
check(MediaVideoFrame.packetSize(-1,1)==0);
check(MediaVideoFrame.packetSize(1,-1)==0);
check(MediaVideoFrame.packetSize(512,512)==0);
check(MediaVideoFrame.packetSize(262140,1)==1048608);
check(MediaVideoFrame.packetSize(262141,1)==0);
[0,1,2,255,10,20,30,40,50,60,70,80,90,100,110,120] @=> int rgba[];
int packet[64];
int meta[5];
int decoded[16];
check(MediaVideoFrame.encode(9,7,123456,2,2,rgba,packet));
check(packet[5]==6);
check(packet[32]==67 && packet[33]==75 && packet[34]==86 && packet[35]==70);
check(packet[36]==1 && packet[37]==1 && packet[38]==0 && packet[39]==0);
check(packet[43]==2 && packet[47]==2);
check(MediaVideoFrame.inspect(packet,meta));
check(meta[0]==9 && meta[1]==7 && meta[2]==123456);
check(meta[3]==2 && meta[4]==2);
check(MediaVideoFrame.decode(packet,decoded));
for(0=>int i;i<16;i++) check(decoded[i]==rgba[i]);
check(!MediaVideoFrame.encode(0,7,123456,2,2,rgba,packet));
check(!MediaVideoFrame.encode(-1,7,123456,2,2,rgba,packet));
65536*65536=>int uintLimit;
check(!MediaVideoFrame.encode(uintLimit-1,7,123456,2,2,rgba,packet));
check(!MediaVideoFrame.encode(9,-1,123456,2,2,rgba,packet));
check(!MediaVideoFrame.encode(9,uintLimit,123456,2,2,rgba,packet));
check(!MediaVideoFrame.encode(9,7,-1,2,2,rgba,packet));
check(!MediaVideoFrame.encode(9,7,123456,1,2,rgba,packet));
check(!MediaVideoFrame.encode(9,7,123456,2,2,[1,2,3,4],packet));
check(!MediaVideoFrame.encode(9,7,123456,2,2,rgba,[0]));
256=>rgba[0];
check(!MediaVideoFrame.encode(9,7,123456,2,2,rgba,packet));
0=>rgba[0];
-1=>rgba[0];
check(!MediaVideoFrame.encode(9,7,123456,2,2,rgba,packet));
0=>rgba[0];
check(MediaVideoFrame.inspect(packet,meta));
check(meta[1]==7);
check(!MediaVideoFrame.inspect(packet,[0]));
check(!MediaVideoFrame.decode(packet,[0]));
check(!MediaRaster.inspect(packet,meta));
int raster[64];
check(MediaRaster.encode(9,7,123456,2,2,rgba,raster));
check(!MediaVideoFrame.inspect(raster,meta));
check(!MediaVideoFrame.decode(raster,decoded));
packet[63]^1=>packet[63];
check(!MediaVideoFrame.inspect(packet,meta));
check(!MediaVideoFrame.decode(packet,decoded));
check(meta[0]==9 && decoded[15]==120);
packet[63]^1=>packet[63];
check(MediaVideoFrame.inspect(packet,meta));
int payload[32];
int outer[4];
check(MediaTransport.decode(packet,outer,payload));
int malformed[64];
1=>payload[6];
check(MediaTransport.encode(6,9,7,123456,payload,malformed));
check(!MediaVideoFrame.inspect(malformed,meta));
0=>payload[6];
2=>payload[4];
check(MediaTransport.encode(6,9,7,123456,payload,malformed));
check(!MediaVideoFrame.inspect(malformed,meta));
1=>payload[4];
0=>payload[11];
check(MediaTransport.encode(6,9,7,123456,payload,malformed));
check(!MediaVideoFrame.inspect(malformed,meta));
2=>payload[11];
check(MediaTransport.encode(1,9,7,123456,payload,malformed));
check(!MediaVideoFrame.inspect(malformed,meta));
MediaSession server;
MediaSession client;
check(server.configure(32,128));
check(client.configure(33,256));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
check(server.mediaMask()==32 && client.mediaMask()==32);
check(server.payloadLimit()==128 && client.payloadLimit()==128);
check(!client.sendPacket(raster));
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
check(server.packetSize()==64);
int got[64];
check(server.receivePacket(got));
check(MediaVideoFrame.inspect(got,meta));
check(meta[0]==9 && meta[1]==7 && meta[2]==123456);
check(MediaVideoFrame.decode(got,decoded));
for(0=>int i;i<16;i++) check(decoded[i]==rgba[i]);
check(server.sendPacket(got));
for(0=>int i;i<100000 && !client.packetSize();i++) { server.poll(); client.poll(); }
check(client.receivePacket(got));
check(MediaVideoFrame.inspect(got,meta));
check(MediaVideoFrame.decode(got,decoded));
check(decoded[0]==0 && decoded[15]==120);
server.close();client.close();
""",102,p)


def transport_video_stream():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
check(MediaVideoFragment.packetSize(1)==68);
check(MediaVideoFragment.packetSize(2)==72);
check(MediaVideoFragment.packetSize(0)==0);
check(MediaVideoFragment.packetSize(-1)==0);
check(MediaVideoFragment.packetSize(262136)==1048608);
check(MediaVideoFragment.packetSize(262137)==0);
int a[68]; int b[68]; int c[68]; int bad[68];
[1,2,3,4] @=> int px[];
[5,6,7,8] @=> int py[];
check(MediaVideoFragment.encode(9,10,100,2,1,4,0,px,a));
check(MediaVideoFragment.encode(9,11,100,2,1,4,1,py,b));
check(MediaVideoFragment.encode(9,12,200,1,1,5,0,py,c));
check(a[5]==6 && a[32]==67 && a[33]==75 && a[34]==86 && a[35]==83);
check(!MediaVideoFragment.encode(9,10,100,2,1,4,2,px,bad));
check(!MediaVideoFragment.encode(9,10,100,4097,4096,4,0,px,bad));
check(!MediaVideoFragment.encode(9,10,100,2,1,4,0,[256,0,0,0],bad));
check(!MediaVideoFragment.encode(9,10,100,2,1,4,0,[1,2,3],bad));
MediaVideoStream rx;
int out[8]; int small[4];
check(!rx.push(a));
check(rx.error()==1);
check(!rx.configure(0,10,4,0));
check(rx.configure(9,10,4,100));
check(rx.configured() && !rx.ready());
check(rx.nextSequence()==10 && rx.nextFrame()==4);
check(!rx.push(b));
check(rx.error()==3 && rx.receivedPixels()==0);
check(rx.push(a));
check(rx.receivedPixels()==1 && !rx.ready());
check(rx.width()==2 && rx.height()==1 && rx.timestamp()==100);
check(rx.nextSequence()==11 && rx.nextFrame()==4);
check(!rx.take(out));
check(rx.error()==5);
check(!rx.push(a));
check(rx.error()==3);
check(MediaVideoFragment.encode(9,11,101,2,1,4,1,py,bad));
check(!rx.push(bad));
check(rx.error()==4);
check(MediaVideoFragment.encode(9,11,100,1,2,4,1,py,bad));
check(!rx.push(bad));
check(rx.error()==4);
check(rx.receivedPixels()==1 && rx.nextSequence()==11);
check(rx.push(b));
check(rx.ready() && rx.completed()==1 && rx.pixelBytes()==8);
check(!rx.push(c));
check(rx.error()==5);
check(!rx.take(small));
check(rx.ready());
check(rx.take(out));
for(0=>int i;i<8;i++) check(out[i]==i+1);
check(!rx.ready() && rx.nextFrame()==5 && rx.nextSequence()==12);
check(MediaVideoFragment.encode(9,12,100,1,1,5,0,py,bad));
check(!rx.push(bad));
check(rx.error()==4);
check(rx.push(c));
check(rx.take(small));
check(small[0]==5 && small[3]==8);
check(rx.completed()==2 && rx.timestamp()==200);
check(rx.nextFrame()==6 && rx.nextSequence()==13);
rx.clear();
check(!rx.configured() && !rx.ready() && rx.completed()==0);
65536*65536=>int uintLimit;
check(rx.configure(9,uintLimit-1,uintLimit-1,0));
check(MediaVideoFragment.encode(9,uintLimit-1,100,2,1,uintLimit-1,0,px,bad));
check(!rx.push(bad));
check(rx.error()==6 && rx.receivedPixels()==0);
check(MediaVideoFragment.encode(9,uintLimit-1,100,1,1,uintLimit-1,0,px,bad));
check(rx.push(bad));
check(rx.take(small));
check(rx.nextSequence()==uintLimit && rx.nextFrame()==uintLimit);
check(!rx.push(a));
check(rx.error()==6);
check(rx.configure(9,10,4,100));
int raster[68];
check(MediaRasterFragment.encode(9,10,100,2,1,4,0,px,raster));
check(!rx.push(raster));
check(rx.error()==2);
int whole[52];
check(MediaVideoFrame.encode(9,10,100,1,1,px,whole));
check(!rx.push(whole));
check(rx.error()==2);
MediaSession server; MediaSession client;
check(server.configure(32,128));
check(client.configure(32,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
[a,b,c] @=> int packets[][];
for(0=>int j;j<3;j++) {
    check(client.sendPacket(packets[j]));
    for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
    int got[68];
    check(server.receivePacket(got));
    check(rx.push(got));
    if(j==0) check(!rx.ready());
    else if(j==1) { check(rx.take(out)); check(out[0]==1 && out[7]==8); }
    else { check(rx.take(small)); check(small[0]==5 && small[3]==8); }
}
check(rx.completed()==2);
server.close();client.close();
check(rx.configure(9,0,0,0));
int half[524288];
1=>half[0]; 77=>half[524287];
int large[524352];
check(MediaVideoFragment.encode(9,0,100,512,512,0,0,half,large));
check(rx.push(large));
check(!rx.ready() && rx.receivedPixels()==131072);
2=>half[0]; 88=>half[524287];
check(MediaVideoFragment.encode(9,1,100,512,512,0,131072,half,large));
check(rx.push(large));
check(rx.ready() && rx.pixelBytes()==1048576);
int full[1048576];
check(rx.take(full));
check(full[0]==1 && full[524287]==77 && full[524288]==2 && full[1048575]==88);
""",109,p)


def transport_video_buffer():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaVideoBuffer buf;
int a[68]; int b[68]; int c[68]; int d[68]; int e[68]; int f[68];
int out[4]; int wide[8];
check(!buf.configured());
check(!buf.push(a));
check(buf.error()==1);
check(!buf.pull(out));
check(buf.error()==1);
check(!buf.configure(0,0,0,0,2,2,12));
check(!buf.configure(9,0,0,0,0,1,12));
check(!buf.configure(9,0,0,0,257,1,12));
check(!buf.configure(9,0,0,0,2,0,12));
check(!buf.configure(9,0,0,0,2,3,12));
check(!buf.configure(9,0,0,0,2,2,4));
check(!buf.configure(9,0,0,0,2,1,3));
check(!buf.configure(9,0,0,0,2,1,67108865));
check(buf.configure(9,0,0,0,2,2,12));
check(buf.configured() && !buf.ready());
check(buf.capacity()==2 && buf.threshold()==2 && buf.budget()==12);
check(buf.available()==0 && buf.freeFrames()==2);
check(buf.bufferedBytes()==0 && buf.reservedBytes()==0);
check(MediaVideoFragment.encode(9,0,100,2,1,0,0,[1,2,3,4],a));
check(MediaVideoFragment.encode(9,1,100,2,1,0,1,[5,6,7,8],b));
check(MediaVideoFragment.encode(9,2,200,1,1,1,0,[9,10,11,12],c));
check(MediaVideoFragment.encode(9,3,300,1,1,2,0,[13,14,15,16],d));
check(MediaVideoFragment.encode(9,4,400,1,1,3,0,[17,18,19,20],e));
check(MediaVideoFragment.encode(9,5,500,1,1,4,0,[21,22,23,24],f));
check(!buf.pull(out));
check(buf.error()==8);
check(buf.push(a));
check(buf.reservedBytes()==8 && buf.bufferedBytes()==0);
check(buf.freeFrames()==1 && buf.available()==0);
check(buf.nextSequence()==1 && buf.nextFrame()==0);
check(!buf.push(a));
check(buf.error()==3 && buf.reservedBytes()==8);
check(buf.push(b));
check(buf.receivedFrames()==1 && buf.available()==1 && !buf.ready());
check(buf.bufferedBytes()==8 && buf.reservedBytes()==0);
check(buf.pixelBytes()==8 && buf.width()==2 && buf.height()==1);
check(buf.timestamp()==100 && buf.frameIndex()==0);
check(!buf.pull(wide));
check(buf.error()==8);
check(buf.push(c));
check(buf.available()==2 && buf.ready() && buf.freeFrames()==0);
check(buf.bufferedBytes()==12);
check(!buf.push(d));
check(buf.error()==7 && buf.overruns()==1);
check(buf.nextSequence()==3 && buf.nextFrame()==2);
check(!buf.pull(out));
check(buf.error()==2 && buf.available()==2);
check(buf.pull(wide));
check(wide[0]==1 && wide[7]==8);
check(buf.consumedFrames()==1 && buf.bufferedBytes()==4);
check(buf.frameIndex()==1 && buf.timestamp()==200 && buf.pixelBytes()==4);
check(buf.push(d));
check(buf.available()==2 && buf.bufferedBytes()==8);
check(buf.pull(out));
check(out[0]==9 && out[3]==12);
check(buf.pull(out));
check(out[0]==13 && out[3]==16);
check(buf.available()==0 && buf.pixelBytes()==0 && buf.ready());
check(!buf.pull(out));
check(buf.error()==9 && buf.underruns()==1 && !buf.ready());
check(!buf.pull(out));
check(buf.error()==8 && buf.underruns()==1);
check(buf.push(e));
check(!buf.ready());
check(buf.push(f));
check(buf.ready());
check(buf.pull(out));
check(out[0]==17 && out[3]==20);
check(buf.pull(out));
check(out[0]==21 && out[3]==24);
check(buf.receivedFrames()==5 && buf.consumedFrames()==5);
check(buf.configure(9,0,0,0,3,1,8));
check(buf.push(a));
check(buf.push(b));
check(!buf.push(c));
check(buf.error()==7 && buf.overruns()==1 && buf.freeFrames()==2);
check(buf.nextSequence()==2);
check(buf.pull(wide));
check(buf.push(c));
check(buf.pull(out));
check(out[0]==9);
check(buf.configure(9,0,0,0,2,1,4));
check(!buf.push(a));
check(buf.error()==2 && buf.reservedBytes()==0 && buf.nextSequence()==0);
buf.clear();
check(!buf.configured() && buf.capacity()==0 && buf.receivedFrames()==0);
check(buf.configure(9,0,0,0,2,2,12));
MediaSession server; MediaSession client;
check(server.configure(32,128));
check(client.configure(32,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
[a,b,c] @=> int packets[][];
for(0=>int j;j<3;j++) {
    check(client.sendPacket(packets[j]));
    for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
    int got[68];
    check(server.receivePacket(got));
    check(buf.push(got));
}
check(buf.ready() && buf.available()==2);
check(buf.pull(wide));
check(wide[0]==1 && wide[7]==8);
check(buf.pull(out));
check(out[0]==9 && out[3]==12);
server.close();client.close();
""",106,p)


def transport_audio_video():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaAudioVideo rx;
MediaPCMStream audio;
int p[60]; int v0[68]; int v1[68]; int v2[68]; int v3[68]; int pixels[4];
float pair[2]; float block[4];
check(!rx.configured());
check(!rx.push(p));
check(rx.error()==1);
check(!rx.configure(1,1,48000,2,1000,0,0,0,8,2,3,1,12));
check(!rx.configure(1,2,48000,2,1000,0,0,0,8,2,3,0,12));
check(rx.configure(1,2,48000,2,1000,0,0,0,8,2,3,1,12));
check(audio.configure(1,48000,2,1000,0));
check(rx.configured() && !rx.started() && !rx.ready());
check(rx.playTimestamp()==1000 && rx.channels()==2);
check(audio.encodeBlock([0.0,1.0,-1.0,0.0,0.5,-0.5],p));
check(rx.push(p));
check(rx.availableAudio()==3 && !rx.started());
check(!rx.pullAudio(pair));
check(rx.error()==5);
check(MediaVideoFragment.encode(2,0,1000,1,1,0,0,[1,2,3,4],v0));
check(MediaVideoFragment.encode(2,1,1021,1,1,1,0,[5,6,7,8],v1));
check(MediaVideoFragment.encode(2,2,1060,1,1,2,0,[9,10,11,12],v2));
check(MediaVideoFragment.encode(2,3,1061,1,1,3,0,[13,14,15,16],v3));
check(rx.push(v0));
check(rx.started() && rx.ready() && rx.videoDue());
check(rx.pendingVideo()==1 && rx.videoBytes()==4);
check(rx.videoWidth()==1 && rx.videoHeight()==1 && rx.videoIndex()==0);
check(rx.videoTimestamp()==1000 && rx.videoLateness()==0);
check(rx.audioLimit()==0);
check(!rx.pullAudio(pair));
check(rx.error()==6 && rx.consumedFrames()==0);
check(!rx.pullVideo([0]));
check(rx.error()==4 && rx.videoError()==2);
check(rx.pullVideo(pixels));
check(pixels[0]==1 && pixels[3]==4);
check(!rx.videoDue() && rx.pendingVideo()==0);
check(rx.push(v1));
check(rx.audioLimit()==2);
check(rx.pullAudio(pair));
check(pair[0]==0.0 && pair[1]==1.0);
check(rx.playTimestamp()==1020 && !rx.videoDue());
check(rx.audioLimit()==1);
check(!rx.pullAudio(block));
check(rx.error()==6 && rx.consumedFrames()==1);
check(rx.pullAudio(pair));
check(pair[0]==-1.0 && pair[1]==0.0);
check(rx.playTimestamp()==1041 && rx.videoDue());
check(rx.videoLateness()==20 && rx.videoIndex()==1);
check(rx.pullVideo(pixels));
check(pixels[0]==5 && pixels[3]==8);
check(rx.pullAudio(pair));
// PCM16 positive full scale is 32767; negative full scale is 32768.
check(Math.fabs(pair[0]-16384.0/32767.0)<0.000000001 && pair[1]==-0.5);
check(rx.playTimestamp()==1062 && rx.consumedFrames()==3);
check(rx.push(v2));
check(rx.videoDue() && rx.videoLateness()==2);
check(rx.pullVideo(pixels));
check(pixels[0]==9 && pixels[3]==12);
check(!rx.pullAudio(pair));
check(rx.error()==3 && rx.audioError()==9 && !rx.ready());
check(rx.playTimestamp()==1062 && rx.started());
check(rx.push(v3));
check(!rx.videoDue());
check(!rx.pullVideo(pixels));
check(rx.error()==7);
check(audio.encodeBlock([1.0,0.0,0.0,-1.0,0.5,0.5],p));
check(rx.push(p));
check(rx.ready() && rx.videoDue());
check(rx.videoLateness()==1);
check(rx.pullVideo(pixels));
check(pixels[0]==13 && pixels[3]==16);
check(rx.audioLimit()==3);
check(rx.pullAudio(block));
check(rx.playTimestamp()==1104 && rx.consumedFrames()==5);
check(!rx.push(v3));
check(rx.error()==4 && rx.videoError()==3);
rx.clear();
check(!rx.configured() && !rx.started());
check(rx.pendingVideo()==0 && rx.consumedFrames()==0);
check(rx.configure(1,2,48000,2,1000,0,0,0,8,2,3,1,12));
check(audio.configure(1,48000,2,1000,0));
check(audio.encodeBlock([0.0,1.0,-1.0,0.0,0.5,-0.5],p));
MediaSession server; MediaSession client;
check(server.configure(40,128));
check(client.configure(40,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) { server.poll(); client.poll(); }
check(server.connected() && client.connected());
check(client.sendPacket(v0));
for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
int got[68];
check(server.receivePacket(got));
check(rx.push(got));
check(!rx.started());
check(client.sendPacket(p));
for(0=>int i;i<100000 && !server.packetSize();i++) { client.poll(); server.poll(); }
check(server.receivePacket(p));
check(rx.push(p));
check(rx.videoDue());
check(rx.pullVideo(pixels));
check(pixels[3]==4);
check(rx.pullAudio(block));
check(rx.playTimestamp()==1041);
server.close();client.close();
""",93,p)


def transport_av_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int pcm[56]; int framePacket[52]; int fragA[68]; int fragB[68]; int nextFrag[68];
int meta[9]; int pixels[8]; int small[4]; float stereo[2]; float both[4];
check(MediaPCM.encode(1,0,0,48000,2,[0.0,1.0,-1.0,0.0],pcm));
check(MediaVideoFrame.encode(2,0,0,1,1,[1,2,3,4],framePacket));
check(MediaVideoFragment.encode(2,0,0,2,1,0,0,[1,2,3,4],fragA));
check(MediaVideoFragment.encode(2,1,0,2,1,0,1,[5,6,7,8],fragB));
check(MediaVideoFragment.encode(2,2,41,1,1,1,0,[9,10,11,12],nextFrag));
check(MediaAVPacket.inspect(pcm,meta)==1);
check(meta[0]==1 && meta[1]==1 && meta[2]==0 && meta[3]==0);
check(meta[4]==48000 && meta[5]==2 && meta[6]==2 && meta[7]==0 && meta[8]==0);
check(MediaAVPacket.inspect(framePacket,meta)==2);
check(meta[0]==2 && meta[1]==2 && meta[4]==1 && meta[5]==1 && meta[6]==0 && meta[7]==0 && meta[8]==1);
check(MediaAVPacket.inspect(fragB,meta)==3);
check(meta[0]==3 && meta[1]==2 && meta[2]==1 && meta[3]==0);
check(meta[4]==2 && meta[5]==1 && meta[6]==0 && meta[7]==1 && meta[8]==1);
check(!MediaAVPacket.inspect(fragA,[0]));
int midi[40];
check(MediaMIDI.encode(3,0,0,144,60,100,midi));
check(!MediaAVPacket.inspect(midi,meta));
check(meta[0]==3 && meta[2]==1);
fragA[67]^1=>fragA[67];
check(!MediaAVPacket.inspect(fragA,meta));
check(meta[0]==3 && meta[7]==1);
fragA[67]^1=>fragA[67];
check(MediaAVPacket.inspect(fragA,meta)==3);
MediaAudioVideo rx;
check(rx.configure(1,2,48000,2,0,0,0,0,4,2,2,1,12));
check(rx.push(pcm));
check(!rx.started());
check(!rx.push(framePacket));
check(rx.error()==4 && rx.videoError()==2);
check(rx.push(fragA));
check(!rx.started());
check(rx.push(fragB));
check(rx.started() && rx.videoDue());
check(rx.pullVideo(pixels));
check(pixels[0]==1 && pixels[7]==8);
check(rx.push(nextFrag));
check(rx.audioLimit()==2);
float tooMany[6];
check(!rx.pullAudio(tooMany));
check(rx.error()==6 && rx.ready() && rx.consumedFrames()==0);
check(rx.pullAudio(both));
check(rx.playTimestamp()==41 && rx.videoDue());
check(rx.pullVideo(small));
check(small[0]==9 && small[3]==12);
check(!rx.pullAudio(stereo));
check(rx.error()==3 && rx.audioError()==9 && !rx.ready());
check(rx.playTimestamp()==41);
check(MediaPCM.encode(1,1,41,48000,2,[1.0,0.0,0.0,-1.0],pcm));
check(rx.push(pcm));
check(rx.ready() && rx.audioLimit()==2);
check(rx.pullAudio(both));
check(rx.playTimestamp()==83 && rx.consumedFrames()==4);
check(both[0]==1.0 && both[3]==-1.0);
rx.clear();
check(rx.configure(1,2,48000,2,0,0,0,0,4,2,2,1,12));
check(MediaPCM.encode(1,0,0,48000,2,[0.0,1.0,-1.0,0.0],pcm));
MediaSession server; MediaSession client;
check(server.configure(40,128));
check(client.configure(40,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) {server.poll();client.poll();}
check(server.connected() && client.connected());
check(server.mediaMask()==40 && client.mediaMask()==40);
[fragA,pcm,fragB,nextFrag] @=> int packets[][];
for(0=>int j;j<4;j++) {
    check(client.sendPacket(packets[j]));
    for(0=>int i;i<100000 && !server.packetSize();i++) {client.poll();server.poll();}
    int got[packets[j].size()];
    check(server.receivePacket(got));
    if(j==1) check(MediaAVPacket.inspect(got,meta)==1);
    else check(MediaAVPacket.inspect(got,meta)==3);
    check(rx.push(got));
}
check(rx.ready() && rx.pendingVideo()==2 && rx.videoDue());
check(rx.pullVideo(pixels));
check(pixels[7]==8);
check(rx.pullAudio(both));
check(rx.videoDue() && rx.playTimestamp()==41);
check(rx.pullVideo(small));
check(small[3]==12 && rx.pendingVideo()==0);
server.close();client.close();
""",80,p)


def transport_text():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
"Ciao, 世界! é 😀" => string message;
int packet[MediaText.packetSize(message.length())];
int meta[4];
check(MediaText.packetSize(0)==0);
check(MediaText.packetSize(-1)==0);
check(MediaText.packetSize(1048564)==1048608);
check(MediaText.packetSize(1048565)==0);
check(packet.size()==44+message.length());
check(MediaText.encode(9,7,123,message,packet));
check(packet[5]==7);
check(packet[32]==67 && packet[33]==75 && packet[34]==84 && packet[35]==88);
check(packet[36]==1 && packet[37]==1 && packet[38]==0 && packet[39]==0);
check(MediaText.inspect(packet,meta));
check(meta[0]==9 && meta[1]==7 && meta[2]==123 && meta[3]==message.length());
check(MediaText.decode(packet)==message);
check(!MediaText.encode(0,7,123,message,packet));
check(!MediaText.encode(9,-1,123,message,packet));
check(!MediaText.encode(9,7,-1,message,packet));
65536*65536=>int uintLimit;
check(!MediaText.encode(uintLimit-1,7,123,message,packet));
check(!MediaText.encode(9,uintLimit,123,message,packet));
check(!MediaText.encode(9,7,123,"",packet));
check(!MediaText.encode(9,7,123,message,[0]));
check(!MediaText.inspect(packet,[0]));
check(MediaText.decode(packet)==message);
packet[44]^1=>packet[44];
check(!MediaText.inspect(packet,meta));
check(MediaText.decode(packet)=="");
check(meta[0]==9 && meta[1]==7);
packet[44]^1=>packet[44];
check(MediaText.inspect(packet,meta));
int raw[12+message.length()];
int outer[4];
int malformed[packet.size()];
check(MediaTransport.decode(packet,outer,raw));
check(MediaTransport.encode(2,9,7,123,raw,malformed));
check(!MediaText.inspect(malformed,meta));
2=>raw[4];
check(MediaTransport.encode(7,9,7,123,raw,malformed));
check(!MediaText.inspect(malformed,meta));
1=>raw[4];
1=>raw[6];
check(MediaTransport.encode(7,9,7,123,raw,malformed));
check(!MediaText.inspect(malformed,meta));
0=>raw[6];
0=>raw[12];
check(MediaTransport.encode(7,9,7,123,raw,malformed));
check(MediaText.decode(malformed)=="");
192=>raw[12];128=>raw[13];
check(MediaTransport.encode(7,9,7,123,raw,malformed));
check(!MediaText.inspect(malformed,meta));
237=>raw[12];160=>raw[13];128=>raw[14];
check(MediaTransport.encode(7,9,7,123,raw,malformed));
check(!MediaText.inspect(malformed,meta));
244=>raw[12];144=>raw[13];128=>raw[14];128=>raw[15];
check(MediaTransport.encode(7,9,7,123,raw,malformed));
check(!MediaText.inspect(malformed,meta));
[67,75,84,88,1,1,0,0,0,0,0,1,195] @=> int truncated[];
int shortPacket[45];
check(MediaTransport.encode(7,9,8,124,truncated,shortPacket));
check(!MediaText.inspect(shortPacket,meta));
[67,75,84,88,1,1,0,0,0,0,0,4,240,159,152,128] @=> int emojiBytes[];
int emojiPacket[48];
check(MediaTransport.encode(7,9,8,124,emojiBytes,emojiPacket));
check(MediaText.inspect(emojiPacket,meta));
check(meta[3]==4 && MediaText.decode(emojiPacket)=="😀");
int vectorPacket[MediaVector.packetSize(message.length())];
check(MediaVector.encode(9,7,123,message,vectorPacket));
check(!MediaText.inspect(vectorPacket,meta));
check(!MediaVector.inspect(packet,meta));
MediaSession server; MediaSession client;
check(server.configure(64,1024));
check(client.configure(66,1024));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++) {server.poll();client.poll();}
check(server.connected() && client.connected());
check(server.mediaMask()==64 && client.mediaMask()==64);
check(!client.sendPacket(vectorPacket));
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++) {client.poll();server.poll();}
int got[packet.size()];
check(server.receivePacket(got));
check(MediaText.inspect(got,meta));
check(MediaText.decode(got)==message);
check(server.sendPacket(got));
for(0=>int i;i<100000 && !client.packetSize();i++) {server.poll();client.poll();}
check(client.receivePacket(got));
check(MediaText.decode(got)==message);
server.close();client.close();
""",63,p)


def transport_text_fragments():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
"A😀éZ" => string message;
int a[MediaTextFragment.packetSize(3)];
int b[MediaTextFragment.packetSize(message.length()-3)];
int wrong[b.size()];
int meta[7];
MediaTextAssembler rx;
check(MediaTextFragment.packetSize(0)==0);
check(MediaTextFragment.packetSize(-1)==0);
check(MediaTextFragment.packetSize(1048556)==1048608);
check(MediaTextFragment.packetSize(1048557)==0);
check(a.size()==55);
check(MediaTextFragment.encode(9,10,123,10,0,3,message,a));
check(MediaTextFragment.encode(9,11,123,10,3,message.length()-3,message,b));
check(MediaTextFragment.inspect(a,meta));
check(meta[0]==9 && meta[1]==10 && meta[2]==123 && meta[3]==10);
check(meta[4]==message.length() && meta[5]==0 && meta[6]==3);
check(!MediaTextFragment.inspect(a,[0]));
check(MediaText.decode(a)=="");
check(!MediaTextFragment.encode(0,10,123,10,0,3,message,a));
check(!MediaTextFragment.encode(9,10,123,10,1,3,message,a));
check(!MediaTextFragment.encode(9,10,123,10,0,3,message,[0]));
check(!rx.ready() && rx.size()==0 && rx.text()=="");
check(rx.push(b)==0);
check(rx.push(a)==1);
check(!rx.ready() && rx.size()==3 && rx.text()=="");
check(rx.push(a)==0);
check(MediaTextFragment.encode(9,12,123,10,3,message.length()-3,message,wrong));
check(rx.push(wrong)==0);
check(MediaTextFragment.encode(8,11,123,10,3,message.length()-3,message,wrong));
check(rx.push(wrong)==0);
check(MediaTextFragment.encode(9,11,124,10,3,message.length()-3,message,wrong));
check(rx.push(wrong)==0);
b[52]^1=>b[52];
check(rx.push(b)==0);
b[52]^1=>b[52];
check(rx.size()==3);
check(rx.push(b)==2);
check(rx.ready() && rx.size()==message.length());
check(rx.text()==message);
check(rx.push(a)==0);
rx.reset();
check(!rx.ready() && rx.size()==0 && rx.text()=="");
check(rx.push(a)==1);
check(rx.push(b)==2);
check(rx.text()==message);
rx.reset();
int single[MediaTextFragment.packetSize(message.length())];
check(MediaTextFragment.encode(9,12,125,12,0,message.length(),message,single));
check(rx.push(single)==2);
check(rx.text()==message);
rx.reset();
MediaSession server; MediaSession client;
check(server.configure(64,1024));
check(client.configure(64,1024));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(client.sendPacket(a));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
int gotA[a.size()];
check(server.receivePacket(gotA));
check(rx.push(gotA)==1);
for(0=>int i;i<100000 && client.sendPending();i++){client.poll();server.poll();}
check(client.sendPacket(b));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
int gotB[b.size()];
check(server.receivePacket(gotB));
check(rx.push(gotB)==2);
check(rx.text()==message);
server.close();client.close();
""",52,p)


def transport_text_buffer():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaTextBuffer rx;
"hello" => string msg;
"A😀Z" => string unicode;
int a[MediaText.packetSize(msg.length())];
int b[MediaTextFragment.packetSize(2)];
int c[MediaTextFragment.packetSize(unicode.length()-2)];
int d[MediaText.packetSize(1)];
int bad[d.size()];
check(MediaText.encode(9,10,100,msg,a));
check(MediaTextFragment.encode(9,11,200,11,0,2,unicode,b));
check(MediaTextFragment.encode(9,12,200,11,2,unicode.length()-2,unicode,c));
check(MediaText.encode(9,13,300,"x",d));
check(!rx.push(a));
check(!rx.advance(0));
check(!rx.configure(0,10,50,2,20));
check(!rx.configure(9,10,50,257,20));
check(!rx.configure(9,10,50,2,0));
check(rx.configure(9,10,50,2,20));
check(rx.nextSequence()==10);
check(!rx.ready() && rx.pull()=="");
check(!rx.push(b));
check(rx.push(a));
check(rx.available()==1 && rx.bufferedBytes()==msg.length());
check(rx.timestamp()==100 && rx.nextSequence()==11);
check(!rx.push(a));
check(rx.push(b));
check(rx.reservedBytes()==unicode.length() && rx.available()==1);
check(rx.nextSequence()==12);
check(!rx.push(d));
check(rx.push(c));
check(rx.reservedBytes()==0 && rx.available()==2);
check(rx.bufferedBytes()==msg.length()+unicode.length());
check(!rx.push(d));
check(rx.nextSequence()==13);
check(rx.advance(149));
check(!rx.ready() && rx.pull()=="");
check(rx.advance(150));
check(rx.ready());
check(rx.pull()==msg);
check(rx.available()==1 && rx.timestamp()==200);
check(!rx.ready());
check(!rx.advance(149));
check(rx.push(d));
check(rx.advance(249));
check(!rx.ready());
check(rx.advance(250));
check(rx.pull()==unicode);
check(rx.bufferedBytes()==1 && rx.available()==1);
check(rx.advance(350));
check(rx.pull()=="x");
check(!rx.ready() && rx.available()==0 && rx.bufferedBytes()==0);
check(MediaText.encode(9,14,299,"z",bad));
check(!rx.push(bad));
check(MediaText.encode(8,14,400,"z",bad));
check(!rx.push(bad));
check(MediaText.encode(9,14,400,"z",bad));
check(rx.push(bad));
check(rx.advance(450));
check(rx.pull()=="z");
check(rx.configure(9,11,0,1,unicode.length()-1));
check(!rx.push(b));
check(rx.reservedBytes()==0 && rx.nextSequence()==11);
check(rx.configure(9,11,0,1,unicode.length()));
check(rx.push(b));
check(rx.advance(200));
check(!rx.ready());
check(rx.push(c));
check(rx.ready() && rx.pull()==unicode);
rx.clear();
check(rx.available()==0 && rx.reservedBytes()==0 && !rx.push(a));
check(rx.configure(9,10,0,1,20));
check(rx.advance(100));
check(rx.push(a) && rx.ready());
check(rx.pull()==msg);
""",65,p)


def transport_heterogeneous():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int raster[52]; int rasterFrag[68]; int model[96];
"<svg xmlns='http://www.w3.org/2000/svg'/>" => string markup;
int vector[MediaVector.packetSize(markup.length())];
int pcm[56]; int midi[40]; int video[52]; int videoFrag[68];
"Hi😀" => string msg;
int textPacket[MediaText.packetSize(msg.length())];
int textA[MediaTextFragment.packetSize(3)];
int textB[MediaTextFragment.packetSize(msg.length()-3)];
int meta[6];
check(MediaRaster.encode(1,0,100,1,1,[1,2,3,4],raster));
check(MediaRasterFragment.encode(1,1,101,1,1,0,0,[5,6,7,8],rasterFrag));
check(MediaVector.encode(2,0,90,markup,vector));
check(MediaModel.encode(3,0,80,[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2],model));
check(MediaPCM.encode(4,0,70,48000,2,[0.0,1.0,-1.0,0.0],pcm));
check(MediaMIDI.encode(5,0,60,144,60,100,midi));
check(MediaVideoFrame.encode(6,0,50,1,1,[1,2,3,4],video));
check(MediaVideoFragment.encode(6,1,51,1,1,0,0,[5,6,7,8],videoFrag));
check(MediaText.encode(7,0,40,msg,textPacket));
check(MediaTextFragment.encode(7,1,41,1,0,3,msg,textA));
check(MediaTextFragment.encode(7,2,41,1,3,msg.length()-3,msg,textB));
[raster,rasterFrag,vector,model,pcm,midi,video,videoFrag,textPacket,textA,textB] @=> int packets[][];
[1,2,3,4,5,6,7,8,9,10,10] @=> int kinds[];
[1,1,2,3,4,5,6,6,7,7,7] @=> int types[];
for(0=>int j;j<11;j++){
    check(MediaPacket.inspect(packets[j],meta)==kinds[j]);
    check(meta[0]==kinds[j] && meta[1]==types[j] && meta[2]==types[j]);
    check(meta[5]==packets[j].size()-32);
}
check(!MediaPacket.inspect(raster,[0]));
raster[51]^1=>raster[51];
check(!MediaPacket.inspect(raster,meta));
raster[51]^1=>raster[51];
int malformed[36];
check(MediaTransport.encode(7,7,0,40,[1,2,3,4],malformed));
check(!MediaPacket.inspect(malformed,meta));
MediaRouter rx;
check(!rx.addStream(1,1,0,0));
check(!rx.configure(0));
check(rx.configure(64));
check(!rx.addStream(1,1,0,0));
check(rx.configure(127));
for(1=>int j;j<=7;j++) check(rx.addStream(j,j,0,0));
check(rx.streams()==7);
check(!rx.addStream(1,2,0,0));
check(!rx.route(textB,meta));
check(!rx.route(raster,[0]));
check(rx.nextSequence(1)==0);
MediaSession server; MediaSession client;
check(server.configure(127,256));
check(client.configure(127,512));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(server.mediaMask()==127 && client.mediaMask()==127);
[0,9,2,4,5,6,3,1,7,8,10] @=> int order[];
// Preserve text stream order while interleaving unrelated streams.
8=>order[1];9=>order[9];
MediaTextBuffer tb;
check(tb.configure(7,0,0,4,64));
for(0=>int j;j<11;j++){
    order[j]=>int k;
    for(0=>int i;i<100000 && client.sendPending();i++){client.poll();server.poll();}
    check(client.sendPacket(packets[k]));
    for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
    int got[packets[k].size()];
    check(server.receivePacket(got));
    check(rx.route(got,meta)==kinds[k]);
    check(meta[2]==types[k] && meta[0]==kinds[k]);
    if(types[k]==7) check(tb.push(got));
}
check(rx.packets(1)==2 && rx.packets(7)==3);
check(rx.nextSequence(7)==3 && rx.nextSequence(4)==1);
check(!rx.route(textB,meta));
check(tb.available()==2);
check(tb.advance(40));
check(tb.pull()==msg && !tb.ready());
check(tb.advance(41));
check(tb.pull()==msg && tb.available()==0);
rx.clear();
check(rx.streams()==0 && !rx.route(raster,meta));
server.close();client.close();
""",129,p)


def transport_raster_lossless():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int pixels[520]; int restored[520];
for(0=>int i;i<130;i++){ 17=>pixels[4*i]; 99=>pixels[4*i+1]; 255=>pixels[4*i+2]; 3=>pixels[4*i+3]; }
check(MediaRasterCompressed.packetSize(130,1,pixels)==58);
int packet[MediaRasterCompressed.packetSize(130,1,pixels)];
int meta[5]; int routeMeta[6];
check(MediaRasterCompressed.packetSize(0,1,pixels)==0);
check(MediaRasterCompressed.packetSize(130,2,pixels)==0);
check(MediaRasterCompressed.packetSize(-1,1,pixels)==0);
check(MediaRasterCompressed.encode(1,0,100,130,1,pixels,packet));
check(packet[32]==67 && packet[33]==75 && packet[34]==82 && packet[35]==67);
check(packet[48]==255 && packet[53]==129);
check(MediaRasterCompressed.inspect(packet,meta));
check(meta[0]==1 && meta[1]==0 && meta[2]==100 && meta[3]==130 && meta[4]==1);
check(MediaRasterCompressed.decode(packet,restored));
1=>int identical;
for(0=>int i;i<pixels.size();i++) if(pixels[i]!=restored[i]) 0=>identical;
check(identical);
check(!MediaRasterCompressed.decode(packet,[0]));
check(!MediaRasterCompressed.inspect(packet,[0]));
check(!MediaRasterCompressed.encode(0,0,100,130,1,pixels,packet));
check(!MediaRasterCompressed.encode(1,-1,100,130,1,pixels,packet));
check(!MediaRasterCompressed.encode(1,0,-1,130,1,pixels,packet));
check(!MediaRasterCompressed.encode(1,0,100,130,1,pixels,[0]));
256=>pixels[0];
check(MediaRasterCompressed.packetSize(130,1,pixels)==0);
17=>pixels[0];
check(MediaGraphics.inspect(packet,routeMeta)==5);
check(MediaPacket.inspect(packet,routeMeta)==11);
check(routeMeta[0]==11 && routeMeta[1]==1 && routeMeta[2]==1 && routeMeta[5]==26);
MediaRouter router;
check(router.configure(1));
check(router.addStream(1,1,0,0));
check(router.route(packet,routeMeta)==11);
check(!router.route(packet,routeMeta));
packet[49]^1=>packet[49];
check(!MediaRasterCompressed.inspect(packet,meta));
packet[49]^1=>packet[49];
int raw[26]; int outer[4]; int malformed[58];
check(MediaTransport.decode(packet,outer,raw));
127=>raw[16];
check(MediaTransport.encode(1,1,0,100,raw,malformed));
check(!MediaRasterCompressed.inspect(malformed,meta));
255=>raw[16]; 130=>raw[21];
check(MediaTransport.encode(1,1,0,100,raw,malformed));
check(!MediaRasterCompressed.inspect(malformed,meta));
129=>raw[21]; 1=>raw[6];
check(MediaTransport.encode(1,1,0,100,raw,malformed));
check(!MediaRasterCompressed.inspect(malformed,meta));
[1,2,3,4,5,6,7,8,9,10,11,12] @=> int literal[];
int lp[MediaRasterCompressed.packetSize(3,1,literal)];
int output[12];
check(lp.size()==61);
check(MediaRasterCompressed.encode(1,1,101,3,1,literal,lp));
check(lp[48]==2);
check(MediaRasterCompressed.decode(lp,output));
1=>identical;
for(0=>int i;i<12;i++) if(literal[i]!=output[i]) 0=>identical;
check(identical);
check(router.route(lp,routeMeta)==11);
MediaSession server; MediaSession client;
check(server.configure(1,128));
check(client.configure(1,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
int got[packet.size()];
check(server.receivePacket(got));
check(MediaRasterCompressed.decode(got,restored));
1=>identical;
for(0=>int i;i<pixels.size();i++) if(pixels[i]!=restored[i]) 0=>identical;
check(identical);
server.close();client.close();
""",49,p)


def transport_raster_png():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
[255,0,0,255,0,255,0,0,0,0,255,128,12,34,56,78] @=> int pixels[];
int recovered[16]; int meta[5]; int routeMeta[6];
check(MediaRasterPng.packetSize(0,2,pixels)==0);
check(MediaRasterPng.packetSize(2,3,pixels)==0);
check(MediaRasterPng.packetSize(-1,2,pixels)==0);
MediaRasterPng.packetSize(2,2,pixels)=>int size;
check(size>56);
int packet[size];
check(MediaRasterPng.encode(1,0,100,2,2,pixels,packet));
check(packet[32]==67 && packet[33]==75 && packet[34]==80 && packet[35]==78);
check(packet[48]==137 && packet[49]==80 && packet[50]==78 && packet[51]==71);
check(MediaRasterPng.inspect(packet,meta));
check(meta[0]==1 && meta[1]==0 && meta[2]==100 && meta[3]==2 && meta[4]==2);
check(MediaRasterPng.decode(packet,recovered));
for(0=>int i;i<16;i++) check(recovered[i]==pixels[i]);
check(!MediaRasterPng.decode(packet,[0]));
check(!MediaRasterPng.inspect(packet,[0]));
check(!MediaRasterPng.encode(0,0,100,2,2,pixels,packet));
check(!MediaRasterPng.encode(1,-1,100,2,2,pixels,packet));
check(!MediaRasterPng.encode(1,0,-1,2,2,pixels,packet));
check(!MediaRasterPng.encode(1,0,100,2,2,pixels,[0]));
check(MediaGraphics.inspect(packet,routeMeta)==6);
check(MediaPacket.inspect(packet,routeMeta)==12);
check(routeMeta[0]==12 && routeMeta[1]==1 && routeMeta[2]==1 && routeMeta[5]==size-32);
MediaRouter router;
check(router.configure(1));
check(router.addStream(1,1,0,0));
check(router.route(packet,routeMeta)==12);
check(!router.route(packet,routeMeta));
packet[48]^1=>packet[48];
check(!MediaRasterPng.inspect(packet,meta));
packet[48]^1=>packet[48];
int raw[size-32]; int outer[4]; int malformed[size];
check(MediaTransport.decode(packet,outer,raw));
raw[11]=>int widthByte;
3=>raw[11];
check(MediaTransport.encode(1,1,0,100,raw,malformed));
check(!MediaRasterPng.inspect(malformed,meta));
widthByte=>raw[11];
raw[16]^1=>raw[16];
check(MediaTransport.encode(1,1,0,100,raw,malformed));
check(!MediaRasterPng.inspect(malformed,meta));
raw[16]^1=>raw[16];
int trailing[size-31];
for(0=>int i;i<raw.size();i++) raw[i]=>trailing[i];
int extra[size+1];
check(MediaTransport.encode(1,1,0,100,trailing,extra));
check(!MediaRasterPng.inspect(extra,meta));
MediaSession server; MediaSession client;
check(server.configure(1,1048576));
check(client.configure(1,1048576));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(client.sendPacket(packet));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
int got[size];
check(server.receivePacket(got));
check(MediaRasterPng.decode(got,recovered));
1=>int identical;
for(0=>int i;i<16;i++) if(pixels[i]!=recovered[i]) 0=>identical;
check(identical);
server.close();client.close();
""",57,p)


def transport_raster_photo():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
[90,90,90,255,90,90,90,255,90,90,90,255,90,90,90,255] @=> int opaque[];
[255,0,0,0,0,255,0,128,0,0,255,255,12,34,56,78] @=> int alpha[];
int decoded[16]; int jm[5]; int wm[6]; int meta[6];
check(MediaRasterJpeg.packetSize(2,2,0,opaque)==0);
check(MediaRasterJpeg.packetSize(2,2,101,opaque)==0);
check(MediaRasterJpeg.packetSize(2,2,90,alpha)==0);
check(MediaRasterJpeg.packetSize(3,2,90,opaque)==0);
check(MediaRasterWebp.packetSize(2,2,0,1,alpha)==0);
check(MediaRasterWebp.packetSize(2,2,90,2,alpha)==0);
check(MediaRasterWebp.packetSize(0,2,90,1,alpha)==0);
MediaRasterJpeg.packetSize(2,2,90,opaque)=>int js;
MediaRasterWebp.packetSize(2,2,90,1,alpha)=>int ws;
MediaRasterWebp.packetSize(2,2,90,0,alpha)=>int ls;
check(js>48 && ws>48 && ls>48);
int jp[js]; int wp[ws]; int lp[ls];
check(MediaRasterJpeg.encode(1,0,100,2,2,90,opaque,jp));
check(MediaRasterWebp.encode(1,1,101,2,2,90,1,alpha,wp));
check(MediaRasterWebp.encode(1,2,102,2,2,90,0,alpha,lp));
check(jp[34]==74 && jp[35]==80 && jp[48]==255 && jp[49]==216);
check(wp[34]==87 && wp[35]==80 && wp[38]==1);
check(lp[38]==0);
check(MediaRasterJpeg.inspect(jp,jm));
check(jm[0]==1 && jm[1]==0 && jm[2]==100 && jm[3]==2 && jm[4]==2);
check(MediaRasterWebp.inspect(wp,wm));
check(wm[0]==1 && wm[1]==1 && wm[2]==101 && wm[3]==2 && wm[4]==2 && wm[5]==1);
check(MediaRasterWebp.inspect(lp,wm) && wm[5]==0);
check(MediaRasterJpeg.decode(jp,decoded));
for(0=>int i;i<4;i++){
    check(decoded[4*i+3]==255);
    check(decoded[4*i]>=85 && decoded[4*i]<=95);
}
check(MediaRasterWebp.decode(wp,decoded));
for(0=>int i;i<16;i++) check(decoded[i]==alpha[i]);
check(MediaRasterWebp.decode(lp,decoded));
for(0=>int i;i<4;i++) check(decoded[4*i+3]==alpha[4*i+3]);
check(!MediaRasterJpeg.decode(wp,decoded));
check(!MediaRasterWebp.decode(jp,decoded));
check(!MediaRasterWebp.decode(wp,[0]));
check(!MediaRasterJpeg.inspect(jp,[0]));
check(!MediaRasterWebp.inspect(wp,[0]));
check(!MediaRasterJpeg.encode(0,0,100,2,2,90,opaque,jp));
check(!MediaRasterWebp.encode(1,-1,101,2,2,90,1,alpha,wp));
check(!MediaRasterWebp.encode(1,1,101,2,2,90,1,alpha,[0]));
check(MediaGraphics.inspect(jp,meta)==7);
check(MediaGraphics.inspect(wp,meta)==8);
check(MediaPacket.inspect(jp,meta)==13);
check(MediaPacket.inspect(wp,meta)==14);
check(MediaPacket.inspect(lp,meta)==14);
MediaRouter router;
check(router.configure(1));
check(router.addStream(1,1,0,0));
check(router.route(jp,meta)==13);
check(router.route(wp,meta)==14);
check(router.route(lp,meta)==14);
check(!router.route(lp,meta));
int raw[ws-32]; int outer[4]; int malformed[ws];
check(MediaTransport.decode(wp,outer,raw));
0=>raw[6];
check(MediaTransport.encode(1,1,1,101,raw,malformed));
check(!MediaRasterWebp.inspect(malformed,wm));
1=>raw[6];3=>raw[11];
check(MediaTransport.encode(1,1,1,101,raw,malformed));
check(!MediaRasterWebp.inspect(malformed,wm));
wp[48]^1=>wp[48];
check(!MediaRasterWebp.inspect(wp,wm));
wp[48]^1=>wp[48];
MediaSession server; MediaSession client;
check(server.configure(1,1048576));
check(client.configure(1,1048576));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(client.sendPacket(jp));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
int gotJ[js];
check(server.receivePacket(gotJ));
check(MediaRasterJpeg.decode(gotJ,decoded));
for(0=>int i;i<100000 && client.sendPending();i++){client.poll();server.poll();}
check(client.sendPacket(wp));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
int gotW[ws];
check(server.receivePacket(gotW));
check(MediaRasterWebp.decode(gotW,decoded));
1=>int identical;
for(0=>int i;i<16;i++) if(decoded[i]!=alpha[i]) 0=>identical;
check(identical);
server.close();client.close();
""",88,p)


def transport_raster_compressed_fragments():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
[255,0,0,0,200,100,50,128,10,20,30,255,0,0,255,64] @=> int src[];
int opaque[16];
check(MediaRasterJpeg.flatten(2,2,20,40,60,src,opaque));
check(opaque[0]==20 && opaque[1]==40 && opaque[2]==60 && opaque[3]==255);
check(opaque[4]==110 && opaque[5]==70 && opaque[6]==55 && opaque[7]==255);
check(opaque[8]==10 && opaque[9]==20 && opaque[10]==30 && opaque[11]==255);
check(opaque[12]==15 && opaque[13]==30 && opaque[14]==109 && opaque[15]==255);
check(src[0]==255 && src[3]==0 && src[7]==128);
check(!MediaRasterJpeg.flatten(2,2,-1,40,60,src,opaque));
check(!MediaRasterJpeg.flatten(2,2,256,40,60,src,opaque));
check(!MediaRasterJpeg.flatten(3,2,20,40,60,src,opaque));
check(!MediaRasterJpeg.flatten(2,2,20,40,60,src,[0]));
check(opaque[0]==20 && opaque[15]==255);
check(MediaRasterJpeg.packetSize(2,2,90,opaque)>48);
check(MediaRasterJpeg.packetSize(2,2,90,src)==0);
[10,20,30,255,10,20,30,255] @=> int top[];
[50,60,70,255,50,60,70,255] @=> int bottom[];
MediaRasterCompressedAssembler rx;
int meta[9]; int routed[6]; int output[16];
check(!rx.ready() && rx.rows()==0 && rx.size()==0);
check(MediaRasterCompressedFragment.packetSize(2,2,2,1,1,90,top)==0);
check(MediaRasterCompressedFragment.packetSize(2,2,0,0,1,90,top)==0);
check(MediaRasterCompressedFragment.packetSize(2,2,0,1,6,90,top)==0);
check(MediaRasterCompressedFragment.packetSize(2,2,0,2,1,90,top)==0);
for(1=>int codec;codec<=5;codec++){
    rx.reset();
    MediaRasterCompressedFragment.packetSize(2,2,0,1,codec,90,top)=>int sa;
    MediaRasterCompressedFragment.packetSize(2,2,1,1,codec,90,bottom)=>int sb;
    check(sa>64 && sb>64);
    int a[sa]; int b[sb];
    check(MediaRasterCompressedFragment.encode(3,10,100,2,2,7,0,1,codec,90,top,a));
    check(MediaRasterCompressedFragment.encode(3,11,100,2,2,7,1,1,codec,90,bottom,b));
    check(MediaRasterCompressedFragment.inspect(a,meta));
    check(meta[0]==3 && meta[1]==10 && meta[2]==100 && meta[3]==2 && meta[4]==2 && meta[5]==7 && meta[6]==0 && meta[7]==1 && meta[8]==codec);
    check(MediaGraphics.inspect(a,routed)==9);
    check(MediaPacket.inspect(a,routed)==15);
    check(!rx.push(b));
    check(rx.push(a)==1 && rx.rows()==1 && !rx.ready());
    check(!rx.pixels(output));
    check(!rx.push(a));
    check(rx.push(b)==2 && rx.ready() && rx.size()==16);
    check(rx.pixels(output));
    check(output[3]==255 && output[7]==255 && output[11]==255 && output[15]==255);
    if(codec==1 || codec==2 || codec==5) check(output[0]==10 && output[1]==20 && output[2]==30 && output[8]==50 && output[9]==60 && output[10]==70);
    else check(output[0]>=0 && output[0]<=255 && output[8]>=0 && output[8]<=255);
    check(!rx.push(b));
    check(!rx.pixels([0]));
}
rx.reset();
check(!rx.ready() && rx.rows()==0);
MediaRasterCompressedFragment.packetSize(2,2,0,1,1,90,top)=>int n;
int a[n]; int b[n]; int wrong[n];
check(MediaRasterCompressedFragment.encode(3,10,100,2,2,7,0,1,1,90,top,a));
check(MediaRasterCompressedFragment.encode(3,11,100,2,2,7,1,1,1,90,bottom,b));
check(MediaRasterCompressedFragment.encode(3,12,100,2,2,7,1,1,1,90,bottom,wrong));
check(rx.push(a)==1);
check(!rx.push(wrong) && rx.rows()==1);
check(MediaRasterCompressedFragment.encode(3,11,101,2,2,7,1,1,1,90,bottom,wrong));
check(!rx.push(wrong));
check(MediaRasterCompressedFragment.encode(3,11,100,2,2,8,1,1,1,90,bottom,wrong));
check(!rx.push(wrong));
b[64]^1=>b[64];
check(!rx.push(b));
b[64]^1=>b[64];
check(rx.push(b)==2);
check(rx.pixels(output) && output[8]==50);
MediaSession server; MediaSession client;
check(server.configure(1,256));
check(client.configure(1,256));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
rx.reset();
check(client.sendPacket(a));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
int got[n];
check(server.receivePacket(got));
check(rx.push(got)==1);
for(0=>int i;i<100000 && client.sendPending();i++){client.poll();server.poll();}
check(client.sendPacket(b));
for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
check(server.receivePacket(got));
check(rx.push(got)==2);
check(rx.pixels(output) && output[0]==10 && output[8]==50);
server.close();client.close();
""",129,p)


def transport_raster_auto():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
[12,34,56,78] @=> int one[];
check(MediaRasterAuto.packetSize(1,1,20,one)==52);
check(MediaRasterAuto.packetSize(1,1,19,one)==0);
check(MediaRasterAuto.packetSize(0,1,100,one)==0);
check(MediaRasterAuto.packetSize(1,1,1048577,one)==0);
int packet[52]; int meta[6];
check(MediaRasterAuto.encode(1,0,10,1,1,20,one,packet)==1);
check(MediaPacket.inspect(packet,meta)==1);
check(!MediaRasterAuto.encode(1,0,10,1,1,20,one,[0]));
int pixels[64];
for(0=>int i;i<16;i++){i=>pixels[4*i];(i+20)=>pixels[4*i+1];(i+40)=>pixels[4*i+2];255=>pixels[4*i+3];}
MediaRasterStripSender tx;
MediaRasterCompressedAssembler rx;
check(!tx.prepare() && !tx.done() && !tx.commit());
check(!tx.configure(1,0,100,0,4,4,1,90,48,pixels));
check(tx.configure(1,10,100,7,4,4,1,90,65,pixels));
check(tx.row()==0 && tx.nextSequence()==10 && !tx.done());
check(tx.packetSize()==97);
check(tx.prepare() && tx.packetSize()==97);
check(!tx.peek([0]));
int a[97]; int duplicate[97]; int stripMeta[9];
check(tx.peek(a));
check(tx.peek(duplicate));
check(MediaRasterCompressedFragment.inspect(a,stripMeta));
check(stripMeta[6]==0 && stripMeta[7]==1 && stripMeta[8]==1);
check(tx.row()==0 && tx.nextSequence()==10);
check(!tx.configure(0,0,0,0,4,4,1,90,65,pixels));
check(tx.peek(a));
MediaSession server; MediaSession client;
check(server.configure(1,65));
check(client.configure(1,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(client.payloadLimit()==65 && server.payloadLimit()==65);
for(0=>int j;j<4;j++){
    check(tx.prepare());
    check(tx.packetSize()==97);
    check(tx.peek(a));
    check(MediaRasterCompressedFragment.inspect(a,stripMeta));
    check(stripMeta[1]==10+j && stripMeta[6]==j && stripMeta[7]==1);
    for(0=>int i;i<100000 && client.sendPending();i++){client.poll();server.poll();}
    check(client.sendPacket(a));
    check(tx.commit());
    check(tx.row()==j+1 && tx.nextSequence()==11+j);
    check(!tx.commit());
    for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
    int got[97];
    check(server.receivePacket(got));
    check(rx.push(got)==(j==3?2:1));
}
check(tx.done() && tx.packetSize()==0 && !tx.prepare());
check(rx.ready() && rx.size()==64);
int recovered[64];
check(rx.pixels(recovered));
1=>int identical;
for(0=>int i;i<64;i++) if(recovered[i]!=pixels[i]) 0=>identical;
check(identical);
check(!tx.configure(1,0,100,0,1,1,3,90,1048576,one));
tx.clear();
check(!tx.done() && tx.row()==0 && tx.nextSequence()==0);
server.close();client.close();
""",78,p)


def transport_video_auto_fragments():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaVideoFragmentSender tx;
MediaVideoStream rx;
int pixels[28]; int recovered[28]; int meta[8];
for(0=>int i;i<28;i++) (i*7)%256=>pixels[i];
check(!tx.configured() && !tx.busy());
check(!tx.prepare() && !tx.commit());
check(!tx.configure(0,10,7,100,44));
check(!tx.configure(3,10,7,100,35));
check(!tx.configure(3,10,7,100,1048577));
check(tx.configure(3,10,7,100,45));
check(tx.configured() && tx.maxFragmentPixels()==3);
check(tx.nextSequence()==10 && tx.nextFrame()==7);
check(!tx.beginFrame(7,1,99,pixels));
check(!tx.beginFrame(6,1,100,pixels));
check(!tx.beginFrame(0,1,100,pixels));
check(tx.beginFrame(7,1,100,pixels));
check(tx.busy() && tx.sentPixels()==0);
check(!tx.beginFrame(7,1,101,pixels));
check(!tx.commit());
check(tx.prepare() && tx.packetSize()==76);
check(tx.prepare() && tx.packetSize()==76);
check(!tx.peek([0]));
check(tx.sentPixels()==0 && tx.nextSequence()==10);
check(rx.configure(3,10,7,100));
MediaSession server; MediaSession client;
check(server.configure(32,45));
check(client.configure(32,128));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(client.payloadLimit()==45);
for(0=>int j;j<3;j++){
    check(tx.prepare());
    check(tx.packetSize()==(j==2?68:76));
    int packet[tx.packetSize()];
    check(tx.peek(packet));
    check(tx.peek(packet));
    check(tx.nextSequence()==10+j && tx.sentPixels()==j*3);
    for(0=>int i;i<100000 && client.sendPending();i++){client.poll();server.poll();}
    check(client.sendPacket(packet));
    check(tx.commit());
    check(!tx.commit());
    for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
    int got[packet.size()];
    check(server.receivePacket(got));
    check(rx.push(got));
    check(rx.receivedPixels()==(j==2?7:(j+1)*3));
}
check(!tx.busy() && tx.completed()==1 && tx.nextFrame()==8 && tx.nextSequence()==13);
check(tx.sentPixels()==7 && tx.packetSize()==0);
check(rx.ready() && rx.timestamp()==100 && rx.width()==7 && rx.height()==1);
check(rx.take(recovered));
for(0=>int i;i<28;i++) check(recovered[i]==pixels[i]);
check(!tx.beginFrame(7,1,100,pixels));
check(tx.beginFrame(7,1,101,pixels));
check(tx.sentPixels()==0 && tx.busy());
tx.clear();
check(!tx.configured() && !tx.busy() && tx.completed()==0);
// Decimal lexer uses atoi; construct the uint32 boundary in ChucK int arithmetic.
65536 => int counterBase;
counterBase * counterBase => int counterExhausted;
counterExhausted - 1 => int counterMax;
check(tx.configure(3,counterMax,counterMax,100,44));
check(!tx.beginFrame(7,1,100,pixels));
check(tx.beginFrame(1,1,100,[1,2,3,4]));
check(tx.prepare() && tx.commit());
check(tx.nextSequence()==counterExhausted && tx.nextFrame()==counterExhausted);
check(!tx.beginFrame(1,1,101,[1,2,3,4]));
server.close();client.close();
""",102,p)


def transport_video_high_resolution():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int small[68]; int px[4];
check(MediaVideoFragment.encode(9,0,100,3840,2160,0,0,px,small));
check(MediaVideoFragment.encode(9,0,100,4096,2160,0,0,px,small));
check(MediaVideoFragment.encode(9,0,100,4096,4096,0,16777215,px,small));
check(!MediaVideoFragment.encode(9,0,100,4096,4096,0,16777216,px,small));
check(!MediaVideoFragment.encode(9,0,100,4097,4096,0,0,px,small));
check(!MediaVideoFragment.encode(9,0,100,7680,4320,0,0,px,small));
check(MediaVideoFrame.packetSize(3840,2160)==0);
check(MediaVideoFragment.packetSize(262136)==1048608);
check(MediaVideoFragment.packetSize(262137)==0);
3840*2160 => int total;
4*total => int bytes;
MediaVideoBuffer buf;
check(buf.configure(9,0,0,0,2,1,bytes-1));
check(MediaVideoFragment.encode(9,0,100,3840,2160,0,0,px,small));
check(!buf.push(small));
check(buf.reservedBytes()==0 && buf.nextSequence()==0);
check(buf.configure(9,0,0,0,2,1,bytes));
MediaVideoFragmentSender tx;
check(tx.configure(9,0,0,0,1048576));
check(tx.maxFragmentPixels()==262136);
int frame[bytes];
17=>frame[0]; 91=>frame[bytes-1];
123=>frame[1048543]; 234=>frame[1048544];
check(tx.beginFrame(3840,2160,100,frame));
check(!tx.beginFrame(3840,2160,101,frame));
0=>frame[0]; 0=>frame[bytes-1];
for(0=>int j;j<32;j++){
    check(tx.prepare());
    check(tx.packetSize()<=1048608);
    int packet[tx.packetSize()];
    check(tx.peek(packet));
    check(buf.push(packet));
    check(tx.commit());
    check(tx.nextSequence()==j+1 && buf.nextSequence()==j+1);
    if(j<31) check(buf.reservedBytes()==bytes && buf.bufferedBytes()==0 && !buf.ready());
    else check(buf.reservedBytes()==0 && buf.bufferedBytes()==bytes && buf.ready());
}
check(!tx.busy() && tx.completed()==1 && tx.sentPixels()==total);
check(buf.width()==3840 && buf.height()==2160 && buf.pixelBytes()==bytes);
check(buf.timestamp()==100 && buf.frameIndex()==0 && buf.available()==1);
check(!buf.pull(px));
check(buf.pull(frame));
check(frame[0]==17 && frame[bytes-1]==91);
check(frame[1048543]==123 && frame[1048544]==234);
check(frame[1]==0 && frame[bytes-2]==0);
check(buf.available()==0 && buf.bufferedBytes()==0 && buf.consumedFrames()==1);
buf.clear();tx.clear();
check(MediaVideoFragment.encode(9,0,100,4096,2160,0,0,px,small));
check(buf.configure(9,0,0,0,2,1,67108864));
check(buf.push(small));
check(buf.reservedBytes()==4096*2160*4 && !buf.ready());
buf.clear();
check(buf.reservedBytes()==0 && !buf.configured());
""",256,p)


def transport_video_intraframe():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int px[64]; int out[128]; int m[9]; int routeMeta[6];
for(0=>int i;i<16;i++){ 80=>px[4*i]; 120=>px[4*i+1]; 160=>px[4*i+2]; 255=>px[4*i+3]; }
for(1=>int codec;codec<=5;codec++){
    MediaVideoBuffer buf; MediaRouter router;
    check(buf.configure(9,10,4,100,2,1,128));
    check(router.configure(32));
    check(router.addStream(9,6,10,100));
    MediaVideoCompressedFragment.packetSize(4,8,0,4,codec,90,px)=>int n;
    check(n>64 && n<=1048608);
    int a[n]; int b[n];
    check(MediaVideoCompressedFragment.encode(9,10,100,4,8,4,0,4,codec,90,px,a));
    check(MediaVideoCompressedFragment.encode(9,11,100,4,8,4,4,4,codec,90,px,b));
    check(MediaVideoCompressedFragment.inspect(a,m));
    check(m[0]==9 && m[1]==10 && m[2]==100 && m[3]==4 && m[4]==8 && m[5]==4 && m[6]==0 && m[7]==4 && m[8]==codec);
    check(MediaPacket.inspect(a,routeMeta)==16);
    check(router.route(a,routeMeta)==16);
    check(!router.route(a,routeMeta));
    check(!buf.push(b));
    check(buf.push(a));
    check(buf.reservedBytes()==128 && !buf.ready());
    check(!buf.push(a));
    check(router.route(b,routeMeta)==16);
    check(buf.push(b));
    check(buf.ready() && buf.pixelBytes()==128 && buf.reservedBytes()==0);
    check(buf.pull(out));
    check(out[3]==255 && out[127]==255);
    if(codec==1||codec==2||codec==5) check(out[0]==80 && out[1]==120 && out[2]==160 && out[124]==80 && out[125]==120 && out[126]==160);
    else check(Math.abs(out[0]-80)<=12 && Math.abs(out[1]-120)<=12 && Math.abs(out[2]-160)<=12);
    check(buf.nextSequence()==12 && buf.nextFrame()==5);
    0=>a[35];
    check(!MediaVideoCompressedFragment.inspect(a,m));
}
check(MediaVideoCompressedFragment.packetSize(4,8,0,4,0,90,px)==0);
check(MediaVideoCompressedFragment.packetSize(4,8,0,4,6,90,px)==0);
check(MediaVideoCompressedFragment.packetSize(4,8,7,4,1,90,px)==0);
check(MediaVideoCompressedFragment.packetSize(4,8,0,4,1,0,px)==0);
check(MediaVideoCompressedFragment.packetSize(4,8,0,4,1,101,px)==0);
0=>px[3];
check(MediaVideoCompressedFragment.packetSize(4,8,0,4,3,90,px)==0);
check(MediaVideoCompressedFragment.packetSize(4,8,0,4,2,90,px)>0);
""",122,p)


def transport_video_interframe():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int base[64]; int current[64]; int output[64]; int meta[9]; int routed[6];
for(0=>int i;i<64;i++){ (i*7)%256=>base[i]; base[i]=>current[i]; }
check(MediaVideoDeltaFragment.packetSize(4,4,0,base,current)==89);
check(MediaVideoDeltaFragment.packetSize(4,4,1,base,current)==0);
check(MediaVideoDeltaFragment.packetSize(4,4,0,base,[0])==0);
99=>current[31];
MediaVideoDeltaFragment.packetSize(4,4,0,base,current)=>int n;
check(n>0 && n<128);
int delta[n]; int raw[128]; int key[128];
check(MediaVideoDeltaFragment.encode(9,11,200,4,4,5,0,4,base,current,delta));
check(!MediaVideoDeltaFragment.encode(9,11,200,4,4,5,0,3,base,current,delta));
check(MediaVideoDeltaFragment.inspect(delta,meta));
check(meta[0]==9 && meta[1]==11 && meta[2]==200 && meta[3]==4 && meta[4]==4 && meta[5]==5 && meta[6]==0 && meta[7]==16 && meta[8]==4);
check(MediaPacket.inspect(delta,routed)==17);
MediaRouter router;
check(router.configure(32));
check(router.addStream(9,6,11,200));
check(router.route(delta,routed)==17);
check(!router.route(delta,routed));
check(!MediaVideoDeltaFragment.reconstruct(delta,3,base,raw));
1=>base[29];
check(!MediaVideoDeltaFragment.reconstruct(delta,4,base,raw));
(29*7)%256=>base[29];
check(!MediaVideoDeltaFragment.reconstruct(delta,4,base,[0]));
check(MediaVideoDeltaFragment.reconstruct(delta,4,base,raw));
check(MediaPacket.inspect(raw,routed)==8);
check(MediaVideoFragment.encode(9,10,100,4,4,4,0,base,key));
MediaVideoStream rx;
check(rx.configure(9,10,4,100));
check(rx.push(key));
check(rx.take(output));
check(!rx.push(delta));
check(rx.nextSequence()==11);
check(rx.push(raw));
check(rx.ready() && rx.timestamp()==200 && rx.pixelBytes()==64);
check(rx.take(output));
for(0=>int i;i<64;i++) check(output[i]==current[i]);
check(rx.nextFrame()==6 && rx.nextSequence()==12);
0=>delta[35];
check(!MediaVideoDeltaFragment.inspect(delta,meta));
check(!MediaVideoDeltaFragment.reconstruct(delta,4,base,raw));
""",94,p)


def transport_video_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
MediaVideoFragmentSender tx;
MediaVideoStream rx;
MediaVideoBuffer buf;
MediaAudioVideo av;
int frame[64]; int output[64]; int meta[6];
for(0=>int i;i<64;i++) (i*7)%256=>frame[i];
check(!tx.adaptive(64));
check(tx.configure(9,10,0,100,128));
check(!tx.adaptive(67108865));
check(tx.adaptive(64));
check(rx.configure(9,10,0,100));
check(rx.adaptive(64));
check(buf.configure(9,10,0,100,2,1,64));
check(buf.adaptive(64));
check(av.configure(1,9,48000,2,100,0,10,0,8,2,3,1,192));
check(av.adaptive(64));
for(0=>int j;j<3;j++){
    if(j==2) for(0=>int i;i<64;i++) 0=>frame[i];
    check(tx.beginFrame(4,4,100+j,frame));
    check(!tx.adaptive(0));
    check(tx.prepare());
    int packet[tx.packetSize()];
    check(tx.peek(packet));
    check(MediaPacket.inspect(packet,meta)==(j==0?8:(j==1?17:16)));
    check(tx.prepare());
    check(tx.peek(packet));
    check(rx.push(packet));
    check(buf.push(packet));
    check(av.push(packet));
    check(av.pendingVideo()==j+1);
    check(tx.commit());
    check(!tx.commit());
    check(rx.take(output));
    for(0=>int i;i<64;i++) check(output[i]==frame[i]);
    check(buf.pull(output));
    for(0=>int i;i<64;i++) check(output[i]==frame[i]);
    check(tx.nextFrame()==j+1 && rx.nextFrame()==j+1 && buf.nextFrame()==j+1);
}
check(!rx.adaptive(64));
check(!buf.adaptive(64));
check(!av.adaptive(64));
tx.clear();rx.clear();buf.clear();av.clear();
check(tx.configure(9,0,0,0,128));
check(tx.adaptive(1));
check(rx.configure(9,0,0,0));
check(rx.adaptive(1));
for(0=>int i;i<64;i++) (i*7)%256=>frame[i];
for(0=>int j;j<2;j++){
    check(tx.beginFrame(4,4,j,frame));
    check(tx.prepare());
    int packet[tx.packetSize()];
    check(tx.peek(packet));
    check(MediaPacket.inspect(packet,meta)==8);
    check(rx.push(packet));
    check(tx.commit());
    check(rx.take(output));
}
""",463,p)


def transport_mesh_attributes():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int meta[6]; int routeMeta[6]; int result[3];
[0,1,2] @=> int tri[];
MediaRouter router;
check(router.configure(4));
check(router.addStream(9,3,0,100));
check(MediaMeshAttributes.packetSize(2,1,0)==0);
check(MediaMeshAttributes.packetSize(3,0,0)==0);
check(MediaMeshAttributes.packetSize(3,1,32)==0);
check(MediaMeshAttributes.packetSize(3,1,-1)==0);
check(MediaMeshAttributes.packetSize(1000000,1,31)==0);
for(0=>int mask;mask<32;mask++){
    3=>int stride;
    if(mask&1) 3 +=> stride;
    if(mask&2) 2 +=> stride;
    if(mask&4) 4 +=> stride;
    if(mask&8) 3 +=> stride;
    if(mask&16) 3 +=> stride;
    float attrs[3*stride]; float decoded[3*stride];
    for(0=>int i;i<attrs.size();i++) (i-20)*0.125=>attrs[i];
    MediaMeshAttributes.packetSize(3,1,mask)=>int n;
    check(n==52+4*(3*stride+3));
    int packet[n];
    check(MediaMeshAttributes.encode(9,mask,100+mask,3,mask,attrs,tri,packet));
    check(MediaMeshAttributes.inspect(packet,meta));
    check(meta[0]==9 && meta[1]==mask && meta[2]==100+mask && meta[3]==3 && meta[4]==1 && meta[5]==mask);
    check(MediaGraphics.inspect(packet,meta)==10);
    check(meta[4]==3 && meta[5]==1);
    check(MediaPacket.inspect(packet,routeMeta)==18);
    check(router.route(packet,routeMeta)==18);
    check(!router.route(packet,routeMeta));
    check(MediaMeshAttributes.decode(packet,decoded,result));
    1=>int attributesMatch;
    for(0=>int i;i<attrs.size();i++) if(decoded[i]!=attrs[i]) 0=>attributesMatch;
    check(attributesMatch);
    check(result[0]==0 && result[1]==1 && result[2]==2);
    check(!MediaMeshAttributes.decode(packet,decoded,[0]));
    check(!MediaMeshAttributes.encode(9,mask,100,3,mask,attrs,[0,1,3],packet));
    check(!MediaMeshAttributes.encode(9,mask,100,3,mask,[0.0],tri,packet));
    0=>packet[35];
    check(!MediaMeshAttributes.inspect(packet,meta));
    check(!MediaPacket.inspect(packet,routeMeta));
}
""",551,p)


def transport_model_materials():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
float recovered[14];
[0.25,0.5,0.75,1.0,0.5,0.25,0.0,0.125,0.25,0.5,0.5,0.5,64.0,1.0] @=> float factors[];
int mat[MediaModelMaterial.packetSize()]; int meta[4]; int routeMeta[6]; int texMeta[8];
MediaRouter router;
check(router.configure(4));
check(router.addStream(9,3,0,100));
check(MediaModelMaterial.packetSize()==104);
check(MediaModelMaterial.encode(9,0,100,7,factors,mat));
check(MediaModelMaterial.inspect(mat,meta));
check(meta[0]==9 && meta[1]==0 && meta[2]==100 && meta[3]==7);
check(MediaModelMaterial.decode(mat,recovered));
for(0=>int i;i<14;i++) check(factors[i]==recovered[i]);
check(MediaGraphics.inspect(mat,routeMeta)==11);
check(routeMeta[4]==7 && routeMeta[5]==14);
check(MediaPacket.inspect(mat,routeMeta)==19);
check(router.route(mat,routeMeta)==19);
check(!router.route(mat,routeMeta));
check(!MediaModelMaterial.encode(9,0,100,-1,factors,mat));
check(!MediaModelMaterial.encode(9,0,100,7,[0.0],mat));
check(!MediaModelMaterial.encode(9,0,100,7,factors,[0]));
check(!MediaModelMaterial.decode(mat,[0.0]));
check(!MediaModelMaterial.inspect(mat,[0]));
for(0=>int i;i<14;i++){
    factors[i]=>float saved;
    -1.0=>factors[i];
    check(!MediaModelMaterial.encode(9,0,100,7,factors,mat));
    10001.0=>factors[i];
    check(!MediaModelMaterial.encode(9,0,100,7,factors,mat));
    saved=>factors[i];
}
0.5=>factors[13];
check(!MediaModelMaterial.encode(9,0,100,7,factors,mat));
1.0=>factors[13];
check(MediaModelMaterial.inspect(mat,meta));
check(MediaModelTexture.packetSize(2,2)==80);
check(MediaModelTexture.packetSize(0,2)==0);
check(MediaModelTexture.packetSize(-1,2)==0);
check(MediaModelTexture.packetSize(512,512)==0);
check(MediaModelTexture.packetSize(511,512)>0);
int pixels[16]; int decodedPixels[16];
for(0=>int i;i<16;i++) i*17=>pixels[i];
for(1=>int slot;slot<=6;slot++){
    int packet[80];
    check(MediaModelTexture.encode(9,slot,100+slot,slot,7,slot,2,2,pixels,packet));
    check(MediaModelTexture.inspect(packet,texMeta));
    check(texMeta[0]==9 && texMeta[1]==slot && texMeta[2]==100+slot && texMeta[3]==slot);
    check(texMeta[4]==7 && texMeta[5]==slot && texMeta[6]==2 && texMeta[7]==2);
    check(MediaModelTexture.decode(packet,decodedPixels));
    for(0=>int i;i<16;i++) check(decodedPixels[i]==pixels[i]);
    check(MediaGraphics.inspect(packet,routeMeta)==12);
    check(routeMeta[4]==2 && routeMeta[5]==2);
    check(MediaPacket.inspect(packet,routeMeta)==20);
    check(router.route(packet,routeMeta)==20);
    check(!router.route(packet,routeMeta));
    check(!MediaModelTexture.encode(9,slot,100,slot,7,0,2,2,pixels,packet));
    check(!MediaModelTexture.encode(9,slot,100,slot,7,7,2,2,pixels,packet));
    check(!MediaModelTexture.encode(9,slot,100,slot,-1,slot,2,2,pixels,packet));
    check(!MediaModelTexture.encode(9,slot,100,-1,7,slot,2,2,pixels,packet));
    check(!MediaModelTexture.encode(9,slot,100,slot,7,slot,2,2,[0],packet));
    check(!MediaModelTexture.decode(packet,[0]));
    check(!MediaModelTexture.inspect(packet,[0]));
    256=>pixels[0];
    check(!MediaModelTexture.encode(9,slot,100,slot,7,slot,2,2,pixels,packet));
    0=>pixels[0];
    check(MediaModelTexture.inspect(packet,texMeta));
    0=>packet[35];
    check(!MediaModelTexture.inspect(packet,texMeta));
    check(!MediaPacket.inspect(packet,routeMeta));
}
0=>mat[35];
check(!MediaModelMaterial.inspect(mat,meta));
check(!MediaPacket.inspect(mat,routeMeta));
""",290,p)


def transport_scene_nodes():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
[1.0,0.0,0.0,2.0,0.0,1.0,0.0,3.0,0.0,0.0,1.0,4.0,0.0,0.0,0.0,1.0] @=> float matrix[];
float recovered[16]; int empty[0]; int refs[4]; int outputRefs[4];
4=>refs[0]; 7=>refs[1]; 5=>refs[2]; -1=>refs[3];
int meta[7]; int routeMeta[6]; int rootPacket[120]; int childPacket[136];
MediaRouter router;
check(router.configure(4));
check(router.addStream(9,3,0,100));
check(MediaSceneNode.packetSize(0)==120);
check(MediaSceneNode.packetSize(2)==136);
check(MediaSceneNode.packetSize(-1)==0);
check(MediaSceneNode.packetSize(131072)==0);
check(MediaSceneNode.encode(9,0,100,3,0,-1,matrix,empty,rootPacket));
check(MediaSceneNode.inspect(rootPacket,meta));
check(meta[0]==9 && meta[1]==0 && meta[2]==100 && meta[3]==3 && meta[4]==0 && meta[5]==-1 && meta[6]==0);
check(MediaSceneNode.decode(rootPacket,recovered,empty));
for(0=>int i;i<16;i++) check(matrix[i]==recovered[i]);
check(MediaGraphics.inspect(rootPacket,routeMeta)==13);
check(routeMeta[4]==0 && routeMeta[5]==0);
check(MediaPacket.inspect(rootPacket,routeMeta)==21);
check(router.route(rootPacket,routeMeta)==21);
check(MediaSceneNode.encode(9,1,101,3,1,0,matrix,refs,childPacket));
check(MediaSceneNode.inspect(childPacket,meta));
check(meta[0]==9 && meta[1]==1 && meta[2]==101 && meta[3]==3 && meta[4]==1 && meta[5]==0 && meta[6]==2);
check(MediaSceneNode.decode(childPacket,recovered,outputRefs));
for(0=>int i;i<16;i++) check(matrix[i]==recovered[i]);
for(0=>int i;i<4;i++) check(refs[i]==outputRefs[i]);
check(MediaGraphics.inspect(childPacket,routeMeta)==13);
check(routeMeta[4]==1 && routeMeta[5]==2);
check(MediaPacket.inspect(childPacket,routeMeta)==21);
check(router.route(childPacket,routeMeta)==21);
check(!router.route(childPacket,routeMeta));
check(!MediaSceneNode.encode(9,1,101,3,1,1,matrix,refs,childPacket));
check(!MediaSceneNode.encode(9,1,101,3,1,2,matrix,refs,childPacket));
check(!MediaSceneNode.encode(9,1,101,3,1,-2,matrix,refs,childPacket));
check(!MediaSceneNode.encode(9,1,101,-1,1,0,matrix,refs,childPacket));
check(!MediaSceneNode.encode(9,1,101,3,-1,0,matrix,refs,childPacket));
check(!MediaSceneNode.encode(9,1,101,3,1,0,matrix,[-1,7,5,-1],childPacket));
check(!MediaSceneNode.encode(9,1,101,3,1,0,matrix,[4,-2,5,-1],childPacket));
check(!MediaSceneNode.encode(9,1,101,3,1,0,matrix,[4],childPacket));
check(!MediaSceneNode.encode(9,1,101,3,1,0,[1.0],refs,childPacket));
check(!MediaSceneNode.encode(9,1,101,3,1,0,matrix,refs,[0]));
check(!MediaSceneNode.decode(childPacket,[0.0],outputRefs));
check(!MediaSceneNode.decode(childPacket,recovered,[0]));
check(!MediaSceneNode.inspect(childPacket,[0]));
for(12=>int i;i<16;i++){
    matrix[i]=>float prior;
    2.0=>matrix[i];
    check(!MediaSceneNode.encode(9,1,101,3,1,0,matrix,refs,childPacket));
    prior=>matrix[i];
}
check(MediaSceneNode.inspect(childPacket,meta));
0=>childPacket[35];
check(!MediaSceneNode.inspect(childPacket,meta));
check(!MediaPacket.inspect(childPacket,routeMeta));
""",79,p)


def transport_model_animation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int meta[9]; int routeMeta[6];
MediaRouter router;
check(router.configure(4));
check(router.addStream(9,3,0,100));
check(MediaModelAnimation.packetSize(0)==0);
check(MediaModelAnimation.packetSize(6)==0);
check(MediaModelAnimation.packetSize(-1)==0);
{
    [1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0] @=> float values[];
    float recovered[16]; int packet[136];
    check(MediaModelAnimation.packetSize(1)==136);
    check(MediaModelAnimation.encode(9,0,100,1,3,2,4,-1,values,packet));
    check(MediaModelAnimation.inspect(packet,meta));
    check(meta[0]==9 && meta[1]==0 && meta[2]==100 && meta[3]==1);
    check(meta[4]==3 && meta[5]==2 && meta[6]==4 && meta[7]==-1 && meta[8]==16);
    check(MediaModelAnimation.decode(packet,recovered));
    for(0=>int i;i<16;i++) check(values[i]==recovered[i]);
    check(MediaGraphics.inspect(packet,routeMeta)==14);
    check(routeMeta[4]==1 && routeMeta[5]==16);
    check(MediaPacket.inspect(packet,routeMeta)==22);
    check(router.route(packet,routeMeta)==22);
    check(!router.route(packet,routeMeta));
    check(!MediaModelAnimation.encode(9,0,100,1,-1,2,4,-1,values,packet));
    check(!MediaModelAnimation.encode(9,0,100,1,3,-1,4,-1,values,packet));
    check(!MediaModelAnimation.encode(9,0,100,1,3,2,-1,-1,values,packet));
    check(!MediaModelAnimation.encode(9,0,100,1,3,2,4,4,values,packet));
    check(!MediaModelAnimation.encode(9,0,100,1,3,2,4,-1,values,[0]));
    check(!MediaModelAnimation.encode(9,0,100,1,3,2,4,-1,[0.0,0.0,0.0,0.0],packet));
    check(!MediaModelAnimation.decode(packet,[0.0,0.0,0.0,0.0]));
    check(!MediaModelAnimation.inspect(packet,[0]));
    check(!MediaModelAnimation.encode(9,0,100,1,3,2,4,-1,[0.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,2.0],packet));
    check(MediaModelAnimation.inspect(packet,meta));
    0=>packet[35];
    check(!MediaModelAnimation.inspect(packet,meta));
    check(!MediaPacket.inspect(packet,routeMeta));
}
{
    [0.5] @=> float values[];
    float recovered[1]; int packet[76];
    check(MediaModelAnimation.packetSize(2)==76);
    check(MediaModelAnimation.encode(9,1,101,2,3,2,4,2,values,packet));
    check(MediaModelAnimation.inspect(packet,meta));
    check(meta[0]==9 && meta[1]==1 && meta[2]==101 && meta[3]==2);
    check(meta[4]==3 && meta[5]==2 && meta[6]==4 && meta[7]==2 && meta[8]==1);
    check(MediaModelAnimation.decode(packet,recovered));
    for(0=>int i;i<1;i++) check(values[i]==recovered[i]);
    check(MediaGraphics.inspect(packet,routeMeta)==14);
    check(routeMeta[4]==2 && routeMeta[5]==1);
    check(MediaPacket.inspect(packet,routeMeta)==22);
    check(router.route(packet,routeMeta)==22);
    check(!router.route(packet,routeMeta));
    check(!MediaModelAnimation.encode(9,1,100,2,-1,2,4,2,values,packet));
    check(!MediaModelAnimation.encode(9,1,100,2,3,-1,4,2,values,packet));
    check(!MediaModelAnimation.encode(9,1,100,2,3,2,-1,2,values,packet));
    check(!MediaModelAnimation.encode(9,1,100,2,3,2,4,-1,values,packet));
    check(!MediaModelAnimation.encode(9,1,100,2,3,2,4,2,values,[0]));
    check(!MediaModelAnimation.encode(9,1,100,2,3,2,4,2,[0.0,0.0,0.0,0.0],packet));
    check(!MediaModelAnimation.decode(packet,[0.0,0.0,0.0,0.0]));
    check(!MediaModelAnimation.inspect(packet,[0]));
    check(!MediaModelAnimation.encode(9,1,100,2,3,2,4,2,[0.0],packet));
    check(MediaModelAnimation.inspect(packet,meta));
    0=>packet[35];
    check(!MediaModelAnimation.inspect(packet,meta));
    check(!MediaPacket.inspect(packet,routeMeta));
}
{
    [0.5,1.0,2.0,3.0,0.0,0.0,0.0,1.0,1.0,1.0,1.0] @=> float values[];
    float recovered[11]; int packet[116];
    check(MediaModelAnimation.packetSize(3)==116);
    check(MediaModelAnimation.encode(9,2,102,3,3,2,4,2,values,packet));
    check(MediaModelAnimation.inspect(packet,meta));
    check(meta[0]==9 && meta[1]==2 && meta[2]==102 && meta[3]==3);
    check(meta[4]==3 && meta[5]==2 && meta[6]==4 && meta[7]==2 && meta[8]==11);
    check(MediaModelAnimation.decode(packet,recovered));
    for(0=>int i;i<11;i++) check(values[i]==recovered[i]);
    check(MediaGraphics.inspect(packet,routeMeta)==14);
    check(routeMeta[4]==3 && routeMeta[5]==11);
    check(MediaPacket.inspect(packet,routeMeta)==22);
    check(router.route(packet,routeMeta)==22);
    check(!router.route(packet,routeMeta));
    check(!MediaModelAnimation.encode(9,2,100,3,-1,2,4,2,values,packet));
    check(!MediaModelAnimation.encode(9,2,100,3,3,-1,4,2,values,packet));
    check(!MediaModelAnimation.encode(9,2,100,3,3,2,-1,2,values,packet));
    check(!MediaModelAnimation.encode(9,2,100,3,3,2,4,-1,values,packet));
    check(!MediaModelAnimation.encode(9,2,100,3,3,2,4,2,values,[0]));
    check(!MediaModelAnimation.encode(9,2,100,3,3,2,4,2,[0.0,0.0,0.0,0.0],packet));
    check(!MediaModelAnimation.decode(packet,[0.0,0.0,0.0,0.0]));
    check(!MediaModelAnimation.inspect(packet,[0]));
    check(!MediaModelAnimation.encode(9,2,100,3,3,2,4,2,[0.5,1.0,2.0,3.0,0.0,0.0,0.0,0.0,1.0,1.0,1.0],packet));
    check(MediaModelAnimation.inspect(packet,meta));
    0=>packet[35];
    check(!MediaModelAnimation.inspect(packet,meta));
    check(!MediaPacket.inspect(packet,routeMeta));
}
{
    [-0.5,0.25,1.0] @=> float values[];
    float recovered[3]; int packet[84];
    check(MediaModelAnimation.packetSize(4)==84);
    check(MediaModelAnimation.encode(9,3,103,4,3,2,4,0,values,packet));
    check(MediaModelAnimation.inspect(packet,meta));
    check(meta[0]==9 && meta[1]==3 && meta[2]==103 && meta[3]==4);
    check(meta[4]==3 && meta[5]==2 && meta[6]==4 && meta[7]==0 && meta[8]==3);
    check(MediaModelAnimation.decode(packet,recovered));
    for(0=>int i;i<3;i++) check(values[i]==recovered[i]);
    check(MediaGraphics.inspect(packet,routeMeta)==14);
    check(routeMeta[4]==4 && routeMeta[5]==3);
    check(MediaPacket.inspect(packet,routeMeta)==22);
    check(router.route(packet,routeMeta)==22);
    check(!router.route(packet,routeMeta));
    check(!MediaModelAnimation.encode(9,3,100,4,-1,2,4,0,values,packet));
    check(!MediaModelAnimation.encode(9,3,100,4,3,-1,4,0,values,packet));
    check(!MediaModelAnimation.encode(9,3,100,4,3,2,-1,0,values,packet));
    check(!MediaModelAnimation.encode(9,3,100,4,3,2,4,1,values,packet));
    check(!MediaModelAnimation.encode(9,3,100,4,3,2,4,0,values,[0]));
    check(!MediaModelAnimation.encode(9,3,100,4,3,2,4,0,[0.0,0.0,0.0,0.0],packet));
    check(!MediaModelAnimation.decode(packet,[0.0,0.0,0.0,0.0]));
    check(!MediaModelAnimation.inspect(packet,[0]));
    check(MediaModelAnimation.inspect(packet,meta));
    0=>packet[35];
    check(!MediaModelAnimation.inspect(packet,meta));
    check(!MediaPacket.inspect(packet,routeMeta));
}
{
    [1.0,0.5] @=> float values[];
    float recovered[2]; int packet[80];
    check(MediaModelAnimation.packetSize(5)==80);
    check(MediaModelAnimation.encode(9,4,104,5,3,2,4,0,values,packet));
    check(MediaModelAnimation.inspect(packet,meta));
    check(meta[0]==9 && meta[1]==4 && meta[2]==104 && meta[3]==5);
    check(meta[4]==3 && meta[5]==2 && meta[6]==4 && meta[7]==0 && meta[8]==2);
    check(MediaModelAnimation.decode(packet,recovered));
    for(0=>int i;i<2;i++) check(values[i]==recovered[i]);
    check(MediaGraphics.inspect(packet,routeMeta)==14);
    check(routeMeta[4]==5 && routeMeta[5]==2);
    check(MediaPacket.inspect(packet,routeMeta)==22);
    check(router.route(packet,routeMeta)==22);
    check(!router.route(packet,routeMeta));
    check(!MediaModelAnimation.encode(9,4,100,5,-1,2,4,0,values,packet));
    check(!MediaModelAnimation.encode(9,4,100,5,3,-1,4,0,values,packet));
    check(!MediaModelAnimation.encode(9,4,100,5,3,2,-1,0,values,packet));
    check(!MediaModelAnimation.encode(9,4,100,5,3,2,4,1,values,packet));
    check(!MediaModelAnimation.encode(9,4,100,5,3,2,4,0,values,[0]));
    check(!MediaModelAnimation.encode(9,4,100,5,3,2,4,0,[0.0,0.0,0.0,0.0],packet));
    check(!MediaModelAnimation.decode(packet,[0.0,0.0,0.0,0.0]));
    check(!MediaModelAnimation.inspect(packet,[0]));
    check(!MediaModelAnimation.encode(9,4,100,5,3,2,4,0,[1.0,1.5],packet));
    check(MediaModelAnimation.inspect(packet,meta));
    0=>packet[35];
    check(!MediaModelAnimation.inspect(packet,meta));
    check(!MediaPacket.inspect(packet,routeMeta));
}
""",152,p)


def transport_model_fragments():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int meta[9]; int routeMeta[6]; int p1[68]; int p2[68]; int wrong[68]; int output[8]; int part[4];
MediaModelAssembler assembler; MediaRouter router;
check(router.configure(4));
check(router.addStream(9,3,10,100));
check(MediaModelFragment.packetSize(4)==68);
check(MediaModelFragment.packetSize(0)==0);
check(MediaModelFragment.packetSize(-1)==0);
check(MediaModelFragment.packetSize(1048544)==1048608);
check(MediaModelFragment.packetSize(1048545)==0);
check(MediaModelFragment.encode(9,10,100,3,2,8,0,10,[0,1,2,3],p1));
check(MediaModelFragment.encode(9,11,100,3,2,8,4,10,[4,5,6,255],p2));
check(MediaModelFragment.inspect(p1,meta));
check(meta[0]==9 && meta[1]==10 && meta[2]==100 && meta[3]==3 && meta[4]==2);
check(meta[5]==8 && meta[6]==0 && meta[7]==10 && meta[8]==4);
check(MediaModelFragment.decode(p1,part));
for(0=>int i;i<4;i++) check(part[i]==i);
check(MediaGraphics.inspect(p1,routeMeta)==15);
check(routeMeta[4]==3 && routeMeta[5]==8);
check(MediaPacket.inspect(p1,routeMeta)==23);
check(router.route(p1,routeMeta)==23);
check(router.route(p2,routeMeta)==23);
check(!router.route(p2,routeMeta));
check(assembler.size()==0 && !assembler.ready());
check(!assembler.push(p2));
check(!assembler.copy(output));
check(assembler.push(p1)==1);
check(assembler.size()==4 && !assembler.ready());
check(!assembler.push(p1));
check(MediaModelFragment.encode(9,11,100,4,2,8,4,10,[4,5,6,255],wrong));
check(!assembler.push(wrong));
check(MediaModelFragment.encode(9,12,100,3,2,8,4,10,[4,5,6,255],wrong));
check(!assembler.push(wrong));
check(MediaModelFragment.encode(9,11,101,3,2,8,4,10,[4,5,6,255],wrong));
check(!assembler.push(wrong));
check(MediaModelFragment.encode(10,11,100,3,2,8,4,10,[4,5,6,255],wrong));
check(!assembler.push(wrong));
check(MediaModelFragment.encode(9,11,100,3,2,9,4,10,[4,5,6,255],wrong));
check(!assembler.push(wrong));
check(assembler.size()==4 && !assembler.ready());
check(assembler.push(p2)==2);
check(assembler.size()==8 && assembler.ready());
check(!assembler.push(p2));
check(!assembler.copy(part));
check(assembler.copy(output));
for(0=>int i;i<7;i++) check(output[i]==i);
check(output[7]==255);
assembler.reset();
check(assembler.size()==0 && !assembler.ready());
check(!MediaModelFragment.encode(9,10,100,3,0,8,0,10,[0,1,2,3],p1));
check(!MediaModelFragment.encode(9,10,100,3,3,8,0,10,[0,1,2,3],p1));
check(!MediaModelFragment.encode(9,10,100,-1,2,8,0,10,[0,1,2,3],p1));
check(!MediaModelFragment.encode(9,10,100,3,2,16777217,0,10,[0,1,2,3],p1));
check(!MediaModelFragment.encode(9,10,100,3,2,3,0,10,[0,1,2,3],p1));
check(!MediaModelFragment.encode(9,10,100,3,2,8,0,9,[0,1,2,3],p1));
check(!MediaModelFragment.encode(9,10,100,3,2,8,4,10,[0,1,2,3],p1));
check(!MediaModelFragment.encode(9,10,100,3,2,8,0,10,[0,1,2,256],p1));
check(!MediaModelFragment.decode(p1,[0]));
check(!MediaModelFragment.inspect(p1,[0]));
0=>p1[35];
check(!MediaModelFragment.inspect(p1,meta));
check(!MediaPacket.inspect(p1,routeMeta));
// Canonical CKTX texture payload, split independently of packet boundaries.
int texture[80]; int pixels[16]; int prefix[20]; int suffix[28]; int reconstructed[48];
for(0=>int i;i<16;i++) i*17=>pixels[i];
check(MediaModelTexture.encode(9,0,100,7,3,1,2,2,pixels,texture));
for(0=>int i;i<20;i++) texture[32+i]=>prefix[i];
for(0=>int i;i<28;i++) texture[52+i]=>suffix[i];
int t1[84]; int t2[92];
check(MediaModelFragment.encode(9,20,200,7,1,48,0,20,prefix,t1));
check(MediaModelFragment.encode(9,21,200,7,1,48,20,20,suffix,t2));
check(assembler.push(t1)==1);
0=>suffix[3];
check(MediaModelFragment.encode(9,21,200,7,1,48,20,20,suffix,t2));
check(!assembler.push(t2));
check(assembler.size()==20 && !assembler.ready());
2=>suffix[3];
check(MediaModelFragment.encode(9,21,200,7,1,48,20,20,suffix,t2));
check(assembler.push(t2)==2);
check(assembler.copy(reconstructed));
for(0=>int i;i<48;i++) check(reconstructed[i]==texture[32+i]);
assembler.reset();
check(MediaModelFragment.encode(9,20,200,8,1,48,0,20,prefix,t1));
check(MediaModelFragment.encode(9,21,200,8,1,48,20,20,suffix,t2));
check(assembler.push(t1)==1);
check(!assembler.push(t2));
check(assembler.size()==20 && !assembler.ready());
assembler.reset();
check(assembler.size()==0 && !assembler.ready());
""",130,p)


def transport_final_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        run("transport", """
int meta[6]; int details[9];
int raster[52]; int model[96]; int pcm[56]; int midi[40]; int video[52];
"<svg xmlns='http://www.w3.org/2000/svg'/>" => string markup;
int vector[MediaVector.packetSize(markup.length())];
"final" => string msg;
int textPacket[MediaText.packetSize(msg.length())];
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int indices[];
[0.25,0.5,0.75,1.0,0.5,0.25,0.0,0.0,0.0,0.5,0.5,0.5,64.0,1.0] @=> float factors[];
[1.0,0.0,0.0,2.0,0.0,1.0,0.0,3.0,0.0,0.0,1.0,4.0,0.0,0.0,0.0,1.0] @=> float matrix[];
int mesh[MediaMeshAttributes.packetSize(3,1,0)];
int materialPacket[MediaModelMaterial.packetSize()];
int texture[MediaModelTexture.packetSize(1,1)];
int node[MediaSceneNode.packetSize(1)];
int anim[MediaModelAnimation.packetSize(5)];
int fragA[MediaModelFragment.packetSize(18)]; int fragB[MediaModelFragment.packetSize(18)];
check(MediaRaster.encode(1,0,100,1,1,[1,2,3,4],raster));
check(MediaVector.encode(2,0,100,markup,vector));
check(MediaModel.encode(3,0,100,xyz,indices,model));
check(MediaPCM.encode(4,0,100,48000,2,[0.0,1.0,-1.0,0.0],pcm));
check(MediaMIDI.encode(5,0,100,144,60,100,midi));
check(MediaVideoFrame.encode(6,0,100,1,1,[1,2,3,4],video));
check(MediaText.encode(7,0,100,msg,textPacket));
check(MediaMeshAttributes.encode(3,1,101,3,0,xyz,indices,mesh));
check(MediaModelMaterial.encode(3,2,102,7,factors,materialPacket));
check(MediaModelTexture.encode(3,3,103,8,7,1,1,1,[17,34,51,255],texture));
check(MediaSceneNode.encode(3,4,104,1,0,-1,matrix,[0,7],node));
check(MediaModelAnimation.encode(3,5,105,5,1,2,0,0,[0.5,0.75],anim));
int prefix[18]; int suffix[18];
for(0=>int i;i<18;i++){texture[32+i]=>prefix[i];texture[50+i]=>suffix[i];}
check(MediaModelFragment.encode(3,6,106,8,1,36,0,6,prefix,fragA));
check(MediaModelFragment.encode(3,7,106,8,1,36,18,6,suffix,fragB));
[raster,vector,model,pcm,midi,video,textPacket,mesh,materialPacket,texture,node,anim,fragA,fragB] @=> int packets[][];
[1,3,4,5,6,7,9,18,19,20,21,22,23,23] @=> int kinds[];
[1,2,3,4,5,6,7,3,3,3,3,3,3,3] @=> int streams[];
[2,0,7,1,8,3,9,4,10,5,11,6,12,13] @=> int order[];
MediaRouter router; MediaModelAssembler assembler;
check(router.configure(127));
for(1=>int i;i<=7;i++) check(router.addStream(i,i,0,100));
MediaSession server; MediaSession client;
check(server.configure(127,256));
check(client.configure(127,512));
check(server.listen(0));
check(client.connect(server.port()));
0=>int accepted;
for(0=>int i;i<100000 && !accepted;i++) server.accept()=>accepted;
check(accepted==1);
for(0=>int i;i<100000 && (!server.connected()||!client.connected());i++){server.poll();client.poll();}
check(server.connected() && client.connected());
check(server.mediaMask()==127 && client.mediaMask()==127);
for(0=>int j;j<14;j++){
    order[j]=>int k;
    check(MediaPacket.inspect(packets[k],meta)==kinds[k]);
    for(0=>int i;i<100000 && client.sendPending();i++){client.poll();server.poll();}
    check(client.sendPacket(packets[k]));
    for(0=>int i;i<100000 && !server.packetSize();i++){client.poll();server.poll();}
    int got[packets[k].size()];
    check(server.receivePacket(got));
    1=>int matches;
    for(0=>int i;i<got.size();i++) if(got[i]!=packets[k][i]) 0=>matches;
    check(matches);
    check(router.route(got,meta)==kinds[k]);
    check(meta[0]==kinds[k] && meta[1]==streams[k] && meta[2]==streams[k]);
    check(meta[5]==got.size()-32);
    check(!router.route(got,meta));
    if(k==12) check(assembler.push(got)==1);
    if(k==13) check(assembler.push(got)==2);
}
check(assembler.ready() && assembler.size()==36);
int result[36];
check(assembler.copy(result));
for(0=>int i;i<36;i++) check(result[i]==texture[32+i]);
check(router.packets(3)==8 && router.nextSequence(3)==8);
for(1=>int i;i<=7;i++) if(i!=3) check(router.packets(i)==1 && router.nextSequence(i)==1);
check(MediaModelMaterial.decode(materialPacket,factors));
check(MediaSceneNode.decode(node,matrix,[0,0]));
check(MediaModelAnimation.inspect(anim,details));
check(details[3]==5 && details[4]==1 && details[5]==2);
assembler.reset();
check(!assembler.ready() && assembler.size()==0);
router.clear();
check(router.streams()==0);
server.close();client.close();
""",194,p)


def geometry_guides():
    with tempfile.TemporaryDirectory() as directory:
        run("geometry", """
MediaGeometry g;
MediaGeometry other;
check(g.guideCount()==0);
check(g.addGuide(0,12.0,0));
check(g.addGuide(1,25.0,1));
check(g.guideCount()==2 && other.guideCount()==0);
check(g.guideAxis(0)==0 && g.guideAxis(1)==1);
check(g.guidePosition(0,100.0)==12.0);
check(g.guidePosition(1,200.0)==50.0);
check(g.guidePosition(1,400.0)==100.0);
check(!g.addGuide(2,0.0,0));
check(!g.addGuide(0,101.0,1));
check(!g.addGuide(0,-1.0,1));
check(!g.addGuide(0,0.0,2));
check(g.guideCount()==2);
check(g.guideAxis(-1)==-1);
check(!g.removeGuide(2));
check(g.removeGuide(0));
check(g.guideCount()==1 && g.guideAxis(0)==1);
g.clearGuides();
check(g.guideCount()==0);
check(g.grid(10.0,20.0,2.0,-3.0));
check(g.snap(0,8.0)==12.0);
check(g.snap(1,8.0)==17.0);
check(g.snap(0,-4.0)==-8.0);
check(!g.grid(0.0,20.0,0.0,0.0));
check(g.snap(0,8.0)==12.0);
check(MediaGeometry.align(100.0,20.0,0.0)==100.0);
check(MediaGeometry.align(100.0,20.0,0.5)==90.0);
check(MediaGeometry.align(100.0,20.0,1.0)==80.0);
check(MediaGeometry.distribute(0.0,100.0,0.25)==25.0);
check(MediaGeometry.distribute(100.0,0.0,0.25)==75.0);
check(MediaGeometry.distribute(-10.0,10.0,0.5)==0.0);
g.guidePosition(0,10.0)=>float bad;
check(bad!=bad);
MediaGeometry.align(0.0,-1.0,0.5)=>bad;
check(bad!=bad);
MediaGeometry.distribute(0.0,1.0,1.1)=>bad;
check(bad!=bad);
g.snap(2,1.0)=>bad;
check(bad!=bad);
""", 34, pathlib.Path(directory))


def geometry_transforms():
    with tempfile.TemporaryDirectory() as directory:
        run("geometry", """
MediaTransform2D t; MediaTransform2D other;
check(t.mapX(2.0,3.0)==2.0 && t.mapY(2.0,3.0)==3.0);
check(t.translate(4.0,-2.0));
check(t.mapX(2.0,3.0)==6.0 && t.mapY(2.0,3.0)==1.0);
check(other.mapX(2.0,3.0)==2.0);
check(t.scale(2.0,3.0));
check(t.mapX(2.0,3.0)==12.0 && t.mapY(2.0,3.0)==3.0);
check(t.invert());
check(Math.fabs(t.mapX(12.0,3.0)-2.0)<0.000001);
check(Math.fabs(t.mapY(12.0,3.0)-3.0)<0.000001);
t.reset();
check(t.rotate(pi/2));
check(Math.fabs(t.mapX(2.0,3.0)+3.0)<0.000001);
check(Math.fabs(t.mapY(2.0,3.0)-2.0)<0.000001);
check(t.rotate(pi/2));
check(Math.fabs(t.mapX(2.0,3.0)+2.0)<0.000001);
t.reset();
check(t.scale(-1.0,1.0));
check(t.mapX(2.0,3.0)==-2.0 && t.mapY(2.0,3.0)==3.0);
t.reset();
check(t.shear(2.0,0.0));
check(t.mapX(2.0,3.0)==8.0 && t.mapY(2.0,3.0)==3.0);
check(t.setMatrix(1.0,0.0,0.0,0.0,1.0,0.0,0.5,0.0,1.0));
check(t.mapX(2.0,4.0)==1.0 && t.mapY(2.0,4.0)==2.0);
t.mapX(-2.0,4.0)=>float bad;
check(bad!=bad);
check(t.invert());
check(Math.fabs(t.mapX(1.0,2.0)-2.0)<0.000001);
check(Math.fabs(t.mapY(1.0,2.0)-4.0)<0.000001);
check(!t.setMatrix(1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0));
check(Math.fabs(t.mapX(1.0,2.0)-2.0)<0.000001);
t.reset();
check(t.scale(0.0,1.0));
check(!t.invert());
check(t.mapX(2.0,3.0)==0.0);
t.matrixAt(9)=>bad;
check(bad!=bad);
check(t.matrixAt(4)==1.0);
""", 31, pathlib.Path(directory))


def geometry_deformation():
    with tempfile.TemporaryDirectory() as directory:
        run("geometry", """
MediaDeformation2D d; MediaDeformation2D other;
check(d.width()==0 && d.height()==0);
check(!d.move(0.0,0.0,1.0,1.0,1.0));
check(d.configure(3,3,0.0,0.0,10.0,10.0));
check(d.width()==3 && d.height()==3 && other.width()==0);
check(d.pointX(1,1)==0.0 && d.pointY(1,1)==0.0);
check(d.setPoint(1,1,8.0,-4.0));
check(d.pointX(1,1)==8.0 && d.pointY(1,1)==-4.0);
check(d.sampleX(5.0,5.0)==2.0 && d.sampleY(5.0,5.0)==-1.0);
check(d.sampleX(20.0,20.0)==0.0);
check(d.sampleX(-1.0,5.0)==0.0);
check(!d.setPoint(3,1,8.0,9.0));
check(!d.configure(1,3,0.0,0.0,10.0,10.0));
check(!d.configure(3,3,0.0,0.0,0.0,10.0));
check(d.width()==3 && d.pointX(1,1)==8.0);
d.clear();
check(d.move(10.0,10.0,15.0,6.0,-3.0));
check(d.pointX(1,1)==6.0 && d.pointY(1,1)==-3.0);
check(Math.fabs(d.pointX(0,1)-2.0)<0.000001);
check(d.pointX(0,0)>0.0);
check(!d.move(10.0,10.0,0.0,1.0,1.0));
check(d.pointX(1,1)==6.0);
check(d.erase(10.0,10.0,5.0,1.0));
check(d.pointX(1,1)==0.0 && d.pointY(1,1)==0.0);
check(Math.fabs(d.pointX(0,1)-2.0)<0.000001);
d.clear();
check(d.radial(10.0,10.0,20.0,1.0));
check(d.pointX(2,1)==5.0 && d.pointX(0,1)==-5.0);
check(d.radial(10.0,10.0,20.0,-1.0));
check(d.pointX(2,1)==0.0 && d.pointX(0,1)==0.0);
check(d.twist(10.0,10.0,20.0,pi));
check(Math.fabs(d.pointX(2,1)+10.0)<0.000001);
check(Math.fabs(d.pointY(2,1)-10.0)<0.000001);
d.clear();
check(d.twist(10.0,10.0,20.0,-pi));
check(Math.fabs(d.pointY(2,1)+10.0)<0.000001);
d.clear();
check(d.setPoint(1,1,9.0,18.0));
check(d.smooth(10.0,10.0,5.0,1.0));
check(Math.fabs(d.pointX(1,1)-1.0)<0.000001);
check(Math.fabs(d.pointY(1,1)-2.0)<0.000001);
check(d.pointX(0,1)==0.0);
check(!d.smooth(10.0,10.0,5.0,1.1));
check(!d.erase(10.0,10.0,5.0,-0.1));
d.pointX(-1,0)=>float bad;
check(bad!=bad);
other.sampleY(0.0,0.0)=>bad;
check(bad!=bad);
check(d.configure(2,2,-5.0,2.0,4.0,6.0));
check(d.setPoint(1,1,4.0,8.0));
check(d.sampleX(-3.0,5.0)==1.0 && d.sampleY(-3.0,5.0)==2.0);
""", 44, pathlib.Path(directory))


def geometry_raster_warp():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
@import "MediaGeometry";
RasterImage im;
[255,0,0,255,0,0,255,255] @=> int pixels[];
[1.0,0.0,-1.0,0.0,1.0,0.0,0.0,0.0,1.0] @=> float m[];
check(im.importPixels(2,1,pixels));
check(im.warpMatrix(3,1,m,0,0));
check(im.width()==3 && im.height()==1);
check(im.pixelAt(0,0,3)==0);
check(im.pixelAt(1,0,0)==255 && im.pixelAt(2,0,2)==255);
check(im.importPixels(2,1,pixels));
check(im.warpMatrix(3,1,m,0,1));
check(im.pixelAt(0,0,0)==255 && im.pixelAt(0,0,3)==255);
check(im.importPixels(2,1,pixels));
[1.0,0.0,0.5,0.0,1.0,0.0,0.0,0.0,1.0] @=> float half[];
check(im.warpMatrix(1,1,half,1,0));
check(im.pixelAt(0,0,0)==128 && im.pixelAt(0,0,2)==128);
check(im.pixelAt(0,0,3)==255);
check(im.importPixels(2,1,[255,0,0,0,0,0,255,255]));
check(im.warpMatrix(1,1,half,1,0));
check(im.pixelAt(0,0,0)==0 && im.pixelAt(0,0,2)==255 && im.pixelAt(0,0,3)==128);
check(im.importPixels(2,1,pixels));
check(!im.warpMatrix(0,1,m,0,0));
check(!im.warpMatrix(2,1,m,2,0));
check(!im.warpMatrix(2,1,m,0,2));
check(!im.warpMatrix(2,1,[1.0],0,0));
check(im.width()==2 && im.pixelAt(0,0,0)==255);
MediaTransform2D t;
check(t.translate(1.0,0.0));
check(t.invert());
float matrix[9];
for(0=>int i;i<9;i++) t.matrixAt(i)=>matrix[i];
check(im.warpMatrix(2,1,matrix,0,0));
check(im.pixelAt(0,0,3)==0 && im.pixelAt(1,0,0)==255);
check(im.importPixels(2,1,pixels));
MediaDeformation2D d;
check(d.configure(2,2,0.0,0.0,1.0,1.0));
check(d.setPoint(0,0,1.0,0.0));
check(d.setPoint(1,0,-1.0,0.0));
float delta[4];
for(0=>int i;i<2;i++){d.sampleX(i,0.0)=>delta[2*i];d.sampleY(i,0.0)=>delta[2*i+1];}
check(im.warpDisplacement(2,1,delta,0,0));
check(im.pixelAt(0,0,2)==255 && im.pixelAt(1,0,0)==255);
check(!im.warpDisplacement(2,1,[0.0],0,0));
check(im.pixelAt(0,0,2)==255);
check(im.importPixels(2,1,pixels));
check(im.warpMatrix(2,1,[1.0,0.0,0.0,0.0,1.0,0.0,1.0,0.0,0.0],0,0));
check(im.pixelAt(0,0,3)==0 && im.pixelAt(1,0,2)==255);
""", 36, pathlib.Path(directory))


def geometry_projection():
    with tempfile.TemporaryDirectory() as directory:
        run("geometry", """
check(MediaGeometry.equalGapPosition(0.0,100.0,60.0,0.0,3,0)==0.0);
check(MediaGeometry.equalGapPosition(0.0,100.0,60.0,10.0,3,1)==30.0);
check(MediaGeometry.equalGapPosition(0.0,100.0,60.0,30.0,3,2)==70.0);
check(MediaGeometry.equalGapPosition(-10.0,50.0,60.0,10.0,3,1)==0.0);
MediaGeometry.equalGapPosition(0.0,10.0,20.0,0.0,2,0)=>float bad;
check(bad!=bad);
MediaGeometry.equalGapPosition(0.0,10.0,2.0,0.0,1,0)=>bad;
check(bad!=bad);
MediaGeometry.equalGapPosition(0.0,10.0,2.0,1.0,2,0)=>bad;
check(bad!=bad);
MediaGeometry.equalGapPosition(0.0,10.0,2.0,0.0,2,2)=>bad;
check(bad!=bad);
[1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0] @=> float m[];
float out[3];
check(MediaGeometry.projectPoint(m,2.0,3.0,4.0,out));
check(out[0]==2.0 && out[1]==3.0 && out[2]==4.0);
5.0=>m[3];-2.0=>m[7];3.0=>m[11];
check(MediaGeometry.projectPoint(m,2.0,3.0,4.0,out));
check(out[0]==7.0 && out[1]==1.0 && out[2]==7.0);
0.0=>m[3];0.0=>m[7];0.0=>m[11];
1.0=>m[14];0.0=>m[15];
check(MediaGeometry.projectPoint(m,2.0,4.0,2.0,out));
check(out[0]==1.0 && out[1]==2.0 && out[2]==1.0);
check(!MediaGeometry.projectPoint(m,2.0,4.0,0.0,out));
check(out[0]==1.0 && out[1]==2.0 && out[2]==1.0);
check(!MediaGeometry.projectPoint([1.0],2.0,4.0,2.0,out));
check(!MediaGeometry.projectPoint(m,2.0,4.0,2.0,[0.0]));
check(MediaGeometry.projectPoint(m,-2.0,-4.0,-2.0,out));
check(out[0]==1.0 && out[1]==2.0 && out[2]==1.0);
""", 20, pathlib.Path(directory))


def geometry_vector_paths():
    with tempfile.TemporaryDirectory() as directory:
        run("vector", """
VectorImage v;
check(v.create(32,32));
check(v.addPath("M 1 1 L 10 1 Q 15 1 15 10 C 15 15 5 15 1 10 Z",16711680,1.0));
check(v.shapes()==1);
check(v.shapeType(0)=="path");
check(v.getPath(0)=="M 1 1 L 10 1 Q 15 1 15 10 C 15 15 5 15 1 10 Z");
check(!v.addPath("L 1 2",0,1.0));
check(!v.addPath("M 0 0 C 1 2 3",0,1.0));
check(!v.addPath("M 0 0 L 1000001 2",0,1.0));
check(!v.addPath("M 0 0 Z",0,1.0));
check(!v.addPath("M 0 0 L 1 1",0,-1.0));
check(v.shapes()==1);
check(v.setPath(0,"M 2 2 L 20 2 L 20 20 Z"));
check(v.getPath(0)=="M 2 2 L 20 2 L 20 20 Z");
check(!v.setPath(0,"M 0 0 Q 1 2"));
check(v.getPath(0)=="M 2 2 L 20 2 L 20 20 Z");
check(v.addRect(0.0,0.0,2.0,2.0,0,1.0));
check(v.getPath(1)=="");
check(!v.setPath(1,"M 0 0 L 1 1"));
check(v.getPath(-1)=="");
check(v.setPath(0,"M 1 1 C 2 3 4 5 6 7 Q 8 9 10 11 Z"));
check(v.save("paths.svg"));
VectorImage loaded;
check(loaded.loadEditable("paths.svg"));
check(loaded.shapes()==2);
check(loaded.getPath(0)==v.getPath(0));
check(loaded.removeShape(0));
check(loaded.shapes()==1 && loaded.shapeType(0)=="rect");
""", 26, pathlib.Path(directory))


def geometry_path_operations():
    with tempfile.TemporaryDirectory() as directory:
        run("vector", """
VectorImage v;
check(v.create(32,32));
check(v.addPath("M 1 2 L 3 4 Q 5 6 7 8 C 9 10 11 12 13 14 Z",0,1.0));
check(v.reversePath(0));
check(v.getPath(0)=="M 13 14 C 11 12 9 10 7 8 Q 5 6 3 4 L 1 2 Z");
check(v.reversePath(0));
check(v.getPath(0)=="M 1 2 L 3 4 Q 5 6 7 8 C 9 10 11 12 13 14 Z");
check(v.addPath("M 0 0 L 1 1 M 2 2 L 3 3",0,1.0));
check(v.reversePath(1));
check(v.getPath(1)=="M 1 1 L 0 0 M 3 3 L 2 2");
check(!v.joinPaths(0,0));
check(!v.joinPaths(0,99));
check(v.shapes()==2);
check(v.joinPaths(0,1));
check(v.shapes()==1);
check(v.getPath(0)=="M 1 2 L 3 4 Q 5 6 7 8 C 9 10 11 12 13 14 Z M 1 1 L 0 0 M 3 3 L 2 2");
check(v.addPath("M 8 8 L 9 9",255,1.0));
check(!v.joinPaths(0,1));
check(v.shapes()==2);
check(v.addPath("M 5 5 L 6 6",0,1.0));
check(v.joinPaths(2,0));
check(v.shapes()==2);
check(v.getPath(1)=="M 5 5 L 6 6 M 1 2 L 3 4 Q 5 6 7 8 C 9 10 11 12 13 14 Z M 1 1 L 0 0 M 3 3 L 2 2");
check(v.addRect(0.0,0.0,2.0,2.0,0,1.0));
check(!v.reversePath(2));
check(!v.reversePath(-1));
check(!v.joinPaths(1,2));
check(v.shapes()==3);
check(v.save("joined.svg"));
VectorImage loaded;
check(loaded.loadEditable("joined.svg"));
check(loaded.getPath(1)==v.getPath(1));
""", 30, pathlib.Path(directory))


def geometry_selection_paths():
    with tempfile.TemporaryDirectory() as directory:
        run("vector", """
@import "RasterIO";
VectorImage v;
[255,255,0,0,255,100,0,200,0,0,0,255] @=> int mask[];
int got[12];
check(v.importSelection(4,3,mask,128,16711680,1.0));
check(v.shapes()==1 && v.shapeType(0)=="path");
check(v.exportAlpha(4,3,got));
for(0=>int i;i<12;i++) check(got[i]==(mask[i]>=128?255:0));
check(v.getPath(0).length()>0);
int rgba[48];
check(v.exportPixels(4,3,rgba));
RasterImage raster;
check(raster.importPixels(4,3,rgba));
check(raster.pixelAt(0,0,0)==255 && raster.pixelAt(0,0,3)==255);
check(raster.pixelAt(2,0,3)==0);
check(v.save("selection.svg"));
VectorImage loaded;
check(loaded.loadEditable("selection.svg"));
check(loaded.getPath(0)==v.getPath(0));
check(loaded.exportAlpha(4,3,got));
for(0=>int i;i<12;i++) check(got[i]==(mask[i]>=128?255:0));
check(!v.importSelection(4,3,[0],128,0,1.0));
check(!v.importSelection(1,1,[256],128,0,1.0));
check(!v.importSelection(4,3,mask,0,0,1.0));
check(!v.importSelection(4,3,mask,256,0,1.0));
check(!v.importSelection(4,3,mask,128,0,-1.0));
check(v.shapes()==1);
check(v.importSelection(2,2,[0,0,0,0],128,0,1.0));
check(v.shapes()==0);
int empty[4];
check(v.exportAlpha(2,2,empty));
check(empty[0]==0 && empty[1]==0 && empty[2]==0 && empty[3]==0);
check(v.importSelection(2,2,[255,255,255,255],255,0,1.0));
check(v.exportAlpha(2,2,empty));
check(empty[0]==255 && empty[1]==255 && empty[2]==255 && empty[3]==255);
""", 49, pathlib.Path(directory))


def analysis_numeric():
    with tempfile.TemporaryDirectory() as directory:
        run("analysis", """
[1.0,2.0,3.0,4.0] @=> float values[];
float summary[4];
check(MediaAnalysis.summary(values,0,summary));
check(summary[0]==2.5);
check(Math.fabs(summary[1]-Math.sqrt(1.25))<0.000001);
check(summary[2]==1.0 && summary[3]==4.0);
check(MediaAnalysis.summary(values,1,summary));
check(Math.fabs(summary[1]-Math.sqrt(5.0/3.0))<0.000001);
check(MediaAnalysis.percentile(values,0.0)==1.0);
check(MediaAnalysis.percentile(values,100.0)==4.0);
check(MediaAnalysis.percentile(values,50.0)==2.5);
check(MediaAnalysis.percentile(values,25.0)==1.75);
check(MediaAnalysis.percentile([4.0,1.0,3.0,2.0],50.0)==2.5);
check(MediaAnalysis.countRange(values,2.0,3.0)==2);
check(MediaAnalysis.countRange(values,5.0,6.0)==0);
check(MediaAnalysis.countRange(values,3.0,2.0)==-1);
int bins[3];
check(MediaAnalysis.histogram(values,1.0,4.0,bins));
check(bins[0]==1 && bins[1]==1 && bins[2]==2);
check(MediaAnalysis.histogram(values,2.0,4.0,bins));
check(bins[0]==1 && bins[1]==1 && bins[2]==1);
check(!MediaAnalysis.histogram(values,4.0,4.0,bins));
check(bins[0]==1 && bins[1]==1 && bins[2]==1);
float cmp[2];
check(MediaAnalysis.compare(values,[1.0,4.0,3.0,2.0],cmp));
check(cmp[0]==1.0 && cmp[1]==2.0);
check(!MediaAnalysis.compare(values,[1.0],cmp));
check(cmp[0]==1.0 && cmp[1]==2.0);
check(!MediaAnalysis.summary([1.0],1,summary));
check(!MediaAnalysis.summary(values,2,summary));
check(!MediaAnalysis.summary(values,0,[0.0]));
check(MediaAnalysis.summary([7.0],0,summary));
check(summary[0]==7.0 && summary[1]==0.0 && summary[2]==7.0 && summary[3]==7.0);
MediaAnalysis.percentile(values,101.0)=>float bad;
check(bad!=bad);
""", 30, pathlib.Path(directory))


def analysis_raster():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
@import "MediaAnalysis";
RasterImage im;
check(im.importPixels(3,2,[10,20,30,255,40,50,60,128,70,80,90,0,100,110,120,255,130,140,150,128,160,170,180,64]));
float s[6];
check(im.analysisSamples(0,0,3,2,0,0,s));
check(s[0]==10.0 && s[5]==160.0);
check(im.analysisSamples(0,0,3,2,1,0,s));
check(s[0]==20.0 && s[5]==170.0);
check(im.analysisSamples(0,0,3,2,2,0,s));
check(s[0]==30.0 && s[5]==180.0);
check(im.analysisSamples(0,0,3,2,3,0,s));
check(s[0]==255.0 && s[2]==0.0 && s[5]==64.0);
check(im.analysisSamples(0,0,3,2,4,0,s));
check(Math.fabs(s[0]-18.596)<0.000001);
float region[4];
check(im.analysisSamples(1,0,2,2,0,0,region));
check(region[0]==40.0 && region[1]==70.0 && region[2]==130.0 && region[3]==160.0);
float stats[4];
check(MediaAnalysis.summary(region,0,stats));
check(stats[0]==100.0 && stats[2]==40.0 && stats[3]==160.0);
check(MediaAnalysis.percentile(region,50.0)==100.0);
check(MediaAnalysis.countRange(region,40.0,70.0)==2);
int bins[2];
check(MediaAnalysis.histogram(region,0.0,200.0,bins));
check(bins[0]==2 && bins[1]==2);
im.red(0.5);
check(im.analysisSamples(1,0,2,2,0,1,region));
check(region[0]==20.0 && region[3]==80.0);
check(im.pixelAt(1,0,0)==40);
check(im.analysisSamples(1,0,2,2,0,0,region));
check(region[0]==40.0 && region[3]==160.0);
check(!im.analysisSamples(-1,0,2,2,0,0,region));
check(!im.analysisSamples(2,0,2,2,0,0,region));
check(!im.analysisSamples(0,0,0,2,0,0,region));
check(!im.analysisSamples(0,0,2,2,5,0,region));
check(!im.analysisSamples(0,0,2,2,0,2,region));
check(!im.analysisSamples(0,0,2,2,0,0,s));
check(region[0]==40.0 && region[3]==160.0);
float one[1];
check(im.analysisSamples(2,1,1,1,3,0,one));
check(one[0]==64.0);
RasterImage empty;
check(!empty.analysisSamples(0,0,1,1,0,0,one));
""", 34, pathlib.Path(directory))


def color_conversions():
    with tempfile.TemporaryDirectory() as directory:
        run("analysis", """
float result[3]; float back[3];
check(MediaColor.convertColor(0,2,[1.0,0.0,0.0],result));
check(result[0]==0.0 && result[1]==1.0 && result[2]==1.0);
check(MediaColor.convertColor(0,2,[0.0,1.0,0.0],result));
check(result[0]==120.0 && result[1]==1.0);
check(MediaColor.convertColor(2,0,[240.0,1.0,1.0],result));
check(result[0]==0.0 && result[1]==0.0 && result[2]==1.0);
check(MediaColor.convertColor(2,0,[-120.0,1.0,1.0],result));
check(result[2]==1.0);
check(MediaColor.convertColor(0,3,[1.0,0.0,0.0],result));
check(result[0]==0.0 && result[1]==1.0 && result[2]==0.5);
check(MediaColor.convertColor(3,0,[60.0,1.0,0.5],result));
check(result[0]==1.0 && result[1]==1.0 && result[2]==0.0);
check(MediaColor.convertColor(0,3,[0.4,0.4,0.4],result));
check(result[0]==0.0 && result[1]==0.0 && result[2]==0.4);
check(MediaColor.convertColor(0,1,[0.5,0.0,1.0],result));
check(Math.fabs(result[0]-0.21404114)<0.000001);
check(MediaColor.convertColor(1,0,result,back));
check(Math.fabs(back[0]-0.5)<0.000001 && Math.fabs(back[2]-1.0)<0.000001);
check(MediaColor.convertColor(0,4,[1.0,0.0,0.0],result));
check(Math.fabs(result[0]-53.2408)<0.001 && Math.fabs(result[1]-80.0925)<0.001 && Math.fabs(result[2]-67.2032)<0.001);
check(MediaColor.convertColor(4,0,result,back));
check(Math.fabs(back[0]-1.0)<0.00001 && Math.fabs(back[1])<0.00001 && Math.fabs(back[2])<0.00001);
check(MediaColor.convertColor(4,5,[50.0,3.0,4.0],result));
check(Math.fabs(result[1]-5.0)<0.000001);
check(MediaColor.convertColor(5,4,result,back));
check(Math.fabs(back[1]-3.0)<0.000001 && Math.fabs(back[2]-4.0)<0.000001);
check(MediaColor.convertColor(0,6,[1.0,0.0,0.0],result));
check(Math.fabs(result[0]-0.49844)<0.0001 && result[0]==result[1] && result[1]==result[2]);
check(!MediaColor.convertColor(0,2,[2.0,0.0,0.0],result));
check(Math.fabs(result[0]-0.49844)<0.0001);
check(!MediaColor.convertColor(7,0,[0.0,0.0,0.0],result));
check(!MediaColor.convertColor(0,2,[0.0],result));
check(!MediaColor.convertColor(0,2,[0.0,0.0,0.0],[0.0]));
check(MediaColor.convertColor(0,2,[0.0,0.0,0.0],result));
check(result[0]==0.0 && result[1]==0.0 && result[2]==0.0);
""", 35, pathlib.Path(directory))


def color_indexed():
    with tempfile.TemporaryDirectory() as directory:
        run("analysis", """
[0,0,0,255,255,255,255,255] @=> int colors[];
[0,0,0,255,255,255,255,255,120,120,120,255,200,200,200,255] @=> int pixels[];
int indices[4]; int restored[16];
check(MediaPalette.encodeIndexed(4,1,pixels,colors,0,indices));
check(indices[0]==0 && indices[1]==1 && indices[2]==0 && indices[3]==1);
check(MediaPalette.decodeIndexed(indices,colors,restored));
check(restored[0]==0 && restored[4]==255 && restored[8]==0 && restored[12]==255);
check(restored[3]==255 && restored[15]==255);
check(MediaPalette.reorderPalette(indices,colors,[1,0]));
check(colors[0]==255 && colors[4]==0);
check(indices[0]==1 && indices[1]==0 && indices[2]==1 && indices[3]==0);
check(MediaPalette.decodeIndexed(indices,colors,restored));
check(restored[0]==0 && restored[4]==255 && restored[8]==0 && restored[12]==255);
check(!MediaPalette.reorderPalette(indices,colors,[0,0]));
check(colors[0]==255 && indices[0]==1);
check(!MediaPalette.reorderPalette(indices,colors,[0,2]));
check(!MediaPalette.reorderPalette(indices,colors,[0]));
check(!MediaPalette.decodeIndexed([2],colors,restored));
check(!MediaPalette.decodeIndexed([0,1,0,2],colors,restored));
check(restored[0]==0 && restored[4]==255);
check(!MediaPalette.encodeIndexed(0,1,pixels,colors,0,indices));
check(!MediaPalette.encodeIndexed(4,1,pixels,colors,2,indices));
check(!MediaPalette.encodeIndexed(4,1,pixels,[0,0,0],0,indices));
check(!MediaPalette.encodeIndexed(4,1,[0,0,0,255],colors,0,indices));
check(indices[0]==1 && indices[1]==0);
[0,0,0,255,255,255,255,255] @=> int bw[];
[128,128,128,255,128,128,128,255,128,128,128,255,128,128,128,255] @=> int grayPixels[];
check(MediaPalette.encodeIndexed(4,1,grayPixels,bw,0,indices));
check(indices[0]==1 && indices[1]==1 && indices[2]==1 && indices[3]==1);
check(MediaPalette.encodeIndexed(4,1,grayPixels,bw,1,indices));
check(indices[0]==1 && indices[1]==0 && indices[2]==1 && indices[3]==0);
int gridIndices[4];
check(MediaPalette.encodeIndexed(2,2,grayPixels,bw,1,gridIndices));
check(gridIndices[0]==1 && gridIndices[1]==0 && gridIndices[2]==0 && gridIndices[3]==1);
check(MediaPalette.encodeIndexed(1,1,[0,0,0,0],[0,0,0,0,0,0,0,255],0,[0]));
int alphaIndex[1];
check(MediaPalette.encodeIndexed(1,1,[0,0,0,0],[0,0,0,255,0,0,0,0],0,alphaIndex));
check(alphaIndex[0]==1);
check(!MediaPalette.encodeIndexed(1,1,[256,0,0,0],bw,0,alphaIndex));
check(alphaIndex[0]==1);
""", 33, pathlib.Path(directory))


def value_curves():
    with tempfile.TemporaryDirectory() as directory:
        run("analysis", """
[0.0,0.5,1.0] @=> float knotInputs[];
[0.0,0.8,1.0] @=> float knotOutputs[];
check(Math.fabs(MediaCurve.evaluate(knotInputs,knotOutputs,0.25,1)-0.4)<0.000001);
check(Math.fabs(MediaCurve.evaluate(knotInputs,knotOutputs,0.75,1)-0.9)<0.000001);
check(MediaCurve.evaluate(knotInputs,knotOutputs,-1.0,1)==0.0);
check(MediaCurve.evaluate(knotInputs,knotOutputs,2.0,1)==1.0);
check(MediaCurve.evaluate(knotInputs,knotOutputs,0.25,0)==0.0);
check(MediaCurve.evaluate(knotInputs,knotOutputs,0.5,0)==0.8);
check(MediaCurve.evaluate(knotInputs,knotOutputs,1.0,0)==1.0);
check(Math.fabs(MediaCurve.evaluate(knotInputs,knotOutputs,0.125,2)-0.125)<0.000001);
check(Math.fabs(MediaCurve.evaluate(knotInputs,knotOutputs,0.25,2)-0.4)<0.000001);
check(Math.fabs(MediaCurve.evaluate([-2.0,2.0],[4.0,-4.0],1.0,1)+2.0)<0.000001);
float mapped[5];
[0.0,0.25,0.5,0.75,1.0] @=> float samples[];
check(MediaCurve.apply(knotInputs,knotOutputs,samples,1,mapped));
check(mapped[0]==0.0 && mapped[2]==0.8 && mapped[4]==1.0);
check(Math.fabs(mapped[1]-0.4)<0.000001 && Math.fabs(mapped[3]-0.9)<0.000001);
check(samples[1]==0.25 && samples[2]==0.5);
check(MediaCurve.buildLUT(knotInputs,knotOutputs,0.0,1.0,1,mapped));
check(mapped[0]==0.0 && mapped[4]==1.0 && Math.fabs(mapped[3]-0.9)<0.000001);
check(MediaCurve.buildLUT(knotInputs,knotOutputs,-1.0,2.0,0,mapped));
check(mapped[0]==0.0 && mapped[1]==0.0 && mapped[2]==0.8 && mapped[3]==1.0 && mapped[4]==1.0);
check(!MediaCurve.apply([0.0,0.0],[0.0,1.0],samples,1,mapped));
check(!MediaCurve.apply([1.0,0.0],[0.0,1.0],samples,1,mapped));
check(!MediaCurve.apply([0.0],[0.0],samples,1,mapped));
check(!MediaCurve.apply(knotInputs,[0.0,1.0],samples,1,mapped));
check(!MediaCurve.apply(knotInputs,knotOutputs,samples,3,mapped));
check(!MediaCurve.apply(knotInputs,knotOutputs,samples,1,[0.0]));
check(!MediaCurve.buildLUT(knotInputs,knotOutputs,1.0,0.0,1,mapped));
check(!MediaCurve.buildLUT(knotInputs,knotOutputs,0.0,1.0,1,[0.0]));
check(mapped[2]==0.8 && mapped[4]==1.0);
MediaCurve.evaluate([0.0,0.0],[0.0,1.0],0.5,1) => float invalidValue;
check(invalidValue!=invalidValue);
check(MediaCurve.apply(knotInputs,knotOutputs,samples,1,samples));
check(Math.fabs(samples[1]-0.4)<0.000001 && samples[2]==0.8);
float midiValues[3];
check(MediaCurve.buildLUT([0.0,1.0],[0.0,127.0],0.0,1.0,1,midiValues));
check(midiValues[0]==0.0 && midiValues[1]==63.5 && midiValues[2]==127.0);
""", 32, pathlib.Path(directory))


def raster_final_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(img.importPixels(2,1,[10,0,0,255,20,0,0,128]));
check(!img.warpMatrix(2,1,[1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0],0,2));
check(!img.warpDisplacement(2,1,[0.0,0.0,0.0,0.0],0,2));
check(img.pixelAt(0,0,0)==10 && img.pixelAt(1,0,3)==128);
check(img.mapCoordinates(2,1,[1.0,0.0,2.0,0.0],0,0,2));
check(img.pixelAt(0,0,0)==20 && img.pixelAt(1,0,0)==10);
check(img.mapCoordinates(2,1,[0.5,0.0,0.5,0.0],0,1,2));
check(img.pixelAt(0,0,3)==192 && img.pixelAt(1,0,3)==192);
check(img.pixelAt(0,0,0)==13 && img.pixelAt(1,0,0)==13);
check(!img.mapCoordinates(2,1,[0.0],0,1,2));
check(img.pixelAt(0,0,3)==192);
""", 11, pathlib.Path(directory))


def raster_gap_recovery():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(img.importPixels(2,1,[100,0,0,128,200,0,0,128]));
check(img.recursiveComposite(2,1,2,[1.0,0.0,0.0,0.0,1.0,0.0],1.0,0,1));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(0,0,3)==192);
check(img.importPixels(2,1,[100,0,0,255,200,0,0,255]));
check(img.recursiveComposite(2,1,1,[1.0,0.0,0.0,0.0,1.0,0.0],0.0,0,1));
check(img.pixelAt(0,0,3)==0);
check(img.importPixels(2,1,[100,0,0,255,200,0,0,128]));
check(img.paperComposite(1,42,0.0,1.0,0));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,0,0)==200 && img.pixelAt(1,0,3)==128);
check(!img.paperComposite(0,42,0.0,1.0,0));
check(!img.paperComposite(1,42,1.1,1.0,0));
check(!img.paperComposite(1,42,0.0,1.1,0));
check(!img.recursiveComposite(2,1,0,[1.0,0.0,0.0,0.0,1.0,0.0],1.0,0,1));
check(!img.recursiveComposite(2,1,1,[1.0],1.0,0,1));
check(img.pixelAt(1,0,0)==200);
check(img.importPixels(2,1,[0,0,0,255,200,0,0,255]));
check(img.advancedRemap(2,1,4,1,42,[0.5,0.0,0.0,0.0,0.0,0.0],0,2));
check(img.pixelAt(0,0,0)==img.pixelAt(1,0,0));
""", 18, pathlib.Path(directory))


def raster_advanced_remapping():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(img.importPixels(2,2,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.advancedRemap(2,2,0,2,42,[0.0,0.0,0.0,0.0,0.0,0.0],1,2));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,1,3)==255);
check(img.advancedRemap(2,2,1,2,42,[4.0,0.0,0.0,0.0,0.0,0.0],1,2));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,1,3)==255);
check(img.advancedRemap(2,2,2,2,42,[1.0,0.0,0.0,0.0,1.0,0.0],1,2));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,1,3)==255);
check(img.advancedRemap(2,2,3,2,42,[2.0,0.0,0.0,0.0,0.0,0.0],1,2));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,1,3)==255);
check(img.advancedRemap(2,2,4,2,42,[0.25,0.0,0.0,0.0,0.0,0.0],1,2));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,1,3)==255);
check(img.advancedRemap(2,2,5,2,42,[2.0,2.0,0.0,0.0,0.0,0.0],1,2));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,1,3)==255);
check(img.advancedRemap(2,2,6,2,42,[4.0,0.0,0.0,0.0,0.0,0.0],1,2));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,1,3)==255);
check(img.importPixels(2,1,[10,0,0,255,30,0,0,255]));
check(img.advancedRemap(4,1,5,1,42,[2.0,1.0,0.0,0.0,0.0,0.0],0,2));
check(img.pixelAt(0,0,0)==10 && img.pixelAt(1,0,0)==30 && img.pixelAt(2,0,0)==10 && img.pixelAt(3,0,0)==30);
check(img.advancedRemap(4,1,2,1,42,[1.0,0.0,0.0,0.0,1.0,0.0],0,1));
check(img.pixelAt(3,0,0)==30);
check(!img.advancedRemap(4,1,7,1,42,[1.0,0.0,0.0,0.0,1.0,0.0],0,1));
check(!img.advancedRemap(4,1,2,0,42,[1.0,0.0,0.0,0.0,1.0,0.0],0,1));
check(!img.advancedRemap(4,1,2,1,42,[1.0],0,1));
check(!img.advancedRemap(4,1,5,1,42,[0.0,1.0,0.0,0.0,0.0,0.0],0,1));
check(!img.advancedRemap(4,1,6,1,42,[6.0,0.0,0.0,0.0,0.0,0.0],0,1));
check(!img.advancedRemap(4,1,4,1,42,[0.6,0.0,0.0,0.0,0.0,0.0],0,1));
check(img.pixelAt(3,0,0)==30);
""", 27, pathlib.Path(directory))


def raster_mapping_projections():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(img.importPixels(3,1,[10,0,0,255,20,0,0,128,30,0,0,255]));
check(img.mapCoordinates(3,1,[2.0,0.0,1.0,0.0,0.0,0.0],0,0,1));
check(img.pixelAt(0,0,0)==30 && img.pixelAt(1,0,3)==128 && img.pixelAt(2,0,0)==10);
check(img.mapCoordinates(3,1,[1.0,0.0,1.0,0.0,1.0,0.0],1,0,2));
check(img.pixelAt(0,0,0)==20 && img.pixelAt(2,0,0)==30);
check(img.mapCoordinates(1,1,[0.0,0.0],0,0,1));
check(img.pixelAt(0,0,0)==20);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.projectTexture(3,3,0,[0.5,0.5,1.0,1.0],0,1));
check(img.pixelAt(1,1,0)==100);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.projectTexture(3,3,1,[0.5,0.5,1.0,1.0],0,1));
check(img.pixelAt(1,1,0)==100);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.projectTexture(3,3,2,[0.5,0.5,1.0,1.0],0,1));
check(img.pixelAt(1,1,0)==100);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.projectTexture(3,3,3,[0.5,0.5,1.0,1.0],0,1));
check(img.pixelAt(1,1,0)==100);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.projectTexture(3,3,4,[0.5,0.5,1.0,1.0],0,1));
check(img.pixelAt(1,1,0)==100);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.projectTexture(3,3,5,[0.5,0.5,1.0,1.0],0,1));
check(img.pixelAt(1,1,0)==100);
check(!img.mapCoordinates(1,1,[0.0],0,0,1));
check(!img.mapCoordinates(1,1,[0.0,0.0],2,0,1));
check(!img.mapCoordinates(1,1,[0.0,0.0],0,2,1));
check(!img.mapCoordinates(1,1,[0.0,0.0],0,0,3));
check(!img.projectTexture(3,3,6,[0.5,0.5,1.0,1.0],0,1));
check(!img.projectTexture(3,3,0,[0.5,0.5,0.0,1.0],0,1));
check(!img.projectTexture(3,3,0,[0.5],0,1));
check(img.pixelAt(1,1,0)==100);
""", 33, pathlib.Path(directory))


def raster_decorative_effects():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[9];
check(RasterIO.fillSelection(3,3,1.0,mask));
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,0,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,1,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,2,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,3,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,4,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,5,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,6,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,7,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,8,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.importPixels(3,3,[100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.decorativeEffect(mask,9,1,42,[1.0,0.5,0.0,1.0,0.5],1.0));
check(img.pixelAt(1,1,3)==128);
check(img.decorativeEffect(mask,0,1,42,[1.0,0.0,0.0,1.0,0.0],1.0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,0,1)==0);
check(!img.decorativeEffect(mask,10,1,42,[1.0,0.0,0.0,1.0,0.0],1.0));
check(!img.decorativeEffect(mask,0,0,42,[1.0,0.0,0.0,1.0,0.0],1.0));
check(!img.decorativeEffect(mask,0,1,42,[1.0],1.0));
check(!img.decorativeEffect(mask,0,1,42,[2.0,0.0,0.0,1.0,0.0],1.0));
check(!img.decorativeEffect(mask,0,1,42,[1.0,0.0,0.0,1.0,0.0],1.1));
2.0 => mask[0];
check(!img.decorativeEffect(mask,0,1,42,[1.0,0.0,0.0,1.0,0.0],1.0));
""", 39, pathlib.Path(directory))


def raster_segmentation_stylization():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[4];
check(RasterIO.fillSelection(4,1,1.0,mask));
check(img.importPixels(4,1,[100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255]));
check(img.stylizeRaster(mask,0,2,3,42,[0.5,0.5],1.0));
check(img.pixelAt(1,0,0)==100 && img.pixelAt(1,0,3)==128);
check(img.importPixels(4,1,[100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255]));
check(img.stylizeRaster(mask,1,2,3,42,[0.5,0.5],1.0));
check(img.pixelAt(1,0,0)==100 && img.pixelAt(1,0,3)==128);
check(img.importPixels(4,1,[100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255]));
check(img.stylizeRaster(mask,2,2,3,42,[0.5,0.5],1.0));
check(img.pixelAt(1,0,0)==100 && img.pixelAt(1,0,3)==128);
check(img.importPixels(4,1,[100,120,140,255,100,120,140,128,100,120,140,255,100,120,140,255]));
check(img.stylizeRaster(mask,3,2,3,42,[0.5,0.5],1.0));
check(img.pixelAt(1,0,0)==100 && img.pixelAt(1,0,3)==128);
check(img.importPixels(4,1,[0,0,0,255,100,100,100,255,200,200,200,255,255,255,255,255]));
check(img.stylizeRaster(mask,0,4,2,42,[0.5,0.5],1.0));
check(img.pixelAt(0,0,0)==139 && img.pixelAt(3,0,0)==139);
check(img.importPixels(4,1,[0,0,0,255,100,100,100,255,200,200,200,255,255,255,255,255]));
0.0 => mask[0];
check(img.stylizeRaster(mask,1,4,2,42,[0.5,0.5],1.0));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(1,0,0)==139);
check(!img.stylizeRaster(mask,4,2,3,42,[0.5,0.5],1.0));
check(!img.stylizeRaster(mask,0,1,3,42,[0.5,0.5],1.0));
check(!img.stylizeRaster(mask,0,2,0,42,[0.5,0.5],1.0));
check(!img.stylizeRaster(mask,0,2,3,42,[0.5],1.0));
check(!img.stylizeRaster(mask,0,2,3,42,[1.5,0.5],1.0));
check(!img.stylizeRaster(mask,0,2,3,42,[0.5,0.5],1.1));
2.0 => mask[0];
check(!img.stylizeRaster(mask,0,2,3,42,[0.5,0.5],1.0));
""", 26, pathlib.Path(directory))


def raster_artistic_effects():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,0,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,1,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,2,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,3,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,4,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,5,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,6,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,200,200,200,255]));
check(img.artisticEffect(mask,7,2,42,[0.5,0.5,0.5],1.0));
check(img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.artisticEffect(mask,0,4,42,[1.0,0.0,0.0],1.0));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,0,0)==150);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,255,100,120,140,255]));
check(img.artisticEffect(mask,5,2,42,[0.8,0.0,0.0],1.0));
check(img.pixelAt(1,0,0)==0);
check(!img.artisticEffect(mask,8,2,42,[0.5,0.5,0.5],1.0));
check(!img.artisticEffect(mask,0,0,42,[0.5,0.5,0.5],1.0));
check(!img.artisticEffect(mask,0,2,42,[0.5],1.0));
check(!img.artisticEffect(mask,0,2,42,[1.5,0.5,0.5],1.0));
check(!img.artisticEffect(mask,0,2,42,[0.5,0.5,0.5],1.1));
2.0 => mask[1];
check(!img.artisticEffect(mask,0,2,42,[0.5,0.5,0.5],1.0));
""", 37, pathlib.Path(directory))


def raster_pixel_arithmetic():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage src;
float mask[3];
check(RasterIO.fillSelection(3,1,1.0,mask));
check(src.importPixels(3,1,[50,0,255,255,100,100,100,128,0,0,0,255]));
check(img.importPixels(3,1,[100,100,100,128,200,200,200,255,100,100,100,255]));
check(img.pixelArithmetic(src,mask,0,0,7,1.0));
check(img.pixelAt(0,0,0)==50 && img.pixelAt(0,0,3)==128);
check(img.importPixels(3,1,[100,100,100,128,200,200,200,255,100,100,100,255]));
check(img.pixelArithmetic(src,mask,1,0,7,1.0));
check(img.pixelAt(0,0,0)==150 && img.pixelAt(0,0,3)==128);
check(img.importPixels(3,1,[100,100,100,128,200,200,200,255,100,100,100,255]));
check(img.pixelArithmetic(src,mask,2,0,7,1.0));
check(img.pixelAt(0,0,0)==50 && img.pixelAt(0,0,3)==128);
check(img.importPixels(3,1,[100,100,100,128,200,200,200,255,100,100,100,255]));
check(img.pixelArithmetic(src,mask,3,0,7,1.0));
check(img.pixelAt(0,0,0)==20 && img.pixelAt(0,0,3)==128);
check(img.importPixels(3,1,[100,100,100,128,200,200,200,255,100,100,100,255]));
check(img.pixelArithmetic(src,mask,4,0,7,1.0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,0,3)==128);
check(img.pixelAt(2,0,0)==0);
check(img.importPixels(3,1,[100,100,100,128,200,200,200,255,100,100,100,255]));
check(img.pixelArithmetic(src,mask,4,2,7,1.0));
check(img.pixelAt(2,0,0)==100);
check(img.pixelArithmetic(src,mask,4,1,7,1.0));
check(img.pixelAt(2,0,0)==255);
check(img.importPixels(3,1,[0,0,0,128,255,100,50,255,0,0,0,255]));
check(img.propagateValues(mask,0,1,0,0.0,1.0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,0,1)==100 && img.pixelAt(0,0,3)==128);
check(img.importPixels(3,1,[0,0,0,128,255,100,50,255,0,0,0,255]));
check(img.propagateValues(mask,1,1,0,0.0,1.0));
check(img.pixelAt(1,0,0)==0);
check(!img.pixelArithmetic(src,mask,5,0,7,1.0));
check(!img.pixelArithmetic(src,mask,0,3,7,1.0));
check(!img.pixelArithmetic(src,mask,0,0,0,1.0));
check(!img.pixelArithmetic(src,mask,0,0,7,1.1));
check(!img.propagateValues(mask,2,1,0,0.0,1.0));
check(!img.propagateValues(mask,0,0,0,0.0,1.0));
check(!img.propagateValues(mask,0,1,4,0.0,1.0));
check(!img.propagateValues(mask,0,1,0,1.1,1.0));
0.0 => mask[1];
check(img.pixelArithmetic(src,mask,1,0,7,1.0));
check(img.pixelAt(1,0,0)==0);
2.0 => mask[1];
check(!img.pixelArithmetic(src,mask,1,0,7,1.0));
""", 40, pathlib.Path(directory))


def raster_convolution_morphology():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.importPixels(3,1,[0,0,0,255,100,100,100,255,200,200,200,255]));
check(img.convolveRaster(mask,1,1,0,0,[1.0],1.0,0.0,1.0,1,0));
check(img.pixelAt(1,0,0)==100 && img.pixelAt(2,0,3)==255);
check(img.convolveRaster(mask,3,1,1,0,[-1.0,0.0,1.0],1.0,0.0,1.0,1,0));
check(img.pixelAt(1,0,0)==200);
check(img.importPixels(3,1,[0,0,0,255,100,100,100,255,200,200,200,255]));
check(img.convolveRaster(mask,3,1,1,0,[1.0,0.0,-1.0],1.0,0.0,1.0,1,1));
check(img.pixelAt(1,0,0)==200);
check(img.importPixels(3,1,[0,0,0,255,255,0,0,255,0,0,0,255]));
check(img.morphologyRaster(mask,0,1,0,0.5,1.0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(2,0,0)==255);
check(img.morphologyRaster(mask,1,1,0,0.5,1.0));
check(img.pixelAt(1,0,0)==0);
check(img.importPixels(3,1,[0,0,0,255,255,0,0,255,0,0,0,255]));
check(img.morphologyRaster(mask,2,2,0,0.5,1.0));
check(img.pixelAt(0,0,0)==128 && img.pixelAt(1,0,0)==0 && img.pixelAt(2,0,0)==128);
check(img.importPixels(3,1,[100,0,0,255,100,0,0,128,100,0,0,255]));
check(img.morphologyRaster(mask,3,1,0,0.5,1.0));
check(img.pixelAt(1,0,0)==128 && img.pixelAt(1,0,1)==128 && img.pixelAt(1,0,2)==255 && img.pixelAt(1,0,3)==128);
check(!img.convolveRaster(mask,1,1,0,0,[1.0],0.0,0.0,1.0,1,0));
check(!img.convolveRaster(mask,1,1,1,0,[1.0],1.0,0.0,1.0,1,0));
check(!img.convolveRaster(mask,3,1,1,0,[1.0],1.0,0.0,1.0,1,0));
check(!img.convolveRaster(mask,1,1,0,0,[1.0],1.0,0.0,1.0,3,0));
check(!img.morphologyRaster(mask,4,1,0,0.5,1.0));
check(!img.morphologyRaster(mask,0,0,0,0.5,1.0));
check(!img.morphologyRaster(mask,0,1,4,0.5,1.0));
check(!img.morphologyRaster(mask,0,1,0,1.5,1.0));
0.0 => mask[1];
check(img.morphologyRaster(mask,0,1,0,0.5,1.0));
check(img.pixelAt(1,0,0)==128);
2.0 => mask[1];
check(!img.morphologyRaster(mask,0,1,0,0.5,1.0));
""", 31, pathlib.Path(directory))


def raster_edge_detection():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,0,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,1,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,2,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,3,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,4,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,5,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,6,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]));
check(img.detectEdges(mask,7,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,1)>0 && img.pixelAt(1,0,3)==255);
check(img.importPixels(3,1,[100,100,100,255,100,100,100,255,100,100,100,255]));
check(img.detectEdges(mask,1,2,1.0,1.0,1.0,0));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(1,0,0)==0);
check(img.detectEdges(mask,2,2,1.0,1.0,1.0,1));
check(img.pixelAt(1,0,0)==128);
0.0 => mask[1];
check(img.detectEdges(mask,1,2,1.0,1.0,1.0,0));
check(img.pixelAt(1,0,0)==128);
check(!img.detectEdges(mask,8,2,1.0,1.0,1.0,0));
check(!img.detectEdges(mask,0,0,1.0,1.0,1.0,0));
check(!img.detectEdges(mask,0,2,0.0,1.0,1.0,0));
check(!img.detectEdges(mask,0,2,1.0,-1.0,1.0,0));
check(!img.detectEdges(mask,0,2,1.0,1.0,1.1,0));
check(!img.detectEdges(mask,0,2,1.0,1.0,1.0,3));
2.0 => mask[1];
check(!img.detectEdges(mask,0,2,1.0,1.0,1.0,0));
""", 39, pathlib.Path(directory))


def raster_noise_disturbances():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage other;
float mask[3];
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,100,120,140,0]));
check(other.importPixels(3,1,[100,120,140,255,100,120,140,128,100,120,140,0]));
check(img.disturbNoise(mask,0,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(other.disturbNoise(mask,0,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(img.pixelAt(0,0,0)==other.pixelAt(0,0,0) && img.pixelAt(1,0,1)==other.pixelAt(1,0,1));
check(img.pixelAt(1,0,3)==128 && img.pixelAt(2,0,0)==100 && img.pixelAt(2,0,3)==0);
check(img.disturbNoise(mask,1,42,1,1.0,1.0,[0.1,0.1,0.1]));
check(img.disturbNoise(mask,2,42,1,1.0,1.0,[0.1,0.1,0.1]));
check(img.disturbNoise(mask,3,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(img.disturbNoise(mask,4,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(img.disturbNoise(mask,5,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(img.disturbNoise(mask,6,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(img.pixelAt(1,0,3)==128 && img.pixelAt(2,0,0)==100);
check(img.importPixels(3,1,[100,120,140,255,100,120,140,128,100,120,140,0]));
check(img.disturbNoise(mask,3,42,1,0.0,1.0,[1.0,1.0,1.0]));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(1,0,1)==120);
0.0 => mask[0];
check(img.disturbNoise(mask,3,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(0,0,1)==120);
check(!img.disturbNoise(mask,7,42,1,1.0,1.0,[1.0,1.0,1.0]));
check(!img.disturbNoise(mask,0,42,129,1.0,1.0,[1.0,1.0,1.0]));
check(!img.disturbNoise(mask,0,42,1,1.1,1.0,[1.0,1.0,1.0]));
check(!img.disturbNoise(mask,0,42,1,1.0,1.1,[1.0,1.0,1.0]));
check(!img.disturbNoise(mask,0,42,1,1.0,1.0,[1.0]));
check(!img.disturbNoise(mask,0,42,1,1.0,1.0,[1.0,2.0,1.0]));
2.0 => mask[0];
check(!img.disturbNoise(mask,0,42,1,1.0,1.0,[1.0,1.0,1.0]));
""", 26, pathlib.Path(directory))


def raster_luminous_effects():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.importPixels(3,1,[0,0,0,255,0,0,0,128,0,0,0,255]));
check(img.luminousEffect(mask,0,0,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
check(img.pixelAt(1,0,0)==255 && img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[0,0,0,255,0,0,0,255,0,0,0,255]));
check(img.luminousEffect(mask,1,0,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
check(img.pixelAt(1,0,0)==255 && img.pixelAt(0,0,0)<255);
check(img.importPixels(3,1,[128,128,128,255,128,128,128,255,128,128,128,255]));
check(img.luminousEffect(mask,2,0,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
check(img.pixelAt(1,0,0)>128);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.luminousEffect(mask,3,1,[1.0,0.0,1.0,1.0,1.0,1.0,0.5],1.0));
check(img.pixelAt(0,0,0)>0 && img.pixelAt(1,0,0)==255);
check(img.importPixels(3,1,[0,0,0,0,0,0,0,255,0,0,0,0]));
check(img.luminousEffect(mask,4,1,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
check(img.pixelAt(1,0,0)>0 && img.pixelAt(0,0,3)==0);
check(img.importPixels(3,1,[200,200,200,255,200,200,200,255,200,200,200,255]));
check(img.luminousEffect(mask,5,0,[1.0,0.0,1.0,0.0,0.0,0.0,0.0],1.0));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(1,0,0)==200);
check(img.luminousEffect(mask,6,1,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
check(img.pixelAt(0,0,0)>0 && img.pixelAt(1,0,3)==255);
check(!img.luminousEffect(mask,7,0,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
check(!img.luminousEffect(mask,0,129,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
check(!img.luminousEffect(mask,0,0,[1.0],1.0));
check(!img.luminousEffect(mask,0,0,[1.0,0.0,0.0,1.0,1.0,1.0,0.0],1.0));
check(!img.luminousEffect(mask,0,0,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.1));
2.0 => mask[2];
check(!img.luminousEffect(mask,0,0,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0));
""", 27, pathlib.Path(directory))


def raster_lighting_shadows():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.importPixels(3,1,[0,0,0,0,200,100,50,255,0,0,0,0]));
check(img.lightAndShadow(mask,0,0,[1.0,0.0,0.0,0.0,0.0,1.0],1.0));
check(img.pixelAt(2,0,3)==255 && img.pixelAt(1,0,0)==200);
check(img.importPixels(3,1,[0,0,0,0,200,100,50,255,0,0,0,0]));
check(img.lightAndShadow(mask,1,0,[1.0,0.0,0.0,0.0,0.0,1.0],1.0));
check(img.pixelAt(1,0,0)==0 && img.pixelAt(1,0,3)==255 && img.pixelAt(2,0,3)==0);
check(img.importPixels(3,1,[0,0,0,0,200,100,50,255,0,0,0,0]));
check(img.lightAndShadow(mask,2,2,[2.0,0.0,0.0,0.0,0.0,1.0],1.0));
check(img.pixelAt(2,0,3)>0);
check(img.importPixels(3,1,[200,100,50,255,200,100,50,128,200,100,50,255]));
check(img.lightAndShadow(mask,3,1,[0.0,0.0,1.0,1.0,1.0,0.0],1.0));
check(img.pixelAt(1,0,0)==200 && img.pixelAt(1,0,3)==128);
check(img.lightAndShadow(mask,4,1,[1.0,0.0,1.0,1.0,1.0,0.0],1.0));
check(img.pixelAt(0,0,0)<200 && img.pixelAt(1,0,0)==200);
check(img.lightAndShadow(mask,5,0,[0.0,0.0,1.0,1.0,1.0,0.5],1.0));
check(img.pixelAt(1,0,0)==100 && img.pixelAt(1,0,3)==128);
0.0 => mask[2];
check(img.lightAndShadow(mask,6,0,[0.0,0.0,1.0,1.0,1.0,1.0],1.0));
check(img.pixelAt(1,0,0)==128 && img.pixelAt(2,0,0)<100);
check(!img.lightAndShadow(mask,7,0,[0.0,0.0,1.0,1.0,1.0,1.0],1.0));
check(!img.lightAndShadow(mask,0,33,[0.0,0.0,1.0,1.0,1.0,1.0],1.0));
check(!img.lightAndShadow(mask,0,0,[0.0],1.0));
check(!img.lightAndShadow(mask,0,0,[0.0,0.0,2.0,1.0,1.0,1.0],1.0));
check(!img.lightAndShadow(mask,0,0,[0.0,0.0,1.0,1.0,1.0,1.0],1.1));
2.0 => mask[2];
check(!img.lightAndShadow(mask,0,0,[0.0,0.0,1.0,1.0,1.0,1.0],1.0));
check(img.pixelAt(1,0,0)==128);
""", 26, pathlib.Path(directory))


def raster_optical_distortions():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(img.importPixels(3,1,[10,0,0,255,20,0,0,128,30,0,0,255]));
check(img.distortOptics(0,[1.0,0.0,2.0,1.0],0,1));
check(img.pixelAt(0,0,0)==10 && img.pixelAt(1,0,3)==128 && img.pixelAt(2,0,0)==30);
check(img.distortOptics(0,[1.0,0.0,2.0,1.5],1,1));
check(img.pixelAt(1,0,0)==20 && img.pixelAt(1,0,3)==128);
check(img.distortOptics(1,[1.0,0.0,2.0,1.0],0,1));
check(img.pixelAt(1,0,0)==20);
check(img.distortOptics(2,[1.0,0.0,2.0,1.0],0,1));
check(img.pixelAt(1,0,0)==20);
check(img.distortOptics(3,[1.0,0.0,2.0,1.0],0,1));
check(img.pixelAt(1,0,0)==20);
check(!img.distortOptics(4,[1.0,0.0,2.0,1.0],0,1));
check(!img.distortOptics(0,[1.0],0,1));
check(!img.distortOptics(0,[1.0,0.0,0.0,1.0],0,1));
check(!img.distortOptics(0,[1.0,0.0,2.0,0.0],0,1));
check(!img.distortOptics(0,[1.0,0.0,2.0,1.0],2,1));
check(!img.distortOptics(0,[1.0,0.0,2.0,1.0],0,2));
check(img.pixelAt(1,0,0)==20);
check(img.importPixels(3,1,[10,0,0,255,20,0,0,128,30,0,0,255]));
check(img.distortOptics(2,[1.0,0.0,0.5,1.0],0,0));
check(img.pixelAt(0,0,3)==0 && img.pixelAt(2,0,3)==0);
check(img.pixelAt(1,0,3)==128);
""", 22, pathlib.Path(directory))


def raster_geometric_distortions():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(img.importPixels(3,1,[10,0,0,255,20,0,0,128,30,0,0,255]));
check(img.distortGeometry(0,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.distortGeometry(1,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.distortGeometry(2,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.distortGeometry(3,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.distortGeometry(4,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.distortGeometry(5,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.distortGeometry(6,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.distortGeometry(7,[1.0,0.0,1.0,0.0,1.0],0,1));
check(img.pixelAt(1,0,0)==20 && img.pixelAt(1,0,3)==128);
check(!img.distortGeometry(8,[1.0,0.0,1.0,1.0,1.0],0,1));
check(!img.distortGeometry(0,[1.0],0,1));
check(!img.distortGeometry(0,[1.0,0.0,0.0,1.0,1.0],0,1));
check(!img.distortGeometry(0,[1.0,0.0,1.0,1.0,1.0],2,1));
check(!img.distortGeometry(0,[1.0,0.0,1.0,1.0,1.0],0,2));
check(img.pixelAt(1,0,0)==20);
check(img.distortGeometry(0,[1.0,0.0,1.0,1.0,0.0],0,0));
check(img.pixelAt(0,0,3)==0 && img.pixelAt(2,0,3)==0);
check(img.pixelAt(1,0,0)==20 && img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[10,0,0,255,20,0,0,128,30,0,0,255]));
check(img.distortGeometry(1,[1.0,0.0,1.0,1.0,0.0],0,1));
check(img.pixelAt(0,0,0)==20 && img.pixelAt(2,0,3)==128);
check(img.distortGeometry(3,[1.0,0.0,1.0,1.0,1.0],1,1));
check(img.pixelAt(1,0,0)==20);
""", 24, pathlib.Path(directory))


def raster_procedural_patterns():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[4];
check(img.importPixels(4,1,[0,0,0,255,0,0,0,128,0,0,0,255,17,18,19,255]));
check(RasterIO.fillSelection(4,1,1.0,mask));
0.0 => mask[3];
check(img.paintProcedural(mask,0,42,20,[1.0,1.0,0.0,0.0,0.0,0.0],1.0));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(1,0,0)==255 && img.pixelAt(2,0,0)==0);
check(img.pixelAt(1,0,3)==128 && img.pixelAt(3,0,0)==17);
check(img.paintProcedural(mask,1,42,20,[0.5,1.0,0.0,0.5,0.1,0.0],1.0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(1,0,0)==0);
check(img.paintProcedural(mask,2,42,20,[0.5,1.0,0.0,0.5,0.1,0.0],1.0));
check(img.pixelAt(1,0,0)==255);
check(img.paintProcedural(mask,3,42,20,[2.0,1.0,0.0,0.0,0.0,0.0],1.0));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(2,0,0)>0);
check(img.paintProcedural(mask,4,42,20,[2.0,1.0,0.0,0.0,0.0,0.0],1.0));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(2,0,0)==0);
check(img.paintProcedural(mask,5,42,20,[1.0,1.0,0.0,0.0,3.141592653589793,0.0],1.0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(1,0,0)==0);
check(img.paintProcedural(mask,6,42,20,[0.25,1.0,0.0,0.0,0.0,0.0],1.0));
check(img.pixelAt(0,0,0)==128 && img.pixelAt(1,0,0)==255);
check(img.paintProcedural(mask,7,42,20,[0.25,1.0,0.0,0.0,1.0,1.0],1.0));
check(img.pixelAt(0,0,0)==128 && img.pixelAt(1,0,0)==255);
check(img.paintProcedural(mask,8,42,20,[1.0,1.0,0.3,0.2,2.0,2.0],1.0));
check(img.pixelAt(0,0,0)==img.pixelAt(2,0,0));
check(!img.paintProcedural(mask,9,42,20,[1.0,1.0,0.0,0.0,0.0,0.0],1.0));
check(!img.paintProcedural(mask,0,42,0,[1.0,1.0,0.0,0.0,0.0,0.0],1.0));
check(!img.paintProcedural(mask,8,42,20,[1.0,1.0,0.0,0.0,0.0,2.0],1.0));
check(!img.paintProcedural(mask,0,42,20,[1.0],1.0));
check(!img.paintProcedural(mask,0,42,20,[1.0,1.0,0.0,0.0,0.0,0.0],1.1));
2.0 => mask[3];
check(!img.paintProcedural(mask,0,42,20,[1.0,1.0,0.0,0.0,0.0,0.0],1.0));
check(img.pixelAt(3,0,0)==17 && img.pixelAt(1,0,3)==128);
""", 28, pathlib.Path(directory))


def raster_procedural_noise():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage other;
float mask[4];
check(img.importPixels(4,1,[0,0,0,255,0,0,0,128,0,0,0,255,17,18,19,255]));
check(other.importPixels(4,1,[0,0,0,255,0,0,0,128,0,0,0,255,17,18,19,255]));
check(RasterIO.fillSelection(4,1,1.0,mask));
0.0 => mask[3];
[0.37,0.63,0.21,0.19,0.7] @=> float params[];
check(img.paintNoise(mask,0,42,3,params,1.0));
check(other.paintNoise(mask,0,42,3,params,1.0));
check(img.pixelAt(0,0,0)==other.pixelAt(0,0,0));
check(img.pixelAt(1,0,0)==other.pixelAt(1,0,0));
check(img.pixelAt(2,0,0)==other.pixelAt(2,0,0));
check(img.pixelAt(1,0,3)==128 && img.pixelAt(3,0,0)==17);
check(img.paintNoise(mask,1,42,3,params,1.0));
check(img.pixelAt(0,0,0)==img.pixelAt(0,0,1));
check(img.paintNoise(mask,2,42,3,params,1.0));
check(img.pixelAt(1,0,0)==img.pixelAt(1,0,2));
check(img.paintNoise(mask,3,42,3,params,1.0));
check(img.paintNoise(mask,4,42,3,params,1.0));
check(other.paintNoise(mask,4,42,3,params,1.0));
check(img.pixelAt(0,0,0)==other.pixelAt(0,0,0));
check(img.pixelAt(2,0,0)==other.pixelAt(2,0,0));
check(img.paintNoise(mask,0,42,1,[1.0,1.0,0.0,0.0,0.0],1.0));
check(img.pixelAt(0,0,0)==128 && img.pixelAt(2,0,0)==128);
check(!img.paintNoise(mask,5,42,3,params,1.0));
check(!img.paintNoise(mask,0,42,0,params,1.0));
check(!img.paintNoise(mask,0,42,9,params,1.0));
check(!img.paintNoise(mask,0,42,3,[0.0,1.0,0.0,0.0,0.0],1.0));
check(!img.paintNoise(mask,0,42,3,params,1.1));
2.0 => mask[3];
check(!img.paintNoise(mask,0,42,3,params,1.0));
check(img.pixelAt(3,0,0)==17 && img.pixelAt(1,0,3)==128);
""", 27, pathlib.Path(directory))


def raster_transform_denoise():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
check(img.importPixels(3,1,[100,100,100,255,100,100,100,255,100,100,100,255]));
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.filterTransform(mask,0,1,0.5,1.0));
check(img.pixelAt(1,0,0)==100 && img.pixelAt(1,0,3)==255);
check(img.filterTransform(mask,1,3,0.5,1.0));
check(img.pixelAt(0,0,0)==100 && img.pixelAt(2,0,0)==100);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.filterTransform(mask,0,1,0.0,1.0));
check(img.pixelAt(1,0,0)==255);
check(img.filterTransform(mask,0,1,1.0,1.0));
check(img.pixelAt(1,0,0)<255);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.filterTransform(mask,1,1,1.0,1.0));
check(img.pixelAt(1,0,0)==128);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(RasterIO.fillSelection(3,1,0.0,mask));
1.0 => mask[1];
check(img.filterTransform(mask,2,1,0.0,1.0));
check(img.pixelAt(1,0,0)==223 && img.pixelAt(0,0,0)==0);
check(img.filterTransform(mask,3,1,0.1,1.0));
check(img.pixelAt(1,0,0)<223 && img.pixelAt(1,0,3)==255);
check(!img.filterTransform(mask,4,1,0.0,1.0));
check(!img.filterTransform(mask,1,0,0.5,1.0));
check(!img.filterTransform(mask,1,9,0.5,1.0));
check(!img.filterTransform(mask,0,1,-0.1,1.0));
check(!img.filterTransform(mask,0,1,0.5,1.1));
2.0 => mask[0];
check(!img.filterTransform(mask,1,1,0.5,1.0));
check(img.pixelAt(0,0,0)==0);
""", 27, pathlib.Path(directory))


def raster_aperture_filters():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
float radii[3];
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(RasterIO.fillSelection(3,1,1.0,mask));
check(RasterIO.fillSelection(3,1,0.0,radii));
check(img.blurRadiusMap(mask,radii,1,1,1.0));
check(img.pixelAt(1,0,0)==255);
1.0 => radii[1];
check(img.blurRadiusMap(mask,radii,1,1,1.0));
check(img.pixelAt(1,0,0)==153 && img.pixelAt(0,0,0)==0);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.blurRadiusMap(mask,radii,2,1,1.0));
check(img.pixelAt(1,0,0)==153);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.blurRadiusMap(mask,radii,0,1,1.0));
check(img.pixelAt(1,0,0)>153 && img.pixelAt(1,0,0)<255);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(RasterIO.fillSelection(3,1,0.0,mask));
1.0 => mask[1];
check(img.filterDetail(mask,0,1,1.0));
check(img.pixelAt(1,0,0)==128 && img.pixelAt(0,0,0)==0);
check(img.filterDetail(mask,1,1,1.0));
check(img.pixelAt(1,0,0)==192);
check(img.filterDetail(mask,2,1,1.0));
check(img.pixelAt(1,0,0)==48);
check(img.importPixels(1,3,[0,0,0,255,255,255,255,255,100,100,100,255]));
check(img.filterDetail(mask,3,1,1.0));
check(img.pixelAt(0,1,0)==50 && img.pixelAt(0,2,0)==100);
check(!img.blurRadiusMap(mask,radii,3,1,1.0));
check(!img.blurRadiusMap(mask,radii,0,0,1.0));
check(!img.filterDetail(mask,4,1,1.0));
check(!img.filterDetail(mask,0,0,1.0));
check(!img.filterDetail(mask,0,1,1.1));
2.0 => radii[0];
check(!img.blurRadiusMap(mask,radii,1,1,1.0));
check(img.pixelAt(0,1,0)==50);
""", 31, pathlib.Path(directory))


def raster_spatial_filters():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
float emptyParams[0];
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(RasterIO.fillSelection(3,1,0.0,mask));
1.0 => mask[1];
check(img.filterSpatial(mask,0,1,1.0,[1.0]));
check(img.pixelAt(1,0,0)==115 && img.pixelAt(0,0,0)==0);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.filterSpatial(mask,1,1,1.0,[1.0,0.1]));
check(img.pixelAt(1,0,0)==255);
check(img.filterSpatial(mask,2,1,1.0,[0.0]));
check(img.pixelAt(1,0,0)==0);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.filterSpatial(mask,3,1,1.0,[0.0]));
check(img.pixelAt(1,0,0)==85);
check(img.filterSpatial(mask,4,1,1.0,[1.0,0.0,0.5]));
check(img.pixelAt(1,0,0)==85);
check(img.filterSpatial(mask,5,1,1.0,[1.0,0.0,0.5]));
check(img.pixelAt(1,0,0)==85);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.filterSpatial(mask,6,2,1.0,emptyParams));
check(img.pixelAt(1,0,0)==128);
check(img.filterSpatial(mask,7,1,1.0,[1.0,0.01]));
check(img.pixelAt(1,0,0)==128);
check(img.filterSpatial(mask,8,1,1.0,[1.0]));
check(img.pixelAt(1,0,0)>128);
check(img.importPixels(3,1,[255,0,0,0,0,0,255,255,255,0,0,0]));
check(img.filterSpatial(mask,3,1,1.0,[0.0]));
check(img.pixelAt(1,0,0)==0 && img.pixelAt(1,0,2)==255 && img.pixelAt(1,0,3)==85);
check(!img.filterSpatial(mask,9,1,1.0,emptyParams));
check(!img.filterSpatial(mask,0,0,1.0,[1.0]));
check(!img.filterSpatial(mask,0,1,1.0,[0.0]));
check(!img.filterSpatial(mask,7,1,1.0,[1.0,0.0]));
check(!img.filterSpatial(mask,0,1,1.1,[1.0]));
2.0 => mask[0];
check(!img.filterSpatial(mask,0,1,1.0,[1.0]));
check(img.pixelAt(1,0,3)==85);
""", 33, pathlib.Path(directory))


def raster_auto_tone():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[3];
float emptyParams[0];
check(img.importPixels(3,1,[64,64,64,255,128,128,128,128,192,192,192,255]));
check(RasterIO.fillSelection(3,1,1.0,mask));
check(img.adjustAutoTone(mask,3,1.0,emptyParams));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(2,0,0)==255);
check(img.pixelAt(1,0,0)==128 && img.pixelAt(1,0,3)==128);
check(img.importPixels(3,1,[64,64,64,255,128,128,128,255,192,192,192,255]));
check(img.adjustAutoTone(mask,2,1.0,emptyParams));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(1,0,0)==128 && img.pixelAt(2,0,0)==255);
check(img.importPixels(3,1,[128,128,128,255,128,128,128,255,128,128,128,255]));
check(img.adjustAutoTone(mask,2,1.0,emptyParams));
check(img.adjustAutoTone(mask,3,1.0,emptyParams));
check(img.pixelAt(1,0,0)==128);
check(img.adjustAutoTone(mask,0,1.0,[1.0]));
check(img.pixelAt(1,0,0)>128 && img.pixelAt(1,0,2)<128 && img.pixelAt(1,0,1)==128);
check(img.importPixels(3,1,[160,120,80,255,160,120,80,255,160,120,80,255]));
check(img.adjustAutoTone(mask,1,1.0,emptyParams));
check(Math.abs(img.pixelAt(1,0,0)-img.pixelAt(1,0,1))<=1);
check(Math.abs(img.pixelAt(1,0,1)-img.pixelAt(1,0,2))<=1);
check(img.importPixels(3,1,[64,64,64,255,192,192,192,255,64,64,64,0]));
check(img.adjustAutoTone(mask,4,1.0,[1.0,0.0]));
check(img.pixelAt(0,0,0)>64 && img.pixelAt(2,0,0)==64);
check(img.adjustAutoTone(mask,4,1.0,[0.0,1.0]));
check(img.pixelAt(1,0,0)<255);
check(!img.adjustAutoTone(mask,5,1.0,emptyParams));
check(!img.adjustAutoTone(mask,0,1.0,[1.1]));
check(!img.adjustAutoTone(mask,1,1.1,emptyParams));
check(!img.adjustAutoTone(mask,4,1.0,[1.0]));
check(!img.adjustAutoTone(mask,4,1.0,[-0.1,0.0]));
0.0 => mask[0];
0.0 => mask[1];
0.0 => mask[2];
check(img.adjustAutoTone(mask,1,1.0,emptyParams));
2.0 => mask[2];
check(!img.adjustAutoTone(mask,2,1.0,emptyParams));
check(img.pixelAt(2,0,3)==0);
""", 31, pathlib.Path(directory))


def raster_chromatic_adjustments():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[2];
float emptyParams[0];
check(img.importPixels(2,1,[255,0,0,128,10,20,30,255]));
check(RasterIO.fillSelection(2,1,0.0,mask));
1.0 => mask[0];
check(img.adjustChroma(mask,0,[120.0,1.0]));
check(img.pixelAt(0,0,1)==255 && img.pixelAt(0,0,0)==0 && img.pixelAt(0,0,3)==128);
check(img.adjustChroma(mask,1,[120.0,1.0]));
check(img.pixelAt(0,0,2)==255);
check(img.adjustChroma(mask,0,[0.0,0.0]));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,0,1)==255);
check(img.adjustChroma(mask,4,emptyParams));
check(img.pixelAt(0,0,0)==0 && img.pixelAt(0,0,3)==128);
check(img.adjustChroma(mask,5,[0.0,0.0,0.0,1.0,0.0,0.0,0.0]));
check(img.pixelAt(0,0,0)==255);
check(img.adjustChroma(mask,2,[0.0,0.0]));
check(Math.abs(img.pixelAt(0,0,0)-img.pixelAt(0,0,1))<=1);
check(Math.abs(img.pixelAt(0,0,1)-img.pixelAt(0,0,2))<=1);
check(img.adjustChroma(mask,3,[120.0,1.0,0.5]));
check(img.pixelAt(0,0,1)>img.pixelAt(0,0,0));
check(img.pixelAt(1,0,0)==10 && img.pixelAt(1,0,3)==255);
check(!img.adjustChroma(mask,6,[0.0]));
check(!img.adjustChroma(mask,0,[0.0,5.0]));
check(!img.adjustChroma(mask,3,[0.0,1.0,1.1]));
check(!img.adjustChroma(mask,5,[0.0,0.0,0.0,1.0,0.0,0.0,1.1]));
check(!img.adjustChroma(mask,2,[0.0]));
2.0 => mask[1];
check(!img.adjustChroma(mask,4,emptyParams));
check(img.pixelAt(0,0,3)==128);
""", 25, pathlib.Path(directory))


def raster_tonal_adjustments():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[2];
float emptyParams[0];
float lut[256];
check(img.importPixels(2,1,[64,128,192,128,20,30,40,255]));
check(RasterIO.fillSelection(2,1,0.0,mask));
1.0 => mask[0];
check(img.adjustTone(mask,0,[0.25]));
check(img.pixelAt(0,0,0)==128 && img.pixelAt(0,0,3)==128);
check(img.pixelAt(1,0,0)==20);
check(img.adjustTone(mask,1,[0.0]));
check(img.pixelAt(0,0,0)==128 && img.pixelAt(0,0,2)==128);
check(img.adjustTone(mask,2,[0.0]));
check(img.pixelAt(0,0,0)==128);
check(img.adjustTone(mask,3,[1.0]));
check(img.pixelAt(0,0,0)==128);
check(img.adjustTone(mask,4,[0.0,1.0,1.0,0.0,1.0]));
check(img.pixelAt(0,0,0)==128);
check(img.adjustTone(mask,6,emptyParams));
check(img.pixelAt(0,0,0)==127);
check(img.adjustTone(mask,7,[2.0]));
check(img.pixelAt(0,0,0)==0);
check(img.adjustTone(mask,9,[1.0,0.0,0.0]));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,0,1)==0);
check(img.adjustTone(mask,10,[0.0,0.0,1.0,0.0,1.0,0.0,1.0,0.0,0.0]));
check(img.pixelAt(0,0,2)==255 && img.pixelAt(0,0,0)==0);
check(img.adjustTone(mask,5,emptyParams));
check(img.pixelAt(0,0,0)==18 && img.pixelAt(0,0,2)==18);
check(img.adjustTone(mask,8,[0.5]));
check(img.pixelAt(0,0,0)==0);
for(0 => int i; i < 256; i++) 1.0-i/255.0 => lut[i];
check(img.applyColorLUT(mask,lut));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,0,3)==128);
check(img.pixelAt(1,0,0)==20);
check(!img.adjustTone(mask,11,[0.0]));
check(!img.adjustTone(mask,3,[0.0]));
check(!img.adjustTone(mask,4,[0.5,0.5,1.0,0.0,1.0]));
check(!img.adjustTone(mask,7,[2.5]));
check(!img.applyColorLUT(mask,[0.0]));
2.0 => lut[255];
check(!img.applyColorLUT(mask,lut));
check(img.pixelAt(0,0,0)==255);
""", 35, pathlib.Path(directory))


def raster_local_retouch():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage donor;
float mask[3];
check(img.importPixels(3,1,[0,0,0,255,255,0,0,255,0,0,0,255]));
check(RasterIO.fillSelection(3,1,0.0,mask));
1.0 => mask[1];
check(img.retouchSelection(mask,2,0,1.0,0.2));
check(img.pixelAt(1,0,0)==0 && img.pixelAt(1,0,3)==255);
check(img.retouchSelection(mask,0,0,0.5,0.0));
check(img.pixelAt(1,0,0)==128 && img.pixelAt(1,0,1)==128);
check(img.retouchSelection(mask,1,0,1.0,0.0));
check(img.pixelAt(1,0,0)==0 && img.pixelAt(0,0,0)==0);
check(img.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]));
check(img.retouchSelection(mask,3,1,1.0,0.0));
check(img.pixelAt(1,0,0)==85 && img.pixelAt(0,0,0)==0);
check(img.retouchSelection(mask,4,1,1.0,0.0));
check(img.pixelAt(1,0,0)==142);
check(img.retouchSelection(mask,5,1,1.0,0.1));
check(img.pixelAt(1,0,0)==0);
check(img.importPixels(3,1,[100,100,100,255,0,0,0,255,100,100,100,255]));
check(donor.importPixels(3,1,[50,50,50,255,50,50,50,255,50,50,50,255]));
check(img.healSelection(donor,mask,0,0,1,1.0));
check(img.pixelAt(1,0,0)==75 && img.pixelAt(1,0,3)==255);
check(img.pixelAt(0,0,0)==100);
check(!img.retouchSelection(mask,6,0,1.0,0.0));
check(!img.retouchSelection(mask,3,0,1.0,0.0));
check(!img.retouchSelection(mask,3,17,1.0,0.0));
check(!img.retouchSelection(mask,0,0,1.1,0.0));
check(!img.retouchSelection(mask,0,0,1.0,-0.1));
check(!img.healSelection(donor,mask,0,0,0,1.0));
check(!img.healSelection(donor,mask,0,0,1,1.1));
2.0 => mask[2];
check(!img.retouchSelection(mask,0,0,1.0,0.0));
check(!img.healSelection(donor,mask,0,0,1,1.0));
check(img.pixelAt(1,0,0)==75);
""", 30, pathlib.Path(directory))


def raster_clone_selection():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage src;
float mask[4];
[1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0] @=> float mat[];
check(img.create(4,1));
check(img.fill(0,0,0,0));
check(src.importPixels(2,1,[255,0,0,255,0,0,255,255]));
check(RasterIO.fillSelection(4,1,1.0,mask));
check(img.cloneSelection(src,mask,mat,1.0,0,0,0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(1,0,2)==255);
check(img.pixelAt(2,0,3)==0);
check(img.cloneSelection(src,mask,mat,1.0,0,0,2));
check(img.pixelAt(2,0,0)==255 && img.pixelAt(3,0,2)==255);
check(img.fill(0,0,0,0));
check(img.cloneSelection(src,mask,mat,1.0,0,0,1));
check(img.pixelAt(3,0,2)==255);
check(img.fill(0,0,0,0));
check(img.cloneSelection(src,mask,[1.0,0.0,0.0,0.0,1.0,0.0,1.0,0.0,1.0],1.0,0,1,0));
check(img.pixelAt(1,0,0)==128 && img.pixelAt(1,0,2)==128);
check(img.importPixels(4,1,[255,0,0,255,0,255,0,255,0,0,255,255,0,0,0,255]));
check(img.cloneSelection(img,mask,[1.0,0.0,-1.0,0.0,1.0,0.0,0.0,0.0,1.0],1.0,0,0,0));
check(img.pixelAt(1,0,0)==255 && img.pixelAt(2,0,1)==255 && img.pixelAt(3,0,2)==255);
check(img.fill(0,0,0,0));
0.5 => mask[0];
0.0 => mask[1];
check(img.cloneSelection(src,mask,mat,0.5,0,0,0));
check(img.pixelAt(0,0,3)==64 && img.pixelAt(1,0,3)==0);
check(!img.cloneSelection(src,mask,[0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,1.0],1.0,0,0,0));
check(!img.cloneSelection(src,mask,[1.0],1.0,0,0,0));
check(!img.cloneSelection(src,mask,mat,1.1,0,0,0));
check(!img.cloneSelection(src,mask,mat,1.0,15,0,0));
check(!img.cloneSelection(src,mask,mat,1.0,0,2,0));
check(!img.cloneSelection(src,mask,mat,1.0,0,0,3));
2.0 => mask[3];
check(!img.cloneSelection(src,mask,mat,1.0,0,0,0));
check(img.pixelAt(0,0,3)==64);
""", 29, pathlib.Path(directory))


def raster_gradient_fill():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
float mask[9];
[0.0,1.0,0.0,0.0,1.0,1.0,0.0,0.0,1.0,1.0] @=> float ramp[];
[0.5,0.0,0.0,0.0,0.5,0.0] @=> float coords[];
check(img.create(3,3));
check(img.fill(0,0,0,0));
check(RasterIO.fillSelection(3,3,1.0,mask));
check(img.paintGradient(mask,ramp,coords,0,0,0,0,1.0,0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(2,0,2)==255);
check(img.pixelAt(1,0,0)==128 && img.pixelAt(1,0,2)==128);
check(img.paintGradient(mask,ramp,coords,0,0,1,0,1.0,0));
check(img.pixelAt(0,0,2)==255 && img.pixelAt(2,0,0)==255);
check(img.paintGradient(mask,ramp,coords,0,1,0,0,1.0,0));
check(img.pixelAt(2,0,0)==255);
check(img.paintGradient(mask,ramp,[1.0,0.0,0.0,0.0,1.0,0.0],0,2,0,0,1.0,0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(1,0,2)==255 && img.pixelAt(2,0,0)==255);
check(img.paintGradient(mask,ramp,coords,2,0,0,0,1.0,0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,2,2)==255);
check(img.paintGradient(mask,ramp,coords,3,0,0,0,1.0,0));
check(img.pixelAt(1,1,0)==128 && img.pixelAt(1,1,2)==128);
check(img.paintGradient(mask,ramp,[0.0,0.5,0.5,0.5,1.0,1.0,0.0,0.5,1.0],7,0,0,0,1.0,0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(2,2,2)==255);
check(img.paintGradient(mask,ramp,coords,0,0,0,2,1.0,0));
check(img.pixelAt(1,0,0)==188 && img.pixelAt(1,0,2)==188);
check(img.fill(0,0,0,0));
check(img.paintGradient(mask,[0.0,1.0,0.0,0.0,0.0,1.0,0.0,0.0,1.0,1.0],coords,0,0,0,0,1.0,0));
check(img.pixelAt(1,0,0)==0 && img.pixelAt(1,0,2)==255 && img.pixelAt(1,0,3)==128);
check(!img.paintGradient(mask,ramp,[1.0],0,0,0,0,1.0,0));
check(!img.paintGradient(mask,ramp,coords,7,0,0,0,1.0,0));
check(!img.paintGradient(mask,ramp,coords,8,0,0,0,1.0,0));
check(!img.paintGradient(mask,ramp,coords,0,3,0,0,1.0,0));
check(!img.paintGradient(mask,ramp,coords,0,0,2,0,1.0,0));
check(!img.paintGradient(mask,ramp,coords,0,0,0,3,1.0,0));
check(!img.paintGradient(mask,ramp,coords,0,0,0,0,1.1,0));
check(!img.paintGradient(mask,[0.0,1.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,1.0],coords,0,0,0,0,1.0,0));
check(img.pixelAt(1,0,3)==128);
check(img.fill(0,0,0,0));
check(img.paintGradient(mask,[0.0,1.0,0.0,0.0,1.0,0.5,0.0,1.0,0.0,1.0,1.0,0.0,0.0,1.0,1.0],coords,0,0,0,0,1.0,0));
check(img.pixelAt(1,0,1)==255 && img.pixelAt(1,0,0)==0);
""", 35, pathlib.Path(directory))


def raster_pattern_fill():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage tileImg;
float mask[8];
[1.0,0.0,0.0,0.0,1.0,0.0] @=> float transform[];
check(img.create(4,2));
check(img.fill(0,0,0,0));
check(tileImg.importPixels(2,1,[255,0,0,255,0,0,255,255]));
check(RasterIO.fillSelection(4,2,1.0,mask));
check(img.paintPattern(tileImg,mask,transform,1.0,0,0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(1,0,2)==255);
check(img.pixelAt(2,1,0)==255 && img.pixelAt(3,1,2)==255);
check(img.fill(0,0,0,0));
check(img.paintPattern(tileImg,mask,[1.0,0.0,-1.0,0.0,1.0,0.0],1.0,0,0));
check(img.pixelAt(0,0,2)==255 && img.pixelAt(1,0,0)==255);
check(img.fill(0,0,0,0));
check(img.paintPattern(tileImg,mask,[1.0,0.0,1.5,0.0,1.0,0.0],1.0,0,1));
check(img.pixelAt(0,0,0)==128 && img.pixelAt(0,0,2)==128 && img.pixelAt(0,0,3)==255);
check(img.fill(0,0,0,0));
check(RasterIO.fillSelection(4,2,0.0,mask));
1.0 => mask[0];
0.5 => mask[1];
check(img.paintPattern(tileImg,mask,transform,0.5,0,0));
check(img.pixelAt(0,0,3)==128 && img.pixelAt(1,0,3)==64 && img.pixelAt(2,0,3)==0);
check(!img.paintPattern(tileImg,mask,[0.0,0.0,0.0,0.0,1.0,0.0],1.0,0,0));
check(!img.paintPattern(tileImg,mask,[1.0],1.0,0,0));
check(!img.paintPattern(tileImg,mask,transform,1.1,0,0));
check(!img.paintPattern(tileImg,mask,transform,1.0,15,0));
check(!img.paintPattern(tileImg,mask,transform,1.0,0,2));
2.0 => mask[7];
check(!img.paintPattern(tileImg,mask,transform,1.0,0,0));
check(img.pixelAt(0,0,3)==128);
check(RasterIO.fillSelection(4,2,1.0,mask));
check(img.fill(0,0,0,0));
check(img.paintPattern(tileImg,mask,[0.0,1.0,0.0,1.0,0.0,0.0],1.0,0,0));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,1,2)==255);
check(img.pixelAt(3,0,0)==255 && img.pixelAt(3,1,2)==255);
""", 29, pathlib.Path(directory))


def raster_smudge_ink():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage tip;
check(img.importPixels(3,1,[255,0,0,255,0,0,255,255,0,255,0,255]));
check(img.smudgeStroke([0.0,0.0,1.0,0.0,2.0,0.0],0.5,1.0,1.0));
check(img.pixelAt(0,0,0)==255);
check(img.pixelAt(1,0,0)==255 && img.pixelAt(1,0,2)==0);
check(img.pixelAt(2,0,2)==255 && img.pixelAt(2,0,1)==0);
check(!img.smudgeStroke([0.0,0.0,3.0,0.0],0.5,1.0,1.0));
check(img.pixelAt(2,0,2)==255);
check(!img.smudgeStroke([0.0,0.0],0.0,1.0,1.0));
check(!img.smudgeStroke([0.0,0.0],0.5,1.1,1.0));
check(!img.smudgeStroke([0.0,0.0],0.5,1.0,-0.1));
check(!img.smudgeStroke([0.0],0.5,1.0,1.0));
check(img.importPixels(2,1,[255,0,0,255,0,0,255,0]));
check(img.smudgeStroke([0.0,0.0,1.0,0.0],0.5,0.5,0.0));
check(img.pixelAt(1,0,0)==255 && img.pixelAt(1,0,2)==0);
check(img.pixelAt(1,0,3)==128);
check(tip.createInkTip(5,5,10,20,30,0));
check(tip.width()==5 && tip.height()==5);
check(tip.pixelAt(2,2,0)==10 && tip.pixelAt(2,2,1)==20 && tip.pixelAt(2,2,2)==30);
check(tip.pixelAt(2,2,3)==255);
check(tip.pixelAt(0,0,3)<255);
check(!tip.createInkTip(3,3,255,0,0,0));
check(tip.width()==5);
check(!tip.createInkTip(0,3,255,0,0,1));
check(!tip.createInkTip(3,3,256,0,0,1));
check(tip.createInkTip(3,1,255,0,0,1));
check(tip.width()==3 && tip.height()==1);
check(img.create(7,7));
check(img.fill(0,0,0,0));
check(img.brushStroke(tip,[3.0,3.0],1.0,0.0,1.0,1.0,0,0));
check(img.pixelAt(3,3,0)==255 && img.pixelAt(3,3,3)==255);
check(img.pixelAt(3,2,3)==0);
""", 31, pathlib.Path(directory))


def raster_brush_dynamics():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage tip;
RasterImage other;
check(img.create(9,9));
check(img.fill(0,0,0,0));
check(tip.importPixels(1,1,[255,255,255,255]));
check(img.brushDynamics(tip,[2.0,2.0,1.0,1.0,0.0,1.0,1.0,0.5,0.5,1.0,0.0,0.0,0.0],42,0,0));
check(img.pixelAt(2,2,0)==255 && img.pixelAt(2,2,1)==0);
check(img.pixelAt(2,2,3)==64);
check(img.brushDynamics(tip,[4.0,4.0,1.0,1.0,0.0,1.0,1.0,1.0,1.0,0.0,1.0,0.0,0.0],42,0,0));
check(img.pixelAt(4,4,1)==255 && img.pixelAt(4,4,3)==255);
check(!img.brushDynamics(tip,[1.0],42,0,0));
check(!img.brushDynamics(tip,[4.0,4.0,0.0,1.0,0.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,0.0],42,0,0));
check(!img.brushDynamics(tip,[4.0,4.0,1.0,1.0,0.0,1.0,1.1,1.0,1.0,1.0,1.0,1.0,0.0],42,0,0));
check(img.pixelAt(4,4,0)==0 && img.pixelAt(4,4,1)==255);
check(img.fill(0,0,0,0));
check(other.create(9,9));
check(other.fill(0,0,0,0));
[4.0,4.0,1.0,1.0,0.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,2.0] @=> float stamps[];
check(img.brushDynamics(tip,stamps,123,0,0));
check(other.brushDynamics(tip,stamps,123,0,0));
0 => int mismatches;
0 => int painted;
for(0 => int yy; yy < 9; yy++) {
    for(0 => int xx; xx < 9; xx++) {
        if(img.pixelAt(xx,yy,3)!=other.pixelAt(xx,yy,3)) mismatches++;
        if(img.pixelAt(xx,yy,3)>0) painted++;
    }
}
check(mismatches==0 && painted==1);
check(!img.brushDynamics(tip,stamps,123,16,0));
check(!img.brushDynamics(tip,stamps,123,0,2));
check(img.fill(0,0,0,0));
check(tip.importPixels(3,1,[255,255,255,255,255,255,255,255,255,255,255,255]));
check(img.brushDynamics(tip,[4.0,4.0,1.0,1.0,0.0,1.0,0.0,1.0,1.0,1.0,1.0,1.0,0.0],0,0,0));
check(img.pixelAt(4,4,3)==255);
check(img.pixelAt(3,4,3)==85 && img.pixelAt(5,4,3)==85);
""", 25, pathlib.Path(directory))


def raster_brush_strokes():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage tip;
check(img.create(7,7));
check(img.fill(0,0,0,0));
check(tip.importPixels(1,1,[255,0,0,255]));
check(img.brushStroke(tip,[1.0,1.0,5.0,1.0],1.0,0.0,1.0,2.0,0,0));
check(img.pixelAt(1,1,0)==255 && img.pixelAt(1,1,3)==255);
check(img.pixelAt(3,1,3)==255 && img.pixelAt(5,1,3)==255);
check(img.pixelAt(2,1,3)==0 && img.pixelAt(4,1,3)==0);
check(img.brushStroke(tip,[1.0,1.0],1.0,0.0,0.5,1.0,15,0));
check(img.pixelAt(1,1,3)==128 && img.pixelAt(1,1,0)==255);
check(img.brushStroke(tip,[1.0,1.0],1.0,0.0,1.0,1.0,15,0));
check(img.pixelAt(1,1,3)==0 && img.pixelAt(1,1,0)==255);
check(img.brushStroke(tip,[0.0,0.0],1.0,0.0,0.5,1.0,0,0));
check(img.pixelAt(0,0,3)==128);
check(img.brushStroke(tip,[0.0,0.0],1.0,0.0,0.5,1.0,0,0));
check(img.pixelAt(0,0,3)==192);
check(!img.brushStroke(tip,[0.0],1.0,0.0,1.0,1.0,0,0));
check(!img.brushStroke(tip,[0.0,0.0],0.0,0.0,1.0,1.0,0,0));
check(!img.brushStroke(tip,[0.0,0.0],1.0,0.0,1.1,1.0,0,0));
check(!img.brushStroke(tip,[0.0,0.0],1.0,0.0,1.0,0.0,0,0));
check(!img.brushStroke(tip,[0.0,0.0],1.0,0.0,1.0,1.0,16,0));
check(!img.brushStroke(tip,[0.0,0.0],1.0,0.0,1.0,1.0,0,2));
check(img.pixelAt(0,0,3)==192);
check(img.fill(0,0,0,0));
check(tip.importPixels(3,1,[255,0,0,255,0,255,0,255,0,0,255,255]));
check(img.brushStroke(tip,[3.0,3.0],1.0,1.5707963267948966,1.0,1.0,0,0));
check(img.pixelAt(3,2,0)==255 && img.pixelAt(3,3,1)==255 && img.pixelAt(3,4,2)==255);
check(img.pixelAt(2,3,3)==0);
check(img.brushStroke(tip,[-10.0,-10.0],1.0,0.0,1.0,1.0,0,1));
check(img.pixelAt(0,0,3)==0);
""", 29, pathlib.Path(directory))


def raster_vector_path_bridge():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
@import "VectorIO";
float coverage[16];
float converted[16];
int bytes[16];
VectorImage pathImage;
RasterImage target;
check(RasterIO.selectShape(4,4,1.0,1.0,2.0,2.0,0,coverage));
check(RasterIO.selectionToBytes(4,4,coverage,bytes));
check(bytes[0]==0 && bytes[5]==255 && bytes[10]==255);
check(pathImage.importSelection(4,4,bytes,128,0xff0000,1.0));
check(pathImage.shapes()==1);
check(pathImage.exportAlpha(4,4,bytes));
check(RasterIO.selectionFromBytes(4,4,bytes,converted));
check(converted[0]==0.0 && converted[5]==1.0 && converted[10]==1.0 && converted[15]==0.0);
check(target.create(4,4));
check(target.fill(0,0,0,0));
check(target.paintSelection(converted,255,0,0,0.5,0));
check(target.pixelAt(1,1,0)==255 && target.pixelAt(1,1,3)==128);
check(target.pixelAt(0,0,3)==0);
check(target.paintSelection(converted,0,0,255,1.0,0));
check(target.pixelAt(1,1,2)==255 && target.pixelAt(1,1,3)==255);
check(pathImage.create(4,4));
check(pathImage.addPath("M 0 2 L 4 2",0xffffff,1.0)>=0);
check(pathImage.setShapeFill(0,-1,1.0));
check(pathImage.setShapeStroke(0,0xffffff,1.0,2.0));
check(pathImage.exportAlpha(4,4,bytes));
check(RasterIO.selectionFromBytes(4,4,bytes,converted));
check(converted[0]==0.0 && converted[4]==1.0 && converted[8]==1.0 && converted[12]==0.0);
check(target.fill(0,0,0,0));
check(target.paintSelection(converted,0,255,0,1.0,0));
check(target.pixelAt(0,1,1)==255 && target.pixelAt(0,1,3)==255 && target.pixelAt(0,0,3)==0);
check(RasterIO.fillSelection(4,4,0.5,coverage));
check(RasterIO.selectionToBytes(4,4,coverage,bytes));
check(bytes[0]==128);
check(RasterIO.selectionFromBytes(4,4,bytes,converted));
check(Math.fabs(converted[0]-128.0/255)<0.00001);
2.0 => coverage[15];
check(!RasterIO.selectionToBytes(4,4,coverage,bytes));
check(bytes[0]==128 && bytes[15]==128);
check(!target.paintSelection(coverage,255,255,255,1.0,0));
check(target.pixelAt(0,0,3)==0);
256 => bytes[15];
check(!RasterIO.selectionFromBytes(4,4,bytes,converted));
check(Math.fabs(converted[15]-128.0/255)<0.00001);
check(!RasterIO.selectionToBytes(4,4,[0.0],bytes));
check(!target.paintSelection(converted,0,0,0,1.1,0));
check(!target.paintSelection(converted,0,0,0,1.0,15));
check(target.pixelAt(0,1,1)==255);
""", 40, pathlib.Path(directory))


def raster_selections():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
float a[9];
float b[9];
float c[9];
RasterImage img;
RasterLayers layers;
check(RasterIO.selectShape(3,3,1.0,1.0,1.0,1.0,0,a));
check(a[4]==1.0 && a[0]==0.0);
check(RasterIO.selectShape(3,3,0.0,0.0,3.0,3.0,1,b));
check(b[4]==1.0 && b[0]==1.0);
check(RasterIO.selectPolygon(3,3,[0.0,0.0,2.0,0.0,2.0,2.0,0.0,2.0],b));
check(b[0]==1.0 && b[4]==1.0 && b[8]==0.0);
check(!RasterIO.selectPolygon(3,3,[0.0,0.0],b));
check(RasterIO.combineSelections(3,3,a,b,c,0));
check(c[0]==1.0 && c[4]==1.0);
check(RasterIO.combineSelections(3,3,a,b,c,1));
check(c[0]==0.0 && c[4]==1.0);
check(RasterIO.combineSelections(3,3,b,a,c,2));
check(c[0]==1.0 && c[4]==0.0);
check(RasterIO.combineSelections(3,3,a,b,c,3));
check(c[0]==1.0 && c[4]==0.0);
check(RasterIO.combineSelections(3,3,a,b,c,4));
check(c[0]==1.0 && c[4]==0.0);
check(RasterIO.copySelection(3,3,a,c));
check(RasterIO.filterSelection(3,3,c,c,1,0));
check(c[0]==1.0 && c[8]==1.0);
check(RasterIO.filterSelection(3,3,c,c,1,1));
check(c[4]==1.0 && c[0]==0.0);
check(RasterIO.filterSelection(3,3,a,c,1,2));
check(Math.fabs(c[4]-1.0/9)<0.00001 && Math.fabs(c[0]-1.0/9)<0.00001);
check(RasterIO.fillSelection(3,3,1.0,b));
check(RasterIO.filterSelection(3,3,b,c,1,3));
check(c[4]==0.0 && c[0]==1.0);
check(!RasterIO.filterSelection(3,3,b,c,-1,0));
check(c[0]==1.0);
check(RasterIO.fillSelection(3,3,0.0,c));
check(c[0]==0.0 && c[4]==0.0);
check(RasterIO.fillSelection(3,3,0.3,c));
check(RasterIO.copySelection(3,3,c,b));
check(Math.fabs(b[0]-0.3)<0.00001);
check(img.importPixels(3,3,[255,0,0,255,0,0,0,255,255,0,0,255,0,0,0,255,255,0,0,255,0,0,0,255,0,0,0,255,0,0,0,255,0,0,0,255]));
check(img.selectColor(255,0,0,255,0,a));
check(a[0]==1.0 && a[2]==1.0 && a[4]==1.0 && a[1]==0.0);
check(img.selectContiguous(0,0,0,0,b));
check(b[0]==1.0 && b[2]==0.0 && b[4]==0.0);
check(img.selectContiguous(0,0,0,1,b));
check(b[0]==1.0 && b[2]==1.0 && b[4]==1.0 && b[1]==0.0);
check(!img.selectContiguous(-1,0,0,1,b));
check(layers.addLayer(img,"selected",0,0)==0);
check(layers.importMask(0,b,0));
check(layers.exportMask(0,c));
check(c[0]==1.0 && c[1]==0.0 && c[4]==1.0);
""", 46, pathlib.Path(directory))


def raster_layer_masks():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterLayers layers;
RasterImage img;
RasterImage result;
int origin[2];
float values[2];
check(img.importPixels(2,1,[200,30,40,255,10,20,240,128]));
check(layers.addLayer(img,"base",0,0)==0);
check(layers.maskEnabled(0)==-1);
check(!layers.createMask(0,-0.1,0));
check(layers.createMask(0,0.5,0));
check(!layers.createMask(0,1.0,0));
check(layers.maskEnabled(0)==1);
check(layers.exportMask(0,values));
check(Math.fabs(values[0]-128.0/255)<0.00001);
check(layers.renderFit(result,origin,0));
check(result.pixelAt(0,0,3)==128 && result.pixelAt(1,0,3)==64);
check(layers.getLayerImage(0,result,1));
check(result.pixelAt(0,0,3)==255 && result.pixelAt(1,0,3)==128);
check(layers.setMaskEnabled(0,0));
check(layers.renderFit(result,origin,1));
check(result.pixelAt(0,0,3)==255);
check(!layers.applyMask(0,1));
check(layers.setMaskEnabled(0,1));
check(layers.invertMask(0));
check(layers.exportMask(0,values));
check(Math.fabs(values[0]-127.0/255)<0.00001);
check(!layers.importMask(0,[0.0,1.1],1));
check(layers.exportMask(0,values));
check(Math.fabs(values[0]-127.0/255)<0.00001);
check(layers.importMask(0,[0.0,1.0],1));
check(layers.duplicateLayer(0)==1);
check(layers.exportMask(1,values));
check(values[0]==0.0 && values[1]==1.0);
check(layers.invertMask(1));
check(layers.exportMask(0,values));
check(values[0]==0.0 && values[1]==1.0);
check(!layers.copyMask(1,0,0));
check(layers.copyMask(1,0,1));
check(layers.exportMask(0,values));
check(values[0]==1.0 && values[1]==0.0);
check(layers.setLayerLocked(0,1));
check(!layers.removeMask(0));
check(!layers.invertMask(0));
check(!layers.applyMask(0,1));
check(layers.setLayerLocked(0,0));
check(!layers.applyMask(0,0));
check(layers.applyMask(0,1));
check(layers.maskEnabled(0)==-1);
check(layers.getLayerImage(0,result,1));
check(result.pixelAt(0,0,3)==255 && result.pixelAt(1,0,3)==0);
check(layers.maskFromAlpha(1,1));
check(layers.exportMask(1,values));
check(values[0]==1.0 && Math.fabs(values[1]-128.0/255)<0.00001);
check(layers.removeMask(1));
check(layers.maskEnabled(1)==-1);
check(layers.addGroup("group",-1)==2);
check(!layers.createMask(2,1.0,0));
check(layers.createMask(1,0.0,0));
check(img.create(1,1));
check(!layers.setLayerImage(1,img,1));
check(layers.setLayerParent(1,2));
check(layers.duplicateGroup(2)==4);
check(layers.exportMask(3,values));
check(values[0]==0.0 && values[1]==0.0);
""", 59, pathlib.Path(directory))


def raster_channels():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
int values[2];
check(!img.extractChannel(0,values,0));
check(img.combineChannels(2,1,[10,20],[30,40],[50,60],[128,255],0));
check(!img.combineChannels(2,1,[10,20],[30,40],[50,60],[128,255],0));
check(img.extractChannel(0,values,0));
check(values[0]==10 && values[1]==20);
img.red(0.5);
check(img.extractChannel(0,values,1));
check(values[0]==5 && values[1]==10);
check(img.writeChannel(1,[100,200]));
check(img.pixelAt(0,0,1)==100 && img.pixelAt(1,0,1)==200);
check(!img.writeChannel(1,[1,256]));
check(img.pixelAt(0,0,1)==100);
check(img.copyChannel(1,2));
check(img.pixelAt(1,0,2)==200);
check(img.invertChannel(2));
check(img.pixelAt(0,0,2)==155 && img.pixelAt(1,0,2)==55);
check(img.fillChannel(3,255));
check(img.pixelAt(0,0,3)==255);
check(!img.fillChannel(4,255));
check(!img.fillChannel(3,-1));
check(!img.extractChannel(0,values,2));
check(!img.extractChannel(0,[0],0));
check(!img.combineChannels(2,1,[10,20],[30,40],[50,60],[128,256],1));
check(img.pixelAt(0,0,1)==100);
check(img.combineChannels(2,1,[255,0],[0,0],[0,255],[128,0],1));
check(img.red()==1.0);
check(img.makeOpaque(255,255,255));
check(img.pixelAt(0,0,0)==255 && img.pixelAt(0,0,1)==127 && img.pixelAt(0,0,3)==255);
check(img.pixelAt(1,0,0)==255 && img.pixelAt(1,0,2)==255);
check(img.combineChannels(2,1,[255,255],[255,128],[255,128],[255,255],1));
check(img.colorToAlpha(255,255,255));
check(img.pixelAt(0,0,3)==0);
check(img.pixelAt(1,0,0)==255 && img.pixelAt(1,0,1)==0 && img.pixelAt(1,0,3)==127);
check(img.makeOpaque(255,255,255));
check(img.pixelAt(1,0,1)==128);
check(!img.colorToAlpha(-1,0,0));
check(!img.makeOpaque(0,256,0));
check(img.fillChannel(3,128));
img.opacity(0.5);
check(img.makeOpaque(0,0,0));
check(img.opacity()==1.0 && img.pixelAt(0,0,3)==255);
check(img.pixelAt(0,0,0)==64);
""", 40, pathlib.Path(directory))


def raster_layer_blend():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage base;
RasterImage top;
RasterImage result;
RasterImage again;
RasterLayers layers;
int origin[2];
check(base.importPixels(1,1,[128,128,128,255]));
check(top.importPixels(1,1,[128,64,255,255]));
check(layers.addLayer(base,"base",0,0)==0);
check(layers.addLayer(top,"top",0,0)==1);
check(layers.layerBlendMode(1)==0 && layers.layerOpacity(1)==1.0);
check(layers.setLayerBlendMode(1,1));
check(layers.renderFit(result,origin,0));
check(result.pixelAt(0,0,0)==64 && result.pixelAt(0,0,1)==32 && result.pixelAt(0,0,2)==128);
check(layers.setLayerOpacity(1,0.5));
check(layers.renderFit(result,origin,1));
check(result.pixelAt(0,0,0)==96 && result.pixelAt(0,0,1)==80);
check(!layers.setLayerBlendMode(1,16));
check(!layers.setLayerOpacity(1,-0.1));
check(layers.layerBlendMode(1)==1 && layers.layerOpacity(1)==0.5);
check(layers.setLayerLocked(1,1));
check(!layers.setLayerBlendMode(1,2));
check(!layers.setLayerOpacity(1,0.0));
check(!layers.setLayerDissolveSeed(1,3));
check(layers.setLayerLocked(1,0));
check(layers.addGroup("group",-1)==2);
check(!layers.setLayerBlendMode(2,1));
check(layers.setLayerParent(1,2));
check(!layers.mergeGroup(2,1));
check(layers.setLayerBlendMode(1,15));
check(layers.setLayerDissolveSeed(1,123));
check(layers.layerDissolveSeed(1)==123);
check(layers.renderFit(result,origin,1));
check(layers.renderFit(again,origin,0));
check(result.pixelAt(0,0,0)==again.pixelAt(0,0,0) && result.pixelAt(0,0,1)==again.pixelAt(0,0,1));
check(layers.setLayerOpacity(1,0.0));
check(layers.renderFit(result,origin,1));
check(result.pixelAt(0,0,1)==128);
check(layers.setLayerOpacity(1,1.0));
check(layers.renderFit(result,origin,1));
check(result.pixelAt(0,0,1)==64);
check(layers.mergeGroup(2,1));
check(layers.layerCount()==2);
check(result.create(8,1));
check(again.create(8,1));
[255,0,0,255,255,0,0,255,255,0,0,255,255,0,0,255,255,0,0,255,255,0,0,255,255,0,0,255,255,0,0,255] @=> int pixels[];
check(result.compositeDissolve(0,0,8,1,pixels,0.5,123));
check(again.compositeDissolve(0,0,8,1,pixels,0.5,123));
for(0=>int i;i<8;i++){
    check(result.pixelAt(i,0,3)==again.pixelAt(i,0,3));
    check(result.pixelAt(i,0,3)==0 || result.pixelAt(i,0,3)==255);
}
check(result.create(8,1));
check(result.compositeDissolve(0,0,8,1,pixels,0.0,123));
check(result.pixelAt(0,0,3)==0);
check(result.compositeDissolve(0,0,8,1,pixels,1.0,123));
check(result.pixelAt(7,0,0)==255 && result.pixelAt(7,0,3)==255);
check(!result.compositeDissolve(0,0,8,1,pixels,1.1,123));
""", 63, pathlib.Path(directory))


def raster_blend_modes():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(img.importPixels(1,1,[64,128,192,255]));
[128,64,32,255] @=> int src[];
[128,32,160,64,64,64,64,192,0,128,64] @=> int reds[];
for(0 => int mode;mode<11;mode++){
    check(img.importPixels(1,1,[64,128,192,255]));
    check(img.compositeMode(0,0,1,1,src,1.0,mode));
    check(Math.fabs(img.pixelAt(0,0,0)-reds[mode])<=1);
    check(img.pixelAt(0,0,3)==255);
}
for(11 => int mode;mode<=14;mode++){
    check(img.importPixels(1,1,[100,100,100,255]));
    check(img.compositeMode(0,0,1,1,[200,200,200,255],1.0,mode));
    check(img.pixelAt(0,0,0)==(mode==13?200:100));
    check(img.pixelAt(0,0,1)==img.pixelAt(0,0,0) && img.pixelAt(0,0,2)==img.pixelAt(0,0,0));
}
check(img.importPixels(1,1,[255,0,0,255]));
check(img.compositeMode(0,0,1,1,[0,0,255,128],1.0,0));
check(img.pixelAt(0,0,0)==127 && img.pixelAt(0,0,2)==128);
check(img.importPixels(1,1,[255,0,0,0]));
check(img.compositeMode(0,0,1,1,[0,0,255,128],0.5,1));
check(img.pixelAt(0,0,2)==255 && img.pixelAt(0,0,3)==64);
check(!img.compositeMode(0,0,1,1,src,1.0,15));
check(!img.compositeMode(0,0,1,1,[0,0,256,255],1.0,1));
check(!img.compositeMode(0,0,1,1,src,-0.1,1));
check(img.pixelAt(0,0,2)==255 && img.pixelAt(0,0,3)==64);
check(img.compositeMode(-1,0,1,1,src,1.0,1));
check(img.pixelAt(0,0,3)==64);
check(img.compositeMode(0,0,1,1,src,0.0,1));
check(img.pixelAt(0,0,3)==64);
""", 75, pathlib.Path(directory))


def raster_layer_consolidation():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterLayers layers;
RasterImage img;
RasterImage hidden;
RasterImage snapshot;
int origin[2];
check(img.importPixels(1,1,[200,30,40,255]));
check(hidden.importPixels(1,1,[10,20,240,255]));
check(layers.addGroup("outer",-1)==0);
check(layers.addGroup("inner",0)==1);
check(layers.addLayer(img,"visible",0,0)==2);
check(layers.setLayerParent(2,1));
check(layers.addLayer(hidden,"hidden",1,0)==3);
check(layers.setLayerParent(3,1));
check(layers.setLayerVisible(3,0));
check(layers.setLayerLocked(3,1));
check(layers.duplicateGroup(2)==-1);
check(layers.duplicateGroup(0)==4);
check(layers.layerCount()==8);
check(layers.layerParent(5)==4 && layers.layerParent(6)==5 && layers.layerParent(7)==5);
check(layers.childCount(4)==1 && layers.childCount(5)==2);
check(layers.layerVisible(7)==0 && layers.layerLocked(7)==1);
check(layers.setLayerPosition(4,2,0));
check(layers.getLayerImage(6,snapshot,0));
check(snapshot.pixelAt(0,0,0)==200);
check(snapshot.setPixel(0,0,100,30,40,255));
check(layers.setLayerImage(6,snapshot,1));
check(layers.getLayerImage(2,snapshot,1));
check(snapshot.pixelAt(0,0,0)==200);
check(layers.setLayerLocked(0,1));
check(layers.duplicateGroup(1)==-1);
check(!layers.mergeVisible(1));
check(layers.layerCount()==8);
check(layers.setLayerLocked(0,0));
check(!layers.mergeVisible(0));
check(layers.renderFit(snapshot,origin,1));
check(snapshot.width()==3 && snapshot.pixelAt(0,0,0)==200 && snapshot.pixelAt(2,0,0)==100);
check(layers.mergeVisible(1));
check(layers.layerCount()==7);
check(layers.layerName(2)=="hidden" && layers.layerName(5)=="hidden");
check(layers.layerLocked(2)==1 && layers.layerLocked(5)==1);
check(layers.layerParent(2)==1 && layers.layerParent(5)==4);
check(layers.layerName(6)=="Merged visible");
check(layers.renderFit(snapshot,origin,1));
check(snapshot.width()==3 && snapshot.pixelAt(0,0,0)==200 && snapshot.pixelAt(2,0,0)==100);
check(snapshot.pixelAt(1,0,3)==0);
check(layers.setLayerVisible(6,0));
check(!layers.mergeVisible(1));
check(layers.layerCount()==7);
check(layers.setLayerVisible(6,1));
check(layers.setLayerLocked(6,1));
check(!layers.mergeVisible(1));
check(layers.getLayerImage(2,snapshot,1));
check(snapshot.pixelAt(0,0,2)==240);
""", 48, pathlib.Path(directory))


def raster_layer_render():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterLayers layers;
RasterImage bottom;
RasterImage top;
RasterImage result;
int bounds[4];
int origin[2];
check(!layers.layerBounds(1,bounds));
check(!layers.renderFit(result,origin,0));
check(bottom.importPixels(2,1,[255,0,0,255,255,0,0,255]));
check(top.importPixels(1,1,[0,0,255,128]));
check(layers.addLayer(bottom,"base",-1,2)==0);
check(layers.addGroup("group",-1)==1);
check(layers.setLayerPosition(1,-1,2));
check(layers.addLayer(top,"overlay",1,0)==2);
check(layers.setLayerParent(2,1));
check(layers.layerBounds(1,bounds));
check(bounds[0]==-1 && bounds[1]==2 && bounds[2]==2 && bounds[3]==1);
check(layers.renderFit(result,origin,0));
check(origin[0]==-1 && origin[1]==2);
check(result.width()==2 && result.height()==1);
check(result.pixelAt(0,0,0)==255 && result.pixelAt(0,0,3)==255);
check(result.pixelAt(1,0,0)==127 && result.pixelAt(1,0,2)==128);
check(!layers.renderFit(result,origin,0));
check(layers.render(result,-2,2,4,1,1));
check(result.pixelAt(0,0,3)==0 && result.pixelAt(3,0,3)==0);
check(result.pixelAt(2,0,2)==128);
check(!layers.render(result,0,0,0,1,1));
check(result.width()==4);
check(layers.setLayerVisible(1,0));
check(layers.renderFit(result,origin,1));
check(result.pixelAt(1,0,0)==255 && result.pixelAt(1,0,2)==0);
check(layers.setLayerVisible(1,1));
check(layers.setLayerLocked(2,1));
check(!layers.mergeGroup(1,1));
check(!layers.flatten(1));
check(layers.setLayerLocked(2,0));
check(!layers.mergeGroup(1,0));
check(layers.mergeGroup(1,1));
check(layers.layerCount()==2 && layers.isGroup(1)==0);
check(layers.renderFit(result,origin,1));
check(result.pixelAt(1,0,0)==127 && result.pixelAt(1,0,2)==128);
check(!layers.flatten(0));
check(layers.flatten(1));
check(layers.layerCount()==1);
check(layers.layerName(0)=="Flattened");
check(layers.getLayerImage(0,result,1));
check(result.pixelAt(1,0,2)==128);
check(layers.layerBounds(1,bounds));
check(bounds[0]==-1 && bounds[1]==2 && bounds[2]==2 && bounds[3]==1);
check(layers.setLayerVisible(0,0));
check(!layers.renderFit(result,origin,1));
check(layers.layerBounds(0,bounds));
check(!layers.flatten(1));
check(layers.layerCount()==1);
""", 48, pathlib.Path(directory))


def raster_layer_groups():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterLayers layers;
RasterImage img;
RasterImage snapshot;
int coords[2];
check(img.create(1,1));
check(layers.addLayer(img,"base",1,2)==0);
check(layers.addGroup("outer",-1)==1);
check(layers.addGroup("inner",1)==2);
check(layers.isGroup(0)==0 && layers.isGroup(1)==1);
check(layers.layerParent(1)==-1 && layers.layerParent(2)==1);
check(layers.setLayerParent(0,2));
check(layers.layerParent(0)==2);
check(layers.childCount(-1)==1 && layers.childAt(-1,0)==1);
check(layers.childCount(1)==1 && layers.childAt(1,0)==2);
check(layers.childCount(2)==1 && layers.childAt(2,0)==0);
check(!layers.setLayerParent(1,2));
check(!layers.setLayerParent(2,2));
check(!layers.setLayerParent(2,0));
check(!layers.setLayerParent(0,-2));
check(layers.addGroup("bad",0)==-1);
check(layers.layerParent(0)==2 && layers.layerParent(2)==1);
check(layers.setLayerPosition(1,5,6));
check(layers.setLayerPosition(2,-2,3));
check(layers.worldPosition(0,coords));
check(coords[0]==4 && coords[1]==11);
check(layers.setLayerVisible(1,0));
check(layers.layerVisible(0)==1 && layers.effectiveVisible(0)==0);
check(layers.setLayerVisible(1,1));
check(layers.effectiveVisible(0)==1);
check(layers.setLayerLocked(1,1));
check(layers.effectiveLocked(0)==1 && layers.layerLocked(0)==0);
check(!layers.setLayerPosition(0,0,0));
check(!layers.setLayerParent(0,-1));
check(!layers.setLayerLocked(2,0));
check(!layers.setLayerVisible(0,0));
check(!layers.removeLayer(0));
check(layers.addGroup("blocked",2)==-1);
check(layers.duplicateLayer(0)==-1);
check(layers.getLayerImage(0,snapshot,0));
check(layers.setLayerLocked(1,0));
check(layers.effectiveLocked(0)==0);
check(!layers.removeLayer(1));
check(!layers.getLayerImage(1,snapshot,1));
check(!layers.setLayerImage(1,img,1));
check(!layers.moveLayer(0,1));
check(layers.duplicateLayer(0)==3);
check(layers.layerParent(3)==2);
check(layers.moveLayer(3,0));
check(layers.childCount(layers.layerParent(0))==2);
check(layers.layerName(0)=="base");
check(layers.setLayerParent(0,-1));
check(layers.layerParent(0)==-1);
check(layers.childCount(-1)==2);
check(layers.isGroup(-1)==-1 && layers.layerParent(-1)==-2);
check(layers.childAt(-1,8)==-1 && layers.childCount(-2)==-1);
""", 51, pathlib.Path(directory))


def raster_layer_model():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterLayers layers;
RasterImage img;
RasterImage snapshot;
int coords[2];
check(layers.layerCount()==0);
check(layers.addLayer(img,"empty",0,0)==-1);
check(img.importPixels(1,1,[10,20,30,255]));
img.red(0.5);
check(layers.addLayer(img,"base",2,-3)==0);
check(layers.layerCount()==1);
check(layers.layerName(0)=="base");
check(layers.layerPosition(0,coords));
check(coords[0]==2 && coords[1]==-3);
check(layers.layerVisible(0)==1 && layers.layerLocked(0)==0);
check(layers.getLayerImage(0,snapshot,0));
check(snapshot.pixelAt(0,0,0)==10 && snapshot.red()==0.5);
check(img.setPixel(0,0,99,20,30,255));
check(!layers.getLayerImage(0,snapshot,0));
check(layers.getLayerImage(0,snapshot,1));
check(snapshot.pixelAt(0,0,0)==10);
check(layers.duplicateLayer(0)==1);
check(layers.setLayerName(1,"copy"));
check(layers.layerName(0)=="base" && layers.layerName(1)=="copy");
check(!layers.setLayerImage(1,img,0));
check(layers.setLayerImage(1,img,1));
check(layers.getLayerImage(1,snapshot,1));
check(snapshot.pixelAt(0,0,0)==99);
check(layers.moveLayer(1,0));
check(layers.layerName(0)=="copy" && layers.layerName(1)=="base");
check(layers.setLayerPosition(0,-2,7));
check(layers.layerPosition(0,coords));
check(coords[0]==-2 && coords[1]==7);
check(!layers.setLayerPosition(0,8193,0));
check(layers.setLayerVisible(0,0));
check(layers.layerVisible(0)==0);
check(!layers.setLayerVisible(0,2));
check(layers.setLayerLocked(0,1));
check(layers.layerLocked(0)==1);
check(!layers.setLayerPosition(0,0,0));
check(!layers.setLayerName(0,"bad"));
check(!layers.setLayerImage(0,img,1));
check(!layers.removeLayer(0));
check(!layers.moveLayer(0,1));
check(layers.setLayerLocked(0,0));
check(layers.removeLayer(0));
check(layers.layerCount()==1 && layers.layerName(0)=="base");
check(layers.layerVisible(-1)==-1 && layers.layerLocked(2)==-1);
check(layers.duplicateLayer(-1)==-1);
check(!layers.getLayerImage(2,snapshot,1));
check(layers.removeLayer(0));
check(layers.layerCount()==0);
""", 46, pathlib.Path(directory))


def raster_trim_thumbnail():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
RasterImage thumb;
check(!img.trimColor(0,0,0,0,0));
check(!img.thumbnail(thumb,2,2,0,0));
check(img.importPixels(4,1,[255,255,255,255,10,20,30,255,40,50,60,255,250,250,250,255]));
img.red(0.5);
check(!img.trimColor(255,255,255,255,-1));
check(!img.trimColor(256,255,255,255,0));
check(img.width()==4);
check(img.trimColor(255,255,255,255,5));
check(img.width()==2 && img.height()==1);
check(img.pixelAt(0,0,0)==10 && img.pixelAt(1,0,0)==40);
check(img.red()==0.5);
check(!img.trimColor(0,0,0,0,255));
check(img.width()==2);
check(img.thumbnail(thumb,1,1,1,0));
check(thumb.width()==1 && thumb.height()==1);
check(thumb.pixelAt(0,0,0)==25 && thumb.pixelAt(0,0,3)==255);
check(thumb.red()==0.5 && img.width()==2);
check(!img.thumbnail(thumb,1,1,0,0));
check(!img.thumbnail(thumb,1,1,2,1));
check(!img.thumbnail(thumb,0,1,0,1));
check(!img.thumbnail(img,1,1,0,1));
check(!img.thumbnail(thumb,1,1,0,2));
check(img.thumbnail(thumb,8,8,0,1));
check(thumb.width()==2 && thumb.height()==1);
check(thumb.setPixel(0,0,99,20,30,255));
check(img.pixelAt(0,0,0)==10);
check(img.importPixels(2,1,[255,0,0,0,0,0,255,255]));
check(img.thumbnail(thumb,1,1,1,1));
check(thumb.pixelAt(0,0,0)==0 && thumb.pixelAt(0,0,2)==255 && thumb.pixelAt(0,0,3)==128);
""", 28, pathlib.Path(directory))


def raster_canvas_buffer():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
RasterImage img;
check(!img.resizeCanvas(2,2,0,0));
check(!img.trimAlpha(0));
check(img.importPixels(2,1,[10,20,30,255,40,50,60,128]));
img.red(0.5);
check(img.resizeCanvas(4,3,1,1));
check(img.width()==4 && img.height()==3);
check(img.pixelAt(1,1,0)==10 && img.pixelAt(2,1,3)==128);
check(img.pixelAt(0,0,3)==0 && img.pixelAt(3,2,3)==0);
check(img.red()==0.5);
check(!img.resizeCanvas(0,3,0,0));
check(!img.resizeCanvas(2,2,8193,0));
check(img.width()==4 && img.height()==3);
check(img.trimAlpha(0));
check(img.width()==2 && img.height()==1);
check(img.pixelAt(0,0,0)==10 && img.pixelAt(1,0,0)==40);
check(img.trimAlpha(128));
check(img.width()==1 && img.height()==1);
check(!img.trimAlpha(255));
check(!img.trimAlpha(-1));
check(img.pixelAt(0,0,3)==255 && img.red()==0.5);
check(img.resizeCanvas(2,2,-1,0));
check(img.pixelAt(0,0,3)==0);
check(!img.trimAlpha(0));
check(img.width()==2 && img.height()==2);
""", 23, pathlib.Path(directory))


def resource_primitives():
    with tempfile.TemporaryDirectory() as directory:
        run("raster", """
@import "MediaAnalysis";
@import "TextIO";
RasterImage original;
RasterImage duplicateImage;
check(original.importPixels(2,1,[10,20,30,255,40,50,60,128]));
original.red(0.5);
check(duplicateImage.copyFrom(original,0));
check(duplicateImage.width()==2 && duplicateImage.height()==1);
check(duplicateImage.pixelAt(1,0,3)==128 && duplicateImage.red()==0.5);
check(duplicateImage.setPixel(0,0,99,20,30,255));
check(original.pixelAt(0,0,0)==10);
check(!duplicateImage.copyFrom(original,0));
check(duplicateImage.pixelAt(0,0,0)==99);
check(duplicateImage.copyFrom(original,1));
check(duplicateImage.pixelAt(0,0,0)==10);
RasterImage emptyImage;
check(!duplicateImage.copyFrom(emptyImage,1));
check(!duplicateImage.copyFrom(original,2));
original.clear();
check(!original.loaded() && duplicateImage.loaded());
check(duplicateImage.copyFrom(duplicateImage,1));
float colorResult[4];
[0.0,1.0] @=> float stops[];
[1.0,0.0,0.0,1.0,0.0,0.0,1.0,1.0] @=> float stopColors[];
check(MediaGradient.sampleColor(stops,stopColors,0.5,1,colorResult));
check(colorResult[0]==0.5 && colorResult[2]==0.5 && colorResult[3]==1.0);
check(MediaGradient.sampleColor(stops,stopColors,-1.0,1,colorResult));
check(colorResult[0]==1.0 && colorResult[2]==0.0);
check(MediaGradient.sampleColor(stops,stopColors,2.0,1,colorResult));
check(colorResult[0]==0.0 && colorResult[2]==1.0);
check(MediaGradient.sampleColor(stops,stopColors,0.75,0,colorResult));
check(colorResult[0]==1.0 && colorResult[2]==0.0);
check(MediaGradient.sampleColor(stops,stopColors,0.25,2,colorResult));
check(Math.fabs(colorResult[2]-0.15625)<0.000001);
check(MediaGradient.sampleColor(stops,[1.0,0.0,0.0,0.0,0.0,0.0,1.0,1.0],0.5,1,colorResult));
check(colorResult[0]==0.0 && colorResult[2]==1.0 && colorResult[3]==0.5);
check(!MediaGradient.sampleColor([0.0,0.0],stopColors,0.5,1,colorResult));
check(!MediaGradient.sampleColor(stops,stopColors,0.5,3,colorResult));
check(!MediaGradient.sampleColor(stops,[1.0],0.5,1,colorResult));
check(colorResult[2]==1.0 && colorResult[3]==0.5);
MediaFonts.familyCount() => int fontTotal;
check(fontTotal>0);
check(MediaFonts.familyAt(0).length()>0);
check(MediaFonts.familyAt(fontTotal-1).length()>0);
check(MediaFonts.familyAt(-1)=="");
check(MediaFonts.familyAt(fontTotal)=="");
""", 35, pathlib.Path(directory))


def file_state():
    with tempfile.TemporaryDirectory() as directory:
        p = pathlib.Path(directory)
        payload = bytes(range(256)) * 257
        (p / "source.bin").write_bytes(payload)
        (p / "existing.bin").write_bytes(b"old data")
        (p / "empty.bin").write_bytes(b"")
        run("analysis", """
check(MediaFileState.regularFile("source.bin"));
check(!MediaFileState.regularFile("missing.bin"));
check(!MediaFileState.regularFile("."));
check(MediaFileState.backup("source.bin","backup.bin",0));
check(MediaFileState.regularFile("backup.bin"));
check(!MediaFileState.backup("source.bin","backup.bin",0));
check(!MediaFileState.backup("source.bin","source.bin",1));
check(!MediaFileState.backup("missing.bin","backup.bin",1));
check(!MediaFileState.backup("source.bin","backup.bin",2));
check(!MediaFileState.backup("source.bin",".",1));
check(!MediaFileState.backup("source.bin","missing-dir/backup.bin",0));
check(MediaFileState.restore("backup.bin","restored.bin",0));
check(!MediaFileState.restore("backup.bin","restored.bin",0));
check(MediaFileState.restore("backup.bin","existing.bin",1));
check(MediaFileState.backup("empty.bin","empty-backup.bin",0));
check(MediaFileState.regularFile("empty-backup.bin"));
""", 16, p)
        for name in ("source.bin", "backup.bin", "restored.bin", "existing.bin"):
            assert (p / name).read_bytes() == payload
        assert (p / "empty-backup.bin").read_bytes() == b""
        assert not list(p.glob(".media-copy-*"))


def state_cache():
    with tempfile.TemporaryDirectory() as directory:
        run("analysis", """
MediaValueCache cache;
check(cache.entryCount()==0 && cache.usedSamples()==0);
check(cache.setLimit(5));
[1.0,2.0,3.0] @=> float inputData[];
check(cache.store("frame",1,inputData,0));
check(cache.entryCount()==1 && cache.usedSamples()==3);
check(cache.valueCount("frame",1)==3);
check(cache.valueCount("frame",2)==-1);
99.0 => inputData[0];
float resultData[3];
check(cache.retrieve("frame",1,resultData));
check(resultData[0]==1.0 && resultData[2]==3.0);
check(!cache.retrieve("frame",2,resultData));
check(resultData[0]==1.0);
check(!cache.retrieve("frame",1,[0.0]));
check(!cache.store("frame",2,inputData,0));
check(!cache.store("other",1,inputData,0));
check(cache.store("other",1,[4.0,5.0],0));
check(cache.usedSamples()==5 && cache.entryCount()==2);
check(!cache.setLimit(4));
check(!cache.store("frame",2,[1.0,2.0,3.0,4.0],1));
check(cache.valueCount("frame",1)==3);
check(cache.store("frame",2,[7.0],1));
check(cache.usedSamples()==3 && cache.valueCount("frame",1)==-1);
float singleResult[1];
check(cache.retrieve("frame",2,singleResult));
check(singleResult[0]==7.0);
check(!cache.store("",0,[1.0],0));
check(!cache.store("invalid",-1,[1.0],0));
check(!cache.store("invalid",0,[1.0],2));
check(!cache.setLimit(0));
check(cache.invalidate("other"));
check(!cache.invalidate("other"));
check(cache.usedSamples()==1 && cache.entryCount()==1);
MediaValueCache independentCache;
check(independentCache.valueCount("frame",2)==-1);
cache.clear();
check(cache.usedSamples()==0 && cache.entryCount()==0);
check(cache.valueCount("frame",2)==-1);
""", 32, pathlib.Path(directory))


def structural_validation():
    with tempfile.TemporaryDirectory() as directory:
        run("analysis", """
check(MediaValidation.samplesInRange([0.0,0.5,1.0],0.0,1.0));
check(MediaValidation.samplesInRange([-1.0,1.0],-1.0,1.0));
check(MediaValidation.samplesInRange([2.0],2.0,2.0));
check(!MediaValidation.samplesInRange([0.0,1.1],0.0,1.0));
check(!MediaValidation.samplesInRange([-0.1],0.0,1.0));
check(!MediaValidation.samplesInRange([0.0],1.0,0.0));
float emptyValues[0];
check(!MediaValidation.samplesInRange(emptyValues,0.0,1.0));
check(MediaValidation.validIndices([0,2,1,2],3));
check(!MediaValidation.validIndices([0,3],3));
check(!MediaValidation.validIndices([-1],3));
check(!MediaValidation.validIndices([0],0));
int emptyIndices[0];
check(MediaValidation.validIndices(emptyIndices,3));
check(MediaValidation.validLayout(4,3,12));
check(MediaValidation.validLayout(0,4,0));
check(!MediaValidation.validLayout(4,3,13));
check(!MediaValidation.validLayout(4,3,9));
check(!MediaValidation.validLayout(4,0,0));
check(!MediaValidation.validLayout(-1,3,3));
check(!MediaValidation.validLayout(1,3,-1));
check(MediaValidation.validHierarchy([-1,0,1,0]));
check(MediaValidation.validHierarchy([2,-1,1]));
check(MediaValidation.validHierarchy([-1,-1,1]));
check(MediaValidation.validHierarchy(emptyIndices));
check(!MediaValidation.validHierarchy([0]));
check(!MediaValidation.validHierarchy([1,0]));
check(!MediaValidation.validHierarchy([1,2,0]));
check(!MediaValidation.validHierarchy([-1,3]));
check(!MediaValidation.validHierarchy([-2]));
check(!MediaValidation.validHierarchy([-1,2,1]));
""", 29, pathlib.Path(directory))


def keyframe_advanced():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
KeyframeCurve a;
KeyframeCurve b;
KeyframeCurve emptyCurve;
check(a.insert(2.0,20.0,"linear"));
check(a.insert(0.0,0.0,"step"));
check(a.insert(1.0,10.0,"smooth"));
check(a.count()==3);
check(a.keyTime(0)==0.0);
check(a.keyValue(1)==10.0);
check(a.keyMode(0)==0);
check(a.keyMode(1)==2);
check(a.valueAt(0.5)==0.0);
check(!a.insert(1.0,99.0,"linear"));
check(!a.insert(-1.0,0.0,"linear"));
check(!a.insert(3.0,0.0,"invalid"));
check(a.duplicateKey(1,3.0));
check(a.keyValue(3)==10.0);
check(a.keyMode(3)==2);
check(!a.duplicateKey(1,2.0));
check(!a.duplicateKey(-1,4.0));
check(a.moveKey(3,0.5));
check(a.keyTime(1)==0.5);
check(a.keyValue(1)==10.0);
check(a.moveKey(1,4.0));
check(a.keyTime(3)==4.0);
check(a.moveKey(3,4.0));
check(!a.moveKey(3,2.0));
check(!a.moveKey(3,-1.0));
check(a.count()==4);
check(a.keyMode(-1)==-1);
check(b.copyFrom(a));
check(b.count()==4);
check(b.keyTime(3)==4.0);
check(b.remove(0));
check(a.count()==4);
check(b.count()==3);
check(a.copyFrom(a));
check(a.count()==4);
check(!a.add(3.0,0.0,"linear"));
check(!a.set(0,3.0,0.0,"linear"));
check(a.valueAt(1.0)==10.0);
check(b.copyFrom(emptyCurve));
check(b.count()==0);
""", 40, pathlib.Path(directory))


def keyframe_bezier():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
KeyframeCurve a;
KeyframeCurve b;
check(Math.fabs(KeyframeIO.interpolateBezier(0.0,10.0,0.5,0.0,0.0,1.0,1.0)-5.0)<0.000001);
check(KeyframeIO.interpolateBezier(2.0,8.0,-1.0,0.0,0.0,1.0,1.0)==2.0);
check(KeyframeIO.interpolateBezier(2.0,8.0,2.0,0.0,0.0,1.0,1.0)==8.0);
check(Math.fabs(KeyframeIO.interpolateBezier(0.0,8.0,0.5,0.333333333333,0.0,0.666666666667,0.0)-1.0)<0.000001);
check(KeyframeIO.interpolateBezier(0.0,1.0,0.5,0.333333333333,2.0,0.666666666667,2.0)>1.0);
check(a.add(0.0,0.0,"step"));
check(a.add(1.0,8.0,"linear"));
check(a.add(2.0,16.0,"linear"));
check(a.valueAt(0.5)==0.0);
check(a.handleActive(0,1)==0);
check(a.setHandle(0,1,0.333333333333,0.0));
check(a.setHandle(1,0,0.666666666667,0.0));
check(Math.fabs(a.valueAt(0.5)-1.0)<0.000001);
check(a.valueAt(1.5)==12.0);
check(a.handleActive(1,0)==1);
check(a.handleActive(1,1)==0);
check(a.handleCoordinate(1,0,1)==0.0);
check(!a.setHandle(0,1,-0.1,0.0));
check(!a.setHandle(0,1,1.1,0.0));
check(!a.setHandle(0,2,0.0,0.0));
check(!a.setHandle(-1,0,0.0,0.0));
check(a.handleActive(-1,0)==-1);
check(a.set(0,0.0,0.0,"step"));
check(a.handleActive(0,1)==1);
check(b.copyFrom(a));
check(Math.fabs(b.valueAt(0.5)-1.0)<0.000001);
check(a.clearHandle(0,1));
check(a.handleActive(0,1)==0);
check(a.clearHandle(1,0));
check(a.valueAt(0.5)==0.0);
check(Math.fabs(b.valueAt(0.5)-1.0)<0.000001);
check(b.duplicateKey(0,3.0));
check(b.handleActive(3,1)==1);
check(b.moveKey(3,0.25));
check(b.handleActive(1,1)==1);
check(!b.clearHandle(0,2));
""", 36, pathlib.Path(directory))


def keyframe_controls():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
check(MediaControl.mapRange(0.5,0.0,1.0,0.0,100.0,1)==50.0);
check(MediaControl.mapRange(-1.0,0.0,1.0,0.0,100.0,1)==0.0);
check(MediaControl.mapRange(2.0,0.0,1.0,0.0,100.0,1)==100.0);
check(MediaControl.mapRange(2.0,0.0,1.0,0.0,100.0,0)==200.0);
check(MediaControl.mapRange(0.25,0.0,1.0,100.0,0.0,1)==75.0);
check(MediaControl.mapRange(0.0,-1.0,1.0,0.0,1.0,1)==0.5);
check(MediaControl.mapRange(64.0,0.0,127.0,2.0,2.0,1)==2.0);
check(MediaControl.mapRange(0.0,-1e308,1e308,0.0,10.0,1)==5.0);
MediaControl.mapRange(1.0,1.0,1.0,0.0,1.0,1) => float invalidMap;
check(invalidMap != invalidMap);
MediaControl.mapRange(0.0,1.0,0.0,0.0,1.0,1) => float invalidRange;
check(invalidRange != invalidRange);
MediaControl.mapRange(0.0,0.0,1.0,0.0,1.0,2) => float invalidFlag;
check(invalidFlag != invalidFlag);
check(MediaControl.quantize(0.26,0.5,0.0)==0.5);
check(MediaControl.quantize(0.24,0.5,0.0)==0.0);
check(MediaControl.quantize(-0.25,0.5,0.0)==-0.5);
check(MediaControl.quantize(0.75,0.5,0.0)==1.0);
check(MediaControl.quantize(1.6,1.0,0.5)==1.5);
MediaControl.quantize(1.0,0.0,0.0) => float invalidStep;
check(invalidStep != invalidStep);
check(MediaControl.thresholdGate(0.49,0.5)==0);
check(MediaControl.thresholdGate(0.5,0.5)==1);
check(MediaControl.thresholdGate(0.51,0.5)==1);
check(MediaControl.thresholdGate(invalidMap,0.5)==-1);
check(MediaControl.selectValue(0,10.0,20.0)==10.0);
check(MediaControl.selectValue(1,10.0,20.0)==20.0);
MediaControl.selectValue(-1,10.0,20.0) => float invalidGate;
check(invalidGate != invalidGate);
KeyframeCurve sourceCurve;
check(sourceCurve.add(0.0,-1.0,"linear"));
check(sourceCurve.add(2.0,1.0,"linear"));
check(MediaControl.mapRange(sourceCurve.valueAt(1.0),-1.0,1.0,0.0,100.0,1)==50.0);
check(MediaControl.selectValue(MediaControl.thresholdGate(sourceCurve.valueAt(1.5),0.0),0.0,1.0)==1.0);
check(Math.fabs(MediaControl.mapRange(127.0,0.0,127.0,0.0,1.0,1)-1.0)<0.000001);
check(MediaControl.mapRange(0.0,0.0,127.0,-1.0,1.0,1)==-1.0);
check(MediaControl.quantize(MediaControl.mapRange(0.75,0.0,1.0,0.0,4.0,1),2.0,0.0)==4.0);
""", 31, pathlib.Path(directory))


def keyframe_envelope():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
check(MediaControl.adsrAt(-1.0,1.0,1.0,0.5,2.0,3.0)==0.0);
check(MediaControl.adsrAt(0.0,1.0,1.0,0.5,2.0,3.0)==0.0);
check(MediaControl.adsrAt(0.5,1.0,1.0,0.5,2.0,3.0)==0.5);
check(MediaControl.adsrAt(1.0,1.0,1.0,0.5,2.0,3.0)==1.0);
check(MediaControl.adsrAt(1.5,1.0,1.0,0.5,2.0,3.0)==0.75);
check(MediaControl.adsrAt(2.0,1.0,1.0,0.5,2.0,3.0)==0.5);
check(MediaControl.adsrAt(2.5,1.0,1.0,0.5,2.0,3.0)==0.5);
check(MediaControl.adsrAt(3.0,1.0,1.0,0.5,2.0,3.0)==0.5);
check(MediaControl.adsrAt(4.0,1.0,1.0,0.5,2.0,3.0)==0.25);
check(MediaControl.adsrAt(5.0,1.0,1.0,0.5,2.0,3.0)==0.0);
check(MediaControl.adsrAt(6.0,1.0,1.0,0.5,2.0,3.0)==0.0);
check(MediaControl.adsrAt(0.5,1.0,1.0,0.5,2.0,0.5)==0.5);
check(MediaControl.adsrAt(1.5,1.0,1.0,0.5,2.0,0.5)==0.25);
check(MediaControl.adsrAt(2.5,1.0,1.0,0.5,2.0,1.5)==0.375);
check(MediaControl.adsrAt(0.0,0.0,1.0,0.5,2.0,3.0)==1.0);
check(MediaControl.adsrAt(0.0,0.0,0.0,0.5,2.0,3.0)==0.5);
check(MediaControl.adsrAt(3.0,1.0,1.0,0.5,0.0,3.0)==0.0);
check(MediaControl.adsrAt(0.0,1.0,1.0,0.5,2.0,0.0)==0.0);
MediaControl.adsrAt(1.0,-1.0,1.0,0.5,2.0,3.0) => float invalidAttack;
check(invalidAttack != invalidAttack);
MediaControl.adsrAt(1.0,1.0,1.0,1.5,2.0,3.0) => float invalidSustain;
check(invalidSustain != invalidSustain);
MediaControl.adsrAt(1.0,1.0,1.0,0.5,2.0,-1.0) => float invalidRelease;
check(invalidRelease != invalidRelease);
check(MediaControl.localTime(4.0,2.0,2.0,1.0)==5.0);
check(MediaControl.localTime(4.0,2.0,-1.0,3.0)==1.0);
check(MediaControl.localTime(4.0,2.0,0.0,3.0)==3.0);
check(MediaControl.localTime(1.0,2.0,1.0,0.0)==-1.0);
check(MediaControl.mapRange(MediaControl.adsrAt(0.5,1.0,1.0,0.5,2.0,3.0),0.0,1.0,0.0,360.0,1)==180.0);
check(MediaControl.adsrAt(MediaControl.localTime(4.0,3.0,0.5,0.0),1.0,1.0,0.5,2.0,3.0)==0.5);
KeyframeCurve motion;
check(motion.add(0.0,0.0,"linear"));
check(motion.add(2.0,20.0,"linear"));
check(motion.valueAt(MediaControl.localTime(4.0,2.0,0.5,0.0))==10.0);
""", 30, pathlib.Path(directory))


def keyframe_multicomponent():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
KeyframeMultiCurve motion;
KeyframeCurve x;
KeyframeCurve y;
KeyframeCurve snapshot;
float out[2];
float wrong[3];
check(motion.dimensions()==0);
check(!motion.configure(0));
check(!motion.configure(65));
check(motion.configure(2));
check(motion.dimensions()==2);
check(!motion.sample(0.0,out));
check(!motion.setChannel(0,x));
check(x.add(0.0,0.0,"linear"));
check(x.add(2.0,20.0,"linear"));
check(y.add(0.0,4.0,"step"));
check(y.add(1.0,8.0,"linear"));
check(y.add(3.0,12.0,"linear"));
check(!motion.setChannel(-1,x));
check(!motion.setChannel(2,x));
check(motion.setChannel(0,x));
check(motion.setChannel(1,y));
check(motion.sample(0.5,out));
check(out[0]==5.0);
check(out[1]==4.0);
check(motion.sample(2.0,out));
check(out[0]==20.0);
check(out[1]==10.0);
check(motion.sample(-1.0,out));
check(out[0]==0.0);
check(out[1]==4.0);
check(motion.sample(4.0,out));
check(out[0]==20.0);
check(out[1]==12.0);
check(!motion.sample(1.0,wrong));
check(x.set(1,2.0,100.0,"linear"));
check(motion.channelValueAt(0,1.0)==10.0);
check(motion.getChannel(0,snapshot));
check(snapshot.keyValue(1)==20.0);
check(snapshot.set(1,2.0,200.0,"linear"));
check(motion.channelValueAt(0,1.0)==10.0);
check(motion.clearChannel(1));
check(!motion.sample(1.0,out));
check(out[0]==20.0);
check(out[1]==12.0);
check(!motion.getChannel(1,snapshot));
check(!motion.clearChannel(-1));
check(motion.setChannel(1,y));
check(motion.sample(1.0,out));
check(out[0]==10.0);
check(out[1]==8.0);
check(motion.configure(4));
check(motion.dimensions()==4);
check(!motion.sample(1.0,out));
check(motion.configure(64));
check(motion.dimensions()==64);
check(!motion.configure(65));
check(motion.dimensions()==64);
""", 52, pathlib.Path(directory))


def keyframe_motion_path():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
KeyframeMotionPath route;
float xy[2];
float xyz[3];
check(route.pointCount()==0);
check(!route.sample(0.0,0,xy));
check(!route.setPoints(1,[0.0,1.0]));
check(!route.setPoints(2,[0.0,1.0]));
check(!route.setPoints(2,[0.0,0.0,2.0,0.0,4.0]));
check(route.setPoints(2,[0.0,0.0,2.0,0.0,2.0,6.0]));
check(route.pointCount()==3);
check(route.length()==8.0);
check(route.sample(0.5,0,xy));
check(xy[0]==2.0);
check(xy[1]==0.0);
check(route.sample(0.5,1,xy));
check(xy[0]==2.0);
check(xy[1]==2.0);
check(route.sample(0.125,1,xy));
check(xy[0]==1.0);
check(xy[1]==0.0);
check(route.sample(-1.0,1,xy));
check(xy[0]==0.0);
check(xy[1]==0.0);
check(route.sample(2.0,0,xy));
check(xy[0]==2.0);
check(xy[1]==6.0);
check(!route.sample(0.5,2,xy));
check(!route.sample(0.5,1,xyz));
check(xy[1]==6.0);
check(!route.setPoints(4,[0.0,0.0,0.0,0.0,1.0,1.0,1.0,1.0]));
check(route.length()==8.0);
check(route.setPoints(2,[1.0,1.0,1.0,1.0,3.0,1.0,3.0,1.0]));
check(route.length()==2.0);
check(route.sample(0.5,1,xy));
check(xy[0]==2.0);
check(xy[1]==1.0);
check(route.setPoints(2,[5.0,7.0,5.0,7.0]));
check(route.length()==0.0);
check(route.sample(0.7,1,xy));
check(xy[0]==5.0);
check(xy[1]==7.0);
check(route.setPoints(3,[0.0,0.0,0.0,0.0,0.0,4.0,3.0,0.0,4.0]));
check(route.length()==7.0);
check(route.sample(0.5,0,xyz));
check(xyz[0]==0.0);
check(xyz[2]==4.0);
check(route.sample(0.5,1,xyz));
check(Math.fabs(xyz[2]-3.5)<0.000001);
check(!route.sample(0.5,0,xy));
KeyframeCurve progress;
check(progress.add(0.0,0.0,"linear"));
check(progress.add(2.0,1.0,"linear"));
check(route.sample(progress.valueAt(1.0),1,xyz));
check(Math.fabs(xyz[2]-3.5)<0.000001);
check(route.sample(MediaControl.adsrAt(0.5,1.0,1.0,0.5,1.0,3.0),1,xyz));
check(Math.fabs(xyz[2]-3.5)<0.000001);
""", 52, pathlib.Path(directory))


def keyframe_sequence():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
KeyframeSequence seq;
check(seq.count()==0);
check(seq.duration()==0.0);
check(seq.add(-1.0,2.0,0.0,1.0)==-1);
check(seq.add(0.0,0.0,0.0,1.0)==-1);
check(seq.add(0.0,-1.0,0.0,1.0)==-1);
check(seq.add(2.0,4.0,1.0,2.0)==0);
check(seq.count()==1);
check(seq.duration()==6.0);
check(!seq.active(0,1.99));
check(seq.active(0,2.0));
check(seq.active(0,5.99));
check(!seq.active(0,6.0));
check(seq.localTime(0,2.0)==1.0);
check(seq.localTime(0,3.0)==3.0);
check(seq.localTime(0,5.0)==7.0);
seq.localTime(0,6.0) => float invalidTime;
check(invalidTime != invalidTime);
check(seq.duplicate(0,4.0)==1);
check(seq.count()==2);
check(seq.duration()==8.0);
check(seq.active(0,5.0));
check(seq.active(1,5.0));
check(seq.localTime(1,5.0)==3.0);
check(seq.set(1,4.0,3.0,6.0,-2.0));
check(seq.duration()==7.0);
check(seq.localTime(1,5.0)==4.0);
check(seq.localTime(0,5.0)==7.0);
check(seq.add(9.0,2.0,5.0,0.0)==2);
check(seq.localTime(2,9.5)==5.0);
check(seq.duration()==11.0);
check(!seq.set(2,9.0,0.0,5.0,0.0));
check(seq.duration()==11.0);
check(seq.duplicate(-1,1.0)==-1);
check(seq.duplicate(0,-1.0)==-1);
check(!seq.remove(-1));
check(!seq.active(99,5.0));
check(seq.remove(2));
check(seq.count()==2);
check(seq.duration()==7.0);
KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear"));
check(curve.add(10.0,100.0,"linear"));
check(Math.fabs(curve.valueAt(seq.localTime(0,3.0))-30.0)<0.000001);
check(Math.fabs(curve.valueAt(seq.localTime(1,5.0))-40.0)<0.000001);
KeyframeSequence nested;
check(nested.add(1.0,5.0,0.0,1.0)==0);
check(nested.active(0,seq.localTime(0,3.0)));
check(nested.localTime(0,seq.localTime(0,3.0))==2.0);
seq.clear();
check(seq.count()==0);
check(seq.duration()==0.0);
""", 47, pathlib.Path(directory))


def keyframe_integration():
    with tempfile.TemporaryDirectory() as directory:
        run("keyframe", """
KeyframeCurve progress;
KeyframeCurve opacity;
KeyframeCurve x;
KeyframeCurve y;
KeyframeMultiCurve channels;
KeyframeMotionPath route;
KeyframeSequence clips;
float xy[2];
float values[2];
check(progress.add(0.0,0.0,"linear"));
check(progress.add(2.0,1.0,"linear"));
check(progress.setHandle(0,1,0.333333333333,0.0));
check(progress.setHandle(1,0,0.666666666667,0.0));
check(Math.fabs(progress.valueAt(1.0)-0.125)<0.000001);
check(route.setPoints(2,[0.0,0.0,2.0,0.0,2.0,6.0]));
check(clips.add(4.0,2.0,0.0,1.0)==0);
check(clips.duplicate(0,8.0)==1);
check(clips.set(1,8.0,2.0,2.0,-1.0));
check(clips.active(0,5.0));
check(!clips.active(0,6.0));
check(clips.localTime(0,5.0)==1.0);
check(clips.localTime(1,9.0)==1.0);
check(route.sample(progress.valueAt(clips.localTime(0,5.0)),1,xy));
check(Math.fabs(xy[0]-1.0)<0.000001);
check(Math.fabs(xy[1])<0.000001);
check(route.sample(progress.valueAt(clips.localTime(1,9.0)),1,xy));
check(Math.fabs(xy[0]-1.0)<0.000001);
check(opacity.add(0.0,0.0,"linear"));
check(opacity.add(1.0,1.0,"linear"));
check(channels.configure(2));
check(channels.setChannel(0,progress));
check(channels.setChannel(1,opacity));
check(channels.sample(1.0,values));
check(Math.fabs(values[0]-0.125)<0.000001);
check(values[1]==1.0);
check(progress.clearHandle(0,1));
check(progress.clearHandle(1,0));
check(progress.valueAt(1.0)==0.5);
check(channels.sample(1.0,values));
check(Math.fabs(values[0]-0.125)<0.000001);
check(channels.getChannel(0,x));
check(x.handleActive(0,1)==1);
check(x.handleActive(1,0)==1);
check(channels.getChannel(1,y));
check(y.valueAt(0.5)==0.5);
check(MediaControl.mapRange(MediaControl.adsrAt(0.5,1.0,1.0,0.5,1.0,3.0),0.0,1.0,0.0,255.0,1)==127.5);
check(MediaControl.quantize(127.5,1.0,0.0)==128.0);
check(MediaControl.selectValue(MediaControl.thresholdGate(values[1],0.5),0.0,255.0)==255.0);
check(clips.duration()==10.0);
check(clips.remove(1));
check(clips.duration()==6.0);
check(channels.clearChannel(1));
check(!channels.sample(0.0,values));
check(values[1]==1.0);
check(route.length()==8.0);
""", 46, pathlib.Path(directory))


def run_chugl_probes(directory, probes):
    chugl_dir = os.environ.get("CHUGL_CHUGIN_DIR")
    if not chugl_dir:
        return
    for name, expected in probes.items():
        script = HERE / "model" / name
        result = subprocess.run([
            os.environ.get("CHUCK_EXE", str(CHUCK)), "--silent",
            "--chugin-path:" + chugl_dir,
            "--chugin-path:" + os.environ.get("CHUGIN_DIR", str(HERE / "model")),
            script.as_posix(),
        ], cwd=directory, capture_output=True, text=True, timeout=60)
        output = result.stdout + result.stderr
        if result.returncode or output.count("PASS ") != expected or "FAIL " in output:
            raise RuntimeError(f"{name} failed:\n{output}")
        print(f"{name} {expected} checks succeeded")


def model_scene_copy():
    import json
    import struct

    with tempfile.TemporaryDirectory() as directory:
        path = pathlib.Path(directory)
        geometry = struct.pack("<9f3H2x8f", 0,0,0, 1,0,0, 0,1,0,
                               0,1,2, 0,2, 0,0,0, 2,0,0)
        geometry += struct.pack("<9f", 0,0,1, 0,0,1, 0,0,1)
        (path / "scene.bin").write_bytes(geometry)
        scene = {
            "asset": {"version": "2.0"},
            "buffers": [{"uri": "scene.bin", "byteLength": len(geometry)}],
            "bufferViews": [
                {"buffer": 0, "byteOffset": offset, "byteLength": length}
                for offset, length in [(0,36), (36,6), (44,8), (52,24), (76,36)]
            ],
            "accessors": [
                {"bufferView": 0, "componentType": 5126, "count": 3,
                 "type": "VEC3", "min": [0,0,0], "max": [1,1,0]},
                {"bufferView": 1, "componentType": 5123, "count": 3, "type": "SCALAR"},
                {"bufferView": 2, "componentType": 5126, "count": 2,
                 "type": "SCALAR", "min": [0], "max": [2]},
                {"bufferView": 3, "componentType": 5126, "count": 2, "type": "VEC3"},
                {"bufferView": 4, "componentType": 5126, "count": 3, "type": "VEC3"},
            ],
            "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 4},
                                         "indices": 1, "material": 0}]}],
            "images": [{"uri": "data:image/png;base64,"
                       "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR9sAAAAASUVORK5CYII="}],
            "textures": [{"source": 0}],
            "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}],
            "nodes": [
                {"name": "Root", "children": [1, 4]},
                {"name": "Moving", "mesh": 0, "children": [2, 3]},
                {"name": "Camera", "camera": 0, "translation": [0, 0, 3]},
                {"name": "Spot", "extensions": {"KHR_lights_punctual": {"light": 0}}},
                {"name": "Instance", "mesh": 0, "translation": [0, 2, 0]},
            ],
            "cameras": [{"type": "perspective", "perspective": {
                "aspectRatio": 1.5, "yfov": 0.8, "znear": 0.1, "zfar": 30}}],
            "extensionsUsed": ["KHR_lights_punctual"],
            "extensions": {"KHR_lights_punctual": {"lights": [{
                "type": "spot", "color": [0.5, 0.25, 1], "intensity": 2,
                "spot": {"innerConeAngle": 0.15, "outerConeAngle": 0.5},
            }]}},
            "scenes": [{"nodes": [0]}],
            "scene": 0,
            "animations": [{"samplers": [{"input": 2, "output": 3}],
                            "channels": [{"sampler": 0,
                                          "target": {"node": 1, "path": "translation"}}]}],
        }
        (path / "scene.gltf").write_text(json.dumps(scene), encoding="utf-8")
        run("model", """
Model3D source, copy, imported, importedCopy;
Model3D @ absent;
[0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0] @=> float xyz[];
[0,1,2] @=> int tris[];
[1.0,0.0,0.5,0.5,0.0,1.0] @=> float weights[];
[0.0,2.0] @=> float times[];
[0.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0,
 2.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0] @=> float poses[];
float out[9];
check(copy.createBox(1.0,1.0,1.0));
check(!copy.copyFrom(absent));
check(!copy.copyFrom(source) && copy.loaded());
check(source.createMesh(xyz,tris));
check(source.setSkin(0,2,weights));
check(source.setBoneParent(0,1,0));
check(source.addAnimation(0,"move",times,poses)==0);
check(source.sampleAnimation(0,1.0,0));
check(source.x(3.0)==3.0);
check(source.copyFrom(source));
check(copy.copyFrom(source));
check(copy.x()==3.0 && copy.nodes()==source.nodes());
check(copy.materials()==source.materials() && copy.animations()==1);
check(copy.exportPosedVertices(0,out) && Math.fabs(out[0]-1.0)<0.00001);
check(copy.setVertex(1,4.0,0.0,0.0));
check(source.vertexAt(0,1,0)==1.0 && copy.vertexAt(0,1,0)==4.0);
copy.clear();
check(!copy.loaded() && source.loaded());
check(imported.load(me.dir() + "scene.gltf"));
check(imported.playAnimation(0,0));
check(imported.advanceAnimation(1.0));
check(imported.nodes()==5 && imported.nodeParent(1)==0);
check(importedCopy.copyFrom(imported));
check(importedCopy.playbackClip()==0 && importedCopy.playbackTime()==1.0);
imported.clear();
float matrix[16];
check(importedCopy.exportNodeLocalMatrix(1,matrix) && Math.fabs(matrix[3]-1.0)<0.00001);
check(importedCopy.advanceAnimation(0.5));
check(importedCopy.exportNodeLocalMatrix(1,matrix) && Math.fabs(matrix[3]-1.5)<0.00001);
check(!importedCopy.setVertex(1,4.0,0.0,0.0));
check(imported.cameras()==-1 && imported.lights()==-1);
check(source.cameras()==0 && source.lights()==0);
check(importedCopy.cameras()==1 && importedCopy.lights()==1);
float camera[14], light[15];
check(importedCopy.exportCamera(0,camera)==2 && importedCopy.nodeParent(2)==1);
check(Math.fabs(camera[10]-1.5)<0.00001 &&
      Math.fabs(camera[11]-0.1)<0.00001 && camera[12]==30.0);
check(importedCopy.exportLight(0,light)==3 && importedCopy.nodeParent(3)==1);
check(light[0]==3 && light[7]==1.0 && light[8]==0.5 && light[9]==2.0);
check(Math.fabs(light[13]-0.15)<0.00001 && Math.fabs(light[14]-0.5)<0.00001);
check(importedCopy.exportCamera(-1,camera)==-1 && camera[12]==30.0);
check(importedCopy.exportLight(1,light)==-1 && light[7]==1.0);
check(importedCopy.exportCamera(0,light)==-1 && light[7]==1.0);
Model3D isolated, meshSource;
check(!isolated.copyMeshFrom(absent,0));
check(!isolated.copyMeshFrom(source,0) && !isolated.loaded());
check(isolated.copyMeshFrom(importedCopy,0));
check(isolated.meshes()==1 && isolated.nodes()==1 && isolated.nodeMeshAt(0,0)==0);
check(isolated.cameras()==0 && isolated.lights()==0 && isolated.animations()==0);
check(isolated.hasNormals(0) && isolated.materials()==1);
check(isolated.embeddedBaseColorFormat(0,0)=="png");
check(isolated.setVertex(1,4.0,0.0,0.0));
check(importedCopy.vertexAt(0,1,0)==1.0 && isolated.vertexAt(0,1,0)==4.0);
[0.0,0.0,1.0,0.0,0.0,1.0] @=> float uv[];
float uvOut[6];
check(isolated.setUV(0,uv) && isolated.exportUV(0,uvOut) && uvOut[2]==1.0);
check(!importedCopy.exportUV(0,uvOut));
check(!isolated.copyMeshFrom(importedCopy,1) && isolated.vertexAt(0,1,0)==4.0);
check(isolated.copyMeshFrom(isolated,0));
check(isolated.exportUV(0,uvOut) && uvOut[2]==1.0);
importedCopy.clear();
check(isolated.loaded() && isolated.vertexAt(0,1,0)==4.0);
check(isolated.exportEmbeddedBaseColor(0,0,me.dir()+"copied.png"));
check(meshSource.createMesh(xyz,tris) && meshSource.addMesh(xyz,tris)==1);
check(meshSource.addMaterial("selected",0.25,0.5,0.75,1.0)==1 &&
      meshSource.assignMaterial(1,1));
check(meshSource.setVertex(1,1,7.0,0.0,0.0));
check(isolated.copyMeshFrom(meshSource,1));
float properties[6];
check(isolated.exportMaterial(0,properties) && properties[0]==0.25 && properties[2]==0.75);
check(isolated.meshes()==1 && isolated.materialAt(0)==0 && isolated.vertexAt(0,1,0)==7.0);
check(!meshSource.removeMesh(-1) && !meshSource.removeMesh(2) &&
      meshSource.removeMesh(0) && meshSource.meshes()==1 &&
      meshSource.nodeMeshes(0)==1 && meshSource.nodeMeshAt(0,0)==0 &&
      meshSource.materialAt(0)==1 && meshSource.vertexAt(0,1,0)==7.0);
check(meshSource.removeMesh(0) && meshSource.meshes()==0 &&
      meshSource.nodeMeshes(0)==0 && meshSource.addMesh(xyz,tris)==0 &&
      meshSource.nodeMeshAt(0,0)==0 && !source.removeMesh(0));
float pivotMatrix[12], shiftMatrix[12], combined[12], vertices[9], shortMatrix[11];
check(ModelIO.composeTransform(@(3.0,4.0,5.0),@(0.0,0.0,1.0,1.0),
      @(2.0,3.0,1.0),@(1.0,0.0,0.0),pivotMatrix));
check(ModelIO.composeTransform(@(1.0,-2.0,1.0),@(0.0,0.0,0.0,1.0),
      @(1.0,1.0,1.0),@(0.0,0.0,0.0),shiftMatrix));
check(!ModelIO.composeTransform(@(0.0,0.0,0.0),@(0.0,0.0,0.0,0.0),
       @(1.0,1.0,1.0),@(0.0,0.0,0.0),pivotMatrix) &&
      Math.fabs(pivotMatrix[3]-4.0)<0.00001);
check(!ModelIO.composeTransform(@(0.0,0.0,0.0),@(0.0,0.0,0.0,1.0),
       @(1.0,1.0,1.0),@(0.0,0.0,0.0),shortMatrix));
check(imported.load(me.dir()+"scene.gltf"));
check(imported.exportTransformedVertices(0,pivotMatrix,vertices));
check(Math.fabs(vertices[0]-4.0)<0.00001 && Math.fabs(vertices[1]-2.0)<0.00001 &&
      vertices[2]==5.0);
check(Math.fabs(vertices[3]-4.0)<0.00001 && Math.fabs(vertices[4]-4.0)<0.00001 &&
      Math.fabs(vertices[6]-1.0)<0.00001);
check(imported.vertexAt(0,1,0)==1.0 && imported.hasNormals(0));
check(ModelIO.multiplyTransforms(shiftMatrix,pivotMatrix,combined));
check(imported.exportTransformedVertices(0,combined,vertices) &&
      Math.fabs(vertices[0]-5.0)<0.00001 && Math.fabs(vertices[1])<0.00001 &&
      vertices[2]==6.0);
check(ModelIO.multiplyTransforms(shiftMatrix,pivotMatrix,pivotMatrix) &&
      pivotMatrix[3]==combined[3] && pivotMatrix[7]==combined[7]);
check(!ModelIO.multiplyTransforms(shortMatrix,pivotMatrix,combined) &&
      combined[11]==6.0);
check(!imported.exportTransformedVertices(0,shortMatrix,vertices) && vertices[2]==6.0);
check(isolated.createMesh(xyz,tris) && isolated.computeNormals(0) &&
      isolated.transformMesh(0,combined) &&
      Math.fabs(isolated.vertexAt(0,0,0)-5.0)<0.00001 && !isolated.hasNormals(0));
float relative[10];
check(ModelIO.relativeTransform(combined,shiftMatrix,relative));
check(Math.fabs(relative[0]-4.0)<0.00001 && Math.fabs(relative[1]-2.0)<0.00001 &&
      relative[2]==5.0 && Math.fabs(relative[7]-2.0)<0.00001);
[0.0,0.0,0.0,0.0, 0.0,1.0,0.0,0.0, 0.0,0.0,1.0,0.0] @=> float singular[];
check(!ModelIO.relativeTransform(combined,singular,relative) && relative[2]==5.0);
check(!ModelIO.relativeTransform(shortMatrix,shiftMatrix,relative) && relative[2]==5.0);
check(source.boneNodeIndex(0,-1)==-1 && source.boneNodeIndex(0,2)==-1);
check(source.boneNodeIndex(1,0)==-1 && imported.boneNodeIndex(0,0)==-1);
source.boneNodeIndex(0,0) => int rootBone;
source.boneNodeIndex(0,1) => int childBone;
check(rootBone>0 && childBone>rootBone && source.nodeParent(childBone)==rootBone);
check(source.resetPose(0) && source.save(me.dir()+"skin/model.gltf"));
Model3D skinnedImport;
check(skinnedImport.load(me.dir()+"skin/model.gltf") && skinnedImport.bones(0)==2);
check(skinnedImport.boneNodeIndex(0,0)>0 && skinnedImport.boneNodeIndex(0,1)>0 &&
      skinnedImport.boneNodeIndex(0,0)!=skinnedImport.boneNodeIndex(0,1));
""", 87, path)
        assert (path / "copied.png").read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        run_chugl_probes(path, {
            "chugl_scene_components_test.ck": 72,
            "chugl_scene_collection_test.ck": 45,
        })


def model_primitives():
    with tempfile.TemporaryDirectory() as directory:
        path = pathlib.Path(directory)
        run("model", """
Model3D model;
check(!model.createIcosphere(0.0,0) && !model.loaded());
check(model.createIcosphere(1.0,0));
check(model.meshes()==1 && model.meshVertices(0)==12 && model.faces(0)==20);
check(model.hasNormals(0));
check(model.createIcosphere(2.0,1));
check(model.meshVertices(0)==42 && model.faces(0)==80);
check(model.createIcosphere(2.0,2));
check(model.meshVertices(0)==162 && model.faces(0)==320);
float xyz[486], normals[486];
int faces[960];
check(model.exportVertices(0,xyz) && model.exportNormals(0,normals) &&
      model.exportTriangles(0,faces));
1 => int radial;
for(0 => int i; i<xyz.size(); 3 +=> i) {
    @(xyz[i],xyz[i+1],xyz[i+2]) => vec3 point;
    @(normals[i],normals[i+1],normals[i+2]) => vec3 normal;
    if(Math.fabs(normal.magnitude()-1.0)>0.00001 ||
       (point-normal*2.0).magnitude()>0.00001) 0 => radial;
}
check(radial);
1 => int outward;
int edges[0];
for(0 => int i; i<faces.size(); 3 +=> i) {
    3*faces[i] => int a;
    3*faces[i+1] => int b;
    3*faces[i+2] => int c;
    @(xyz[b]-xyz[a],xyz[b+1]-xyz[a+1],xyz[b+2]-xyz[a+2]) => vec3 ab;
    @(xyz[c]-xyz[a],xyz[c+1]-xyz[a+1],xyz[c+2]-xyz[a+2]) => vec3 ac;
    @(ab.y*ac.z-ab.z*ac.y,ab.z*ac.x-ab.x*ac.z,ab.x*ac.y-ab.y*ac.x) => vec3 cross;
    if(cross.x*xyz[a]+cross.y*xyz[a+1]+cross.z*xyz[a+2]<=0.0) 0 => outward;
    for(0 => int j; j<3; j++) {
        faces[i+j] => int lo;
        faces[i+(j+1)%3] => int hi;
        if(lo>hi) { lo => int temp; hi => lo; temp => hi; }
        edges[Std.itoa(lo)+":"+Std.itoa(hi)]++;
    }
}
check(outward);
1 => int closed;
for(0 => int i; i<faces.size(); 3 +=> i) {
    for(0 => int j; j<3; j++) {
        faces[i+j] => int lo;
        faces[i+(j+1)%3] => int hi;
        if(lo>hi) { lo => int temp; hi => lo; temp => hi; }
        if(edges[Std.itoa(lo)+":"+Std.itoa(hi)]!=2) 0 => closed;
    }
}
check(closed);
check(!model.createIcosphere(2.0,-1) && !model.createIcosphere(2.0,8) &&
      !model.createIcosphere(-1.0,0) && model.meshVertices(0)==162 && model.hasNormals(0));
check(model.createIcosphere(1.0,7) && model.meshVertices(0)==163842 &&
      model.faces(0)==327680);
check(model.createIcosphere(0.0001,0) && model.setVertex(0,1.0,0.0,0.0) &&
      !model.hasNormals(0));
""", 15, path)
        run_chugl_probes(path, {"chugl_model_primitives_test.ck": 8})


def model_topology():
    with tempfile.TemporaryDirectory() as directory:
        path = pathlib.Path(directory)
        (path / "quad.obj").write_text(
            "v 0 0 0\nv 1 0 0\nv 1 1 0\nv 0 1 0\nf 1 2 3 4\n", encoding="ascii")
        run("model", """
Model3D model, imported;
[0.0,0.0,0.0, 1.0,0.0,0.0, 1.0,1.0,0.0, 0.0,1.0,0.0,
 2.0,0.0,0.0, 3.0,0.5,0.0, 2.0,1.0,0.0] @=> float xyz[];
[4,5] @=> int sizes[];
[0,1,2,3, 1,4,5,6,2] @=> int corners[];
check(model.edges(0)==-1);
check(!model.createPolygonMesh(xyz,[4],corners) && !model.loaded());
check(model.createPolygonMesh(xyz,sizes,corners));
check(model.meshVertices(0)==7 && model.faces(0)==2);
check(model.faceSize(0,0)==4 && model.faceSize(0,1)==5);
check(model.faceIndex(0,0,3)==3 && model.faceIndex(0,1,4)==2);
check(model.edges(0)==8);
int edges[16], wrong[3], oldTriangles[6];
check(model.exportEdges(0,edges));
check(edges[0]==0 && edges[1]==1 && edges[2]==1 && edges[3]==2 &&
      edges[4]==2 && edges[5]==3 && edges[6]==0 && edges[7]==3);
check(edges[8]==1 && edges[9]==4 && edges[10]==4 && edges[11]==5 &&
      edges[12]==5 && edges[13]==6 && edges[14]==2 && edges[15]==6);
9 => wrong[0];
check(!model.exportEdges(0,wrong) && wrong[0]==9);
9 => oldTriangles[0];
check(!model.exportTriangles(0,oldTriangles) && oldTriangles[0]==9);
check(!model.createPolygonMesh(xyz,[4],[0,1,2,1]) && model.faces(0)==2);
check(!model.createPolygonMesh(xyz,[4],[0,1,2,7]) && model.edges(0)==8);
check(!model.setFaceIndices(0,0,[0,1,1]) && model.faceSize(0,0)==4);
check(!model.setFaceIndices(0,2,[0,1,2]) && model.edges(0)==8);
float uv[14], uvOut[14];
0.75 => uv[2];
check(model.setUV(0,uv));
check(model.setFaceIndices(0,0,[0,1,2]));
check(model.faceSize(0,0)==3 && model.faceSize(0,1)==5 && model.edges(0)==7);
check(model.exportUV(0,uvOut) && uvOut[2]==0.75);
check(model.setFaceIndices(0,1,[1,4,2]) && model.exportTriangles(0,oldTriangles));
check(oldTriangles[0]==0 && oldTriangles[5]==2);
check(imported.load(me.dir()+"quad.obj") && imported.faceSize(0,0)==4);
int importedEdges[8];
check(imported.edges(0)==4 && imported.exportEdges(0,importedEdges));
check(!imported.setFaceIndices(0,0,[0,1,2]) && imported.faceSize(0,0)==4);
check(imported.triangulatedFaces(0)==2 && imported.triangulatedFaces(1)==-1);
check(imported.exportTriangulatedIndices(0,oldTriangles) && imported.faceSize(0,0)==4);
Model3D concave;
[0.0,0.0,0.0, 2.0,0.0,0.0, 2.0,2.0,0.0,
 1.0,1.0,0.0, 0.0,2.0,0.0] @=> float concaveXYZ[];
check(concave.createPolygonMesh(concaveXYZ,[5],[0,1,2,3,4]));
check(concave.triangulatedFaces(0)==3);
int tessellation[9];
check(concave.exportTriangulatedIndices(0,tessellation));
0.0 => float doubledArea;
1 => int positiveWinding;
for(0 => int i; i<tessellation.size(); 3 +=> i) {
    3*tessellation[i] => int a;
    3*tessellation[i+1] => int b;
    3*tessellation[i+2] => int c;
    (concaveXYZ[b]-concaveXYZ[a])*(concaveXYZ[c+1]-concaveXYZ[a+1]) -
      (concaveXYZ[b+1]-concaveXYZ[a+1])*(concaveXYZ[c]-concaveXYZ[a]) => float cross;
    cross +=> doubledArea;
    if(cross<=0.0) 0 => positiveWinding;
}
check(positiveWinding && doubledArea==6.0);
float normals[15];
check(concave.exportComputedNormals(0,normals) && normals[2]==1.0 &&
      !concave.hasNormals(0) && concave.faceSize(0,0)==5);
check(concave.computeNormals(0) && concave.hasNormals(0));
check(concave.setFaceIndices(0,0,[4,3,2,1,0]) &&
      concave.exportComputedNormals(0,normals) && normals[2]==-1.0);
check(concave.setVertex(3,1.0,1.0,0.5));
99 => tessellation[0];
check(!concave.exportTriangulatedIndices(0,tessellation) && tessellation[0]==99);
check(!concave.exportComputedNormals(0,normals) && normals[2]==-1.0);
check(concave.createPolygonMesh(concaveXYZ,[5],[0,2,1,4,3]));
check(!concave.exportTriangulatedIndices(0,tessellation) && tessellation[0]==99);
Model3D filled;
check(filled.createPolygonMesh(concaveXYZ,[3,3],[0,1,3,3,2,4]) && filled.computeNormals(0));
check(!filled.fillFace(0,[0,1,1]) && !filled.fillFace(0,[0,1,5]) &&
      !filled.fillFace(0,[0,2,1,4,3]) && filled.faces(0)==2 && filled.hasNormals(0));
check(filled.fillFace(0,[0,1,2,3,4]) && filled.faces(0)==3 &&
      filled.faceSize(0,2)==5 && filled.faceIndex(0,0,2)==3 &&
      filled.faceIndex(0,2,3)==3 && !filled.hasNormals(0));
int filledTriangles[15];
check(filled.meshVertices(0)==5 && filled.exportTriangulatedIndices(0,filledTriangles) &&
      filled.triangulatedFaces(0)==5);
check(filled.fillFace(0,[3,2,1]) && filled.faceSize(0,3)==3);
Model3D duplicated;
check(duplicated.createPolygonMesh(concaveXYZ,[5],[0,1,2,3,4]) &&
      duplicated.computeNormals(0));
check(duplicated.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.5,0.5,0.0,1.0]) &&
      duplicated.setSkin(0,2,[1.0,0.0,0.0,1.0,0.5,0.5,1.0,0.0,0.0,1.0]));
check(!duplicated.duplicateFaces(0,[0,0]) && !duplicated.duplicateFaces(0,[1]) &&
      !imported.duplicateFaces(0,[0]) && duplicated.faces(0)==1 &&
      duplicated.meshVertices(0)==5 && duplicated.hasNormals(0));
check(duplicated.duplicateFaces(0,[0]) && duplicated.faces(0)==2 &&
      duplicated.meshVertices(0)==10 && duplicated.faceSize(0,1)==5 &&
      duplicated.faceIndex(0,0,3)==3 && duplicated.faceIndex(0,1,3)==8 &&
      duplicated.hasNormals(0));
float duplicateUV[20], duplicateWeights[20];
check(duplicated.exportUV(0,duplicateUV) && duplicateUV[16]==0.5 &&
      duplicated.exportWeights(0,duplicateWeights) && duplicateWeights[12]==0.0 &&
      duplicateWeights[13]==1.0);
check(duplicated.setVertex(0,5,-1.0,0.0,0.0) &&
      duplicated.vertexAt(0,0,0)==0.0 && duplicated.vertexAt(0,5,0)==-1.0);
Model3D connected;
check(connected.createPolygonMesh(concaveXYZ,[3,3],[0,1,3,1,2,3]) &&
      connected.duplicateFaces(0,[0,1]) && connected.faces(0)==4 &&
      connected.meshVertices(0)==9 && connected.faceIndex(0,2,1)==connected.faceIndex(0,3,0) &&
      connected.faceIndex(0,2,2)==connected.faceIndex(0,3,2));
Model3D split;
float splitXYZ[15];
for (0 => int i; i < 15; i++) concaveXYZ[i] => splitXYZ[i];
0.75 => splitXYZ[9];
check(split.createPolygonMesh(splitXYZ,[5],[0,1,2,3,4]) && split.computeNormals(0) &&
      split.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.375,0.5,0.0,1.0]));
check(!split.connectFaceVertices(0,0,0,1) && !split.connectFaceVertices(0,0,2,4) &&
      !split.connectFaceVertices(0,0,0,5) && !imported.connectFaceVertices(0,0,0,2) &&
      split.faces(0)==1 && split.faceSize(0,0)==5 && split.hasNormals(0));
check(split.connectFaceVertices(0,0,1,3) && split.faces(0)==2 &&
      split.faceSize(0,0)==3 && split.faceSize(0,1)==4 &&
      split.faceIndex(0,0,0)==1 && split.faceIndex(0,0,2)==3 &&
      split.faceIndex(0,1,0)==3 && split.faceIndex(0,1,3)==1);
int splitTriangles[9];
float splitUV[10];
check(split.meshVertices(0)==5 && split.hasNormals(0) && split.exportUV(0,splitUV) &&
      splitUV[6]==0.375 && split.exportTriangulatedIndices(0,splitTriangles));
check(split.connectFaceVertices(0,1,0,3) && split.faces(0)==3 &&
      split.faceSize(0,1)==3 && split.faceSize(0,2)==3 &&
      split.exportTriangles(0,splitTriangles));
Model3D extruded, inset;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0] @=> float square[];
check(extruded.createPolygonMesh(splitXYZ,[5],[0,1,2,3,4]) &&
      extruded.computeNormals(0));
check(!extruded.extrudeFace(0,0,@(1.0,0.0,0.0)) && extruded.faces(0)==1 &&
      extruded.meshVertices(0)==5 && extruded.hasNormals(0));
check(!extruded.insetFace(0,0,0.25) && extruded.faceSize(0,0)==5);
check(extruded.extrudeFace(0,0,@(0.25,0.0,1.0)) && extruded.faces(0)==6 &&
      extruded.meshVertices(0)==10 && extruded.vertexAt(0,5,0)==0.25 &&
      extruded.vertexAt(0,5,2)==1.0 && !extruded.hasNormals(0));
int extrudedIndices[39];
check(extruded.faceSize(0,0)==5 && extruded.faceIndex(0,0,0)==5 &&
      extruded.faceSize(0,1)==4 && extruded.faceIndex(0,1,0)==0 &&
      extruded.faceIndex(0,1,2)==6 && extruded.exportTriangulatedIndices(0,extrudedIndices));
check(inset.createPolygonMesh(square,[4],[0,1,2,3]) &&
      inset.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]));
check(!inset.insetFace(0,0,1.0) && !inset.insetFace(0,0,1.5) &&
      inset.meshVertices(0)==4 && inset.faces(0)==1);
check(inset.insetFace(0,0,0.25) && inset.faces(0)==5 && inset.meshVertices(0)==8 &&
      inset.vertexAt(0,4,0)==0.25 && inset.vertexAt(0,4,1)==0.25 &&
      inset.vertexAt(0,6,0)==1.75 && inset.vertexAt(0,6,1)==1.75);
int insetIndices[30];
float insetUV[16];
check(inset.exportTriangulatedIndices(0,insetIndices) &&
      inset.exportUV(0,insetUV) && insetUV[10]==1.0 && insetUV[11]==0.0);
Model3D bridged;
check(bridged.createPolygonMesh(
      [0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0,
       0.0,0.0,1.0,2.0,0.0,1.0,2.0,2.0,1.0,0.0,2.0,1.0],
      [4,4],[3,2,1,0,4,5,6,7]) && bridged.computeNormals(0));
check(!bridged.bridgeLoops(0,[0,1,2,3],[4,5,6]) &&
      !bridged.bridgeLoops(0,[0,1,2,3],[4,5,6,3]) &&
      !bridged.bridgeLoops(0,[0,1,2,3],[4,7,6,5]) &&
      !bridged.bridgeLoops(0,[0,1,2,3],[5,6,7,4]) &&
      bridged.faces(0)==2 && bridged.hasNormals(0));
check(bridged.bridgeLoops(0,[0,1,2,3],[4,5,6,7]) &&
      bridged.faces(0)==6 && bridged.meshVertices(0)==8 && bridged.edges(0)==12 &&
      bridged.faceSize(0,2)==4 && bridged.faceIndex(0,2,0)==0 &&
      bridged.faceIndex(0,2,1)==1 && bridged.faceIndex(0,2,2)==5 &&
      bridged.faceIndex(0,2,3)==4 && !bridged.hasNormals(0));
int bridgeIndices[36];
check(!bridged.bridgeLoops(0,[0,1,2,3],[4,5,6,7]) &&
      bridged.exportTriangulatedIndices(0,bridgeIndices) && bridged.computeNormals(0));
Model3D triangulated, subdivided;
check(triangulated.createPolygonMesh(splitXYZ,[5],[0,1,2,3,4]) &&
      triangulated.computeNormals(0) && triangulated.triangulateMesh(0));
int permanentTriangles[9];
check(triangulated.meshVertices(0)==5 && triangulated.faces(0)==3 &&
      triangulated.hasNormals(0) && triangulated.exportTriangles(0,permanentTriangles));
check(!imported.triangulateMesh(0) && !imported.subdivideMesh(0));
check(!concave.triangulateMesh(0) && !concave.subdivideMesh(0) &&
      concave.faces(0)==1 && concave.faceSize(0,0)==5);
check(subdivided.createPolygonMesh(square,[3,3],[0,1,2,0,2,3]) &&
      subdivided.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]) &&
      subdivided.computeNormals(0));
check(subdivided.subdivideMesh(0) && subdivided.meshVertices(0)==9 &&
      subdivided.faces(0)==8 && !subdivided.hasNormals(0) &&
      subdivided.vertexAt(0,6,0)==1.0 && subdivided.vertexAt(0,6,1)==1.0 &&
      subdivided.faceIndex(0,0,2)==6 && subdivided.faceIndex(0,4,1)==6);
int subdivisionIndices[24];
float subdivisionUV[18];
check(subdivided.exportTriangles(0,subdivisionIndices) &&
      subdivided.exportUV(0,subdivisionUV) && subdivisionUV[12]==0.5 &&
      subdivisionUV[13]==0.5 && subdivided.computeNormals(0));
check(!duplicated.subdivideMesh(0) && duplicated.meshVertices(0)==10);
Model3D quads, smoothQuads;
check(quads.createPolygonMesh(square,[3,3],[0,1,2,0,2,3]) &&
      quads.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]));
check(quads.quadrangulateMesh(0) && quads.faces(0)==6 && quads.meshVertices(0)==11 &&
      quads.faceSize(0,0)==4 && quads.faceSize(0,5)==4 &&
      quads.faceIndex(0,0,3)==quads.faceIndex(0,3,1) &&
      quads.vertexAt(0,0,0)==0.0 && quads.vertexAt(0,6,1)==1.0);
int quadTriangles[36];
float quadUV[22];
check(quads.exportTriangulatedIndices(0,quadTriangles) && quads.exportUV(0,quadUV) &&
      quadUV[12]==0.5 && quadUV[13]==0.5);
check(!concave.quadrangulateMesh(0) && concave.faces(0)==1 &&
      !duplicated.subdivideCatmullClark(0) && !imported.quadrangulateMesh(0));
check(smoothQuads.createPolygonMesh(square,[4],[0,1,2,3]) && smoothQuads.computeNormals(0));
check(smoothQuads.subdivideCatmullClark(0) && smoothQuads.faces(0)==4 &&
      smoothQuads.meshVertices(0)==9 && smoothQuads.vertexAt(0,0,0)==0.25 &&
      smoothQuads.vertexAt(0,0,1)==0.25 && smoothQuads.vertexAt(0,8,0)==1.0 &&
      !smoothQuads.hasNormals(0));
check(smoothQuads.subdivideCatmullClark(0) &&
      smoothQuads.faces(0)==16 && smoothQuads.meshVertices(0)==25);
Model3D nonmanifold;
check(nonmanifold.createPolygonMesh(splitXYZ,[3,3,3],[0,1,2,1,0,3,0,1,4]) &&
      !nonmanifold.subdivideCatmullClark(0) && !nonmanifold.quadrangulateMesh(0) &&
      nonmanifold.faces(0)==3 && nonmanifold.meshVertices(0)==5);
Model3D warped;
check(warped.createPolygonMesh(square,[4],[0,1,2,3]) && warped.setVertex(0,2,2.0,2.0,0.5));
int warpedIndices[6];
float warpedNormals[12];
check(!warped.exportTriangulatedIndices(0,warpedIndices) &&
      !warped.exportComputedNormals(0,warpedNormals) &&
      !warped.exportTriangulatedIndices(0,warpedIndices,0));
check(warped.exportTriangulatedIndices(0,warpedIndices,1) &&
      warped.exportComputedNormals(0,warpedNormals,1) &&
      warpedNormals[2]>0.0 && warpedNormals[11]>0.0 &&
      warped.faceSize(0,0)==4 && !warped.hasNormals(0));
check(!concave.exportTriangulatedIndices(0,tessellation,1));
Model3D welded, merged, seam;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,
 0.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0] @=> float looseSquare[];
check(welded.createPolygonMesh(looseSquare,[3,3],[0,1,2,3,4,5]) && welded.computeNormals(0));
check(welded.weldDuplicateVertices(0)==2 && welded.meshVertices(0)==4 &&
      welded.faces(0)==2 && welded.edges(0)==5 && welded.hasNormals(0) &&
      welded.faceIndex(0,1,0)==0 && welded.faceIndex(0,1,1)==2);
check(welded.weldDuplicateVertices(0)==0 && welded.faces(0)==2);
check(seam.createPolygonMesh(looseSquare,[3,3],[0,1,2,3,4,5]) &&
      seam.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.5,0.0,1.0,1.0,0.0,1.0]));
check(seam.weldDuplicateVertices(0)==1 && seam.meshVertices(0)==5 &&
      seam.faceIndex(0,1,0)==3 && seam.faceIndex(0,1,1)==2);
check(merged.createPolygonMesh(square,[3,3],[0,1,2,0,2,3]) && merged.computeNormals(0));
check(merged.mergeVertices(0,0,[1,1])==-1 && merged.faces(0)==2 && merged.hasNormals(0));
check(merged.mergeVertices(0,0,[1])==1 && merged.meshVertices(0)==3 &&
      merged.faces(0)==1 && merged.faceIndex(0,0,2)==2 && !merged.hasNormals(0));
check(merged.mergeVertices(0,0,[1])==-1 && merged.meshVertices(0)==3 &&
      merged.faces(0)==1 && imported.weldDuplicateVertices(0)==-1);
Model3D dissolved, folded;
check(dissolved.createPolygonMesh(square,[3,3],[0,1,2,0,2,3]) &&
      dissolved.computeNormals(0) && dissolved.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]));
check(!dissolved.dissolveEdge(0,0,1) && !dissolved.dissolveEdge(0,1,3) &&
      !nonmanifold.dissolveEdge(0,0,1) && dissolved.faces(0)==2 && dissolved.edges(0)==5);
check(dissolved.dissolveEdge(0,0,2) && dissolved.faces(0)==1 &&
      dissolved.meshVertices(0)==4 && dissolved.edges(0)==4 && dissolved.faceSize(0,0)==4 &&
      dissolved.faceIndex(0,0,0)==2 && dissolved.faceIndex(0,0,3)==1);
int dissolvedTriangles[6];
float dissolvedUV[8];
check(dissolved.hasNormals(0) && dissolved.exportUV(0,dissolvedUV) &&
      dissolvedUV[4]==1.0 && dissolved.exportTriangulatedIndices(0,dissolvedTriangles));
check(folded.createPolygonMesh(square,[3,3],[0,1,2,0,2,3]) &&
      folded.setVertex(0,2,2.0,2.0,1.0) && !folded.dissolveEdge(0,0,2) &&
      folded.faces(0)==2 && folded.faceSize(0,0)==3);
Model3D planar;
check(planar.createPolygonMesh(
      [0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0,
       3.0,0.0,0.0,5.0,0.0,0.0,5.0,2.0,0.0,3.0,2.0,0.0],
      [3,3,3,3],[0,1,2,0,2,3,4,5,6,4,6,7]) && planar.computeNormals(0));
check(planar.simplifyPlanar(0)==2 && planar.faces(0)==2 &&
      planar.meshVertices(0)==8 && planar.edges(0)==8 &&
      planar.faceSize(0,0)==4 && planar.faceSize(0,1)==4 && planar.hasNormals(0));
int planarTriangles[12];
check(planar.exportTriangulatedIndices(0,planarTriangles) &&
      planar.simplifyPlanar(0)==0 && planar.faces(0)==2);
check(folded.simplifyPlanar(0)==0 && folded.faces(0)==2 &&
      imported.simplifyPlanar(0)==-1);
Model3D guide, collapsedGuide;
check(guide.createPolygonMesh([0.5,0.5,0.5,2.25,0.5,0.5,2.25,1.5,0.5,0.5,1.5,0.5],
      [4],[0,1,2,3]) && guide.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]) &&
      guide.computeNormals(0));
check(!guide.projectTopology(0,dissolved,0,0.5) && !guide.projectTopology(0,guide,0,1.0) &&
      guide.vertexAt(0,0,2)==0.5 && guide.hasNormals(0));
check(guide.projectTopology(0,dissolved,0,0.6) && guide.vertexAt(0,0,0)==0.5 &&
      guide.vertexAt(0,0,2)==0.0 && guide.vertexAt(0,1,0)==2.0 &&
      guide.faceSize(0,0)==4 && guide.faceIndex(0,0,3)==3 && !guide.hasNormals(0));
float projectedUV[8];
check(guide.exportUV(0,projectedUV) && projectedUV[5]==1.0 &&
      guide.exportTriangulatedIndices(0,dissolvedTriangles) && dissolved.hasNormals(0));
check(collapsedGuide.createPolygonMesh([3.0,0.5,1.0,4.0,0.5,1.0,4.0,1.5,1.0,3.0,1.5,1.0],
      [4],[0,1,2,3]) && !collapsedGuide.projectTopology(0,dissolved,0,3.0) &&
      collapsedGuide.vertexAt(0,0,0)==3.0 && collapsedGuide.faceSize(0,0)==4);
Model3D bisected;
check(bisected.createPolygonMesh(square,[3,3],[0,1,2,0,2,3]) &&
      bisected.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]) && bisected.computeNormals(0));
@(1.0,0.0,0.0) => vec3 planeOrigin;
@(2.0,0.0,0.0) => vec3 planeNormal;
float countOnly[0], cutSegments[12], shortSegments[6];
99.0 => shortSegments[0];
check(bisected.sectionPlane(0,planeOrigin,planeNormal,countOnly)==2 &&
      bisected.sectionPlane(0,planeOrigin,planeNormal,shortSegments)==-1 &&
      shortSegments[0]==99.0 && bisected.faces(0)==2);
check(bisected.sectionPlane(0,planeOrigin,planeNormal,cutSegments)==2 &&
      cutSegments[0]==1.0 && cutSegments[3]==1.0 &&
      cutSegments[6]==1.0 && cutSegments[9]==1.0);
check(bisected.bisectPlane(0,planeOrigin,@(0.0,0.0,0.0))==-1 &&
      bisected.bisectPlane(0,@(3.0,0.0,0.0),planeNormal)==0 &&
      bisected.meshVertices(0)==4 && bisected.hasNormals(0));
check(bisected.bisectPlane(0,planeOrigin,planeNormal)==2 &&
      bisected.faces(0)==4 && bisected.meshVertices(0)==7 &&
      bisected.edges(0)==10 && !bisected.hasNormals(0));
float bisectUV[14];
int cutIndices[18];
check(bisected.exportUV(0,bisectUV) && bisectUV[8]==0.5 &&
      bisectUV[10]==0.5 && bisectUV[12]==0.5 && bisected.exportTriangulatedIndices(0,cutIndices));
check(bisected.bisectPlane(0,planeOrigin,planeNormal)==0 &&
      bisected.sectionPlane(0,planeOrigin,planeNormal,countOnly)==2 && bisected.faces(0)==4);
Model3D geometryCut, largeCutter, smallCutter;
check(geometryCut.createPolygonMesh(square,[3,3],[0,1,2,0,2,3]) &&
      largeCutter.createPolygonMesh([1.0,-1.0,-1.0,1.0,3.0,-1.0,1.0,3.0,1.0,1.0,-1.0,1.0],
        [4],[0,1,2,3]) &&
      smallCutter.createPolygonMesh([1.0,0.5,-1.0,1.0,1.5,-1.0,1.0,1.5,1.0,1.0,0.5,1.0],
        [4],[0,1,2,3]));
check(geometryCut.intersectCutter(0,smallCutter,0,0,countOnly)==2 &&
      geometryCut.intersectCutter(0,smallCutter,0,0,cutSegments)==2 &&
      geometryCut.faces(0)==2);
check(Math.min(cutSegments[1],cutSegments[4])==0.5 &&
      Math.max(cutSegments[7],cutSegments[10])==1.5 &&
      cutSegments[0]==1.0 && cutSegments[9]==1.0);
check(geometryCut.cutWithGeometry(0,smallCutter,0,0)==-1 &&
      geometryCut.cutWithGeometry(0,largeCutter,0,1)==-1 &&
      geometryCut.cutWithGeometry(0,geometryCut,0,0)==-1 &&
      geometryCut.faces(0)==2 && geometryCut.meshVertices(0)==4);
check(geometryCut.cutWithGeometry(0,largeCutter,0,0)==2 &&
      geometryCut.meshVertices(0)==7 && geometryCut.faces(0)==4 &&
      geometryCut.intersectCutter(0,largeCutter,0,0,countOnly)==2 &&
      largeCutter.faces(0)==1 && largeCutter.meshVertices(0)==4);
Model3D beveled, softerBevel;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0,
 0.0,0.0,2.0,2.0,0.0,2.0,2.0,2.0,2.0,0.0,2.0,2.0] @=> float bevelXYZ[];
[4,4,4,4,4,4] @=> int bevelSizes[];
[3,2,1,0,4,5,6,7,0,1,5,4,1,2,6,5,2,3,7,6,3,0,4,7] @=> int bevelCorners[];
check(beveled.createPolygonMesh(bevelXYZ,bevelSizes,bevelCorners) && beveled.computeNormals(0) &&
      beveled.setUV(0,[0.25,0.5,0.75,0.5,1.0,1.0,0.0,1.0,
                        0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]));
check(!beveled.bevelEdge(0,0,1,2.0,2,1.0) && !beveled.bevelEdge(0,0,2,0.5,2,1.0) &&
      !beveled.bevelEdge(0,0,1,0.5,0,1.0) && !beveled.bevelEdge(0,0,1,0.5,2,0.0) &&
      beveled.faces(0)==6 && beveled.meshVertices(0)==8 && beveled.hasNormals(0));
check(beveled.bevelEdge(0,0,1,0.5,2,1.0) && beveled.faces(0)==8 &&
      beveled.meshVertices(0)==12 && beveled.edges(0)==18 && !beveled.hasNormals(0));
check(beveled.vertexAt(0,0,2)==0.5 && beveled.vertexAt(0,8,1)==0.125 &&
      beveled.vertexAt(0,8,2)==0.125 && beveled.vertexAt(0,9,1)==0.5 &&
      beveled.faceSize(0,3)==6 && beveled.faceSize(0,6)==4);
float bevelUV[24];
int bevelTriangles[60];
check(beveled.exportUV(0,bevelUV) && bevelUV[16]==0.25 &&
      bevelUV[17]==0.5 && beveled.exportTriangulatedIndices(0,bevelTriangles,1));
check(softerBevel.createPolygonMesh(bevelXYZ,bevelSizes,bevelCorners) &&
      softerBevel.bevelEdge(0,0,1,0.5,2,0.5) &&
      softerBevel.vertexAt(0,8,1)==0.1875 && softerBevel.vertexAt(0,8,2)==0.1875);
fun float enclosedVolume(Model3D solid) {
    float xyz[solid.meshVertices(0)*3];
    int corners[solid.faces(0)*3];
    if(!solid.exportVertices(0,xyz) || !solid.exportTriangles(0,corners)) return -1.0;
    0.0 => float sum;
    for(0 => int i; i<corners.size(); 3 +=> i) {
        3*corners[i] => int a;
        3*corners[i+1] => int b;
        3*corners[i+2] => int c;
        xyz[a]*(xyz[b+1]*xyz[c+2]-xyz[b+2]*xyz[c+1]) +
        xyz[a+1]*(xyz[b+2]*xyz[c]-xyz[b]*xyz[c+2]) +
        xyz[a+2]*(xyz[b]*xyz[c+1]-xyz[b+1]*xyz[c]) +=> sum;
    }
    return sum/6.0;
}
Model3D solidA, solidB, solidC, solidResult;
float boxB[24], boxC[24];
for(0 => int i; i<24; i++) {
    bevelXYZ[i]+(i%3==0 ? 1.0 : 0.0) => boxB[i];
    bevelXYZ[i]+(i%3==0 ? 2.0 : 0.0) => boxC[i];
}
check(solidA.createPolygonMesh(bevelXYZ,bevelSizes,bevelCorners) &&
      solidB.createPolygonMesh(boxB,bevelSizes,bevelCorners) &&
      solidC.createPolygonMesh(boxC,bevelSizes,bevelCorners) &&
      solidResult.createPolygonMesh(square,[4],[0,1,2,3]));
float solidUV[16], solidColors[32];
for(0 => int i; i<8; i++) {
    0.25 => solidUV[2*i];
    0.5 => solidUV[2*i+1];
    0.5 => solidColors[4*i];
    0.75 => solidColors[4*i+1];
    1.0 => solidColors[4*i+3];
}
check(solidA.setUV(0,solidUV) && solidA.setColors(0,solidColors));
Model3D @ solidPair[0], solidTriple[0], invalidPair[0], disjointPair[0];
solidPair << solidA << solidB;
solidTriple << solidA << solidB << solidC;
invalidPair << solidA << guide;
disjointPair << solidA << solidC;
check(!solidResult.solidBooleanFrom(solidPair,[0],0) &&
      !solidResult.solidBooleanFrom(solidPair,[0,0],4) &&
      !solidResult.solidBooleanFrom(invalidPair,[0,0],0) && solidResult.faceSize(0,0)==4);
solidResult.solidBooleansAvailable() => int hasBooleans;
check(hasBooleans==0 || hasBooleans==1);
check(solidResult.solidBooleanFrom(solidPair,[0,0],0)==hasBooleans &&
      (hasBooleans ? Math.fabs(enclosedVolume(solidResult)-12.0)<0.0001 && solidResult.hasNormals(0)
                   : solidResult.faceSize(0,0)==4));
float resultUV[2*solidResult.meshVertices(0)], resultColors[4*solidResult.meshVertices(0)];
check(hasBooleans ? solidResult.exportUV(0,resultUV) && solidResult.exportColors(0,resultColors)
                  : !solidResult.exportUV(0,resultUV) && !solidResult.exportColors(0,resultColors));
check(solidResult.solidBooleanFrom(solidPair,[0,0],1)==hasBooleans &&
      (!hasBooleans || Math.fabs(enclosedVolume(solidResult)-4.0)<0.0001));
check(solidResult.solidBooleanFrom(solidPair,[0,0],2)==hasBooleans &&
      (!hasBooleans || Math.fabs(enclosedVolume(solidResult)-4.0)<0.0001));
check(solidResult.solidBooleanFrom(solidPair,[0,0],3)==hasBooleans &&
      (!hasBooleans || Math.fabs(enclosedVolume(solidResult)-8.0)<0.0001));
check(solidResult.solidBooleanFrom(solidTriple,[0,0,0],0)==hasBooleans &&
      (!hasBooleans || Math.fabs(enclosedVolume(solidResult)-16.0)<0.0001));
for(0 => int i; i<24; 3 +=> i) 1.0 +=> boxC[i];
check(solidC.createPolygonMesh(boxC,bevelSizes,bevelCorners) &&
      solidResult.solidBooleanFrom(disjointPair,[0,0],1)==2*hasBooleans &&
      (hasBooleans ? !solidResult.loaded() : solidResult.faceSize(0,0)==4));
check(solidA.faces(0)==6 && solidB.faces(0)==6 && solidC.faces(0)==6);
[@(0.0,0.0,0.0),@(0.0,2.0,0.0),@(2.0,2.0,2.0),@(2.0,0.0,2.0)] @=> vec3 curve[];
vec3 curveSamples[3];
check(ModelIO.sampleBezier(curve,curveSamples) && curveSamples[0].x==0.0 &&
      curveSamples[1].x==1.0 && curveSamples[1].y==1.5 && curveSamples[1].z==1.0 &&
      curveSamples[2].x==2.0 && curveSamples[2].z==2.0);
[@(0.0,0.0,0.0),@(0.0,0.0,0.0),@(0.0,0.0,1.0),@(3.0,0.0,1.0)] @=> vec3 pathPoints[];
check(ModelIO.samplePolyline(pathPoints,curveSamples) &&
      curveSamples[1].x==1.0 && curveSamples[1].z==1.0 && curveSamples[2].x==3.0);
check(ModelIO.samplePolyline(pathPoints,pathPoints) &&
      Math.fabs(pathPoints[1].x-1.0/3.0)<0.000001 && pathPoints[3].x==3.0);
[@(1.0,0.0,0.0),@(1.0,1.0,0.0),@(0.0,1.0,0.0)] @=> vec3 arc[];
check(ModelIO.sampleNurbs(arc,[1.0,Math.sqrt(0.5),1.0],[0.0,0.0,0.0,1.0,1.0,1.0],2,curveSamples) &&
      curveSamples[0].x==1.0 && curveSamples[2].y==1.0 &&
      Math.fabs(curveSamples[1].x-Math.sqrt(0.5))<0.000001 &&
      Math.fabs(curveSamples[1].y-Math.sqrt(0.5))<0.000001);
check(ModelIO.sampleNurbs(arc,[1.0,1.0,1.0],[0.0,0.0,0.25,1.0,1.0],1,curveSamples) &&
      Math.fabs(curveSamples[1].x-2.0/3.0)<0.000001 && curveSamples[1].y==1.0);
check(!ModelIO.sampleNurbs(arc,[1.0,0.0,1.0],[0.0,0.0,0.0,1.0,1.0,1.0],2,curveSamples) &&
      !ModelIO.sampleNurbs(arc,[1.0,1.0,1.0],[0.0,0.0,0.5,0.25,1.0,1.0],2,curveSamples) &&
      !ModelIO.sampleBezier(arc,curveSamples) &&
      !ModelIO.samplePolyline([@(0.0,0.0,0.0),@(0.0,0.0,0.0)],curveSamples) &&
      Math.fabs(curveSamples[1].x-2.0/3.0)<0.000001);
vec3 rounded[5];
[@(0.0,0.0,0.0),@(2.0,0.0,0.0),@(2.0,0.0,2.0)] @=> vec3 bend[];
check(ModelIO.roundPolyline(bend,0.5,2,rounded) &&
      rounded[0].x==0.0 && rounded[1].x==1.5 && rounded[2].x==1.875 &&
      rounded[2].z==0.125 && rounded[3].z==0.5 && rounded[4].z==2.0);
check(!ModelIO.roundPolyline(bend,2.0,2,rounded) &&
      !ModelIO.roundPolyline(bend,0.5,1,rounded) &&
      !ModelIO.roundPolyline([@(0.0,0.0,0.0),@(2.0,0.0,0.0),@(1.0,0.0,0.0)],0.25,2,rounded) &&
      rounded[2].z==0.125);
Model3D profileSolid;
[@(0.0,0.0,0.0),@(2.0,0.0,0.0),@(2.0,2.0,0.0),@(0.0,2.0,0.0),@(0.0,0.0,0.0)]
    @=> vec3 closedProfile[];
check(profileSolid.extrudeProfile(closedProfile,@(0.5,0.0,-1.0)) &&
      profileSolid.meshVertices(0)==8 && profileSolid.faces(0)==6 && profileSolid.edges(0)==12);
check(!profileSolid.extrudeProfile(closedProfile,@(1.0,0.0,0.0)) &&
      !profileSolid.extrudeProfile([@(0.0,0.0,0.0),@(2.0,0.0,0.0),@(2.0,2.0,1.0),@(0.0,2.0,0.0)],
        @(0.0,0.0,1.0)) && profileSolid.faces(0)==6);
check(profileSolid.triangulateMesh(0) && Math.fabs(enclosedVolume(profileSolid)-4.0)<0.0001);
check(profileSolid.extrudeProfile(
      [@(0.0,0.0,0.0),@(2.0,0.0,0.0),@(2.0,2.0,0.0),@(0.75,1.0,0.0),@(0.0,2.0,0.0)],
      @(0.0,0.0,2.0)) && profileSolid.faces(0)==7 &&
      profileSolid.faceSize(0,0)==5 && profileSolid.meshVertices(0)==10);
Model3D loft;
[@(0.0,0.0,0.0),@(1.0,0.0,0.0),@(0.0,1.0,0.0),
 @(0.0,0.0,1.0),@(2.0,0.0,1.0),@(0.0,2.0,1.0)] @=> vec3 sections[];
check(loft.loftProfiles(sections,3,0) && loft.meshVertices(0)==6 && loft.faces(0)==4);
check(loft.loftProfiles(sections,3,1) && loft.meshVertices(0)==6 &&
      loft.faces(0)==6 && loft.edges(0)==12);
int loftIndices[18];
check(loft.exportTriangulatedIndices(0,loftIndices) &&
      loftIndices[12]==2 && loftIndices[13]==0 && loftIndices[14]==3 &&
      loftIndices[15]==2 && loftIndices[16]==3 && loftIndices[17]==5);
check(!loft.loftProfiles(sections,4,0) && !loft.loftProfiles(sections,2,1) &&
      loft.faces(0)==6);
sections[0] => sections[1];
check(!loft.loftProfiles(sections,3,1) && loft.faces(0)==6 &&
      loft.meshVertices(0)==6);
Model3D sweep;
[@(3.0,1.0,0.0),@(3.0,1.0,2.0)] @=> vec3 sweepProfile[];
@(2.0,1.0,0.0) => vec3 sweepOrigin;
@(0.0,0.0,2.0) => vec3 sweepAxis;
check(sweep.revolveProfile(sweepProfile,sweepOrigin,sweepAxis,2*pi,4) &&
      sweep.meshVertices(0)==8 && sweep.faces(0)==8 && sweep.edges(0)==16);
check(sweep.revolveProfile(sweepProfile,sweepOrigin,sweepAxis,-pi/2,4) &&
      sweep.meshVertices(0)==10 && sweep.faces(0)==8);
float sweepPositions[30];
check(sweep.exportVertices(0,sweepPositions) &&
      Math.fabs(sweepPositions[12]-2.0)<0.0001 &&
      Math.fabs(sweepPositions[13])<0.0001);
@(2.0,1.0,2.0) => sweepProfile[1];
check(sweep.revolveProfile(sweepProfile,sweepOrigin,sweepAxis,2*pi,4) &&
      sweep.meshVertices(0)==5 && sweep.faces(0)==4 && sweep.edges(0)==8);
@(2.0,1.0,0.0) => sweepProfile[0];
check(!sweep.revolveProfile(sweepProfile,sweepOrigin,sweepAxis,2*pi,4) &&
      !sweep.revolveProfile(sweepProfile,sweepOrigin,@(0.0,0.0,0.0),pi/2,4) &&
      !sweep.revolveProfile(sweepProfile,sweepOrigin,sweepAxis,2*pi,2) &&
      sweep.meshVertices(0)==5 && sweep.faces(0)==4);
Model3D nurbsSurface;
[@(0.0,0.0,0.0),@(1.0,0.0,0.0),@(0.0,1.0,0.0),@(1.0,1.0,1.0)] @=> vec3 net[];
[1.0,1.0,1.0,3.0] @=> float netWeights[];
[2.0,2.0,4.0,4.0] @=> float uKnots[];
[-1.0,-1.0,1.0,1.0] @=> float vKnots[];
check(nurbsSurface.createNurbsSurface(net,netWeights,uKnots,vKnots,2,1,1,3,3) &&
      nurbsSurface.meshVertices(0)==9 && nurbsSurface.faces(0)==8);
float surfacePositions[27];
check(nurbsSurface.exportVertices(0,surfacePositions) &&
      Math.fabs(surfacePositions[12]-2.0/3.0)<0.0001 &&
      Math.fabs(surfacePositions[13]-2.0/3.0)<0.0001 &&
      Math.fabs(surfacePositions[14]-0.5)<0.0001);
check(surfacePositions[0]==0.0 && surfacePositions[1]==0.0 && surfacePositions[2]==0.0 &&
      surfacePositions[24]==1.0 && surfacePositions[25]==1.0 && surfacePositions[26]==1.0);
check(!nurbsSurface.createNurbsSurface(net,netWeights,uKnots,vKnots,2,2,1,3,3) &&
      !nurbsSurface.createNurbsSurface(net,netWeights,uKnots,vKnots,2,1,1,1000,1000) &&
      !nurbsSurface.createNurbsSurface(net,netWeights,[2.0,3.0,2.0,4.0],vKnots,2,1,1,3,3));
0.0 => netWeights[3];
check(!nurbsSurface.createNurbsSurface(net,netWeights,uKnots,vKnots,2,1,1,3,3) &&
      nurbsSurface.meshVertices(0)==9 && nurbsSurface.faces(0)==8);
vec3 sampledSurface[0];
for(0 => int row; row<4; row++) {
    row / 3.0 => float v;
    for(0 => int col; col<5; col++) {
        col / 4.0 => float u;
        sampledSurface << @(u,v,u*v);
    }
}
check(loft.loftProfiles(sampledSurface,5,0) && loft.meshVertices(0)==20 && loft.faces(0)==24);
Model3D implicitMesh;
@(0.0,0.0,0.0) => vec3 gridOrigin;
@(2.0,1.0,1.0) => vec3 gridSpacing;
[0.0,1.0,0.0,1.0,0.0,1.0,0.0,1.0] @=> float planeField[];
check(implicitMesh.createImplicitSurface(planeField,2,2,2,gridOrigin,gridSpacing,0.25) &&
      implicitMesh.meshVertices(0)==9 && implicitMesh.faces(0)==8);
float isoPositions[27];
float isoNormals[27];
check(implicitMesh.exportVertices(0,isoPositions) && implicitMesh.computeNormals(0) &&
      implicitMesh.exportNormals(0,isoNormals) && isoPositions[0]==0.5 &&
      isoPositions[24]==0.5 && isoNormals[0] < (-0.99));
check(implicitMesh.createImplicitSurface(planeField,2,2,2,gridOrigin,gridSpacing,1.0) &&
      implicitMesh.meshVertices(0)==4 && implicitMesh.faces(0)==2);
check(!implicitMesh.createImplicitSurface(planeField,2,2,2,gridOrigin,gridSpacing,2.0) &&
      !implicitMesh.createImplicitSurface(planeField,3,2,2,gridOrigin,gridSpacing,0.5) &&
      implicitMesh.meshVertices(0)==4 && implicitMesh.faces(0)==2);
float fusedField[0];
for(0 => int iz; iz<5; iz++) {
    for(0 => int iy; iy<5; iy++) {
        for(0 => int ix; ix<5; ix++) {
            (iy-2)*(iy-2)+(iz-2)*(iz-2) => float radialDistance;
            1.0/(1.0+(ix-1)*(ix-1)+radialDistance) => float leftField;
            1.0/(1.0+(ix-3)*(ix-3)+radialDistance) => float rightField;
            fusedField << (leftField+rightField);
        }
    }
}
check(implicitMesh.createImplicitSurface(fusedField,5,5,5,gridOrigin,gridSpacing,0.9) &&
      implicitMesh.faces(0)>8 && implicitMesh.faces(0)*3==implicitMesh.edges(0)*2 &&
      implicitMesh.meshVertices(0)-implicitMesh.edges(0)+implicitMesh.faces(0)==2);
""", 175, path)
        run("model", """
@import "VectorIO";
VectorImage glyph;
check(glyph.create(64,64) && glyph.addText("O","Sans",40.0,400,0,4.0,2.0,0xffffff,1.0));
glyph.getPath(0) => string outline;
check(outline.length()>0 && glyph.textToPath(0) &&
      glyph.getText(0)=="" && glyph.getPath(0)==outline);
int mask[4096];
check(glyph.exportAlpha(64,64,mask));
0 => int filled;
0 => int exposed;
0 => int hasCounter;
for(0 => int y; y<64; y++) {
    0 => int runs;
    for(0 => int x; x<64; x++) {
        y*64+x => int i;
        if(mask[i]<128) continue;
        filled++;
        if(x==0 || mask[i-1]<128) { exposed++; runs++; }
        if(x==63 || mask[i+1]<128) exposed++;
        if(y==0 || mask[i-64]<128) exposed++;
        if(y==63 || mask[i+64]<128) exposed++;
    }
    if(runs==2) 1 => hasCounter;
}
check(hasCounter && filled>0);
Model3D glyphMesh;
check(glyphMesh.createSilhouette(64,64,mask,128,6.0) &&
      glyphMesh.faces(0)==filled*4+exposed*2 && glyphMesh.hasNormals(0));
glyphMesh.faces(0) => int originalFaces;
check(!glyphMesh.createSilhouette(64,64,mask,128,0.0) &&
      glyphMesh.faces(0)==originalFaces);
float contourXY[0];
int contourSizes[0];
for(0 => int sub; sub<glyph.pathSubpaths(0); sub++) {
    if(glyph.pathSegments(0,sub)==0) continue;
    float sampled[0];
    glyph.sampleClosedSubpath(0,sub,8,sampled) => int pointCount;
    if(pointCount==0) break;
    sampled.size(2*pointCount);
    if(glyph.sampleClosedSubpath(0,sub,8,sampled)!=pointCount) break;
    contourSizes << pointCount;
    for(0 => int sampleIndex; sampleIndex<sampled.size(); sampleIndex++)
        contourXY << sampled[sampleIndex];
}
check(contourSizes.size()==2 && glyphMesh.createContourMesh(contourXY,contourSizes) &&
      glyphMesh.faces(0)>0 && glyphMesh.vertexAt(0,0,2)==0.0);
float tooSmall[1];
9.0 => tooSmall[0];
check(!glyph.sampleClosedSubpath(0,0,8,tooSmall) && tooSmall[0]==9.0);

Model3D contourMesh;
check(contourMesh.createContourMesh(
    [0.0,0.0,4.0,0.0,4.0,4.0,0.0,4.0,
     1.0,1.0,3.0,1.0,3.0,3.0,1.0,3.0,
     5.0,0.0,6.0,0.0,6.0,1.0,5.0,1.0],[4,4,4]));
int contourTriangles[3*contourMesh.faces(0)];
contourMesh.exportTriangulatedIndices(0,contourTriangles) => int contourExported;
0.0 => float signedArea;
for(0 => int i; i<contourTriangles.size(); 3 +=> i) {
    contourTriangles[i] => int a;
    contourTriangles[i+1] => int b;
    contourTriangles[i+2] => int c;
    contourMesh.vertexAt(0,a,0) => float ax;
    contourMesh.vertexAt(0,a,1) => float ay;
    (contourMesh.vertexAt(0,b,0)-ax)*(contourMesh.vertexAt(0,c,1)-ay) -
    (contourMesh.vertexAt(0,b,1)-ay)*(contourMesh.vertexAt(0,c,0)-ax) +=> signedArea;
}
check(contourExported && Math.fabs(signedArea-26.0)<0.0001);
contourMesh.faces(0) => int savedFaces;
check(!contourMesh.createContourMesh([0.0,0.0,4.0,4.0,0.0,4.0,4.0,0.0],[4]) &&
      !contourMesh.createContourMesh([0.0,0.0,4.0,0.0,4.0,4.0],[4]) &&
      contourMesh.faces(0)==savedFaces);
check(glyphMesh.extrudeContours(contourXY,contourSizes,6.0) &&
      3*glyphMesh.faces(0)==2*glyphMesh.edges(0) &&
      glyphMesh.meshVertices(0)-glyphMesh.edges(0)+glyphMesh.faces(0)==0);
Model3D contourSolid;
check(contourSolid.extrudeContours(
    [0.0,0.0,4.0,0.0,4.0,4.0,0.0,4.0,
     1.0,1.0,3.0,1.0,3.0,3.0,1.0,3.0,
     5.0,0.0,6.0,0.0,6.0,1.0,5.0,1.0],[4,4,4],2.0) &&
      contourSolid.meshVertices(0)==2*contourMesh.meshVertices(0) &&
      3*contourSolid.faces(0)==2*contourSolid.edges(0));
int solidTriangles[3*contourSolid.faces(0)];
contourSolid.exportTriangulatedIndices(0,solidTriangles) => int solidExported;
0.0 => float signedVolume;
for(0 => int i; i<solidTriangles.size(); 3 +=> i) {
    solidTriangles[i] => int a;
    solidTriangles[i+1] => int b;
    solidTriangles[i+2] => int c;
    @(contourSolid.vertexAt(0,a,0),contourSolid.vertexAt(0,a,1),contourSolid.vertexAt(0,a,2)) => vec3 p;
    @(contourSolid.vertexAt(0,b,0),contourSolid.vertexAt(0,b,1),contourSolid.vertexAt(0,b,2)) => vec3 q;
    @(contourSolid.vertexAt(0,c,0),contourSolid.vertexAt(0,c,1),contourSolid.vertexAt(0,c,2)) => vec3 r;
    p.x*(q.y*r.z-q.z*r.y)+p.y*(q.z*r.x-q.x*r.z)+p.z*(q.x*r.y-q.y*r.x) +=> signedVolume;
}
check(solidExported && Math.fabs(signedVolume/6.0-26.0)<0.0001);
glyphMesh.faces(0) => int extrudedFaces;
check(!glyphMesh.extrudeContours(contourXY,contourSizes,0.0) &&
      !glyphMesh.extrudeContours(contourXY,contourSizes,-1.0) &&
      glyphMesh.faces(0)==extrudedFaces);
[0.0,0.0,6.0,0.0,6.0,6.0,0.0,6.0,
 2.0,2.0,4.0,2.0,4.0,4.0,2.0,4.0] @=> float bevelXY[];
check(contourSolid.bevelContours(bevelXY,[4,4],3.0,0.5,1,0.0) &&
      3*contourSolid.faces(0)==2*contourSolid.edges(0) &&
      contourSolid.meshVertices(0)-contourSolid.edges(0)+contourSolid.faces(0)==0);
contourSolid.faces(0) => int bevelFaces;
check(contourSolid.bevelContours(bevelXY,[4,4],3.0,0.5,3,1.0) &&
      contourSolid.faces(0)>bevelFaces && 3*contourSolid.faces(0)==2*contourSolid.edges(0));
contourSolid.faces(0) => bevelFaces;
check(!contourSolid.bevelContours(bevelXY,[4,4],3.0,1.1,3,0.5) &&
      !contourSolid.bevelContours(bevelXY,[4,4],3.0,0.5,0,0.5) &&
      contourSolid.faces(0)==bevelFaces);
// Smoke-test vector-to-bevel integration with a deterministic outline.
// The Sans glyph above can have different curvature on different runners.
VectorImage bevelOutline;
bevelOutline.create(64,64);
bevelOutline.addPath("M 4 4 L 48 4 L 48 48 L 4 48 Z M 16 16 L 16 36 L 36 36 L 36 16 Z",0xffffff,1.0);
float bevelOutlineXY[0];
int bevelOutlineSizes[0];
for (0 => int sub; sub < bevelOutline.pathSubpaths(0); sub++) {
    float points[0];
    bevelOutline.sampleClosedSubpath(0,sub,2,points) => int count;
    if (count < 3) break;
    points.size(2*count);
    if (bevelOutline.sampleClosedSubpath(0,sub,2,points) != count) break;
    bevelOutlineSizes << count;
    for (auto coordinate : points) bevelOutlineXY << coordinate;
}
check(bevelOutlineSizes.size()==2 && glyphMesh.bevelContours(bevelOutlineXY,bevelOutlineSizes,6.0,0.1,2,0.5) &&
      3*glyphMesh.faces(0)==2*glyphMesh.edges(0) &&
      glyphMesh.meshVertices(0)-glyphMesh.edges(0)+glyphMesh.faces(0)==0);
Model3D repeatSource, repeated, mirrored;
check(repeatSource.createMesh([1.0,0.0,0.0,1.0,1.0,0.0,1.0,0.0,1.0],[0,1,2]) &&
      repeatSource.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]) && repeatSource.computeNormals(0));
check(repeated.arrayMeshFrom(repeatSource,0,3,@(2.0,0.0,0.0)) &&
      repeated.meshVertices(0)==9 && repeated.faces(0)==3 &&
      repeated.vertexAt(0,6,0)==5.0 && repeatSource.meshVertices(0)==3);
float repeatUV[18];
check(repeated.exportUV(0,repeatUV) && repeatUV[14]==1.0 && repeatUV[17]==1.0);
check(mirrored.mirrorMeshFrom(repeatSource,0,0,3.0) &&
      mirrored.meshVertices(0)==6 && mirrored.faces(0)==2 && mirrored.vertexAt(0,3,0)==5.0);
float mirrorNormals[18];
int mirrorIndices[6];
check(mirrored.exportNormals(0,mirrorNormals) && mirrorNormals[0]==1.0 &&
      mirrorNormals[9]==(-1.0) && mirrored.exportTriangulatedIndices(0,mirrorIndices) &&
      mirrorIndices[3]==3 && mirrorIndices[4]==5 && mirrorIndices[5]==4);
check(!repeated.arrayMeshFrom(repeatSource,0,3,@(1000000000.0,0.0,0.0)) &&
      !repeated.mirrorMeshFrom(repeatSource,0,3,0.0) && repeated.meshVertices(0)==9);
Model3D repeatQuad;
check(repeatQuad.createPolygonMesh([0.0,0.0,0.0,1.0,0.0,0.0,1.0,1.0,0.0,0.0,1.0,0.0],
      [4],[0,1,2,3]) && repeatQuad.arrayMeshFrom(repeatQuad,0,2,@(0.0,0.0,1.0)) &&
      repeatQuad.faces(0)==2 && repeatQuad.faceSize(0,1)==4 && repeatQuad.vertexAt(0,4,2)==1.0);
Model3D screw;
[@(1.0,0.0,0.0),@(2.0,0.0,0.0)] @=> vec3 screwPath[];
@(0.0,0.0,0.0) => vec3 screwOrigin;
@(0.0,0.0,1.0) => vec3 screwAxis;
check(screw.screwProfile(screwPath,screwOrigin,screwAxis,4*pi,8,2.0) &&
      screw.meshVertices(0)==18 && screw.faces(0)==16 &&
      Math.fabs(screw.vertexAt(0,8,0)-1.0)<0.0001 && screw.vertexAt(0,8,2)==2.0);
check(!screw.screwProfile(screwPath,screwOrigin,screwAxis,4*pi,2,2.0) &&
      screw.meshVertices(0)==18);

Model3D shellSource, shell;
check(shellSource.createPolygonMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],
                                    [4],[0,1,2,3]) &&
      shellSource.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]));
check(shell.solidifyFrom(shellSource,0,0.25) && shell.meshVertices(0)==8 &&
      shell.faces(0)==12 && shell.edges(0)==18 &&
      shell.vertexAt(0,4,2)==(-0.25) && shellSource.faceSize(0,0)==4);
float shellUV[16];
check(shell.exportUV(0,shellUV) && shellUV[10]==1.0 && shellUV[13]==1.0 &&
      !shell.solidifyFrom(shellSource,0,0.0) && shell.faces(0)==12);

Model3D skinnedGraph, wireVolume;
[@(0.0,0.0,0.0),@(1.0,0.0,0.0),@(2.0,0.0,0.0),@(1.0,1.0,0.0)] @=> vec3 graphPoints[];
check(skinnedGraph.skinGraph(graphPoints,[0,1,1,2,1,3],[0.5,0.6,0.7,0.5],0.23) &&
      skinnedGraph.faces(0)>20 && 3*skinnedGraph.faces(0)==2*skinnedGraph.edges(0) &&
      skinnedGraph.meshVertices(0)-skinnedGraph.edges(0)+skinnedGraph.faces(0)==2);
skinnedGraph.faces(0) => int graphFaces;
check(!skinnedGraph.skinGraph(graphPoints,[0,4],[0.5,0.6,0.7,0.5],0.23) &&
      !skinnedGraph.skinGraph(graphPoints,[0,1],[0.5,0.6,0.7,0.5],0.8) &&
      skinnedGraph.faces(0)==graphFaces);
check(wireVolume.wireframeFrom(shellSource,0,0.3,0.17) &&
      wireVolume.faces(0)>20 && 3*wireVolume.faces(0)==2*wireVolume.edges(0) &&
      wireVolume.meshVertices(0)-wireVolume.edges(0)+wireVolume.faces(0)==0);
wireVolume.faces(0) => int wireFaces;
check(!wireVolume.wireframeFrom(shellSource,1,0.3,0.17) && wireVolume.faces(0)==wireFaces);

Model3D buildStage;
check(buildStage.buildMeshFrom(repeated,0,2) && buildStage.faces(0)==2 &&
      buildStage.meshVertices(0)==6 && repeated.faces(0)==3);
float stageUV[12];
check(buildStage.exportUV(0,stageUV) && stageUV[8]==1.0 &&
      !buildStage.buildMeshFrom(repeated,0,4) && buildStage.faces(0)==2);
check(buildStage.buildMeshFrom(buildStage,0,0) && !buildStage.loaded());
Model3D deformSource, deformation;
check(deformSource.createMesh([0.0,0.0,0.0,1.0,0.0,0.5,0.0,1.0,1.0],[0,1,2]) &&
      deformSource.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]) && deformSource.computeNormals(0));
@(0.0,0.0,0.0) => vec3 deformPivot;
check(deformation.deformAxialFrom(deformSource,0,0,2,deformPivot,0.5) &&
      Math.fabs(deformation.vertexAt(0,2,0)-2.0*(1.0-Math.cos(0.5)))<0.0001 &&
      Math.fabs(deformation.vertexAt(0,2,2)-2.0*Math.sin(0.5))<0.0001);
check(deformation.deformAxialFrom(deformSource,0,1,2,deformPivot,pi) &&
      Math.fabs(deformation.vertexAt(0,1,0))<0.0001 && deformation.vertexAt(0,1,1)==1.0);
check(deformation.deformAxialFrom(deformSource,0,2,2,deformPivot,1.0) &&
      deformation.vertexAt(0,1,0)==1.5 && deformation.vertexAt(0,2,1)==2.0);
check(deformation.deformAxialFrom(deformation,0,3,2,deformPivot,2.0) &&
      deformation.vertexAt(0,2,2)==2.0 && deformation.vertexAt(0,1,0)==1.5 &&
      deformSource.vertexAt(0,2,2)==1.0);

[@(0.0,0.0,0.0),@(0.0,0.0,0.0),@(0.0,0.0,0.0),@(0.0,0.0,0.0),
 @(0.0,0.0,2.0),@(0.0,0.0,2.0),@(0.0,0.0,2.0),@(0.0,0.0,2.0)] @=> vec3 latticeOffsets[];
check(deformation.latticeFrom(deformSource,0,2,2,2,deformPivot,@(1.0,1.0,1.0),latticeOffsets) &&
      deformation.vertexAt(0,0,2)==0.0 && deformation.vertexAt(0,1,2)==1.5 &&
      deformation.vertexAt(0,2,2)==3.0);
check(deformation.latticeFrom(deformSource,0,2,2,2,@(0.25,0.25,0.25),@(1.0,1.0,1.0),latticeOffsets) &&
      deformation.vertexAt(0,1,2)==0.5 && deformation.vertexAt(0,2,2)==1.0);
float deformUV[6];
check(deformation.displaceFrom(deformSource,0,
      [@(0.0,0.0,1.0),@(0.0,1.0,0.0),@(1.0,0.0,0.0)],0.5) &&
      deformation.vertexAt(0,0,2)==0.5 && deformation.vertexAt(0,1,1)==0.5 &&
      deformation.vertexAt(0,2,0)==0.5 && deformation.exportUV(0,deformUV) &&
      deformUV[2]==1.0 && !deformation.hasNormals(0) && deformSource.hasNormals(0));
check(deformation.castFrom(deformSource,0,0,2,deformPivot,2.0,1.0) &&
      Math.fabs(deformation.vertexAt(0,2,1)-Math.sqrt(2.0))<0.0001 &&
      deformation.castFrom(deformSource,0,1,2,deformPivot,2.0,1.0) &&
      deformation.vertexAt(0,1,0)==2.0 && deformation.vertexAt(0,1,2)==0.5 &&
      deformation.castFrom(deformSource,0,2,2,deformPivot,2.0,1.0) &&
      deformation.vertexAt(0,1,0)==2.0 && deformation.vertexAt(0,1,2)==1.0);
check(deformation.warpFrom(deformSource,0,deformPivot,@(0.0,0.0,2.0),1.0,0.5) &&
      deformation.vertexAt(0,0,2)==1.0 && deformation.vertexAt(0,1,2)==0.5);
check(deformation.waveFrom(deformSource,0,0,2,2.0,4.0,0.0) &&
      deformation.vertexAt(0,1,2)==2.5 && deformation.vertexAt(0,2,2)==1.0);
check(!deformation.deformAxialFrom(deformSource,0,2,2,deformPivot,-2.0) &&
      !deformation.waveFrom(deformSource,0,0,0,2.0,4.0,0.0) &&
      !deformation.displaceFrom(deformSource,0,[@(0.0,0.0,1.0)],1.0) &&
      deformation.vertexAt(0,1,2)==2.5);
Model3D topologySource, remeshed, reduced, welded, creased, detail;
check(topologySource.createIcosphere(1.0,0) &&
      remeshed.remeshFrom(topologySource,0,0.37) &&
      remeshed.faces(0)>20 && 3*remeshed.faces(0)==2*remeshed.edges(0) &&
      remeshed.meshVertices(0)-remeshed.edges(0)+remeshed.faces(0)==2 &&
      topologySource.faces(0)==20);
remeshed.faces(0) => int remeshFaces;
check(!remeshed.remeshFrom(shellSource,0,0.37) &&
      !remeshed.remeshFrom(topologySource,0,0.0001) && remeshed.faces(0)==remeshFaces);

check(topologySource.createMesh([0.0,0.0,0.0,0.1,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],
                                 [0,1,3,1,2,3]) &&
      reduced.decimateFrom(topologySource,0,0.5) &&
      reduced.meshVertices(0)==3 && reduced.faces(0)==1 && topologySource.faces(0)==2);
check(!reduced.decimateFrom(topologySource,0,3.0) && reduced.faces(0)==1);

check(topologySource.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0,
                                 0.0,0.0,0.0,-1.0,0.0,0.0],[0,1,2,3,2,4]) &&
      welded.weldFrom(topologySource,0)==1 &&
      welded.meshVertices(0)==4 && topologySource.meshVertices(0)==5);
check(welded.weldFrom(welded,0)==0 && welded.weldFrom(topologySource,1)==(-1) &&
      welded.faces(0)==2);

check(topologySource.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0],
                                 [0,1,2,1,0,3]) &&
      topologySource.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0,1.0,1.0]) &&
      creased.edgeSplitFrom(topologySource,0,pi/4.0) &&
      creased.meshVertices(0)==6 && creased.edges(0)==6 && topologySource.meshVertices(0)==4);
float creaseUV[12];
check(creased.exportUV(0,creaseUV) && creaseUV[6]==1.0 && creaseUV[11]==1.0 &&
      creased.computeNormals(0));
check(creased.edgeSplitFrom(topologySource,0,3*pi/4.0) &&
      creased.meshVertices(0)==4 && creased.edges(0)==5 &&
      !creased.edgeSplitFrom(topologySource,0,-1.0) && creased.meshVertices(0)==4);

check(detail.multiresFrom(repeatSource,0,2) &&
      detail.meshVertices(0)==15 && detail.faces(0)==16 && repeatSource.faces(0)==1);
check(!detail.multiresFrom(repeatSource,0,9) && detail.faces(0)==16 &&
      detail.multiresFrom(repeatSource,0,0) && detail.meshVertices(0)==3 && detail.hasNormals(0));
Model3D weightedMesh;
float weightedNormals[12];
check(weightedMesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0,0.0,0.0,0.5],
                              [0,1,2,1,0,3]) &&
      weightedMesh.computeWeightedNormals(0,0) && weightedMesh.exportNormals(0,weightedNormals) &&
      Math.fabs(weightedNormals[2]-4.0*weightedNormals[1])<0.0001);
check(weightedMesh.computeWeightedNormals(0,1) && weightedMesh.exportNormals(0,weightedNormals) &&
      Math.fabs(weightedNormals[1]-weightedNormals[2])<0.0001);
check(weightedMesh.computeWeightedNormals(0,2) && !weightedMesh.computeWeightedNormals(0,3) &&
      weightedMesh.exportNormals(0,weightedNormals) &&
      Math.fabs(weightedNormals[2]-4.0*weightedNormals[1])<0.0001);

Model3D attributeSource, attributeTarget;
check(attributeSource.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      attributeSource.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]) &&
      attributeSource.setColors(0,[1.0,0.0,0.0,1.0,0.0,1.0,0.0,1.0,0.0,0.0,1.0,1.0]) &&
      attributeSource.computeNormals(0));
check(attributeTarget.createMesh([0.25,0.25,0.5,0.5,0.25,0.5,0.25,0.5,0.5],[0,1,2]) &&
      attributeTarget.transferAttributes(0,attributeSource,0,7,0.5));
float copiedUV[6], copiedRGB[12], copiedNormals[9];
check(attributeTarget.exportUV(0,copiedUV) && copiedUV[0]==0.25 && copiedUV[1]==0.25 &&
      attributeTarget.exportColors(0,copiedRGB) && copiedRGB[0]==0.5 &&
      copiedRGB[1]==0.25 && copiedRGB[2]==0.25 &&
      attributeTarget.exportNormals(0,copiedNormals) && copiedNormals[2]==1.0 &&
      attributeTarget.vertexAt(0,0,2)==0.5);
check(!attributeTarget.transferAttributes(0,attributeSource,0,7,0.49) &&
      !attributeTarget.transferAttributes(0,weightedMesh,0,1,2.0) &&
      attributeTarget.exportUV(0,copiedUV) && copiedUV[0]==0.25);
check(attributeTarget.transformUV(0,[2.0,0.0,0.125,0.0,-1.0,0.75]) &&
      attributeTarget.exportUV(0,copiedUV) && copiedUV[0]==0.625 && copiedUV[1]==0.5 &&
      attributeTarget.hasNormals(0));
check(!attributeTarget.transformUV(0,[1.0,0.0]) &&
      attributeTarget.exportUV(0,copiedUV) && copiedUV[0]==0.625);

check(attributeSource.setSkin(0,2,[1.0,0.0,0.0,1.0,0.5,0.5]) &&
      attributeSource.setBonePose(0,1,0.0,2.0,0.0,0.0,0.0,0.0));
float editedWeights[6], editedPose[9];
check(attributeSource.setSkinWeights(0,[0.25,0.75,0.0,1.0,0.5,0.5]) &&
      attributeSource.exportWeights(0,editedWeights) && editedWeights[1]==0.75 &&
      attributeSource.exportPosedVertices(0,editedPose) && editedPose[1]==1.5);
check(!attributeSource.setSkinWeights(0,[0.0,0.0,0.0,1.0,0.5,0.5]) &&
      attributeSource.exportWeights(0,editedWeights) && editedWeights[1]==0.75 &&
      attributeSource.setSkinWeights(0,[1.0,0.0,1.0,0.0,1.0,0.0]) &&
      attributeSource.bones(0)==2 && attributeSource.exportPosedVertices(0,editedPose) &&
      editedPose[1]==0.0);
""", 73, path)
        field_source = HERE / "model" / "ModelProceduralField.ck"
        (path / field_source.name).write_bytes(field_source.read_bytes())
        run("model", """
@import "./ModelProceduralField.ck";
class BoundedSlope extends ModelProceduralField {
    fun float value(vec3 position) { return position.x * 0.5; }
    fun int includes(vec3 position) { return position.y < 1.0; }
}
class InvalidSlope extends ModelProceduralField {
    fun float value(vec3 position) { return 2e9; }
}
Model3D fieldMesh, fieldResult;
BoundedSlope slope;
InvalidSlope invalid;
check(fieldMesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,2.0,1.0,0.0],[0,1,2]) &&
      fieldMesh.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0]));
float fieldValues[3];
check(slope.sample(fieldMesh,0,fieldValues) &&
      fieldValues[0]==0.0 && fieldValues[1]==0.5 && fieldValues[2]==0.0);
check(!invalid.sample(fieldMesh,0,fieldValues) &&
      !slope.sample(fieldMesh,1,fieldValues) && fieldValues[1]==0.5);
@(0.0,0.0,2.0) => vec3 fieldDirection;
@(0.0,0.0,0.0,1.0) => vec4 fieldLow;
@(1.0,0.0,0.0,1.0) => vec4 fieldHigh;
check(slope.apply(fieldMesh,0,fieldResult,fieldDirection,fieldLow,fieldHigh) &&
      fieldResult.vertexAt(0,1,2)==1.0 && fieldResult.vertexAt(0,2,2)==0.0 &&
      fieldMesh.vertexAt(0,1,2)==0.0 && fieldResult.faces(0)==1);
float fieldColors[12], fieldUV[6];
check(fieldResult.exportColors(0,fieldColors) && fieldColors[4]==0.5 &&
      fieldColors[8]==0.0 && fieldColors[11]==1.0 &&
      fieldResult.exportUV(0,fieldUV) && fieldUV[2]==1.0);
check(!invalid.apply(fieldMesh,0,fieldResult,fieldDirection,fieldLow,fieldHigh) &&
      !slope.apply(fieldMesh,0,fieldResult,fieldDirection,fieldLow,@(4.0,0.0,0.0,1.0)) &&
      fieldResult.vertexAt(0,1,2)==1.0);
check(slope.apply(fieldResult,0,fieldResult,fieldDirection,fieldLow,fieldHigh) &&
      fieldResult.vertexAt(0,1,2)==2.0 && fieldMesh.vertexAt(0,1,2)==0.0);
""", 7, path)
        run("model", """
vec3 firstDraw[16], replayDraw[16], spacedDraw[16];
@(0.0,0.0,0.0) => vec3 boxLow;
@(2.0,2.0,2.0) => vec3 boxHigh;
check(ModelIO.sampleBoxPlacements(boxLow,boxHigh,123,0.0,firstDraw) &&
      ModelIO.sampleBoxPlacements(boxLow,boxHigh,123,0.0,replayDraw));
1 => int replayMatches;
for(0 => int i; i<firstDraw.size(); i++) {
    firstDraw[i] => vec3 point;
    replayMatches && (point-replayDraw[i]).magnitude()==0.0 &&
        point.x>=0.0 && point.x<=2.0 && point.y>=0.0 && point.y<=2.0 &&
        point.z>=0.0 && point.z<=2.0 => replayMatches;
}
check(replayMatches && ModelIO.sampleBoxPlacements(boxLow,boxHigh,124,0.0,replayDraw) &&
      (firstDraw[0]-replayDraw[0]).magnitude()>0.0);
ModelIO.sampleBoxPlacements(boxLow,boxHigh,123,0.4,spacedDraw) => int spaced;
for(0 => int i; i<spacedDraw.size(); i++)
    for(i+1 => int j; j<spacedDraw.size(); j++)
        spaced && (spacedDraw[i]-spacedDraw[j]).magnitude()>=0.4 => spaced;
check(spaced);
spacedDraw[0] => vec3 savedPoint;
check(!ModelIO.sampleBoxPlacements(boxLow,boxLow,123,0.4,spacedDraw) &&
      !ModelIO.sampleBoxPlacements(boxHigh,boxLow,123,0.0,spacedDraw) &&
      (savedPoint-spacedDraw[0]).magnitude()==0.0);

Model3D layoutSource, placed;
check(layoutSource.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0,
                               0.0,0.0,1.0,2.0,0.0,1.0,0.0,2.0,1.0],[0,1,2,3,4,5]) &&
      layoutSource.computeNormals(0));
vec3 surfacePoints[400], surfaceNormals[400];
layoutSource.sampleSurfacePlacements(0,412,0.0,surfacePoints,surfaceNormals) => int onFaces;
0 => int largeFace;
for(0 => int i; i<surfacePoints.size(); i++) {
    surfacePoints[i] => vec3 point;
    if(point.z==1.0) largeFace++;
    onFaces && (point.z==0.0 || point.z==1.0) &&
        point.x>=0.0 && point.y>=0.0 && point.x+point.y<=1.0+point.z &&
        surfaceNormals[i].z==1.0 => onFaces;
}
check(onFaces && largeFace>280 && largeFace<360);
vec3 separatedSurface[16], separatedNormals[16];
layoutSource.sampleSurfacePlacements(0,73,0.12,separatedSurface,separatedNormals) => int surfaceSpaced;
for(0 => int i; i<separatedSurface.size(); i++)
    for(i+1 => int j; j<separatedSurface.size(); j++)
        surfaceSpaced && (separatedSurface[i]-separatedSurface[j]).magnitude()>=0.12 => surfaceSpaced;
check(surfaceSpaced &&
      !layoutSource.sampleSurfacePlacements(0,73,0.12,separatedSurface,separatedSurface));
vec3 verticesForPlacement[6];
check(layoutSource.vertexPlacements(0,verticesForPlacement) &&
      verticesForPlacement[4].x==2.0 && verticesForPlacement[4].z==1.0 &&
      !layoutSource.vertexPlacements(0,spacedDraw));
check(placed.placeMeshFrom(layoutSource,0,[@(2.0,0.0,0.0),@(0.0,0.0,3.0)]) &&
      placed.meshVertices(0)==12 && placed.faces(0)==4 && placed.hasNormals(0) &&
      placed.vertexAt(0,0,0)==2.0 && placed.vertexAt(0,6,2)==3.0 &&
      layoutSource.meshVertices(0)==6);
check(!placed.placeMeshFrom(layoutSource,1,verticesForPlacement) && placed.faces(0)==4);
""", 10, path)
        run("model", """
Model3D sculptSource, sculpted;
@(0.0,0.0,0.0) => vec3 brushCenter;
@(0.0,0.0,2.0) => vec3 brushDirection;
check(sculptSource.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]) &&
      sculptSource.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]));
check(sculpted.sculptFrom(sculptSource,0,0,brushCenter,4.0,2.0,brushDirection,0) &&
      sculpted.vertexAt(0,0,2)==2.0 && sculpted.vertexAt(0,1,2)==1.0 &&
      sculptSource.vertexAt(0,0,2)==0.0);
check(sculpted.sculptFrom(sculptSource,0,0,brushCenter,4.0,-2.0,brushDirection,2) &&
      sculpted.vertexAt(0,0,2)==(-2.0) && sculpted.vertexAt(0,1,2)==(-0.5));
check(sculpted.sculptFrom(sculptSource,0,1,brushCenter,1.0,0.5,brushDirection,1) &&
      sculpted.vertexAt(0,0,0)==0.5 && sculpted.vertexAt(0,0,1)==0.5 &&
      sculpted.vertexAt(0,1,0)==2.0);
check(sculpted.sculptFrom(sculptSource,0,2,@(0.0,0.0,1.0),2.0,1.0,brushDirection,0) &&
      sculpted.vertexAt(0,0,2)==0.5 && sculpted.vertexAt(0,1,2)==0.0);
check(sculpted.sculptFrom(sculptSource,0,3,brushCenter,4.0,2.0,brushDirection,0) &&
      sculpted.vertexAt(0,0,2)==(-2.0) && sculpted.vertexAt(0,1,2)==(-0.5) &&
      sculpted.vertexAt(0,1,0)==1.75);
check(sculpted.sculptFrom(sculptSource,0,4,brushCenter,4.0,1.0,@(1.0,0.0,0.0),1) &&
      sculpted.vertexAt(0,0,2)==1.0 && sculpted.vertexAt(0,1,2)==0.5 &&
      sculpted.vertexAt(0,1,0)==2.0);
check(sculpted.sculptFrom(sculptSource,0,5,brushCenter,4.0,0.5,@(2.0,1.0,0.0),0) &&
      sculpted.vertexAt(0,0,0)==1.0 && sculpted.vertexAt(0,0,1)==0.5);
float sculptUV[6];
check(sculpted.sculptFrom(sculpted,0,0,@(1.0,0.5,0.0),0.1,1.0,brushDirection,0) &&
      sculpted.vertexAt(0,0,2)==1.0 && sculpted.faces(0)==1 &&
      sculpted.exportUV(0,sculptUV) && sculptUV[2]==1.0);
check(!sculpted.sculptFrom(sculptSource,0,0,brushCenter,4.0,1.0,brushCenter,0) &&
      !sculpted.sculptFrom(sculptSource,0,1,brushCenter,4.0,2.0,brushDirection,0) &&
      !sculpted.sculptFrom(sculptSource,0,5,brushCenter,0.0,1.0,brushDirection,1) &&
      sculpted.vertexAt(0,0,2)==1.0);
""", 10, path)
        run("model", """
Model3D base, refined, symmetrySource, symmetric, sculptLOD, sculptVolume, voxel;
check(base.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]) &&
      base.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.0,1.0]));
check(refined.refineSculptFrom(base,0,@(1.0,1.0,0.0),0.2,1.5,1) &&
      refined.meshVertices(0)==5 && refined.faces(0)==4 && refined.edges(0)==8 &&
      base.faces(0)==2);
float refinedUV[10];
check(refined.exportUV(0,refinedUV) && refinedUV[8]==0.5 && refinedUV[9]==0.5);
check(refined.refineSculptFrom(base,0,@(0.0,0.0,0.0),0.2,1.5,1) &&
      refined.meshVertices(0)==7 && refined.faces(0)==6 &&
      !refined.refineSculptFrom(base,0,@(0.0,0.0,0.0),0.2,0.0,1) &&
      refined.faces(0)==6);
check(symmetrySource.createMesh([1.0,0.0,0.0,3.0,0.0,0.0,2.0,1.0,0.0],[0,1,2]) &&
      symmetric.sculptSymmetricFrom(symmetrySource,0,5,@(3.0,0.0,0.0),2.0,0.25,
                                   @(1.0,0.0,0.0),0,1,@(2.0,0.0,0.0)) &&
      symmetric.vertexAt(0,0,0)==0.75 && symmetric.vertexAt(0,1,0)==3.25 &&
      symmetric.vertexAt(0,2,0)==2.0 && symmetrySource.vertexAt(0,0,0)==1.0);
check(!symmetric.sculptSymmetricFrom(symmetrySource,0,5,@(3.0,0.0,0.0),2.0,0.25,
                                    @(1.0,0.0,0.0),0,8,@(2.0,0.0,0.0)) &&
      symmetric.vertexAt(0,0,0)==0.75);
check(sculptLOD.multiresFrom(base,0,1) &&
      sculptLOD.sculptFrom(sculptLOD,0,0,@(1.0,1.0,0.0),0.3,0.25,@(0.0,0.0,1.0),0) &&
      sculptLOD.faces(0)==8 && base.faces(0)==2);
check(sculptVolume.createIcosphere(1.0,0) &&
      sculptVolume.sculptFrom(sculptVolume,0,4,@(0.0,0.0,1.0),1.0,0.05,@(0.0,0.0,0.0),1) &&
      voxel.remeshFrom(sculptVolume,0,0.37) && voxel.faces(0)>20 &&
      3*voxel.faces(0)==2*voxel.edges(0) && sculptVolume.faces(0)==20);
""", 8, path)
        mask_source = HERE / "model" / "ModelSculptMask.ck"
        (path / mask_source.name).write_bytes(mask_source.read_bytes())
        run("model", """
@import "./ModelSculptMask.ck";
Model3D maskMesh, maskedStroke;
check(maskMesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,1.0,1.0,0.0,0.0,1.0,0.0],[0,1,2,0,2,3]));
float protection[4];
check(ModelSculptMask.fromFaces(maskMesh,0,[0],protection) &&
      protection[0]==1.0 && protection[2]==1.0 && protection[3]==0.0);
check(!ModelSculptMask.fromFaces(maskMesh,0,[1,3],protection) && protection[3]==0.0);
check(ModelSculptMask.invert(protection) && protection[0]==0.0 && protection[3]==1.0);
check(ModelSculptMask.feather(maskMesh,0,protection,1.0) &&
      Math.fabs(protection[0]-1.0/3.0)<0.0001 &&
      protection[1]==0.0 && protection[3]==0.0);
check(ModelSculptMask.sculpt(maskedStroke,maskMesh,0,[1.0,0.5,0.0,1.0],
      0,@(0.0,0.0,0.0),2.0,2.0,@(0.0,0.0,1.0),0) &&
      maskedStroke.vertexAt(0,0,2)==0.0 && maskedStroke.vertexAt(0,1,2)==0.5 &&
      maskedStroke.vertexAt(0,2,2)>0.5 && maskedStroke.vertexAt(0,3,2)==0.0 &&
      maskMesh.vertexAt(0,1,2)==0.0);
check(!ModelSculptMask.sculpt(maskedStroke,maskMesh,0,[1.0,2.0,0.0,1.0],
      0,@(0.0,0.0,0.0),2.0,2.0,@(0.0,0.0,1.0),0) &&
      maskedStroke.vertexAt(0,1,2)==0.5);
""", 7, path)
        for name in ("ModelTexturePaint.ck", "ModelWeightPaint.ck"):
            (path / name).write_bytes((HERE / "model" / name).read_bytes())
        run("model", """
@import "RasterIO";
@import "./ModelTexturePaint.ck";
@import "./ModelWeightPaint.ck";
Model3D paintMesh, transferredSkin;
check(paintMesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      paintMesh.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]) &&
      paintMesh.setColors(0,[1.0,0.0,0.0,1.0,0.0,1.0,0.0,1.0,0.0,0.0,1.0,1.0]));
float vertexColors[12];
check(paintMesh.exportColors(0,vertexColors) && vertexColors[5]==1.0);
RasterImage paintTexture;
check(paintTexture.importPixels(2,2,[0,0,0,255,0,0,0,255,0,0,0,255,0,0,0,255]));
ModelTexturePaint.pixel(paintMesh,0,0,@(0.0,1.0,0.0),paintTexture) => vec2 hit;
check(hit.x==1.0 && hit.y==1.0 &&
      ModelTexturePaint.pixel(paintMesh,0,1,@(0.0,1.0,0.0),paintTexture).x<0.0);
check(ModelTexturePaint.paint(paintTexture,hit,@(1.0,0.0,0.0,1.0)) &&
      ModelTexturePaint.sample(paintTexture,hit).x==1.0 &&
      ModelTexturePaint.sample(paintTexture,@(0.0,0.0)).x==0.0);
check(ModelTexturePaint.clone(paintTexture,@(0.0,0.0),paintTexture,hit,1.0) &&
      ModelTexturePaint.sample(paintTexture,@(0.0,0.0)).x==1.0 &&
      !ModelTexturePaint.paint(paintTexture,@(-1.0,0.0),@(0.0,1.0,0.0,1.0)));

check(paintMesh.setSkin(0,2,[1.0,0.0,0.0,1.0,1.0,0.0]));
float paintWeights[6];
check(ModelWeightPaint.paint(paintMesh,0,1,[0.5,0.0,0.0]) &&
      paintMesh.exportWeights(0,paintWeights) && paintWeights[0]==0.5 && paintWeights[1]==0.5);
check(ModelWeightPaint.blend(paintMesh,0,[0.0,1.0,1.0,1.0,1.0,0.0],[0.0,1.0,0.0]) &&
      paintMesh.exportWeights(0,paintWeights) && paintWeights[2]==0.5 && paintWeights[3]==0.5);
check(ModelWeightPaint.feather(paintMesh,0,1.0) && paintMesh.exportWeights(0,paintWeights) &&
      paintWeights[0]==0.75 && paintWeights[1]==0.25 && paintWeights[4]==0.5);
check(transferredSkin.copyFrom(paintMesh) &&
      ModelWeightPaint.transfer(transferredSkin,0,paintMesh,0,[2,1,0]) &&
      transferredSkin.exportWeights(0,paintWeights) && paintWeights[0]==0.5 && paintWeights[4]==0.75);
check(!ModelWeightPaint.transfer(transferredSkin,0,paintMesh,0,[2,1,3]) &&
      transferredSkin.exportWeights(0,paintWeights) && paintWeights[4]==0.75);
""", 12, path)
        uv_source = HERE / "model" / "ModelUVLayout.ck"
        (path / uv_source.name).write_bytes(uv_source.read_bytes())
        run("model", """
@import "./ModelUVLayout.ck";
@(0.37,0.26,0.15) => vec3 position;
0 => int validPatterns;
for(0 => int kind; kind<9; kind++) {
    ModelIO.sampleTextureField(kind,position,123,0.25) => float sample;
    if(sample>=0.0 && sample<=1.0) validPatterns++;
}
check(validPatterns==9);
check(ModelIO.sampleTextureField(0,position,123,0.0)==ModelIO.sampleTextureField(0,position,123,0.0) &&
      ModelIO.sampleTextureField(1,position,123,0.0)!=ModelIO.sampleTextureField(1,position,124,0.0));
check(ModelIO.sampleTextureField(2,@(0.25,0.0,0.0),0,0.0)==1.0 &&
      ModelIO.sampleTextureField(3,@(0.0,0.5,0.0),0,0.1)==0.0 &&
      ModelIO.sampleTextureField(3,@(0.5,0.5,0.0),0,0.1)==1.0);
check(ModelIO.sampleTextureField(4,@(-0.1,0.0,0.0),0,0.0)==1.0 &&
      ModelIO.sampleTextureField(5,@(0.25,0.0,0.0),0,0.0)==0.25);
check(ModelIO.sampleTextureField(6,position,123,0.0)==ModelIO.sampleTextureField(6,@(0.9,0.9,0.9),123,0.0) &&
      ModelIO.sampleTextureField(7,position,123,0.0)!=ModelIO.sampleTextureField(7,position,123,1.0) &&
      ModelIO.sampleTextureField(8,position,123,1.0)!=ModelIO.sampleTextureField(8,position,123,2.0));

Model3D atlas, cutAtlas;
check(atlas.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,1.0,1.0,0.0,0.0,1.0,0.0],[0,1,2,0,2,3]) &&
      cutAtlas.uvSeamsFrom(atlas,0,[0,2]) && cutAtlas.meshVertices(0)==6 &&
      atlas.meshVertices(0)==4);
float atlasUV[12], localFrame[0];
check(ModelUVLayout.project(cutAtlas,0,0,localFrame) &&
      cutAtlas.exportUV(0,atlasUV) && atlasUV[2]==1.0 &&
      ModelUVLayout.pack(cutAtlas,0,0.1) && cutAtlas.exportUV(0,atlasUV) &&
      atlasUV[0]<0.5 && atlasUV[6]>0.5);
check(ModelUVLayout.project(cutAtlas,0,0,[1.0,0.0,0.0,2.0,0.0,1.0,0.0,3.0,0.0,0.0,1.0,0.0]) &&
      cutAtlas.exportUV(0,atlasUV) && atlasUV[0]==2.0 && atlasUV[1]==3.0);
check(ModelUVLayout.project(cutAtlas,0,1,localFrame) &&
      ModelUVLayout.project(cutAtlas,0,2,localFrame) &&
      ModelUVLayout.project(cutAtlas,0,3,localFrame) &&
      cutAtlas.exportUV(0,atlasUV) && atlasUV[0]>=0.0 && atlasUV[0]<=1.0);
check(!cutAtlas.uvSeamsFrom(atlas,0,[1,3]) && cutAtlas.meshVertices(0)==6 &&
      !ModelUVLayout.pack(cutAtlas,0,0.5));
check(ModelUVLayout.unwrap(cutAtlas,atlas,0,[0,2],pi/2.0,0,localFrame,0.1) &&
      cutAtlas.meshVertices(0)==6 && cutAtlas.exportUV(0,atlasUV) && atlasUV[6]>0.5);
""", 11, path)
        run("model", """
Model3D pbrModel;
check(pbrModel.createBox(1.0,1.0,1.0));
check(pbrModel.setPbrMaterial(0,@(0.25,0.5,0.75),0.5,0.25,@(0.125,0.25,0.5)));
float pbrProperties[6], pbrLighting[8];
check(pbrModel.exportMaterial(0,pbrProperties) && pbrProperties[0]==0.25 &&
      pbrProperties[2]==0.75 && pbrProperties[3]==1.0 && pbrProperties[4]==0.5 &&
      pbrProperties[5]==0.25 && pbrModel.exportMaterialLighting(0,pbrLighting) &&
      pbrLighting[0]==0.125 && pbrLighting[2]==0.5);
check(!pbrModel.setPbrMaterial(0,@(1.0,1.0,1.0),1.25,0.0,@(0.0,0.0,0.0)) &&
      !pbrModel.setPbrMaterial(4,@(1.0,1.0,1.0),0.0,0.0,@(0.0,0.0,0.0)) &&
      pbrModel.exportMaterial(0,pbrProperties) && pbrProperties[4]==0.5);
""", 4, path)
        driver_source = HERE / "model" / "ModelCurveDriver.ck"
        (path / driver_source.name).write_bytes(driver_source.read_bytes())
        run("model", """
@import "KeyframeIO";
@import "./ModelCurveDriver.ck";
class ScaledDriver extends ModelCurveDriver {
    fun float modify(float value, float seconds) { return 2.0*value+seconds; }
}
KeyframeCurve track;
ModelCurveDriver driver;
ScaledDriver scaled;
check(track.add(1.0,2.0,"linear") && track.add(3.0,6.0,"linear") &&
      track.insert(2.0,4.0,"linear") && track.duplicateKey(1,4.0) &&
      track.remove(3) && track.count()==3 && track.valueAt(1.5)==3.0);
check(track.setHandle(0,1,1.0/3.0,0.0) &&
      track.setHandle(1,0,2.0/3.0,0.0) && track.valueAt(1.5)<3.0 &&
      track.clearHandle(0,1) && track.clearHandle(1,0));
check(driver.sample(track,0.0,0)==2.0 && driver.sample(track,0.0,1)==0.0 &&
      driver.sample(track,4.0,1)==8.0);
check(driver.sample(track,3.5,2)==3.0 && driver.sample(track,3.5,3)==5.0 &&
      driver.sample(track,0.5,2)==5.0);
driver.noise(0.25,2.0,42) => float noiseValue;
check(noiseValue>=(-1.0) && noiseValue<=1.0 &&
      noiseValue==driver.noise(0.25,2.0,42) && noiseValue!=driver.noise(0.25,2.0,43));
Model3D driven;
check(driven.createBox(1.0,1.0,1.0) && scaled.translate(driven,0,track,1.5,0) &&
      driven.x()==7.5 && !scaled.translate(driven,0,track,1.5,4) && driven.x()==7.5);
""", 6, path)
        schedule_source = HERE / "model" / "ModelClipSchedule.ck"
        (path / schedule_source.name).write_bytes(schedule_source.read_bytes())
        library_source = HERE / "model" / "ModelClipLibrary.ck"
        (path / library_source.name).write_bytes(library_source.read_bytes())
        run("model", """
@import "KeyframeIO";
@import "./ModelClipSchedule.ck";
@import "./ModelClipLibrary.ck";
Model3D rig;
check(rig.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      rig.setSkin(0,2,[1.0,0.0,0.0,1.0,1.0,0.0]) &&
      rig.setBoneParent(0,1,0) && rig.bones(0)==2 && rig.boneParent(0,1)==0);
float rigPose[9];
check(rig.setBonePose(0,0,1.0,0.0,0.0,0.0,0.0,0.0) &&
      rig.exportPosedVertices(0,rigPose) && rigPose[0]==1.0 && rigPose[3]==2.0 &&
      rig.vertexAt(0,0,0)==0.0 && rig.resetPose(0));
check(rig.addAnimation(0,"travel",[0.0,1.0],
      [0.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0,
       2.0,0.0,0.0,0.0,0.0,0.0, 0.0,1.0,0.0,0.0,0.0,90.0])==0 &&
      rig.addAnimation(0,"hold",[0.0,1.0],
      [10.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0,
       10.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0])==1);
ModelClipSchedule schedule;
check(schedule.add(0,0.0,2.0,0.0,1.0,1)==0 && schedule.add(1,1.0,1.5,0.0,1.0,0)==1 &&
      schedule.append(0,0.5,0.25,1.0,0)==2);
check(schedule.apply(rig,0.25,0.5) && rig.exportPosedVertices(0,rigPose) && rigPose[0]==0.5);
check(schedule.apply(rig,1.25,0.5) && rig.exportPosedVertices(0,rigPose) && rigPose[0]==5.25);
check(schedule.apply(rig,2.5,0.5) && rig.exportPosedVertices(0,rigPose) && rigPose[0]==0.5 &&
      !schedule.apply(rig,3.0,0.5) && rig.exportPosedVertices(0,rigPose) && rigPose[0]==0.5);
rig.boneNodeIndex(0,0) => int bvhRoot;
check(bvhRoot>=0 && rig.saveBvh(bvhRoot,0,4.0,"rig-motion.bvh") &&
      !rig.saveBvh(bvhRoot,0,4.0,"rig-motion.bvh"));
Model3D bvhMotion;
float bvhMatrix[16];
check(bvhMotion.load("rig-motion.bvh") && bvhMotion.animations()==1 &&
      bvhMotion.nodes()>=2 && bvhMotion.sampleAnimation(0,0.5,0) &&
      bvhMotion.exportNodeLocalMatrix(0,bvhMatrix) && Math.fabs(bvhMatrix[3]-1.0)<0.0001);
check(bvhMotion.nodeParent(1)==0 && bvhMotion.exportNodeLocalMatrix(1,bvhMatrix) &&
      Math.fabs(bvhMatrix[0]-Math.sqrt(0.5))<0.0001 && Math.fabs(bvhMatrix[7]-0.5)<0.0001);
Model3D reusableMotion;
check(reusableMotion.copyFrom(bvhMotion) && reusableMotion.sampleAnimation(0,0.75,0) &&
      reusableMotion.exportNodeLocalMatrix(0,bvhMatrix) && Math.fabs(bvhMatrix[3]-1.5)<0.0001 &&
      bvhMotion.exportNodeLocalMatrix(0,bvhMatrix) && Math.fabs(bvhMatrix[3]-1.0)<0.0001);
ModelClipLibrary library;
check(library.add("walk",bvhMotion,0) && !library.add("walk",rig,0) &&
      library.add("hold",rig,1) && bvhMotion.createBox(1.0,1.0,1.0));
check(library.sample(reusableMotion,"walk",0.75,0) &&
      reusableMotion.exportNodeLocalMatrix(0,bvhMatrix) && Math.fabs(bvhMatrix[3]-1.5)<0.0001);
check(library.remove("walk") && !library.sample(reusableMotion,"walk",0.5,0) &&
      library.sample(reusableMotion,"hold",0.5,0) &&
      reusableMotion.exportPosedVertices(0,rigPose) && rigPose[0]==10.0);
""", 14, path)
        ik_source = HERE / "model" / "ModelPlanarIK.ck"
        (path / ik_source.name).write_bytes(ik_source.read_bytes())
        run("model", """
@import "./ModelPlanarIK.ck";
Model3D rig;
check(rig.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      rig.setSkin(0,3,[1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0]) &&
      rig.setBoneParent(0,2,1) && rig.setBoneParent(0,1,0) &&
      rig.setBonePose(0,1,1.0,0.0,0.0,0.0,0.0,0.0) &&
      rig.setBonePose(0,2,1.0,0.0,0.0,0.0,0.0,0.0));
int tip;
rig.boneNodeIndex(0,2) => tip;
float matrix[16];
check(ModelPlanarIK.solve(rig,0,2,@(1.0,1.0),1,@(-180.0,180.0),@(0.0,180.0)) &&
      rig.exportNodeWorldMatrix(tip,matrix) && Math.fabs(matrix[3]-1.0)<0.00001 &&
      Math.fabs(matrix[7]-1.0)<0.00001);
check(!ModelPlanarIK.solve(rig,0,2,@(1.0,1.0),-1,@(-180.0,180.0),@(0.0,180.0)) &&
      !ModelPlanarIK.solve(rig,0,2,@(3.0,0.0),1,@(-180.0,180.0),@(-180.0,180.0)) &&
      rig.exportNodeWorldMatrix(tip,matrix) && Math.fabs(matrix[3]-1.0)<0.00001 &&
      Math.fabs(matrix[7]-1.0)<0.00001);
check(ModelPlanarIK.solve(rig,0,2,@(1.0,-1.0),-1,@(-180.0,180.0),@(-180.0,0.0)) &&
      rig.exportNodeWorldMatrix(tip,matrix) && Math.fabs(matrix[3]-1.0)<0.00001 &&
      Math.fabs(matrix[7]+1.0)<0.00001);
check(rig.solveIK(0,0,2,@(0.7,0.8,0.6),128,0.0001) &&
      rig.exportNodeWorldMatrix(tip,matrix) &&
      (@(matrix[3],matrix[7],matrix[11])-@(0.7,0.8,0.6)).magnitude()<0.00011);
check(!rig.solveIK(0,0,2,@(4.0,0.0,0.0),16,0.0001) &&
      !rig.solveIK(0,2,0,@(0.0,0.0,0.0),16,0.0001) &&
      rig.exportNodeWorldMatrix(tip,matrix) &&
      (@(matrix[3],matrix[7],matrix[11])-@(0.7,0.8,0.6)).magnitude()<0.00011);
check(!rig.solveIK(0,0,2,@(1.0,0.0,1.0),128,0.0001,[0.0,30.0]) &&
      !rig.solveIK(0,0,2,@(1.0,0.0,1.0),128,0.0001,[180.0]) &&
      rig.exportNodeWorldMatrix(tip,matrix) &&
      (@(matrix[3],matrix[7],matrix[11])-@(0.7,0.8,0.6)).magnitude()<0.00011);
check(rig.solveIK(0,0,2,@(1.0,0.0,1.0),128,0.0001,[0.0,95.0]) &&
      rig.exportNodeWorldMatrix(tip,matrix) &&
      (@(matrix[3],matrix[7],matrix[11])-@(1.0,0.0,1.0)).magnitude()<0.00011);
check(rig.exportNodeLocalMatrix(rig.boneNodeIndex(0,0),matrix) &&
      Math.fabs(matrix[0]-1.0)<0.00001 && Math.fabs(matrix[5]-1.0)<0.00001 &&
      Math.fabs(matrix[10]-1.0)<0.00001);
""", 9, path)
        shapes_source = HERE / "model" / "ModelShapeKeys.ck"
        (path / shapes_source.name).write_bytes(shapes_source.read_bytes())
        run("model", """
@import "./ModelShapeKeys.ck";
Model3D shapeBase, faceKey, correction, shapeResult, wrongOrder;
check(shapeBase.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      faceKey.displaceFrom(shapeBase,0,[@(0.0,0.0,1.0),@(0.0,0.0,0.0),@(0.0,0.0,0.0)],1.0) &&
      correction.displaceFrom(shapeBase,0,[@(0.0,1.0,0.0),@(0.0,0.0,0.0),@(0.0,0.0,0.0)],1.0));
check(ModelShapeKeys.relative(shapeResult,shapeBase,0,[faceKey,correction],[0,0],[0.5,0.25]) &&
      shapeResult.vertexAt(0,0,1)==0.25 && shapeResult.vertexAt(0,0,2)==0.5 &&
      shapeBase.vertexAt(0,0,2)==0.0);
check(ModelShapeKeys.absolute(shapeResult,shapeBase,0,[faceKey,correction],[0,0],[0.0,2.0],0.5) &&
      shapeResult.vertexAt(0,0,1)==0.25 && shapeResult.vertexAt(0,0,2)==0.75);
check(wrongOrder.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,2,1]) &&
      !ModelShapeKeys.relative(shapeResult,shapeBase,0,[wrongOrder],[0],[1.0]) &&
      shapeResult.vertexAt(0,0,2)==0.75);
float shapedPose[9], basePose[9];
check(shapeBase.setSkin(0,1,[1.0,1.0,1.0]) &&
      shapeBase.setBonePose(0,0,0.0,0.0,0.0,0.0,0.0,90.0) &&
      ModelShapeKeys.relative(shapeResult,shapeBase,0,[correction],[0],[0.5]) &&
      shapeResult.bones(0)==1 && shapeResult.vertexAt(0,0,1)==0.5 &&
      shapeResult.exportPosedVertices(0,shapedPose) &&
      Math.fabs(shapedPose[0]+0.5)<0.00001 && Math.fabs(shapedPose[1])<0.00001 &&
      shapeBase.exportPosedVertices(0,basePose) && Math.fabs(basePose[0])<0.00001);
""", 5, path)
        run_chugl_probes(path, {
            "chugl_model_polygon_test.ck": 10,
            "chugl_model_texture_maps_test.ck": 4,
            "chugl_model_scene_optics_test.ck": 6,
            "chugl_model_pbr_id_test.ck": 7,
        })


def music_symbolic():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "music" / "symbolic_score_test.ck"
        score = (script.parent / "MusicScore.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./MusicScore.ck"', f'"{score}"', 1)
        run("music", source, 18, pathlib.Path(directory))


def music_exchange():
    with tempfile.TemporaryDirectory() as directory:
        scripts = HERE / "music"
        source = (scripts / "music_exchange_test.ck").read_text(encoding="utf-8")
        for name in ("MusicScoreXml.ck", "MusicScoreMidi.ck"):
            source = source.replace(f'"./{name}"', f'"{(scripts / name).as_posix()}"', 1)
        run("music", source, 15, pathlib.Path(directory))


def text_folio():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "text" / "text_folio_test.ck"
        layout = (script.parent / "TextFolioLayout.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./TextFolioLayout.ck"', f'"{layout}"', 1)
        run("text", source, 15, pathlib.Path(directory))

def text_layout_typography():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "text" / "text_layout_typography_test.ck"
        layout = (script.parent / "TextFolioLayout.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./TextFolioLayout.ck"', f'"{layout}"', 1)
        run("text", source, 12, pathlib.Path(directory))



def text_paragraph_flow():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "text" / "text_paragraph_flow_test.ck"
        notes = (script.parent / "TextFolioNotes.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./TextFolioNotes.ck"', f'"{notes}"', 1)
        run("text", source, 13, pathlib.Path(directory))


def text_table_image():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "text" / "text_table_image_test.ck"
        images = (script.parent / "TextFolioImage.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./TextFolioImage.ck"', f'"{images}"', 1)
        run("text", source, 13, pathlib.Path(directory))


def text_pdf_publication():
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        script = HERE / "text" / "text_pdf_publication_test.ck"
        source = script.read_text(encoding="utf-8")
        for adapter in ("Image", "Palette", "Index"):
            name = f"TextFolio{adapter}.ck"
            source = source.replace(f'"./{name}"', f'"{(script.parent / name).as_posix()}"', 1)
        (folder / "swatches.gpl").write_text(
            "GIMP Palette\nName: Test\n0 255 0 green\n255 0 0 red\n", encoding="ascii")
        run("text", source, 12, folder)
        # Cairo can store page, outline and annotation objects in compressed streams.
        import re
        import zlib

        def pdf_objects(name):
            data = (folder / name).read_bytes()
            streams = re.findall(
                rb"<<\s*/Type /ObjStm\b[^>]*>>\s*stream\r?\n(.*?)\r?\nendstream", data, re.S)
            return data + b"\n".join(zlib.decompress(payload) for payload in streams)

        partial = pdf_objects("selection.pdf")
        complete = pdf_objects("complete.pdf")
        paths = pdf_objects("outlines.pdf")
        assert b"/Count 2" in partial and b"/Count 3" in complete
        assert b"/Count 1" in paths and b"/FontFile" not in paths
        assert b"/FontFile" in partial and b"/FlateDecode" in partial
        assert re.search(rb"/BaseFont\s*/[A-Z]{6}\+", partial)
        assert re.search(rb"/Rect\s*\[\s*3\s+69\s+27\s+78\s*\]", partial)
        assert b"/Outlines" in partial and b"Details" in partial and b"Appendix" in partial
        assert partial.count(b"/Subtype /Link") == 2 and b"https://example.test/a?x=1" in partial
        assert not (folder / "too-small.pdf").exists() and not (folder / "invalid-link.pdf").exists()


def text_folio_codes():
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        script = HERE / "text" / "text_folio_codes_test.ck"
        source = script.read_text(encoding="utf-8").replace(
            '"./FolioCode.ck"', f'"{(script.parent / "FolioCode.ck").as_posix()}"', 1)
        run("text", source, 5, folder)
        assert (folder / "barcode.svg").stat().st_size > 100
        assert (folder / "qr.svg").stat().st_size > 100


def text_folio_final():
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        script = HERE / "text" / "text_folio_final_test.ck"
        source = script.read_text(encoding="utf-8")
        for name in ("FolioBatch.ck", "FolioGraphics.ck", "TextFolioPalette.ck",
                     "TextFolioLayout.ck"):
            source = source.replace(f'"./{name}"', f'"{(script.parent / name).as_posix()}"', 1)
        run("text", source, 9, folder)
        assert (folder / "original.ckfolio").read_bytes() == (folder / "restored.ckfolio").read_bytes()
        assert (folder / "record.pdf").read_bytes().startswith(b"%PDF-")
        assert not (folder / "rejected.svg").exists()


def video_timeline():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "video" / "video_timeline_test.ck"
        timeline = (script.parent / "VideoTimeline.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./VideoTimeline.ck"', f'"{timeline}"', 1)
        run("video", source, 12, pathlib.Path(directory))


def video_timeline_edit():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "video" / "video_timeline_edit_test.ck"
        editor = (script.parent / "VideoTimelineEdit.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./VideoTimelineEdit.ck"', f'"{editor}"', 1)
        run("video", source, 12, pathlib.Path(directory))


def video_timeline_sync():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "video" / "video_timeline_sync_test.ck"
        source = script.read_text(encoding="utf-8")
        for name in ("VideoTimelineSync.ck", "VideoTimelineRetime.ck"):
            source = source.replace(f'"./{name}"', f'"{(script.parent / name).as_posix()}"', 1)
        run("video", source, 12, pathlib.Path(directory))


def video_timeline_composite():
    with tempfile.TemporaryDirectory() as directory:
        script = HERE / "video" / "video_timeline_composite_test.ck"
        adapter = (script.parent / "VideoTimelineComposite.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./VideoTimelineComposite.ck"', f'"{adapter}"', 1)
        run("video", source, 13, pathlib.Path(directory))


def raster_layer_effects():
    script = HERE / "raster" / "raster_layer_effects_test.ck"
    with tempfile.TemporaryDirectory() as directory:
        run("raster", script.read_text(encoding="utf-8"), 8, pathlib.Path(directory))


def capture_transport_integration():
    script = HERE / "transport" / "capture_transport_test.ck"
    adapter = (HERE / "audio" / "AudioWaveRecording.ck").as_posix()
    source = script.read_text(encoding="utf-8").replace('"../audio/AudioWaveRecording.ck"', f'"{adapter}"', 1)
    with tempfile.TemporaryDirectory() as directory:
        run("transport", source, 13, pathlib.Path(directory))


def audio_file_exchange():
    import struct

    script = HERE / "audio" / "audio_file_exchange_test.ck"
    adapter = (script.parent / "AudioWaveFileExport.ck").as_posix()
    source = script.read_text(encoding="utf-8").replace('"./AudioWaveFileExport.ck"', f'"{adapter}"', 1)
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        run("audio", source, 14, folder)
        data = (folder / "source.wav").read_bytes()
        offset = 12
        while offset + 8 <= len(data):
            tag, size = struct.unpack_from("<4sI", data, offset)
            offset += 8
            if tag == b"cue ":
                assert struct.unpack_from("<I", data, offset)[0] == 2
                for index, frame in enumerate((17, 200)):
                    cue = struct.unpack_from("<II4sIII", data, offset + 4 + 24 * index)
                    assert cue[2] == b"data" and cue[5] == frame, cue
                break
            offset += size + (size & 1)
        else:
            raise AssertionError("Missing WAV cue chunk")


def raster_file_layers():
    import struct
    import zlib

    def layer(name, x, y, width, height, blend, rgba):
        area = width * height
        rect = struct.pack(">4iH", y, x, y + height, x + width, 4)
        channels = b"".join(struct.pack(">hI", channel, area + 2) for channel in (0, 1, 2, -1))
        label = bytes((len(name),)) + name
        label += b"\0" * (-len(label) % 4)
        extra = bytes(8) + label
        record = rect + channels + b"8BIM" + blend + bytes((255, 0, 0, 0))
        record += struct.pack(">I", len(extra)) + extra
        data = b"".join(bytes(2) + bytes((value,)) * area for value in rgba)
        return record, data

    source = (HERE / "raster" / "raster_file_layers_test.ck").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        top, top_data = layer(b"Top", 1, 1, 2, 2, b"mul ", (0, 0, 255, 255))
        bottom, bottom_data = layer(b"Base", 0, 0, 4, 4, b"norm", (255, 0, 0, 255))
        info = struct.pack(">h", 2) + top + bottom + top_data + bottom_data
        layers = struct.pack(">I", len(info)) + info + bytes(4)
        header = b"8BPS" + struct.pack(">H6xHIIHH", 1, 3, 4, 4, 8, 3)
        (folder / "layers.psd").write_bytes(
            header + bytes(8) + struct.pack(">I", len(layers)) + layers +
            bytes(2) + bytes((255,)) * 16 + bytes(32))
        (folder / "bad.psd").write_bytes(b"8BPS")
        (folder / "broken.png").write_bytes(b"\x89PNG\r\n\x1a\n")
        def chunk(tag, data):
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
        (folder / "disguised.bin").write_bytes(
            b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 6, 0, 0, 0)) +
            chunk(b"IDAT", zlib.compress(bytes((0, 255, 0, 0, 255)))) + chunk(b"IEND", b""))
        run("raster", source, 7, folder)


def raster_file_metadata():
    import struct

    source = (HERE / "raster" / "raster_file_metadata_test.ck").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        # Little-endian RGB TIFF with two pixels and orientation RightTop.
        tags = [(256, 4, 1, 2), (257, 4, 1, 1), (258, 3, 3, 146),
                (259, 3, 1, 1), (262, 3, 1, 2), (273, 4, 1, 152),
                (274, 3, 1, 6), (277, 3, 1, 3), (278, 4, 1, 1),
                (279, 4, 1, 6), (284, 3, 1, 1)]
        header = b"II" + struct.pack("<HIH", 42, 8, len(tags))
        directory_bytes = b"".join(struct.pack("<HHII", *tag) for tag in tags)
        (folder / "rotated.tif").write_bytes(
            header + directory_bytes + struct.pack("<IHHH", 0, 8, 8, 8) +
            bytes((255, 0, 0, 0, 0, 255)))
        run("raster", source, 7, folder)


def raster_file_sequences():
    source = (HERE / "raster" / "raster_file_sequences_test.ck").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as directory:
        run("raster", source, 5, pathlib.Path(directory))


def video_timeline_final():
    script = HERE / "video" / "video_timeline_final_test.ck"
    source = script.read_text(encoding="utf-8")
    for adapter in ("VideoFrameChain.ck", "VideoTimelineBatch.ck"):
        source = source.replace(f'"./{adapter}"', f'"{(script.parent / adapter).as_posix()}"', 1)
    with tempfile.TemporaryDirectory() as directory:
        run("video", source, 10, pathlib.Path(directory))


def video_timeline_export():
    script = HERE / "video" / "video_timeline_export_test.ck"
    source = script.read_text(encoding="utf-8")
    for relative in ("./VideoTimelineExport.ck", "../audio/AudioWaveSpatial.ck",
                     "../audio/AudioWaveEffects.ck", "../audio/AudioWaveEqualizer.ck"):
        source = source.replace(f'"{relative}"', f'"{(script.parent / relative).resolve().as_posix()}"', 1)
    with tempfile.TemporaryDirectory() as directory:
        run("video", source, 13, pathlib.Path(directory))


def video_frame_graphics():
    script = HERE / "video" / "video_frame_graphics_test.ck"
    source = script.read_text(encoding="utf-8")
    for relative in ("./VideoCaptionCue.ck", "./VideoTimelineSync.ck", "../audio/AudioWaveDynamics.ck"):
        source = source.replace(f'"{relative}"', f'"{(script.parent / relative).resolve().as_posix()}"', 1)
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        captions = folder / "source.srt"
        captions.write_text("1\n00:00:00,100 --> 00:00:00,900\nHello\nWorld\n", encoding="utf-8")
        (folder / "precision.srt").write_text(
            "1\n00:00:00,103 --> 00:00:00,907\nPrecise\n", encoding="utf-8")
        (folder / "styled.ass").write_text(
            "[Script Info]\nScriptType: v4.00+\n\n[Events]\n"
            "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
            "Dialogue: 0,0:00:00.10,0:00:00.90,Custom,,0,0,0,,Styled\n", encoding="utf-8")
        (folder / "title.curve").write_text("0 0 linear\n2 1 linear\n", encoding="ascii")
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i",
                        "color=c=black:s=16x16:r=10:d=1", "-i", str(captions),
                        "-c:v", "ffv1", "-c:s", "srt", str(folder / "embedded.mkv")],
                       check=True, timeout=30)
        run("video", source, 19, folder)


def video_frame_temporal():
    script = HERE / "video" / "video_frame_temporal_test.ck"
    source = script.read_text(encoding="utf-8")
    for adapter in ("VideoFrameHistory.ck", "VideoFrameMotion.ck"):
        source = source.replace(f'"./{adapter}"', f'"{(script.parent / adapter).as_posix()}"', 1)
    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        (folder / "matte.curve").write_text("0 0 linear\n2 1 linear\n", encoding="ascii")
        run("video", source, 30, folder)


def video_frame_effects():
    import itertools

    with tempfile.TemporaryDirectory() as directory:
        folder = pathlib.Path(directory)
        script = HERE / "video" / "video_frame_effects_test.ck"
        adapter = (script.parent / "VideoFrameEffects.ck").as_posix()
        source = script.read_text(encoding="utf-8").replace('"./VideoFrameEffects.ck"', f'"{adapter}"', 1)
        cells = list(itertools.product(range(2), repeat=3))
        blue_fast = "".join(f"{b} {r} {g}\n" for r,g,b in cells)
        red_fast = "".join(f"{b} {r} {g}\n" for b,g,r in cells)
        (folder / "map.cube").write_text("LUT_3D_SIZE 2\n" + red_fast, encoding="ascii")
        (folder / "map.dat").write_text("3DLUTSIZE 2\n" + blue_fast, encoding="ascii")
        (folder / "map.3dl").write_text(
            "0 1023\n" + "".join(f"{b*4096} {r*4096} {g*4096}\n" for r,g,b in cells), encoding="ascii")
        (folder / "map.m3d").write_text(
            "in 8\nout 256\nvalues b r g\n" +
            "".join(f"{g*255} {b*255} {r*255}\n" for r,g,b in cells), encoding="ascii")
        (folder / "one.cube").write_text("LUT_1D_SIZE 2\n1 1 1\n0 0 0\n", encoding="ascii")
        (folder / "invalid.cube").write_text("LUT_3D_SIZE 2\n0 0 0\n", encoding="ascii")
        run("video", source, 14, folder)


if __name__ == "__main__":
    groups = {"text-folio": text_folio, "text-layout-typography": text_layout_typography, "text-paragraph-flow": text_paragraph_flow, "text-table-image": text_table_image, "text-pdf-publication": text_pdf_publication, "text-folio-codes": text_folio_codes, "text-folio-final": text_folio_final, "video-timeline": video_timeline, "video-timeline-edit": video_timeline_edit, "video-timeline-sync": video_timeline_sync, "video-timeline-composite": video_timeline_composite, "video-frame-effects": video_frame_effects, "video-frame-temporal": video_frame_temporal, "video-frame-graphics": video_frame_graphics, "video-timeline-export": video_timeline_export, "video-timeline-final": video_timeline_final, "raster-file-sequences": raster_file_sequences, "raster-file-metadata": raster_file_metadata, "raster-file-layers": raster_file_layers, "audio-file-exchange": audio_file_exchange, "capture-transport-integration": capture_transport_integration, "raster-layer-effects": raster_layer_effects, "music-exchange": music_exchange, "music-symbolic": music_symbolic, "model-topology": model_topology, "model-primitives": model_primitives, "model-scene-copy": model_scene_copy, "legacy": legacy, "text-core": text_core, "text-recent": text_recent, "text-page-breaks": text_page_breaks, "text-page-furniture": text_page_furniture, "text-page-numbers": text_page_numbers, "text-split-paragraphs": text_split_paragraphs, "text-split-tables": text_split_tables, "text-frame-foundation": text_frame_foundation, "text-frame-flow": text_frame_flow, "text-frame-mixed": text_frame_mixed, "text-frame-render": text_frame_render, "text-frame-native": text_frame_native, "text-accessibility": text_accessibility, "text-flow-txt": text_flow_txt, "text-flow-interop": text_flow_interop, "text-flow-performance": text_flow_performance, "text-flow-consolidation": text_flow_consolidation, "text-flow-hit-test": text_flow_hit_test, "text-flow-selection": text_flow_selection, "text-flow-edit": text_flow_edit, "text-flow-styled-edit": text_flow_styled_edit, "text-flow-edit-consolidation": text_flow_edit_consolidation, "vector-document-foundation": vector_document_foundation, "vector-document-properties": vector_document_properties, "vector-document-persistence": vector_document_persistence, "vector-object-hierarchy": vector_object_hierarchy, "vector-node-transfer": vector_node_transfer, "vector-hierarchy-transform": vector_hierarchy_transform, "vector-local-hierarchy-transforms": vector_local_hierarchy_transforms, "vector-path-segments": vector_path_segments, "vector-closed-path-nodes": vector_closed_path_nodes, "vector-persistent-node-modes": vector_persistent_node_modes, "vector-bezier-tangents": vector_bezier_tangents, "vector-primitive-paths": vector_primitive_paths, "vector-parametric-primitives": vector_parametric_primitives, "vector-advanced-paint": vector_advanced_paint, "vector-gradient-paint": vector_gradient_paint, "vector-gradient-resources": vector_gradient_resources, "vector-gradient-editing": vector_gradient_editing, "vector-progressive-repeater": vector_progressive_repeater, "vector-path-modifiers": vector_path_modifiers, "vector-offset-inflate": vector_offset_inflate, "vector-path-morphing": vector_path_morphing, "vector-path-masks": vector_path_masks, "vector-mask-consolidation": vector_mask_consolidation, "vector-editable-masks": vector_editable_masks, "vector-layer-foundation": vector_layer_foundation, "vector-hierarchy-names": vector_hierarchy_names, "vector-compositions": vector_compositions, "vector-composition-consolidation": vector_composition_consolidation, "vector-temporal-sampling": vector_temporal_sampling, "vector-keyframe-integration": vector_keyframe_integration, "vector-paint-curves": vector_paint_curves, "vector-gradient-curves": vector_gradient_curves, "vector-radial-focus": vector_radial_focus, "vector-mask-parameter-curves": vector_mask_parameter_curves, "vector-mask-morph-curves": vector_mask_morph_curves, "vector-modifier-chain": vector_modifier_chain, "vector-modifier-curves": vector_modifier_curves, "vector-live-repeater": vector_live_repeater, "vector-repeater-curves": vector_repeater_curves, "vector-path-morph-curves": vector_path_morph_curves, "vector-bezier-curve-persistence": vector_bezier_curve_persistence, "vector-motion-path": vector_motion_path, "vector-hierarchy-precompose": vector_hierarchy_precompose, "vector-integration-recovery": vector_integration_recovery, "vector-integration-recovery-next": vector_integration_recovery_next, "vector-trace-contour-recovery": vector_trace_contour_recovery, "vector-shared-linked-recovery": vector_shared_linked_recovery, "vector-font-interop-recovery": vector_font_interop_recovery, "vector-final-consolidation": vector_final_consolidation, "vector-text-outlines": vector_text_outlines, "vector-embedded-images": vector_embedded_images, "vector-temporal-export": vector_temporal_export, "vector-layout-alignment": vector_layout_alignment, "vector-raster-tracing": vector_raster_tracing, "vector-shared-resources": vector_shared_resources, "vector-smil-export": vector_smil_export, "vector-lottie-tgs": vector_lottie_tgs, "vector-android-drawable": vector_android_drawable, "vector-animated-raster": vector_animated_raster, "vector-resource-recovery": vector_resource_recovery, "vector-shape-edit": vector_shape_edit, "vector-shape-transform": vector_shape_transform, "vector-shape-style": vector_shape_style, "vector-shape-group": vector_shape_group, "vector-editable-svg": vector_editable_svg, "midi-capture-events": midi_capture_events, "midi-capture-save": midi_capture_save, "midi-capture-session": midi_capture_session, "text-capture-unicode": text_capture_unicode, "text-capture-integration": text_capture_integration, "raster-capture-foundation": raster_capture_foundation, "raster-camera-capture": raster_camera_capture, "raster-screen-capture": raster_screen_capture, "raster-capture-image": raster_capture_image, "raster-capture-consolidation": raster_capture_consolidation, "video-camera-session": video_camera_session, "video-screen-recording": video_screen_recording, "video-audio-capture": video_audio_capture, "video-av-recording": video_av_recording, "video-capture-consolidation": video_capture_consolidation, "video-opengl-framebuffer": video_opengl_framebuffer, "video-chugl-texture": video_chugl_texture, "video-offscreen-render": video_offscreen_render, "video-indexed-av": video_indexed_av, "video-graphics-consolidation": video_graphics_consolidation, "transport-framing": transport_framing, "transport-loopback": transport_loopback, "transport-session": transport_session, "transport-endpoints": transport_endpoints, "transport-consolidation": transport_consolidation, "transport-pcm": transport_pcm, "transport-pcm-stream": transport_pcm_stream, "transport-pcm-buffer": transport_pcm_buffer, "transport-midi": transport_midi, "transport-audio-midi": transport_audio_midi, "transport-raster": transport_raster, "transport-raster-stream": transport_raster_stream, "transport-vector": transport_vector, "transport-model": transport_model, "transport-graphics": transport_graphics, "transport-video-frame": transport_video_frame, "transport-video-stream": transport_video_stream, "transport-video-buffer": transport_video_buffer, "transport-audio-video": transport_audio_video, "transport-av-consolidation": transport_av_consolidation, "transport-text": transport_text, "transport-text-fragments": transport_text_fragments, "transport-text-buffer": transport_text_buffer, "transport-heterogeneous": transport_heterogeneous, "transport-raster-lossless": transport_raster_lossless, "transport-raster-png": transport_raster_png, "transport-raster-photo": transport_raster_photo, "transport-raster-compressed-fragments": transport_raster_compressed_fragments, "transport-raster-auto": transport_raster_auto, "transport-video-auto-fragments": transport_video_auto_fragments, "transport-video-high-resolution": transport_video_high_resolution, "transport-video-intraframe": transport_video_intraframe, "transport-video-interframe": transport_video_interframe, "transport-video-consolidation": transport_video_consolidation, "transport-mesh-attributes": transport_mesh_attributes, "transport-model-materials": transport_model_materials, "transport-scene-nodes": transport_scene_nodes, "transport-model-animation": transport_model_animation, "transport-model-fragments": transport_model_fragments, "transport-final-consolidation": transport_final_consolidation, "geometry-guides": geometry_guides, "geometry-transforms": geometry_transforms, "geometry-deformation": geometry_deformation, "geometry-raster-warp": geometry_raster_warp, "geometry-projection": geometry_projection, "geometry-vector-paths": geometry_vector_paths, "geometry-path-operations": geometry_path_operations, "geometry-selection-paths": geometry_selection_paths, "analysis-numeric": analysis_numeric, "analysis-raster": analysis_raster, "color-conversions": color_conversions, "color-indexed": color_indexed, "value-curves": value_curves, "resource-primitives": resource_primitives, "file-state": file_state, "state-cache": state_cache, "structural-validation": structural_validation, "keyframe-advanced": keyframe_advanced, "keyframe-bezier": keyframe_bezier, "keyframe-controls": keyframe_controls, "keyframe-envelope": keyframe_envelope, "keyframe-multicomponent": keyframe_multicomponent, "keyframe-motion-path": keyframe_motion_path, "keyframe-sequence": keyframe_sequence, "keyframe-integration": keyframe_integration, "raster-canvas-buffer": raster_canvas_buffer, "raster-trim-thumbnail": raster_trim_thumbnail, "raster-layer-model": raster_layer_model, "raster-layer-groups": raster_layer_groups, "raster-layer-render": raster_layer_render, "raster-layer-consolidation": raster_layer_consolidation, "raster-blend-modes": raster_blend_modes, "raster-layer-blend": raster_layer_blend, "raster-channels": raster_channels, "raster-layer-masks": raster_layer_masks, "raster-selections": raster_selections, "raster-vector-path-bridge": raster_vector_path_bridge, "raster-brush-strokes": raster_brush_strokes, "raster-brush-dynamics": raster_brush_dynamics, "raster-smudge-ink": raster_smudge_ink, "raster-pattern-fill": raster_pattern_fill, "raster-gradient-fill": raster_gradient_fill, "raster-clone-selection": raster_clone_selection, "raster-local-retouch": raster_local_retouch, "raster-tonal-adjustments": raster_tonal_adjustments, "raster-chromatic-adjustments": raster_chromatic_adjustments, "raster-auto-tone": raster_auto_tone, "raster-spatial-filters": raster_spatial_filters, "raster-aperture-filters": raster_aperture_filters, "raster-transform-denoise": raster_transform_denoise, "raster-procedural-noise": raster_procedural_noise, "raster-procedural-patterns": raster_procedural_patterns, "raster-geometric-distortions": raster_geometric_distortions, "raster-optical-distortions": raster_optical_distortions, "raster-lighting-shadows": raster_lighting_shadows, "raster-luminous-effects": raster_luminous_effects, "raster-noise-disturbances": raster_noise_disturbances, "raster-edge-detection": raster_edge_detection, "raster-convolution-morphology": raster_convolution_morphology, "raster-pixel-arithmetic": raster_pixel_arithmetic, "raster-artistic-effects": raster_artistic_effects, "raster-segmentation-stylization": raster_segmentation_stylization, "raster-decorative-effects": raster_decorative_effects, "raster-mapping-projections": raster_mapping_projections, "raster-advanced-remapping": raster_advanced_remapping, "raster-gap-recovery": raster_gap_recovery, "raster-final-consolidation": raster_final_consolidation}
    selected = os.environ.get("MULTIMEDIA_TEST_GROUPS", ",".join(groups)).split(",")
    if not selected or len(set(selected)) != len(selected) or any(g not in groups for g in selected):
        raise SystemExit("Invalid multimedia test groups")
    for group in selected:
        print("SMOKE_GROUP " + group, flush=True)
        groups[group]()
