"""Package a native ChucK build and a CMake-installed chugin directory."""

import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tarfile
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[2]
TARGETS = {
    "windows-x64": "Windows x64. Install the project's MSYS2 UCRT64 packages for ImageMagick coders and FFmpeg.",
    "ubuntu-26.04-x64": "Ubuntu 26.04 x64. Install the libraries listed in runtime-dependencies.txt.",
    "macos-15-intel": "macOS 15 Intel. Install the listed Homebrew libraries with Intel Homebrew.",
}
REQUIRED = {
    "AudioIO", "KeyframeIO", "MediaAnalysis", "MediaGeometry", "MediaTransport",
    "MidiFileIO", "ModelIO", "MusicXMLIO", "RasterIO", "SubtitleIO", "TextIO",
    "VectorIO", "VideoIO",
}


def package(args):
    executable = args.chuck.resolve(strict=True)
    chugins = args.chugins.resolve(strict=True)
    runtime = args.runtime.resolve(strict=True)
    if not re.fullmatch(r"[0-9a-f]{40}", args.revision):
        raise ValueError("Expected the full Git commit SHA")
    if args.version and not re.fullmatch(r"v[0-9][A-Za-z0-9._-]*", args.version):
        raise ValueError("Expected a version tag such as v1.2.3")
    modules = {path.stem for path in chugins.glob("*.chug") if path.is_file()}
    if missing := REQUIRED - modules:
        raise ValueError("Missing compiled chugins: " + ", ".join(sorted(missing)))
    windows = args.target == "windows-x64"
    if windows and not list((chugins / "_deps").glob("*.dll")):
        raise ValueError("Windows package needs the staged runtime DLLs")
    if windows and not args.notices:
        raise ValueError("Windows package needs the dependency license directory")

    args.output.mkdir(parents=True, exist_ok=True)
    version = args.version or args.revision[:12]
    name = f"the-great-project-{args.target}-{version}"
    archive = args.output / (name + (".zip" if windows else ".tar.gz"))
    checksum = archive.with_name(archive.name + ".sha256")
    if archive.exists() or checksum.exists():
        raise FileExistsError(f"Package already exists: {archive}")
    with tempfile.TemporaryDirectory(dir=args.output) as work:
        staged = Path(work) / name
        bin_dir = staged / "bin"
        bin_dir.mkdir(parents=True)
        packaged_exe = bin_dir / ("chuck.exe" if windows else "chuck")
        shutil.copy2(executable, packaged_exe)
        shutil.copytree(chugins, staged / "chugins")
        for license_name in ("LICENSE.GPL", "LICENSE.MIT"):
            shutil.copy2(ROOT / license_name, staged)
        if args.notices:
            shutil.copytree(args.notices, staged / "dependency-licenses")
        shutil.copy2(runtime, staged / "runtime-dependencies.txt")
        (staged / "BUILD.txt").write_text(
            f"Target: {args.target}\nVersion: {version}\nCommit: {args.revision}\n"
            f"Chugins: {', '.join(sorted(modules))}\n", encoding="utf-8"
        )
        command = r".\bin\chuck.exe" if windows else "./bin/chuck"
        (staged / "README.txt").write_text(
            "The Great Project for ChucK\n\n"
            f"{TARGETS[args.target]}\n\n"
            "Run these commands from the extracted directory.\n\n"
            f"  {command} --chugin-path-user:chugins --chugin-path-packages: --chugin-probe\n"
            f"  {command} --chugin-path-user:chugins --chugin-path-packages: your-script.ck\n\n"
            "See runtime-dependencies.txt for library setup and build versions.\n",
            encoding="utf-8",
        )
        probe_dir = Path(work) / "probe"
        probe_dir.mkdir()
        probe_source = probe_dir / "package-probe.ck"
        probe_source.write_text(
            "".join(f'@import "{module}";\n' for module in sorted(REQUIRED))
            + '<<< "PACKAGE PROBE PASS" >>>;\n', encoding="utf-8"
        )
        probe = subprocess.run(
            [packaged_exe.resolve(), "--silent", "--chugin-path-system:",
             f"--chugin-path-user:{(staged / 'chugins').resolve().as_posix()}", "--chugin-path-packages:",
             probe_source.name],
            cwd=probe_dir, env=os.environ.copy(), check=True, capture_output=True, text=True,
        )
        combined = probe.stdout + probe.stderr
        if "PACKAGE PROBE PASS" not in combined:
            raise RuntimeError(f"Packaged ChucK could not import all required chugins:\n{combined}")

        pending = Path(work) / archive.name
        if windows:
            with zipfile.ZipFile(pending, "w", compression=zipfile.ZIP_DEFLATED) as out:
                for file in sorted(staged.rglob("*")):
                    if file.is_file():
                        out.write(file, file.relative_to(staged.parent))
        else:
            with tarfile.open(pending, "w:gz") as out:
                out.add(staged, arcname=name)
        with pending.open("rb") as file:
            digest = hashlib.file_digest(file, "sha256").hexdigest()
        pending.rename(archive)
        checksum.write_text(f"{digest}  {archive.name}\n", encoding="ascii")
    print(archive)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=TARGETS, required=True)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--version", default=os.environ.get("GITHUB_REF_NAME")
                        if os.environ.get("GITHUB_REF_TYPE") == "tag" else None)
    parser.add_argument("--chuck", type=Path, required=True)
    parser.add_argument("--chugins", type=Path, required=True)
    parser.add_argument("--runtime", type=Path, required=True)
    parser.add_argument("--notices", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    package(parser.parse_args())
