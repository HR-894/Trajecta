#!/usr/bin/env python3
"""Package the app-icon PNG set into an ICNS container."""

import argparse
import os
import struct
import sys
import tempfile
from pathlib import Path


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
ICON_ENTRIES = (
    ("icp4", "icon_16x16.png", 16),
    ("icp5", "icon_32x32.png", 32),
    ("icp6", "icon_32x32@2x.png", 64),
    ("ic07", "icon_128x128.png", 128),
    ("ic08", "icon_256x256.png", 256),
    ("ic09", "icon_512x512.png", 512),
    ("ic10", "icon_512x512@2x.png", 1024),
    ("ic11", "icon_16x16@2x.png", 32),
    ("ic12", "icon_32x32@2x.png", 64),
    ("ic13", "icon_128x128@2x.png", 256),
    ("ic14", "icon_256x256@2x.png", 512),
)


def png_dimensions(png: bytes) -> tuple[int, int]:
    """Read width and height from a PNG's IHDR chunk."""
    if len(png) < 24 or not png.startswith(PNG_SIGNATURE):
        raise ValueError("not a valid PNG")
    if png[12:16] != b"IHDR":
        raise ValueError("PNG is missing an IHDR chunk")
    width, height = struct.unpack(">II", png[16:24])
    if width == 0 or height == 0:
        raise ValueError("PNG dimensions must be non-zero")
    return width, height


def build_icns(iconset: Path) -> bytes:
    """Build and validate the ICNS bytes for an iconset directory."""
    chunks = []
    for kind, filename, expected_size in ICON_ENTRIES:
        source = iconset / filename
        if not source.is_file():
            raise FileNotFoundError(f"missing icon source: {source}")

        png = source.read_bytes()
        width, height = png_dimensions(png)
        if width != expected_size or height != expected_size:
            raise ValueError(
                f"{source} is {width}x{height}; expected {expected_size}x{expected_size}"
            )

        chunks.append(
            kind.encode("ascii") + struct.pack(">I", len(png) + 8) + png
        )

    body = b"".join(chunks)
    return b"icns" + struct.pack(">I", len(body) + 8) + body


def write_atomic(output: Path, data: bytes) -> None:
    """Replace an output file only after the complete file has been written."""
    output.parent.mkdir(parents=True, exist_ok=True)
    temporary_name = None
    try:
        with tempfile.NamedTemporaryFile(
            mode="wb", dir=output.parent, prefix=f".{output.name}.", delete=False
        ) as temporary:
            temporary_name = temporary.name
            temporary.write(data)
            temporary.flush()
            os.fsync(temporary.fileno())
        os.replace(temporary_name, output)
    finally:
        if temporary_name is not None:
            try:
                os.unlink(temporary_name)
            except FileNotFoundError:
                pass


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    project_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(
        description="Package Resources/AppIcon.iconset into Resources/AppIcon.icns"
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=project_root,
        help="project root (defaults to the parent of Scripts)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        help="output ICNS path (defaults to ROOT/Resources/AppIcon.icns)",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    root = args.root.resolve()
    iconset = root / "Resources" / "AppIcon.iconset"
    output = args.output.resolve() if args.output else root / "Resources" / "AppIcon.icns"

    try:
        icns = build_icns(iconset)
        write_atomic(output, icns)
    except (OSError, ValueError) as error:
        print(f"package-icon.py: error: {error}", file=sys.stderr)
        return 1

    print(f"Packaged {len(icns)} bytes to {output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
