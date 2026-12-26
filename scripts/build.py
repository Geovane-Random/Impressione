#!/usr/bin/env python3
"""
Script automatizado de compilação do Impressione (Flutter).
Compila o aplicativo nativo para Desktop (Windows, Linux, macOS) ou Mobile (Android).
"""

from __future__ import annotations

import argparse
import platform
import sys
from pathlib import Path
from typing import Sequence

if hasattr(sys.stdout, "reconfigure"):
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

import bootstrap


SUPPORTED_TARGETS = ("windows", "linux", "macos", "apk", "appbundle")


def default_target() -> str:
    return bootstrap.detect_system()


def output_hint(target: str, mode: str) -> Path:
    build_dir = bootstrap.FLUTTER_PROJECT / "build"
    mode_cap = mode.capitalize()
    if target == "windows":
        return build_dir / "windows" / "x64" / "runner" / mode_cap
    if target == "linux":
        arch = "arm64" if bootstrap.detect_architecture() == "arm64" else "x64"
        return build_dir / "linux" / arch / mode / "bundle"
    if target == "macos":
        return build_dir / "macos" / "Build" / "Products" / mode_cap
    if target == "apk":
        return build_dir / "app" / "outputs" / "flutter-apk"
    if target == "appbundle":
        return build_dir / "app" / "outputs" / "bundle" / mode
    return build_dir


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Compila o aplicativo Impressione para o alvo especificado.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""Exemplos:
  python build.py                  # Compila em release para o sistema operacional atual
  python build.py windows          # Compila executável nativo para Windows
  python build.py apk              # Gera APK Android de release
  python build.py --clean linux    # Limpa cache de build e compila para Linux
""",
    )
    parser.add_argument(
        "target",
        nargs="?",
        choices=SUPPORTED_TARGETS,
        default=None,
        help="Alvo de compilação (padrão: plataforma desktop atual)",
    )
    mode_group = parser.add_mutually_exclusive_group()
    mode_group.add_argument("--release", action="store_true", help="Compila em modo release (padrão)")
    mode_group.add_argument("--profile", action="store_true", help="Compila em modo profile")
    mode_group.add_argument("--debug", action="store_true", help="Compila em modo debug")
    parser.add_argument("--clean", action="store_true", help="Executa 'flutter clean' antes de compilar")
    parser.add_argument("--skip-pub-get", action="store_true", help="Pula 'flutter pub get'")

    args = parser.parse_args(argv)
    target = args.target or default_target()
    mode = "debug" if args.debug else "profile" if args.profile else "release"

    print("=" * 65)
    print("   COMPILADOR NATIVO - IMPRESSIONE (FLUTTER)")
    print("=" * 65)
    print(f"[✔] Sistema Operacional: {platform.system()} ({bootstrap.detect_architecture()})")
    print(f"[✔] Alvo de Compilação:  {target} ({mode})")

    if not bootstrap.FLUTTER_PROJECT.is_dir():
        print(f"[X] ERRO: Projeto Flutter não encontrado em {bootstrap.FLUTTER_PROJECT}", file=sys.stderr)
        return 1

    try:
        flutter = bootstrap.ensure_flutter()

        if args.clean:
            print("\n[+] Limpando artefatos anteriores (flutter clean)...")
            bootstrap._run([flutter, "clean"], cwd=bootstrap.FLUTTER_PROJECT)

        if not args.skip_pub_get or not (bootstrap.FLUTTER_PROJECT / ".dart_tool").exists():
            print("\n[+] Sincronizando dependências (flutter pub get)...")
            bootstrap._run([flutter, "pub", "get"], cwd=bootstrap.FLUTTER_PROJECT)

        print(f"\n[+] Compilando Impressione para '{target}' ({mode})...")
        bootstrap._run([flutter, "build", target, f"--{mode}"], cwd=bootstrap.FLUTTER_PROJECT)
    except bootstrap.BootstrapError as error:
        print(f"\n[X] Falha na compilação: {error}", file=sys.stderr)
        return 2

    out_path = output_hint(target, mode)
    print("\n" + "=" * 65)
    print("   BUILD CONCLUÍDO COM SUCESSO!")
    print("=" * 65)
    print(f"📁 Artefatos gerados em:\n -> {out_path}")
    print("=" * 65)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
