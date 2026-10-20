import os
import subprocess
import sys
import shutil
import platform

def check_command(cmd):
    return shutil.which(cmd) is not None

def main():
    print("=" * 65)
    print("   AUTOMATIZADOR HÍBRIDO - IMPRESSIONE (LOCALSEND PROTOCOL)")
    print("=" * 65)
    
    current_system = platform.system()
    print(f"[✔] Sistema Operacional Detectado: {current_system}")

    if not check_command("python") and not check_command("python3"):
        print("[X] ERRO: Python não encontrado no PATH.")
        sys.exit(1)

    root_dir = os.getcwd()

    app_file = os.path.join(root_dir, "app.py")
    req_file = os.path.join(root_dir, "requirements.txt")
    
    if not os.path.exists(app_file) or not os.path.exists(req_file):
        print("[X] ERRO: 'app.py' ou 'requirements.txt' não encontrados na raiz.")
        sys.exit(1)

    # 1. Instalar dependências
    print("\n[+] Instalando dependências...")
    subprocess.run([sys.executable, "-m", "pip", "install", "-r", req_file], check=True)

    # 2. Compilar com parâmetros limpos para evitar falsos positivos
    exe_name = "Impressione.exe" if current_system == "Windows" else "Impressione"
    print(f"\n[+] Compilando executável standalone ({exe_name})...")
    
    pyinstaller_args = [
        sys.executable, "-m", "PyInstaller",
        "--noconsole",
        "--onefile",
        "--clean",
        "--name", "Impressione",
        "--hidden-import=fitz",
        "--hidden-import=PIL",
        "--hidden-import=flask",
        "--hidden-import=requests",
        "--hidden-import=cryptography",
        "app.py"
    ]
    
    subprocess.run(pyinstaller_args, check=True)

    print("\n" + "=" * 65)
    print("   BUILD CONCLUÍDO COM SUCESSO!")
    print("=" * 65)
    print(f"📁 Seu executável standalone está em:\n -> dist/{exe_name}")
    print("=" * 65)

if __name__ == "__main__":
    main()