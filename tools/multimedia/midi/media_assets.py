"""Package audio and MIDI source files for backup or transfer."""

import argparse
import os
from pathlib import Path
from shutil import copyfileobj
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile


def valid_name(name):
    return bool(name) and name not in {".", ".."} and not any(
        character in name for character in "/\\:\0"
    )


def pack(destination, sources):
    destination = Path(destination).absolute()
    files = list(dict.fromkeys(Path(path).resolve(strict=True) for path in sources))
    if not 1 <= len(files) <= 512 or destination.suffix.lower() != ".zip":
        raise ValueError("Expected one to 512 assets and a ZIP destination")
    if any(not path.is_file() or not valid_name(path.name) for path in files):
        raise ValueError("Assets must be regular files")
    if len({path.name.casefold() for path in files}) != len(files):
        raise ValueError("Assets must have distinct names")
    if os.path.lexists(destination):
        raise FileExistsError(destination)
    with TemporaryDirectory(dir=destination.parent) as temp:
        staged = Path(temp) / "assets.zip"
        with ZipFile(staged, "w", compression=ZIP_DEFLATED) as archive:
            for path in files:
                archive.write(path, path.name)
        os.link(staged, destination)


def restore(source, destination):
    destination = Path(destination).absolute()
    with ZipFile(source) as archive:
        entries = archive.infolist()
        if not 1 <= len(entries) <= 512 or sum(item.file_size for item in entries) > 8 * 1024**3:
            raise ValueError("Unsupported archive size")
        if any(item.is_dir() or not valid_name(item.filename) for item in entries):
            raise ValueError("Expected a flat asset archive")
        if len({item.filename.casefold() for item in entries}) != len(entries):
            raise ValueError("Assets must have distinct names")
        destination.mkdir()
        created = []
        try:
            for item in entries:
                path = destination / item.filename
                with archive.open(item) as source_file, path.open("xb") as target:
                    created.append(path)
                    copyfileobj(source_file, target)
        except Exception:
            for path in created:
                path.unlink()
            destination.rmdir()
            raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    writer = commands.add_parser("pack")
    writer.add_argument("destination", type=Path)
    writer.add_argument("sources", type=Path, nargs="+")
    reader = commands.add_parser("restore")
    reader.add_argument("source", type=Path)
    reader.add_argument("destination", type=Path)
    args = parser.parse_args()
    if args.command == "pack":
        pack(args.destination, args.sources)
    else:
        restore(args.source, args.destination)


if __name__ == "__main__":
    main()
