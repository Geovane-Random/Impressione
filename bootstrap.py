#!/usr/bin/env python3
"""
Bootstrap e Automação do Ambiente Flutter para o Impressione 1.0 LTS.
Compatível com Windows, Linux e macOS.
"""

from __future__ import annotations

import argparse
import os
import platform
import shutil
import stat
import subprocess
import sys
from pathlib import Path
from typing import Sequence

# Garante suporte a UTF-8 no terminal Windows
if hasattr(sys.stdout, "reconfigure"):
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass

ROOT = Path(__file__).resolve().parent
FLUTTER_PROJECT = ROOT / "impressione_flutter"
TOOLS = ROOT / ".local-tools"
FLUTTER_HOME = TOOLS / "flutter"


class BootstrapError(RuntimeError):
    """Erro acionável de configuração de ambiente."""


def _force_rmtree(path: Path | str) -> None:
    """Remove diretórios de forma forçada, contornando travas e permissões somente leitura no Windows."""
    target = Path(path)
    if not target.exists():
        return

    def _make_writable(func, file_path, exc_info):
        try:
            os.chmod(file_path, stat.S_IWRITE | stat.S_IREAD)
            func(file_path)
        except Exception:
            pass

    try:
        if sys.version_info >= (3, 12):
            def _on_exc(func, file_path, exc):
                try:
                    os.chmod(file_path, stat.S_IWRITE | stat.S_IREAD)
                    func(file_path)
                except Exception:
                    pass
            shutil.rmtree(target, on_exc=_on_exc)
        else:
            shutil.rmtree(target, onerror=_make_writable)
    except Exception:
        pass

    # Fallback para Windows usando o interpretador do sistema
    if target.exists() and os.name == "nt":
        subprocess.run(
            ["cmd.exe", "/c", "rmdir", "/s", "/q", str(target.resolve())],
            check=False,
            capture_output=True,
        )


def add_to_user_path_permanently(directory: Path | str) -> bool:
    """Adiciona um diretório ao PATH permanente de usuário (Windows Registry ou Shell Profile Unix)."""
    target_dir = str(Path(directory).resolve())
    if os.name == "nt":
        try:
            import winreg
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Environment", 0, winreg.KEY_READ | winreg.KEY_WRITE) as key:
                try:
                    current_path, _ = winreg.QueryValueEx(key, "Path")
                except FileNotFoundError:
                    current_path = ""
                parts = [p.strip() for p in current_path.split(";") if p.strip()]
                normalized = [p.lower() for p in parts]
                if target_dir.lower() not in normalized:
                    new_path = f"{target_dir};{current_path}" if current_path else target_dir
                    winreg.SetValueEx(key, "Path", 0, winreg.REG_EXPAND_SZ, new_path)
                    print(f"✔ [PATH] Adicionado com sucesso ao PATH do usuário: {target_dir}")
                    
                    # Notifica o sistema para que novas janelas herdem sem necessidade de reiniciar
                    try:
                        import ctypes
                        HWND_BROADCAST = 0xFFFF
                        WM_SETTINGCHANGE = 0x001A
                        SMTO_ABORTIFHUNG = 0x0002
                        result = ctypes.c_ulong()
                        ctypes.windll.user32.SendMessageTimeoutW(
                            HWND_BROADCAST, WM_SETTINGCHANGE, 0, "Environment", SMTO_ABORTIFHUNG, 3000, ctypes.byref(result)
                        )
                    except Exception:
                        pass
                    return True
                else:
                    print(f"ℹ [PATH] O diretório já consta no PATH permanente: {target_dir}")
                    return True
        except Exception as error:
            print(f"⚠ [PATH] Não foi possível persistir no registro do Windows: {error}")
            return False
    else:
        home = Path.home()
        candidates = [home / ".bashrc", home / ".zshrc", home / ".profile"]
        export_line = f'\nexport PATH="$PATH:{target_dir}"\n'
        for config_file in candidates:
            if config_file.is_file():
                try:
                    content = config_file.read_text(encoding="utf-8", errors="replace")
                    if target_dir not in content:
                        with config_file.open("a", encoding="utf-8") as f:
                            f.write(export_line)
                        print(f"✔ [PATH] Export adicionado a {config_file.name}")
                        return True
                except Exception:
                    pass
        return False


def detect_system(system: str | None = None) -> str:
    value = system or platform.system()
    systems = {"Windows": "windows", "Darwin": "macos", "Linux": "linux"}
    try:
        return systems[value]
    except KeyError as error:
        raise BootstrapError(f"Sistema operacional não suportado: {value}") from error


def detect_architecture(machine: str | None = None) -> str:
    value = (machine or platform.machine()).lower().replace("-", "_")
    aliases = {
        "amd64": "x86_64",
        "x64": "x86_64",
        "x86_64": "x86_64",
        "aarch64": "arm64",
        "arm64": "arm64",
    }
    return aliases.get(value, value)


def _add_to_path(entry: Path | str) -> None:
    directory = str(Path(entry).resolve())
    current = os.environ.get("PATH", "")
    parts = current.split(os.pathsep) if current else []
    if directory not in parts:
        os.environ["PATH"] = directory + os.pathsep + current


def _which_any(names: Sequence[str]) -> str | None:
    for name in names:
        executable = shutil.which(name)
        if executable:
            return executable
    return None


def _run(command: Sequence[str | Path], cwd: Path = ROOT) -> None:
    args = [str(item) for item in command]
    if os.name == "nt" and args[0].lower().endswith((".bat", ".cmd")):
        args = [os.environ.get("COMSPEC", "cmd.exe"), "/d", "/s", "/c", subprocess.list2cmdline(args)]
    print(f"[Executando] {' '.join(args)} (em {cwd})")
    result = subprocess.run(args, cwd=cwd, check=False)
    if result.returncode != 0:
        raise BootstrapError(f"Comando falhou com código {result.returncode}: {' '.join(args)}")


def _flutter_executable(home: Path | None = None) -> Path:
    base = home or FLUTTER_HOME
    return base / "bin" / ("flutter.bat" if os.name == "nt" else "flutter")


def _candidate_flutter_dirs() -> list[Path]:
    candidates: list[Path] = []
    for var_name in ("FLUTTER_ROOT", "FLUTTER_HOME"):
        env_val = os.environ.get(var_name)
        if env_val:
            candidates.append(Path(env_val))

    home = Path.home()
    candidates.extend([
        FLUTTER_HOME,
        home / "flutter",
        home / ".flutter",
        home / "development" / "flutter",
        home / ".local" / "share" / "flutter",
        home / "snap" / "flutter" / "common" / "flutter",
    ])

    if os.name == "nt":
        local_app_data = os.environ.get("LOCALAPPDATA")
        if local_app_data:
            candidates.append(Path(local_app_data) / "flutter")
        program_files = os.environ.get("ProgramFiles")
        if program_files:
            candidates.append(Path(program_files) / "flutter")
        program_files_x86 = os.environ.get("ProgramFiles(x86)")
        if program_files_x86:
            candidates.append(Path(program_files_x86) / "flutter")
        candidates.extend([
            Path(r"C:\src\flutter"),
            Path(r"C:\flutter"),
            Path(r"D:\src\flutter"),
            Path(r"D:\flutter"),
        ])
    else:
        candidates.extend([
            Path("/opt/flutter"),
            Path("/usr/local/flutter"),
            Path("/snap/flutter/current"),
        ])

    unique: list[Path] = []
    seen: set[Path] = set()
    for candidate in candidates:
        try:
            resolved = candidate.resolve()
        except OSError:
            resolved = candidate
        if resolved not in seen:
            seen.add(resolved)
            unique.append(candidate)
    return unique


def find_flutter() -> Path | None:
    global_flutter = _which_any(("flutter.bat", "flutter.exe", "flutter"))
    if global_flutter:
        try:
            result = subprocess.run([global_flutter, "--version"], capture_output=True, text=True, check=False)
            if result.returncode == 0:
                flutter_path = Path(global_flutter)
                _add_to_path(flutter_path.parent)
                return flutter_path
        except OSError:
            pass

    for directory in _candidate_flutter_dirs():
        binary = _flutter_executable(directory)
        if binary.is_file():
            try:
                result = subprocess.run([str(binary), "--version"], capture_output=True, text=True, check=False)
                if result.returncode == 0:
                    _add_to_path(binary.parent)
                    return binary
            except OSError:
                continue

    return None


def ensure_flutter(
    target_dir: Path | None = None,
    channel: str = "stable",
    persist_path: bool = False,
    force_reinstall: bool = False,
) -> str:
    target = (target_dir or FLUTTER_HOME).resolve()

    if not force_reinstall:
        found = find_flutter()
        if found:
            print(f"[OK] Flutter SDK detectado e pronto para uso: {found}")
            _add_to_path(found.parent)
            if persist_path:
                add_to_user_path_permanently(found.parent)
            return str(found)

    git = shutil.which("git")
    if not git:
        raise BootstrapError(
            "Git não foi encontrado no PATH. Instale o Git (https://git-scm.com) para baixar o Flutter SDK."
        )

    # Tratamento caso o diretório já exista
    if target.exists():
        executable = _flutter_executable(target)
        git_dir = target / ".git"

        # Se já for um repositório git do Flutter oficial
        if git_dir.is_dir() and not force_reinstall:
            try:
                check_origin = subprocess.run(
                    [git, "-C", str(target), "remote", "get-url", "origin"],
                    capture_output=True,
                    text=True,
                    check=False,
                )
                if "flutter" in check_origin.stdout.lower():
                    print(f"🔄 Repositório Flutter existente em {target}. Atualizando branch '{channel}'...")
                    _run([git, "-C", str(target), "fetch", "--depth", "1", "origin", channel], cwd=target)
                    _run([git, "-C", str(target), "checkout", channel], cwd=target)
                    _run([git, "-C", str(target), "pull"], cwd=target)
                    if executable.is_file():
                        _add_to_path(executable.parent)
                        if persist_path:
                            add_to_user_path_permanently(executable.parent)
                        return str(executable)
            except Exception as e:
                print(f"Aviso ao sincronizar repositório existente: {e}")

        # Se for um diretório incompleto ou corrompido, limpa com segurança
        print(f"Pasta {target} incompleta ou inválida; limpando de forma segura...")
        _force_rmtree(target)

    target.parent.mkdir(parents=True, exist_ok=True)
    print(f"📥 Baixando Flutter SDK ({channel}) via Git clone para {target}...")
    try:
        _run([git, "clone", "--depth", "1", "--branch", channel, "https://github.com/flutter/flutter.git", str(target)])
    except Exception as error:
        if target.exists():
            _force_rmtree(target)
        raise BootstrapError(f"Falha ao clonar Flutter SDK: {error}") from error

    executable = _flutter_executable(target)
    if not executable.is_file():
        raise BootstrapError(f"Executável do Flutter não encontrado após clone em: {executable}")

    _add_to_path(executable.parent)
    if persist_path:
        add_to_user_path_permanently(executable.parent)

    print("\n⚡ Inicializando artefatos do Flutter (precache)...")
    try:
        sys_name = detect_system()
        _run([str(executable), "precache", f"--{sys_name}"], cwd=target)
    except Exception as e:
        print(f"Aviso no precache (não crítico): {e}")

    # Habilita plataforma desktop no Flutter imediatamente
    system = detect_system()
    config_flag = {
        "windows": "--enable-windows-desktop",
        "linux": "--enable-linux-desktop",
        "macos": "--enable-macos-desktop",
    }.get(system)
    if config_flag:
        try:
            _run([str(executable), "config", config_flag], cwd=target)
        except Exception:
            pass

    print("\n🔍 Versão do Flutter instalada com sucesso:")
    _run([str(executable), "--version"], cwd=target)
    return str(executable)


def native_requirements(system: str | None = None) -> list[tuple[bool, str, str]]:
    target = system or detect_system()
    if target == "windows":
        vswhere = shutil.which("vswhere")
        if not vswhere:
            candidate = Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "Microsoft Visual Studio/Installer/vswhere.exe"
            vswhere = str(candidate) if candidate.is_file() else None
        has_cpp_workload = False
        if vswhere:
            result = subprocess.run(
                [
                    vswhere,
                    "-version",
                    "[17.0,18.0)",
                    "-requires",
                    "Microsoft.VisualStudio.Workload.NativeDesktop",
                    "-property",
                    "installationPath",
                ],
                capture_output=True,
                text=True,
                check=False,
            )
        # Verifica Modo de Desenvolvedor no Windows (necessário para symlinks de plugins)
        dev_mode_ok = False
        try:
            import winreg
            with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock") as key:
                val, _ = winreg.QueryValueEx(key, "AllowDevelopmentWithoutDevLicense")
                dev_mode_ok = (val == 1)
        except Exception:
            dev_mode_ok = False

        return [
            (dev_mode_ok, "Modo de Desenvolvedor do Windows (para symlinks de plugins Flutter)", "Execute: start ms-settings:developers"),
            (has_cpp_workload, "Visual Studio 2022 com workload 'Desenvolvimento para Desktop com C++'", "https://visualstudio.microsoft.com/downloads/"),
        ]
    if target == "macos":
        xcode_select = shutil.which("xcode-select")
        developer_dir = ""
        if xcode_select:
            result = subprocess.run([xcode_select, "-p"], capture_output=True, text=True, check=False)
            if result.returncode == 0:
                developer_dir = result.stdout.strip()
        has_full_xcode = "Xcode.app/Contents/Developer" in developer_dir.replace("\\", "/")
        return [(has_full_xcode, "Xcode completo instalado e selecionado", "https://developer.apple.com/xcode/")]
    if target == "linux":
        compiler_checks = [
            ("clang", ("clang",)),
            ("cmake", ("cmake",)),
            ("ninja-build", ("ninja", "ninja-build")),
            ("pkg-config", ("pkg-config", "pkgconf")),
        ]
        missing = [label for label, binaries in compiler_checks if not _which_any(binaries)]
        pkg_config = _which_any(("pkg-config", "pkgconf"))
        gtk_ok = pkg_config is not None and subprocess.run(
            [pkg_config, "--exists", "gtk+-3.0"], capture_output=True, check=False
        ).returncode == 0
        items = [(not missing, f"Compiladores Linux: clang, cmake, ninja e pkg-config (faltam: {', '.join(missing) or 'nenhum'})", "https://docs.flutter.dev/platform-integration/linux/setup")]
        items.append((gtk_ok, "Headers GTK 3 (Ubuntu/Debian: libgtk-3-dev)", "https://docs.flutter.dev/platform-integration/linux/setup"))
        return items
    raise BootstrapError(f"Sistema operacional não suportado: {target}")


def _native_install_command(system: str | None = None) -> list[str] | None:
    target = system or detect_system()
    if target == "windows":
        vs_setup = Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "Microsoft Visual Studio/Installer/setup.exe"
        build_tools_path = Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "Microsoft Visual Studio/2022/BuildTools"
        if vs_setup.is_file() and build_tools_path.is_dir():
            return [
                str(vs_setup),
                "modify",
                "--installPath",
                str(build_tools_path),
                "--add",
                "Microsoft.VisualStudio.Workload.NativeDesktop",
                "--includeRecommended",
                "--passive",
            ]
        winget = shutil.which("winget")
        if not winget:
            return None
        return [
            winget,
            "install",
            "--id",
            "Microsoft.VisualStudio.2022.BuildTools",
            "--exact",
            "--source",
            "winget",
            "--override",
            "--wait --quiet --add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended",
        ]
    if target == "linux":
        apt = shutil.which("apt-get")
        if apt:
            command = [apt, "update"]
            install = [apt, "install", "-y", "clang", "cmake", "ninja-build", "pkg-config", "libgtk-3-dev", "libstdc++-12-dev"]
        else:
            dnf = shutil.which("dnf")
            if dnf:
                command = [dnf, "makecache"]
                install = [dnf, "install", "-y", "clang", "cmake", "ninja-build", "pkgconf-pkg-config", "gtk3-devel", "libstdc++-devel"]
            else:
                return None
        if hasattr(os, "geteuid") and os.geteuid() != 0:
            sudo = shutil.which("sudo")
            if not sudo:
                return None
            command = [sudo, *command]
            install = [sudo, *install]
        return [*command, "&&", *install]
    return None


def install_native_dependencies(system: str | None = None) -> bool:
    target = system or detect_system()
    command = _native_install_command(target)
    if not command:
        if target == "windows":
            print("winget não encontrado. Instale o Visual Studio 2022 Build Tools manualmente com suporte a C++ Desktop.", file=sys.stderr)
        else:
            print("Não foi possível encontrar gerenciador de pacotes suportado com sudo.", file=sys.stderr)
        return False

    try:
        if "&&" in command:
            sep = command.index("&&")
            _run(command[:sep])
            _run(command[sep + 1:])
        else:
            _run(command)
        return True
    except Exception as error:
        print(f"Erro ao instalar dependências nativas: {error}", file=sys.stderr)
        return False


def doctor() -> bool:
    system = detect_system()
    architecture = detect_architecture()
    print("=" * 65)
    print("   DIAGNÓSTICO DO AMBIENTE - IMPRESSIONE FLUTTER")
    print("=" * 65)
    print(f"Sistema Operacional: {system.capitalize()} ({architecture})")
    print(f"Python: {platform.python_version()} ({sys.executable})")

    git_path = _which_any(("git.exe", "git"))
    print(f"Git: {git_path or '[FALTA - Necessário para clonar/atualizar Flutter]'}")

    flutter = find_flutter()
    print(f"Flutter SDK: {flutter or '[FALTA - Execute: python bootstrap.py install-flutter]'}")

    ready = (git_path is not None) and (flutter is not None)

    print("\nRequisitos Nativos de Compilação Desktop:")
    for available, requirement, documentation in native_requirements(system):
        status = "OK" if available else "FALTA"
        print(f"  [{status}] {requirement}")
        if not available:
            print(f"         Link: {documentation}")
            ready = False

    print("=" * 65)
    return ready


def setup(*, skip_deps: bool = False, skip_native: bool = False, auto_yes: bool = False) -> int:
    print("=" * 65)
    print("   PREPARAÇÃO DO AMBIENTE FLUTTER - IMPRESSIONE")
    print("=" * 65)

    if not FLUTTER_PROJECT.exists():
        raise BootstrapError(f"Pasta do projeto Flutter não encontrada: {FLUTTER_PROJECT}")

    flutter = ensure_flutter()
    print(f"[OK] Flutter pronto: {flutter}")

    # Verificar requisitos nativos
    native_ok = True
    for available, requirement, documentation in native_requirements():
        status = "OK" if available else "FALTA"
        print(f"[{status}] {requirement}")
        if not available:
            print(f"       Instruções: {documentation}")
            native_ok = False

    if not skip_native and not native_ok:
        should_install = auto_yes
        if not should_install and sys.stdin.isatty():
            try:
                answer = input("Deseja instalar as dependências nativas automaticamente agora? [s/N] ").strip().lower()
            except EOFError:
                answer = ""
            should_install = answer in {"s", "sim", "y", "yes"}

        if should_install:
            print("[+] Instalando dependências nativas do sistema...")
            installed = install_native_dependencies()
            if not installed:
                print("Não foi possível concluir a instalação automática das dependências nativas.", file=sys.stderr)
            native_ok = all(avail for avail, _, _ in native_requirements())

    # Habilitar plataforma desktop no Flutter
    system = detect_system()
    config_flag = {
        "windows": "--enable-windows-desktop",
        "linux": "--enable-linux-desktop",
        "macos": "--enable-macos-desktop",
    }.get(system)

    if config_flag:
        print(f"[+] Habilitando suporte desktop no Flutter ({config_flag})...")
        try:
            _run([flutter, "config", config_flag])
        except Exception as e:
            print(f"Aviso ao configurar suporte desktop: {e}")

    # Gerar runners nativos ausentes (windows, linux, macos, android)
    platforms = ["windows", "linux", "macos", "android"]
    missing = [p for p in platforms if not (FLUTTER_PROJECT / p).exists()]
    if missing:
        print(f"[+] Gerando runners de plataforma ausentes: {', '.join(missing)}...")
        try:
            _run([flutter, "create", f"--platforms={','.join(missing)}", "."], cwd=FLUTTER_PROJECT)
        except BootstrapError as error:
            if os.name == "nt":
                print(
                    "\n⚠ ATENÇÃO (Modo de Desenvolvedor Necessário):\n"
                    "O Flutter no Windows requer suporte a links simbólicos (symlinks) para os plugins desktop.\n"
                    "Como habilitar:\n"
                    "  1. Pressione Win + R e execute: ms-settings:developers\n"
                    "  2. Ative a chave 'Modo de Desenvolvedor' (Developer Mode).\n"
                    "  3. Em seguida, execute 'python run-windows.py' novamente.\n",
                    file=sys.stderr,
                )
            raise
    else:
        print("[OK] Runners de plataforma (windows, linux, macos, android) já presentes.")

    if not skip_deps:
        print("[+] Baixando pacotes do Flutter (flutter pub get)...")
        _run([flutter, "pub", "get"], cwd=FLUTTER_PROJECT)

    print("\n" + "=" * 65)
    print("   AMBIENTE FLUTTER CONFIGURADO COM SUCESSO!")
    print("=" * 65)
    print("Para iniciar o aplicativo:")
    if system == "windows":
        print("  python run-windows.py")
        print("  ou: cd impressione_flutter && flutter run -d windows")
    elif system == "linux":
        print("  python run-linux.py")
        print("  ou: cd impressione_flutter && flutter run -d linux")
    else:
        print("  cd impressione_flutter && flutter run -d macos")
    print("=" * 65)
    return 0


def run_app(platform_target: str | None = None) -> int:
    flutter = ensure_flutter()
    target = platform_target or detect_system()

    device_map = {
        "windows": "windows",
        "linux": "linux",
        "macos": "macos",
        "android": "android",
    }
    device_id = device_map.get(target, target)

    # Garante que o projeto tenha pub get
    if not (FLUTTER_PROJECT / ".dart_tool").exists():
        setup(skip_deps=False, skip_native=True)

    print(f"\n🚀 Iniciando Impressione Flutter no dispositivo/alvo: {device_id}...")
    _run([flutter, "run", "-d", device_id], cwd=FLUTTER_PROJECT)
    return 0


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=False)

    commands.add_parser("doctor", help="Verifica e diagnostica ferramentas e SDKs")

    setup_parser = commands.add_parser("setup", help="Instala Flutter SDK e prepara runners e dependências")
    setup_parser.add_argument("--skip-deps", action="store_true", help="Pula execução de flutter pub get")
    setup_parser.add_argument("--skip-native-check", action="store_true", help="Pula verificação de compiladores nativos")
    setup_parser.add_argument("-y", "--yes", action="store_true", help="Aceita instalação de dependências nativas sem perguntar")

    install_parser = commands.add_parser("install-flutter", help="Baixa ou atualiza o Flutter SDK local ou globalmente")
    install_parser.add_argument("--path", "-d", help="Diretório onde o Flutter será instalado (padrão: .local-tools/flutter)")
    install_parser.add_argument("--global", "-g", dest="global_install", action="store_true", help="Instala em pasta global recomendada (C:\\src\\flutter ou ~/flutter) e adiciona ao PATH")
    install_parser.add_argument("--channel", "-c", default="stable", choices=["stable", "beta", "master"], help="Canal do Flutter (padrão: stable)")
    install_parser.add_argument("--add-to-path", "-p", action="store_true", help="Adiciona o Flutter permanentemente ao PATH de usuário do sistema")
    install_parser.add_argument("--force", "-f", action="store_true", help="Força nova instalação mesmo que já exista uma cópia")

    run_parser = commands.add_parser("run", help="Executa o app Flutter")
    run_parser.add_argument("target", nargs="?", default=None, help="Alvo de execução (windows, linux, macos, android)")

    args = parser.parse_args(argv)

    if not args.command:
        # Se chamado sem argumentos, executa setup por padrão
        return setup()

    try:
        if args.command == "doctor":
            doctor()
            return 0
        if args.command == "setup":
            return setup(skip_deps=args.skip_deps, skip_native=args.skip_native_check, auto_yes=args.yes)
        if args.command == "install-flutter":
            target_dir = None
            persist = args.add_to_path
            if args.global_install:
                target_dir = Path(r"C:\src\flutter") if os.name == "nt" else Path.home() / "flutter"
                persist = True
            elif args.path:
                target_dir = Path(args.path)

            ensure_flutter(
                target_dir=target_dir,
                channel=args.channel,
                persist_path=persist,
                force_reinstall=args.force,
            )
            return 0
        if args.command == "run":
            return run_app(args.target)
    except (BootstrapError, OSError) as error:
        print(f"Erro: {error}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
