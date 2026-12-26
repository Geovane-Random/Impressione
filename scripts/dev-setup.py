#!/usr/bin/env python3
"""
dev-setup.py - Preparador do Ambiente de Desenvolvimento Flutter (Impressione)
Configura e valida o Flutter SDK, toolchains nativos e dependências do projeto.
"""

from __future__ import annotations

import argparse
import platform
import sys
from pathlib import Path

# Suporte seguro a UTF-8 no Windows Console
if hasattr(sys.stdout, "reconfigure"):
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

import bootstrap


def check_python_version() -> bool:
    print(f"✔ Python (para scripts de automação): {platform.python_version()} ({sys.executable})")
    major, minor = sys.version_info[:2]
    if major < 3 or (major == 3 and minor < 10):
        print(f"[!] AVISO: É recomendado Python 3.10 ou superior para os scripts. Versão atual: {major}.{minor}")
        return False
    return True


def setup_flutter_environment(skip_native: bool = False, auto_yes: bool = False) -> bool:
    print("\n" + "=" * 65)
    print("   CONFIGURANDO AMBIENTE FLUTTER MULTIPLATAFORMA")
    print("=" * 65)

    try:
        code = bootstrap.setup(skip_deps=False, skip_native=skip_native, auto_yes=auto_yes)
        return code == 0
    except Exception as error:
        print(f"[X] Erro na configuração do Flutter: {error}")
        return False


def run_full_doctor() -> bool:
    print("\n" + "=" * 65)
    print("   DIAGNÓSTICO DO AMBIENTE DE DESENVOLVIMENTO - IMPRESSIONE")
    print("=" * 65)
    print(f"Diretório Raiz: {ROOT}")
    print(f"Sistema Operacional: {platform.system()} ({platform.machine()})")

    check_python_version()
    print()
    return bootstrap.doctor()


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Preparador do Ambiente de Desenvolvimento Flutter - Impressione",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""Exemplos:
  python dev-setup.py             # Configura Flutter SDK, runners e dependências
  python dev-setup.py --doctor    # Executa diagnóstico completo do ambiente
  python dev-setup.py -y          # Instala dependências nativas sem confirmação
""",
    )

    parser.add_argument("--flutter", action="store_true", help="Configura o ambiente Flutter (comportamento padrão)")
    parser.add_argument("--doctor", action="store_true", help="Executa diagnóstico completo do ambiente")
    parser.add_argument("--skip-native-check", action="store_true", help="Pula verificação de toolchain C++ nativa do Flutter")
    parser.add_argument("-y", "--yes", action="store_true", help="Instala dependências nativas automaticamente sem confirmação")

    args = parser.parse_args()

    if args.doctor:
        ready = run_full_doctor()
        return 0 if ready else 1

    check_python_version()
    success_flutter = setup_flutter_environment(
        skip_native=args.skip_native_check,
        auto_yes=args.yes,
    )

    print("\n" + "=" * 65)
    print("   RESUMO DA CONFIGURAÇÃO DO AMBIENTE")
    print("=" * 65)
    print(f"  Ambiente Flutter: {'[OK] Pronto' if success_flutter else '[!] Pendências'}")
    print("=" * 65)

    print("\nComo iniciar ou compilar o Impressione:")
    if platform.system() == "Windows":
        print("  • Executar em desenvolvimento:")
        print("      python run-windows.py   (ou duplo clique em run-windows.bat)")
    else:
        print("  • Executar em desenvolvimento:")
        print("      ./run-linux.sh          (ou: python3 run-linux.py)")
    print("  • Compilar binário de produção:")
    print("      python build.py")
    print("=" * 65 + "\n")

    return 0 if success_flutter else 1


if __name__ == "__main__":
    raise SystemExit(main())
