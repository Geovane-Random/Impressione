#!/usr/bin/env python3
"""Launcher exclusivo do Windows para o Impressione Flutter."""

from pathlib import Path
import platform
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from bootstrap import BootstrapError, detect_system, find_flutter, main, FLUTTER_PROJECT


if __name__ == "__main__":
    try:
        if detect_system(platform.system()) != "windows":
            raise BootstrapError(f"Este launcher é exclusivo do Windows; detectado: {platform.system()}.")
    except BootstrapError as error:
        print(f"Erro: {error}", file=sys.stderr)
        raise SystemExit(2)

    args = sys.argv[1:]
    if not args:
        # Se Flutter não estiver configurado ou faltar o pub get, executa setup primeiro
        flutter = find_flutter()
        has_dart_tool = (FLUTTER_PROJECT / ".dart_tool").exists()
        if not flutter or not has_dart_tool:
            print("[+] Configuração inicial do ambiente necessária. Iniciando setup...")
            code = main(["setup"])
            if code != 0:
                raise SystemExit(code)

        # Inicia a aplicação no Windows
        raise SystemExit(main(["run", "windows"]))

    if args[0].startswith("-"):
        raise SystemExit(main(["setup", *args]))

    raise SystemExit(main(args))
