#!/usr/bin/env python3
"""Smoke tests for the distributable Android and Windows build outputs."""

from __future__ import annotations

import argparse
import sys
import zipfile
from pathlib import Path


def require_file(path: Path) -> None:
    if not path.is_file() or path.stat().st_size == 0:
        raise ValueError(f"Arquivo ausente ou vazio: {path}")


def require_zip_entry(archive: zipfile.ZipFile, name: str) -> None:
    try:
        entry = archive.getinfo(name)
    except KeyError as error:
        raise ValueError(f"Entrada ausente no pacote: {name}") from error
    if entry.file_size == 0:
        raise ValueError(f"Entrada vazia no pacote: {name}")


def check_android(apk: Path, aab: Path) -> None:
    for package, manifest in (
        (apk, "AndroidManifest.xml"),
        (aab, "base/manifest/AndroidManifest.xml"),
    ):
        require_file(package)
        with zipfile.ZipFile(package) as archive:
            require_zip_entry(archive, manifest)
        print(f"OK: {package}")


def check_windows_bundle(bundle: Path) -> None:
    required = (
        Path("impressione.exe"),
        Path("flutter_windows.dll"),
        Path("data/icudtl.dat"),
        Path("data/flutter_assets/NOTICES.Z"),
    )
    for relative_path in required:
        require_file(bundle / relative_path)

    with (bundle / "impressione.exe").open("rb") as executable:
        if executable.read(2) != b"MZ":
            raise ValueError(f"Executável Windows inválido: {bundle / 'impressione.exe'}")
    print(f"OK: bundle Windows em {bundle}")


def check_installer(installer: Path) -> None:
    require_file(installer)
    with installer.open("rb") as executable:
        if executable.read(2) != b"MZ":
            raise ValueError(f"Instalador Windows inválido: {installer}")
    print(f"OK: {installer}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="target", required=True)

    android = commands.add_parser("android")
    android.add_argument("--apk", required=True, type=Path)
    android.add_argument("--aab", required=True, type=Path)

    windows = commands.add_parser("windows")
    windows.add_argument("--bundle", required=True, type=Path)

    installer = commands.add_parser("installer")
    installer.add_argument("--file", required=True, type=Path)

    args = parser.parse_args()
    try:
        if args.target == "android":
            check_android(args.apk, args.aab)
        elif args.target == "windows":
            check_windows_bundle(args.bundle)
        else:
            check_installer(args.file)
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        print(f"Falha no smoke test: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
