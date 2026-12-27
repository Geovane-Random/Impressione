#!/usr/bin/env python3
"""Validate and launch the Linux Debian package under Xvfb."""

from __future__ import annotations

import os
import platform
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def run(command: list[str], *, timeout: int = 30) -> str:
    result = subprocess.run(
        command,
        check=True,
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    return result.stdout


def launch_and_check_window(app_path: Path) -> None:
    process = subprocess.Popen(
        [str(app_path)],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    try:
        for _ in range(30):
            if process.poll() is not None:
                output, _ = process.communicate()
                raise RuntimeError(
                    f"Impressione encerrou com {process.returncode} antes de abrir "
                    f"a janela:\n{output}"
                )

            windows = subprocess.run(
                ["xwininfo", "-root", "-tree"],
                capture_output=True,
                text=True,
                timeout=5,
            )
            if re.search(r'"impressione"', windows.stdout, re.IGNORECASE):
                print("Janela do Impressione aberta com sucesso sob Xvfb.")
                return
            time.sleep(0.5)

        process.terminate()
        try:
            output, _ = process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            output, _ = process.communicate()
        raise RuntimeError(
            f"Impressione não abriu uma janela dentro do prazo:\n{output}"
        )
    finally:
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
        if process.stdout:
            process.stdout.close()


def verify_package(deb_path: Path) -> None:
    with tempfile.TemporaryDirectory(prefix="impressione-deb-test-") as temp:
        root = Path(temp)
        run(["dpkg-deb", "--extract", str(deb_path.resolve()), temp])

        app = root / "opt/impressione/impressione"
        desktop_file = root / "usr/share/applications/impressione.desktop"
        icon = root / "usr/share/icons/hicolor/256x256/apps/impressione.png"
        if not app.is_file() or not os.access(app, os.X_OK):
            raise ValueError("Executável ausente ou sem permissão de execução.")
        if not (root / "opt/impressione/lib/libapp.so").is_file():
            raise ValueError("libapp.so ausente do pacote.")
        if not (root / "opt/impressione/lib/libflutter_linux_gtk.so").is_file():
            raise ValueError("libflutter_linux_gtk.so ausente do pacote.")
        if not icon.is_file():
            raise ValueError("Ícone de 256 px ausente do pacote.")

        run(["desktop-file-validate", str(desktop_file)])
        desktop_entry = desktop_file.read_text(encoding="utf-8")
        if "Exec=impressione %U" not in desktop_entry:
            raise ValueError("Entrada Exec do .desktop não corresponde ao executável.")
        if "Icon=impressione" not in desktop_entry:
            raise ValueError("Entrada Icon do .desktop não corresponde ao pacote.")
        if "StartupWMClass=com.impressione.app" not in desktop_entry:
            raise ValueError("StartupWMClass do .desktop não corresponde ao ID GTK.")

        dependencies = run(["ldd", str(app)])
        if "not found" in dependencies:
            raise ValueError(f"Bibliotecas compartilhadas ausentes:\n{dependencies}")

        if platform.machine() == "x86_64":
            notes = run(["readelf", "-n", str(app)])
            if not re.search(r"x86-64-baseline|x86-64-v2", notes):
                raise ValueError(f"Nível ISA x86-64 não declarado:\n{notes}")
            if re.search(r"x86-64-v[3-9]", notes):
                raise ValueError(f"Pacote exige ISA incompatível com hardware antigo:\n{notes}")

        run(
            [
                "xvfb-run",
                "-a",
                sys.executable,
                str(Path(__file__).resolve()),
                "--launch",
                str(app),
            ],
            timeout=30,
        )
        print(f"OK: {deb_path}")


def main() -> int:
    if len(sys.argv) == 3 and sys.argv[1] == "--launch":
        launch_and_check_window(Path(sys.argv[2]))
    elif len(sys.argv) == 2:
        try:
            verify_package(Path(sys.argv[1]))
        except subprocess.CalledProcessError as error:
            output = error.stderr or error.stdout or ""
            print(f"Falha no smoke test DEB: {error}\n{output}", file=sys.stderr)
            return 1
        except (OSError, RuntimeError, ValueError) as error:
            print(f"Falha no smoke test DEB: {error}", file=sys.stderr)
            return 1
    else:
        print(f"Uso: {sys.argv[0]} <pacote.deb>", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
