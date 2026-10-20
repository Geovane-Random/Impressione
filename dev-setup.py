#!/usr/bin/env python3
"""
dev-setup.py - Preparador Unificado do Ambiente de Desenvolvimento (Impressione)
Configura e valida os ambientes Python (LTS atual) e Flutter (Nova versão nativa).
"""

from __future__ import annotations

import argparse
import os
import platform
import subprocess
import sys
from pathlib import Path

# Suporte seguro a UTF-8 no Windows Console
if hasattr(sys.stdout, "reconfigure"):
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass

ROOT = Path(__file__).resolve().parent
REQUIREMENTS_FILE = ROOT / "requirements.txt"
FLUTTER_PROJECT = ROOT / "impressione_flutter"

sys.path.insert(0, str(ROOT))
import bootstrap


def check_python_version() -> bool:
    print(f"✔ Python detectado: {platform.python_version()} ({sys.executable})")
    major, minor = sys.version_info[:2]
    if major < 3 or (major == 3 and minor < 10):
        print(f"[!] AVISO: É recomendado Python 3.10 ou superior. Versão atual: {major}.{minor}")
        return False
    return True


def setup_python_dependencies() -> bool:
    print("\n" + "=" * 65)
    print("   [1/2] CONFIGURANDO AMBIENTE PYTHON (IMPRESSIONE LTS)")
    print("=" * 65)

    if not REQUIREMENTS_FILE.is_file():
        print(f"[X] Arquivo de dependências não encontrado: {REQUIREMENTS_FILE}")
        return False

    print(f"[+] Instalando dependências de {REQUIREMENTS_FILE.name}...")
    cmd = [sys.executable, "-m", "pip", "install", "-r", str(REQUIREMENTS_FILE)]
    try:
        result = subprocess.run(cmd, check=False)
        if result.returncode == 0:
            print("[OK] Dependências do Python instaladas com sucesso!")
            return True
        else:
            print(f"[!] pip terminou com código {result.returncode}.")
            return False
    except Exception as error:
        print(f"[X] Erro ao instalar dependências Python: {error}")
        return False


def setup_flutter_environment(skip_native: bool = False, auto_yes: bool = False) -> bool:
    print("\n" + "=" * 65)
    print("   [2/2] CONFIGURANDO AMBIENTE FLUTTER MULTIPLATAFORMA")
    print("=" * 65)

    try:
        code = bootstrap.setup(skip_deps=False, skip_native=skip_native, auto_yes=auto_yes)
        return code == 0
    except Exception as error:
        print(f"[X] Erro na configuração do Flutter: {error}")
        return False


def run_full_doctor():
    print("\n" + "=" * 65)
    print("   DIAGNÓSTICO COMPLETO DO DESENVOLVEDOR - IMPRESSIONE")
    print("=" * 65)
    print(f"Diretório Raiz: {ROOT}")
    print(f"Sistema Operacional: {platform.system()} ({platform.machine()})")

    check_python_version()

    # Checar módulos Python essenciais
    modules = ["flask", "PySide6", "PIL", "fitz", "cryptography", "requests"]
    if platform.system() == "Windows":
        modules.append("win32print")

    print("\nVerificando bibliotecas Python:")
    for mod in modules:
        try:
            __import__(mod)
            print(f"  [OK] {mod}")
        except ImportError:
            print(f"  [FALTA] {mod} (instale com: pip install -r requirements.txt)")

    print()
    bootstrap.doctor()


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Preparador Unificado do Ambiente de Desenvolvimento - Impressione",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""Exemplos:
  python dev-setup.py             # Configura tanto Python quanto Flutter
  python dev-setup.py --python    # Configura somente o ambiente Python
  python dev-setup.py --flutter   # Configura somente o ambiente Flutter
  python dev-setup.py --doctor    # Executa diagnóstico completo de ferramentas
""",
    )

    parser.add_argument("--python", action="store_true", help="Configura apenas o ambiente Python (requirements.txt)")
    parser.add_argument("--flutter", action="store_true", help="Configura apenas o ambiente Flutter (SDK, runners e pub get)")
    parser.add_argument("--doctor", action="store_true", help="Executa diagnóstico de ambos os ambientes")
    parser.add_argument("--skip-native-check", action="store_true", help="Pula verificação de toolchain C++ nativa do Flutter")
    parser.add_argument("-y", "--yes", action="store_true", help="Instala dependências nativas automaticamente sem confirmação")

    args = parser.parse_args()

    if args.doctor:
        run_full_doctor()
        return 0

    run_all = not (args.python or args.flutter)

    success_python = True
    success_flutter = True

    if args.python or run_all:
        check_python_version()
        success_python = setup_python_dependencies()

    if args.flutter or run_all:
        success_flutter = setup_flutter_environment(
            skip_native=args.skip_native_check,
            auto_yes=args.yes,
        )

    print("\n" + "=" * 65)
    print("   RESUMO DA CONFIGURAÇÃO DO AMBIENTE")
    print("=" * 65)
    if args.python or run_all:
        print(f"  Ambiente Python (PySide6 / Flask):   {'[OK] Pronto' if success_python else '[!] Pendências'}")
    if args.flutter or run_all:
        print(f"  Ambiente Flutter (Nativo / Compose): {'[OK] Pronto' if success_flutter else '[!] Pendências'}")
    print("=" * 65)

    print("\nComo iniciar cada versão:")
    print("  • Versão Python (LTS Atual):")
    print("      python app.py")
    if platform.system() == "Windows":
        print("  • Versão Flutter Multiplataforma:")
        print("      python run-windows.py")
        print("      (ou duplo clique em run-windows.bat)")
    else:
        print("  • Versão Flutter Multiplataforma:")
        print("      ./run-linux.sh")
    print("=" * 65 + "\n")

    return 0 if (success_python and success_flutter) else 1


if __name__ == "__main__":
    raise SystemExit(main())
