"""Offline Audio Wave file operations using the project's FFmpeg tools."""

import argparse
from contextlib import ExitStack
from dataclasses import dataclass, field
import json
import math
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory


CODECS = {
    ".flac": "flac", ".mp3": "libmp3lame", ".ogg": "libvorbis",
    ".opus": "libopus", ".aac": "aac", ".m4a": "aac", ".wma": "wmav2",
}
PCM = {".wav": "le", ".aiff": "be", ".aif": "be", ".au": "be"}
TAGS = {"title", "artist", "album", "date", "genre", "comment"}
EXTENDED_TAGS = {"identifier", "description"}


@dataclass
class Export:
    destination: Path
    start: float = 0.0
    end: float | None = None
    rate: int | None = None
    bits: int | None = None
    dither: bool = False
    tags: dict[str, str] = field(default_factory=dict)
    chapters: list[tuple[float, float, str]] | None = None


def probe(path):
    source = Path(path).resolve(strict=True)
    return json.loads(subprocess.run(
        ["ffprobe", "-v", "error", "-protocol_whitelist", "file,pipe",
         "-show_format", "-show_streams", "-show_chapters", "-of", "json", str(source)],
        check=True, capture_output=True, text=True, encoding="utf-8",
    ).stdout)


def chapter_file(path, chapters):
    if len(chapters) > 4096:
        raise ValueError("Too many chapters")
    lines = [";FFMETADATA1"]
    previous_end = 0
    for start, end, title in chapters:
        if not (math.isfinite(start) and math.isfinite(end) and 0 <= start < end <= 1e9):
            raise ValueError("Invalid chapter interval")
        start, end = round(start * 1_000_000), round(end * 1_000_000)
        if start < previous_end or end <= start or any(c in title for c in "\n\r\0"):
            raise ValueError("Chapter intervals must be ordered and separated")
        previous_end = end
        escaped = "".join("\\" + c if c in "\\=;#" else c for c in title)
        lines += ["[CHAPTER]", "TIMEBASE=1/1000000", f"START={start}", f"END={end}", f"title={escaped}"]
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def encode(source, job, directory, staged):
    extension = job.destination.suffix.lower()
    if extension not in CODECS and extension not in PCM:
        raise ValueError(f"Unsupported output extension {extension}")
    if not (math.isfinite(job.start) and job.start >= 0 and
            (job.end is None or math.isfinite(job.end) and job.end > job.start)):
        raise ValueError("Invalid export interval")
    if job.rate is not None and not 1 <= job.rate <= 384000:
        raise ValueError("Invalid sample rate")
    if job.bits is not None and (extension not in PCM or job.bits not in (16, 24, 32)):
        raise ValueError("Bit depth applies to PCM outputs")
    if job.dither and (extension not in PCM or job.bits not in (16, 24)):
        raise ValueError("Dither requires 16- or 24-bit PCM output")
    allowed_tags = TAGS | EXTENDED_TAGS if extension == ".m4a" else TAGS
    if not job.tags.keys() <= allowed_tags or any("\0" in value for value in job.tags.values()):
        raise ValueError("Invalid audio metadata")
    if job.chapters is not None and extension != ".m4a":
        raise ValueError("Chapter editing requires an M4A output")

    args = ["ffmpeg", "-nostdin", "-v", "error", "-n", "-abort_on", "empty_output",
            "-protocol_whitelist", "file,pipe", "-i", str(source)]
    if job.chapters:
        metadata = directory / "chapters.txt"
        chapter_file(metadata, job.chapters)
        args += ["-f", "ffmetadata", "-i", str(metadata)]
    args += ["-map", "0:a:0", "-map_metadata", "0"]
    if job.chapters is not None:
        args += ["-map_chapters", "1" if job.chapters else "-1"]
    elif extension != ".m4a" or job.start or job.end is not None:
        args += ["-map_chapters", "-1"]
    if job.start:
        args += ["-ss", str(job.start)]
    if job.end is not None:
        args += ["-t", str(job.end - job.start)]
    for key, value in job.tags.items():
        args += ["-metadata", f"{key}={value}"]
    if extension == ".m4a" and job.tags.keys() & EXTENDED_TAGS:
        args += ["-movflags", "use_metadata_tags"]
    if extension in PCM:
        bits = job.bits or 24
        args += ["-c:a", f"pcm_s{bits}{PCM[extension]}"]
        if job.dither:
            sample_format = "s16" if bits == 16 else "s32"
            resampler = f"aresample=osf={sample_format}:output_sample_bits={bits}:dither_method=triangular"
            if job.rate is not None:
                resampler += f":osr={job.rate}"
            args += ["-af", resampler]
    else:
        args += ["-c:a", CODECS[extension]]
    if job.rate is not None:
        args += ["-ar", str(job.rate)]
    subprocess.run(args + [str(staged)], check=True)
    if not staged.stat().st_size:
        raise ValueError("The export contains no data")


def export(source, jobs):
    source = Path(source).resolve(strict=True)
    if not source.is_file() or not 1 <= len(jobs) <= 256:
        raise ValueError("Expected a file and one to 256 outputs")
    destinations = [job.destination.absolute() for job in jobs]
    normalized = [os.path.normcase(str(path.resolve())) for path in destinations]
    if len(set(normalized)) != len(jobs) or any(os.path.lexists(path) for path in destinations):
        raise FileExistsError("Output paths must be distinct and new")
    with ExitStack() as stack:
        staged = []
        for job, destination in zip(jobs, destinations):
            directory = Path(stack.enter_context(TemporaryDirectory(dir=destination.parent)))
            path = directory / ("audio" + destination.suffix.lower())
            encode(source, job, directory, path)
            staged.append(path)
        published = []
        try:
            for path, destination in zip(staged, destinations):
                os.link(path, destination)
                published.append((path, destination))
        except OSError:
            for path, destination in published:
                if destination.exists() and destination.samefile(path):
                    destination.unlink()
            raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    read = commands.add_parser("probe")
    read.add_argument("source", type=Path)
    write = commands.add_parser("export")
    write.add_argument("source", type=Path)
    write.add_argument("destinations", type=Path, nargs="+")
    write.add_argument("--start", type=float, default=0.0)
    write.add_argument("--end", type=float)
    write.add_argument("--rate", type=int)
    write.add_argument("--bits", type=int)
    write.add_argument("--dither", action="store_true")
    write.add_argument("--tag", action="append", default=[], metavar="FIELD=VALUE")
    write.add_argument("--chapters", type=Path, help="JSON array of [start, end, title]")
    args = parser.parse_args()
    try:
        if args.command == "probe":
            print(json.dumps(probe(args.source), ensure_ascii=False))
            return
        tags = dict(item.split("=", 1) for item in args.tag)
        chapters = json.loads(args.chapters.read_text(encoding="utf-8")) if args.chapters else None
        export(args.source, [
            Export(path, args.start, args.end, args.rate, args.bits, args.dither, tags, chapters)
            for path in args.destinations
        ])
    except (OSError, ValueError, TypeError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
