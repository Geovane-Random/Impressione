import sys
import os
import threading
import platform
import subprocess
import socket
import struct
import select
import json
import time
import uuid
import hashlib
import tempfile
import mimetypes
from concurrent.futures import ThreadPoolExecutor

# Silenciar avisos de certificados autoassinados no requests
try:
    import urllib3
    urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)
except Exception:
    pass

try:
    import requests
    requests_imported = True
except ImportError:
    requests_imported = False

from flask import Flask, request, jsonify

from PySide6.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, QHBoxLayout,
    QLabel, QLineEdit, QPushButton, QFileDialog, QMessageBox, 
    QComboBox, QCheckBox, QTabWidget, QGroupBox, QFormLayout,
    QProgressBar, QTableWidget, QTableWidgetItem, QHeaderView, QTextEdit
)
from PySide6.QtCore import Qt, QTimer, Signal, QObject, QThread
from PySide6.QtGui import QFont, QColor

# ==============================================================================
# CONFIGURAÇÕES E ESTADO GLOBAL DO LOCALSEND & IMPRESSIONE
# ==============================================================================
LOCALSEND_PORT = 53317
MULTICAST_ADDR = "224.0.0.167"
PROTOCOL_VERSION = "2.0"
UPLOAD_FOLDER = os.path.abspath('temp_print')
os.makedirs(UPLOAD_FOLDER, exist_ok=True)

SERVER_ACTIVE = True
AUTO_PRINT_ENABLED = True
DELETE_AFTER_PRINT = True
SELECTED_PRINTER_FOR_RECEIVE = ""
ACTUAL_SERVER_PORT = LOCALSEND_PORT
ACTUAL_PROTOCOL = "https"
TLS_CERT_PATH = None
TLS_KEY_PATH = None
DEVICE_FINGERPRINT = ""
DEVICE_ALIAS = f"Impressione - {platform.node()}"

flask_app = Flask("ImpressioneServer")

# Armazenamento de sessões ativas de upload (LocalSend Protocol v2)
active_sessions = {}
sessions_lock = threading.Lock()

# Armazenamento em memória dos logs do sistema
activity_logs = []
logs_lock = threading.Lock()

def add_log(message):
    timestamp = time.strftime("%H:%M:%S")
    entry = f"[{timestamp}] {message}"
    with logs_lock:
        activity_logs.append(entry)
        if len(activity_logs) > 300:
            activity_logs.pop(0)

# ==============================================================================
# CERTIFICADO TLS AUTOASSINADO (PADRÃO LOCALSEND)
# ==============================================================================
def init_tls_credentials():
    global ACTUAL_PROTOCOL, TLS_CERT_PATH, TLS_KEY_PATH, DEVICE_FINGERPRINT
    try:
        from cryptography import x509
        from cryptography.x509.oid import NameOID
        from cryptography.hazmat.primitives import hashes, serialization
        from cryptography.hazmat.primitives.asymmetric import rsa
        import datetime

        key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        subject = issuer = x509.Name([
            x509.NameAttribute(NameOID.COMMON_NAME, "Impressione-LocalSend"),
        ])
        cert = (
            x509.CertificateBuilder()
            .subject_name(subject)
            .issuer_name(issuer)
            .public_key(key.public_key())
            .serial_number(x509.random_serial_number())
            .not_valid_before(datetime.datetime.now(datetime.timezone.utc))
            .not_valid_after(datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=365))
            .sign(key, hashes.SHA256())
        )

        tmpdir = tempfile.mkdtemp(prefix="impressione-tls-")
        cert_file = os.path.join(tmpdir, "cert.pem")
        key_file = os.path.join(tmpdir, "key.pem")

        with open(cert_file, "wb") as f:
            f.write(cert.public_bytes(serialization.Encoding.PEM))
        with open(key_file, "wb") as f:
            f.write(key.private_bytes(
                encoding=serialization.Encoding.PEM,
                format=serialization.PrivateFormat.TraditionalOpenSSL,
                encryption_algorithm=serialization.NoEncryption()
            ))

        der_bytes = cert.public_bytes(serialization.Encoding.DER)
        DEVICE_FINGERPRINT = hashlib.sha256(der_bytes).hexdigest()
        TLS_CERT_PATH = cert_file
        TLS_KEY_PATH = key_file
        ACTUAL_PROTOCOL = "https"
        add_log("TLS/HTTPS habilitado com certificado autoassinado padrão LocalSend.")
    except Exception as e:
        import secrets
        DEVICE_FINGERPRINT = secrets.token_hex(32)
        ACTUAL_PROTOCOL = "http"
        add_log(f"TLS não disponível ({e}). Operando no modo HTTP compatível.")

init_tls_credentials()

# ==============================================================================
# GERENCIAMENTO DE REDE E IDENTIFICAÇÃO
# ==============================================================================
def get_local_ip():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect((MULTICAST_ADDR, 1))
        ip = s.getsockname()[0]
    except Exception:
        ip = "127.0.0.1"
    finally:
        s.close()
    return ip

def get_device_info(announce=None):
    info = {
        "alias": DEVICE_ALIAS,
        "version": PROTOCOL_VERSION,
        "deviceModel": f"{platform.system()} ({platform.release()})",
        "deviceType": "desktop",
        "fingerprint": DEVICE_FINGERPRINT,
        "port": ACTUAL_SERVER_PORT,
        "protocol": ACTUAL_PROTOCOL,
        "download": False,
        "printers": get_system_printers(),
        "selected_printer": SELECTED_PRINTER_FOR_RECEIVE,
        "is_impressione": True
    }
    if announce is not None:
        info["announce"] = bool(announce)
    return info

# ==============================================================================
# DESCOBERTA DE IMPRESSORAS E IMPRESSÃO FÍSICA
# ==============================================================================
def get_system_printers():
    printers = []
    sys_name = platform.system()
    
    if sys_name == "Windows":
        try:
            import win32print
            flags = win32print.PRINTER_ENUM_LOCAL | win32print.PRINTER_ENUM_CONNECTIONS
            for p in win32print.EnumPrinters(flags):
                printers.append(p[2])
        except Exception:
            pass

    elif sys_name in ("Linux", "Darwin"):
        try:
            res = subprocess.run(["lpstat", "-e"], capture_output=True, text=True, timeout=2)
            if res.returncode == 0:
                for line in res.stdout.strip().splitlines():
                    name = line.strip()
                    if name and name not in printers:
                        printers.append(name)
        except Exception:
            pass

        if not printers:
            try:
                res = subprocess.run(["lpstat", "-p"], capture_output=True, text=True, timeout=2)
                if res.returncode == 0:
                    for line in res.stdout.strip().splitlines():
                        parts = line.strip().split()
                        if len(parts) >= 2 and parts[0] == "printer":
                            pname = parts[1]
                            if pname not in printers:
                                printers.append(pname)
            except Exception:
                pass

        if not printers:
            try:
                res = subprocess.run(["lpstat", "-a"], capture_output=True, text=True, timeout=2)
                if res.returncode == 0:
                    for line in res.stdout.strip().splitlines():
                        parts = line.strip().split()
                        if parts and parts[0] not in printers:
                            printers.append(parts[0])
            except Exception:
                pass

    return printers

def print_file_to_usb(file_path, printer_name=None):
    sys_name = platform.system()
    add_log(f"Iniciando impressão de '{os.path.basename(file_path)}' no {sys_name} (Impressora: {printer_name or 'Padrão'})...")

    if sys_name == "Windows":
        import win32print
        import win32ui
        from PIL import Image
        try:
            from PIL import ImageWin
        except ImportError:
            ImageWin = None

        if printer_name and printer_name.strip():
            target = printer_name.strip()
        else:
            target = win32print.GetDefaultPrinter()

        ext = os.path.splitext(file_path)[1].lower()

        if ext == '.pdf':
            import fitz  # PyMuPDF
            doc = fitz.open(file_path)

            hDC = win32ui.CreateDC()
            hDC.CreatePrinterDC(target)
            PHYSICALWIDTH = 110
            PHYSICALHEIGHT = 111
            printer_size = hDC.GetDeviceCaps(PHYSICALWIDTH), hDC.GetDeviceCaps(PHYSICALHEIGHT)

            hDC.StartDoc(os.path.basename(file_path))
            for page_num in range(len(doc)):
                page = doc.load_page(page_num)
                pix = page.get_pixmap(dpi=300)
                img_path = f"{file_path}_page_{page_num}.png"
                pix.save(img_path)

                bmp = Image.open(img_path)
                hDC.StartPage()
                if ImageWin:
                    dib = ImageWin.Dib(bmp)
                    dib.draw(hDC.GetHandleOutput(), (0, 0, printer_size[0], printer_size[1]))
                hDC.EndPage()
                bmp.close()
                if os.path.exists(img_path):
                    os.remove(img_path)
            hDC.EndDoc()
            hDC.DeleteDC()
            doc.close()

        elif ext in ['.png', '.jpg', '.jpeg']:
            hDC = win32ui.CreateDC()
            hDC.CreatePrinterDC(target)
            PHYSICALWIDTH = 110
            PHYSICALHEIGHT = 111
            printer_size = hDC.GetDeviceCaps(PHYSICALWIDTH), hDC.GetDeviceCaps(PHYSICALHEIGHT)

            bmp = Image.open(file_path)
            if bmp.size[0] < bmp.size[1] and printer_size[0] > printer_size[1]:
                bmp = bmp.rotate(90, expand=True)

            hDC.StartDoc(os.path.basename(file_path))
            hDC.StartPage()
            if ImageWin:
                dib = ImageWin.Dib(bmp)
                dib.draw(hDC.GetHandleOutput(), (0, 0, printer_size[0], printer_size[1]))
            hDC.EndPage()
            hDC.EndDoc()
            hDC.DeleteDC()
            bmp.close()

        else:
            old_default = win32print.GetDefaultPrinter()
            try:
                if target and target != old_default:
                    win32print.SetDefaultPrinter(target)
                os.startfile(file_path, "print")
                time.sleep(2)
            finally:
                if old_default and old_default != target:
                    try:
                        win32print.SetDefaultPrinter(old_default)
                    except Exception:
                        pass

    elif sys_name in ("Linux", "Darwin"):
        cmd = ["lp"]
        if printer_name and printer_name.strip():
            cmd.extend(["-d", printer_name.strip()])
        cmd.append(file_path)

        res = subprocess.run(cmd, capture_output=True, text=True)
        if res.returncode != 0:
            cmd_lpr = ["lpr"]
            if printer_name and printer_name.strip():
                cmd_lpr.extend(["-P", printer_name.strip()])
            cmd_lpr.append(file_path)
            res_lpr = subprocess.run(cmd_lpr, capture_output=True, text=True)
            if res_lpr.returncode != 0:
                raise Exception(f"Erro ao imprimir no {sys_name}: {res.stderr or res_lpr.stderr or 'Comando lp/lpr falhou'}")

    add_log(f"Impressão de '{os.path.basename(file_path)}' concluída com sucesso.")

# ==============================================================================
# INICIALIZAÇÃO AUTOMÁTICA MULTIPLATAFORMA
# ==============================================================================
def check_autostart_enabled():
    sys_name = platform.system()
    if sys_name == "Windows":
        try:
            import winreg
            key = winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Run", 0, winreg.KEY_READ)
            winreg.QueryValueEx(key, "ImpressionePrint")
            winreg.CloseKey(key)
            return True
        except Exception:
            return False
    elif sys_name == "Linux":
        path = os.path.expanduser("~/.config/autostart/Impressione.desktop")
        return os.path.exists(path)
    elif sys_name == "Darwin":
        path = os.path.expanduser("~/Library/LaunchAgents/com.impressione.print.plist")
        return os.path.exists(path)
    return False

def toggle_autostart(enable):
    sys_name = platform.system()
    exe_path = sys.executable if getattr(sys, 'frozen', False) else os.path.abspath(__file__)
    
    if sys_name == "Windows":
        try:
            import winreg
            key_path = r"Software\Microsoft\Windows\CurrentVersion\Run"
            key = winreg.OpenKey(winreg.HKEY_CURRENT_USER, key_path, 0, winreg.KEY_ALL_ACCESS)
            if enable:
                winreg.SetValueEx(key, "ImpressionePrint", 0, winreg.REG_SZ, f'"{exe_path}"')
            else:
                try:
                    winreg.DeleteValue(key, "ImpressionePrint")
                except FileNotFoundError:
                    pass
            winreg.CloseKey(key)
        except Exception as e:
            add_log(f"Erro ao configurar inicialização no Windows: {e}")

    elif sys_name == "Linux":
        path = os.path.expanduser("~/.config/autostart/Impressione.desktop")
        if enable:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            content = f"""[Desktop Entry]
Type=Application
Version=1.0
Name=Impressione
Comment=Servidor de Impressao LocalSend
Exec="{exe_path}"
StartupNotify=false
Terminal=false
"""
            with open(path, "w", encoding="utf-8") as f:
                f.write(content)
        else:
            if os.path.exists(path):
                os.remove(path)

    elif sys_name == "Darwin":
        path = os.path.expanduser("~/Library/LaunchAgents/com.impressione.print.plist")
        if enable:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            content = f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.impressione.print</string>
    <key>ProgramArguments</key>
    <array>
        <string>{exe_path}</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
</dict>
</plist>
"""
            with open(path, "w", encoding="utf-8") as f:
                f.write(content)
        else:
            if os.path.exists(path):
                os.remove(path)

# ==============================================================================
# ALGORITMO DE DESCOBERTA LOCALSEND (MULTICAST UDP + HTTP REGISTRATION)
# ==============================================================================
class LocalSendDiscovery(QObject):
    devices_updated = Signal()

    def __init__(self):
        super().__init__()
        self.devices = {}
        self.lock = threading.Lock()
        self.running = True

    def start(self):
        self.listener_thread = threading.Thread(target=self._multicast_listener, daemon=True)
        self.listener_thread.start()

        self.beacon_thread = threading.Thread(target=self._heartbeat_loop, daemon=True)
        self.beacon_thread.start()

    def send_announcement(self, announce=True):
        payload = json.dumps(get_device_info(announce=announce)).encode('utf-8')
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
        sock.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 2)
        try:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
        except Exception:
            pass

        try:
            sock.sendto(payload, (MULTICAST_ADDR, LOCALSEND_PORT))
        except Exception:
            pass

        try:
            sock.sendto(payload, ("255.255.255.255", LOCALSEND_PORT))
        except Exception:
            pass

        sock.close()

    def _multicast_listener(self):
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        if hasattr(socket, "SO_REUSEPORT"):
            try:
                sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEPORT, 1)
            except Exception:
                pass

        try:
            sock.bind(("", LOCALSEND_PORT))
            mreq = struct.pack("4s4s", socket.inet_aton(MULTICAST_ADDR), socket.inet_aton("0.0.0.0"))
            sock.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, mreq)
            add_log(f"Escuta Multicast LocalSend ativa em {MULTICAST_ADDR}:{LOCALSEND_PORT}.")
        except Exception as e:
            add_log(f"Aviso Multicast: {e}. Descoberta continuará via anúncios e consultas ativas.")
            return

        sock.settimeout(1.0)
        while self.running:
            try:
                data, addr = sock.recvfrom(8192)
            except socket.timeout:
                continue
            except Exception:
                break

            try:
                info = json.loads(data.decode('utf-8', errors='ignore'))
            except Exception:
                continue

            fp = info.get("fingerprint", "")
            if not fp or fp == DEVICE_FINGERPRINT:
                continue

            sender_ip = addr[0]
            self.register_device(sender_ip, info)

            if info.get("announce", True):
                self._respond_to_peer(sender_ip, info)

        sock.close()

    def _respond_to_peer(self, peer_ip, peer_info):
        target_port = peer_info.get("port", LOCALSEND_PORT)
        target_protocol = peer_info.get("protocol", "https")
        url = f"{target_protocol}://{peer_ip}:{target_port}/api/localsend/v2/register"
        my_info = get_device_info(announce=False)

        def _do_post():
            try:
                requests.post(url, json=my_info, timeout=2, verify=False)
            except Exception:
                try:
                    url_http = f"http://{peer_ip}:{target_port}/api/localsend/v2/register"
                    requests.post(url_http, json=my_info, timeout=2)
                except Exception:
                    self.send_announcement(announce=False)

        threading.Thread(target=_do_post, daemon=True).start()

    def register_device(self, ip, info):
        fp = info.get("fingerprint", f"{ip}:{info.get('port', LOCALSEND_PORT)}")
        with self.lock:
            alias = info.get("alias", f"Dispositivo ({ip})")
            port = info.get("port", LOCALSEND_PORT)
            protocol = info.get("protocol", "https")
            device_model = info.get("deviceModel", "Desconhecido")
            device_type = info.get("deviceType", "desktop")
            printers = info.get("printers", [])
            is_impressione = info.get("is_impressione", False)

            self.devices[fp] = {
                "fingerprint": fp,
                "ip": ip,
                "port": port,
                "protocol": protocol,
                "alias": alias,
                "deviceModel": device_model,
                "deviceType": device_type,
                "printers": printers,
                "is_impressione": is_impressione,
                "last_seen": time.time()
            }
        self.devices_updated.emit()

    def _heartbeat_loop(self):
        time.sleep(1)
        self.send_announcement(announce=True)
        while self.running:
            time.sleep(25)
            self.send_announcement(announce=True)
            now = time.time()
            with self.lock:
                stale = [fp for fp, d in self.devices.items() if now - d.get("last_seen", 0) > 90]
                for fp in stale:
                    del self.devices[fp]
            if stale:
                self.devices_updated.emit()

    def get_all_devices(self):
        with self.lock:
            return list(self.devices.values())

    def sweep_subnet(self):
        local_ip = get_local_ip()
        parts = local_ip.split(".")
        if len(parts) != 4:
            return
        subnet = f"{parts[0]}.{parts[1]}.{parts[2]}"
        add_log(f"Iniciando varredura HTTP na sub-rede {subnet}.0/24...")

        def _probe_ip(ip):
            if ip == local_ip:
                return
            for port in [LOCALSEND_PORT, 53318, 5050]:
                for proto in ["https", "http"]:
                    url = f"{proto}://{ip}:{port}/api/localsend/v2/info"
                    try:
                        resp = requests.get(url, timeout=0.8, verify=False)
                        if resp.status_code == 200:
                            data = resp.json()
                            data["protocol"] = proto
                            data["port"] = port
                            self.register_device(ip, data)
                            return
                    except Exception:
                        pass
                try:
                    resp = requests.get(f"http://{ip}:{port}/printers", timeout=0.8)
                    if resp.status_code == 200:
                        printers = resp.json().get("printers", [])
                        legacy_info = {
                            "alias": f"Impressione ({ip})",
                            "deviceModel": "Impressione Nó Legado",
                            "port": port,
                            "protocol": "http",
                            "printers": printers,
                            "is_impressione": True
                        }
                        self.register_device(ip, legacy_info)
                        return
                except Exception:
                    pass

        ips_to_scan = [f"{subnet}.{i}" for i in range(1, 255)]
        with ThreadPoolExecutor(max_workers=50) as executor:
            executor.map(_probe_ip, ips_to_scan)
        add_log("Varredura de sub-rede concluída.")

discovery_service = LocalSendDiscovery()

# ==============================================================================
# ROTAS HTTP DO SERVIDOR LOCALSEND PROTOCOL v2 & IMPRESSIONE
# ==============================================================================
@flask_app.route('/api/localsend/v2/info', methods=['GET'])
@flask_app.route('/api/localsend/v1/info', methods=['GET'])
def localsend_info():
    return jsonify(get_device_info()), 200

@flask_app.route('/api/localsend/v2/register', methods=['POST'])
def localsend_register():
    try:
        data = request.get_json(force=True, silent=True) or {}
        sender_ip = request.remote_addr
        fp = data.get("fingerprint", "")
        if fp and fp != DEVICE_FINGERPRINT:
            discovery_service.register_device(sender_ip, data)
    except Exception as e:
        add_log(f"Erro em /register: {e}")
    return jsonify({"status": "ok"}), 200

@flask_app.route('/api/localsend/v2/prepare-upload', methods=['POST'])
@flask_app.route('/api/localsend/v1/send-request', methods=['POST'])
def localsend_prepare_upload():
    global SERVER_ACTIVE
    if not SERVER_ACTIVE:
        return jsonify({"error": "Servidor Impressione pausado pelo usuário."}), 503

    data = request.get_json(force=True, silent=True) or {}
    sender_info = data.get("info", {})
    files = data.get("files", {})
    target_printer = data.get("target_printer", "").strip()

    sender_name = sender_info.get("alias", request.remote_addr)
    add_log(f"Recebida requisição de transferência de {sender_name} ({len(files)} arquivo(s)).")

    session_id = uuid.uuid4().hex
    file_tokens = {}
    for fid in files:
        file_tokens[fid] = uuid.uuid4().hex

    with sessions_lock:
        active_sessions[session_id] = {
            "sender_ip": request.remote_addr,
            "sender_info": sender_info,
            "files": files,
            "tokens": file_tokens,
            "target_printer": target_printer or SELECTED_PRINTER_FOR_RECEIVE,
            "created_at": time.time()
        }

    return jsonify({
        "sessionId": session_id,
        "files": file_tokens
    }), 200

@flask_app.route('/api/localsend/v2/upload', methods=['POST'])
@flask_app.route('/api/localsend/v1/send', methods=['POST'])
def localsend_upload():
    global SERVER_ACTIVE, AUTO_PRINT_ENABLED, DELETE_AFTER_PRINT
    if not SERVER_ACTIVE:
        return jsonify({"error": "Servidor pausado."}), 503

    session_id = request.args.get("sessionId", "")
    file_id = request.args.get("fileId", "")
    token = request.args.get("token", "")

    with sessions_lock:
        session = active_sessions.get(session_id)

    if not session:
        return jsonify({"error": "Sessão inválida ou expirada."}), 403

    expected_token = session["tokens"].get(file_id)
    if not expected_token or token != expected_token:
        return jsonify({"error": "Token de arquivo inválido."}), 403

    file_meta = session["files"].get(file_id, {})
    raw_filename = file_meta.get("fileName", f"job_{uuid.uuid4().hex[:8]}.bin")
    filename = os.path.basename(raw_filename)
    file_path = os.path.join(UPLOAD_FOLDER, filename)

    try:
        if request.files and 'file' in request.files:
            request.files['file'].save(file_path)
        else:
            with open(file_path, "wb") as f:
                f.write(request.get_data())
    except Exception as e:
        add_log(f"Erro ao salvar arquivo recebido: {e}")
        return jsonify({"error": f"Falha na gravação: {e}"}), 500

    target_printer = session.get("target_printer") or SELECTED_PRINTER_FOR_RECEIVE
    add_log(f"Arquivo recebido via LocalSend: '{filename}' ({os.path.getsize(file_path)} bytes).")

    if AUTO_PRINT_ENABLED:
        try:
            print_file_to_usb(file_path, target_printer if target_printer else None)
            if DELETE_AFTER_PRINT and os.path.exists(file_path):
                os.remove(file_path)
        except Exception as e:
            add_log(f"Erro durante impressão física: {e}")
            return jsonify({"status": "partial", "message": f"Arquivo salvo, mas falha ao imprimir: {e}"}), 500

    return jsonify({"status": "success", "message": "Arquivo recebido e processado!"}), 200

@flask_app.route('/api/localsend/v2/cancel', methods=['POST'])
def localsend_cancel():
    session_id = request.args.get("sessionId", "")
    with sessions_lock:
        if session_id in active_sessions:
            del active_sessions[session_id]
    return jsonify({"status": "cancelled"}), 200

# Rotas de retrocompatibilidade
@flask_app.route('/print', methods=['POST'])
def handle_incoming_print():
    global SERVER_ACTIVE, SELECTED_PRINTER_FOR_RECEIVE
    if not SERVER_ACTIVE:
        return jsonify({"error": "Servidor pausado pelo usuário."}), 503
    if 'file' not in request.files:
        return jsonify({"error": "Nenhum arquivo enviado"}), 400

    file = request.files['file']
    printer_override = request.form.get('printer_name', '').strip()
    target_printer = printer_override if printer_override else SELECTED_PRINTER_FOR_RECEIVE

    file_path = os.path.join(UPLOAD_FOLDER, file.filename)
    file.save(file_path)

    try:
        print_file_to_usb(file_path, target_printer if target_printer else None)
        if DELETE_AFTER_PRINT and os.path.exists(file_path):
            os.remove(file_path)
        return jsonify({"status": "success", "message": "Impresso com sucesso!"}), 200
    except Exception as e:
        if os.path.exists(file_path):
            os.remove(file_path)
        return jsonify({"status": "error", "message": str(e)}), 500

@flask_app.route('/printers', methods=['GET'])
def list_printers():
    return jsonify({"printers": get_system_printers()}), 200

@flask_app.route('/status', methods=['GET'])
def server_status():
    if not SERVER_ACTIVE:
        return jsonify({"status": "paused"}), 503
    return jsonify({"status": "online", "printer": SELECTED_PRINTER_FOR_RECEIVE, "protocol": ACTUAL_PROTOCOL, "port": ACTUAL_SERVER_PORT}), 200

def start_flask_server():
    global ACTUAL_SERVER_PORT
    import logging
    log = logging.getLogger('werkzeug')
    log.setLevel(logging.ERROR)

    ssl_ctx = None
    if ACTUAL_PROTOCOL == "https" and TLS_CERT_PATH and TLS_KEY_PATH:
        ssl_ctx = (TLS_CERT_PATH, TLS_KEY_PATH)

    ports_to_try = [LOCALSEND_PORT, 53318, 53319, 53320, 5050]
    for port in ports_to_try:
        try:
            test_sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            test_sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            test_sock.bind(("0.0.0.0", port))
            test_sock.close()
            ACTUAL_SERVER_PORT = port
            add_log(f"Servidor HTTP LocalSend iniciando em 0.0.0.0:{port} ({ACTUAL_PROTOCOL.upper()}).")
            flask_app.run(host='0.0.0.0', port=port, debug=False, use_reloader=False, ssl_context=ssl_ctx)
            break
        except OSError:
            continue

# ==============================================================================
# DETECÇÃO AUTOMÁTICA DE PROTOCOLO E CLIENTE DE ENVIO ROBUSTO
# ==============================================================================
def probe_target(target_ip, target_port, preferred_proto=None):
    """
    Testa se o alvo responde em HTTPS ou HTTP e retorna (proto_correto, info_dict).
    Evita erros de ConnectionReset quando HTTP é enviado para porta HTTPS e vice-versa.
    """
    protocols = [preferred_proto, "https", "http"] if preferred_proto else ["https", "http"]
    # Remover duplicatas mantendo ordem
    unique_protos = []
    for p in protocols:
        if p and p not in unique_protos:
            unique_protos.append(p)

    for proto in unique_protos:
        try:
            url = f"{proto}://{target_ip}:{target_port}/api/localsend/v2/info"
            r = requests.get(url, timeout=2.5, verify=False)
            if r.status_code == 200:
                return proto, r.json()
        except Exception:
            pass

    # Fallback se apenas responder em endpoints legados
    for proto in unique_protos:
        try:
            url = f"{proto}://{target_ip}:{target_port}/printers"
            r = requests.get(url, timeout=2, verify=False)
            if r.status_code == 200:
                return proto, {"printers": r.json().get("printers", []), "is_impressione": True}
        except Exception:
            pass

    return preferred_proto or "https", {}

def send_file_via_localsend(target_ip, target_port, target_proto, file_path, printer_name=None, progress_cb=None):
    """
    Envia arquivo utilizando o protocolo LocalSend v2 com autodeteção e compatibilidade total:
    - Suporta tanto nós Impressione quanto clientes oficiais do LocalSend (Android, iOS, PC).
    """
    if not os.path.isfile(file_path):
        raise FileNotFoundError(f"Arquivo não encontrado: {file_path}")

    filename = os.path.basename(file_path)
    filesize = os.path.getsize(file_path)
    mime_type = mimetypes.guess_type(filename)[0] or "application/octet-stream"
    file_id = uuid.uuid4().hex

    if progress_cb:
        progress_cb(f"Identificando protocolo em {target_ip}:{target_port}...", 10)

    # Autodetecta protocolo (HTTPS vs HTTP) para evitar conexões recusadas
    effective_proto, target_info = probe_target(target_ip, target_port, preferred_proto=target_proto)

    if progress_cb:
        target_name = target_info.get("alias", target_ip)
        progress_cb(f"Conectando a {target_name} ({effective_proto.upper()})...", 25)

    # 1. Preparação (Handshake LocalSend v2)
    prepare_url = f"{effective_proto}://{target_ip}:{target_port}/api/localsend/v2/prepare-upload"
    prepare_payload = {
        "info": get_device_info(),
        "files": {
            file_id: {
                "id": file_id,
                "fileName": filename,
                "size": filesize,
                "fileType": mime_type
            }
        },
        "target_printer": printer_name or ""
    }

    try:
        # Se for para o LocalSend oficial, o usuário precisa aceitar na tela do outro dispositivo (timeout maior)
        if progress_cb:
            progress_cb("Aguardando autorização de transferência...", 40)
        
        resp = requests.post(prepare_url, json=prepare_payload, timeout=60, verify=False)
        
        if resp.status_code == 403:
            raise Exception("Transferência recusada pelo usuário no dispositivo de destino.")
        elif resp.status_code == 409:
            raise Exception("O dispositivo de destino está ocupado com outra transferência ativa.")
        elif resp.status_code == 200:
            data = resp.json()
            session_id = data.get("sessionId")
            tokens = data.get("files", {})
            file_token = tokens.get(file_id)

            if not session_id or not file_token:
                raise Exception("Resposta inválida no handshake do LocalSend.")

            if progress_cb:
                progress_cb(f"Enviando '{filename}' ({filesize // 1024} KB)...", 60)

            upload_url = (
                f"{effective_proto}://{target_ip}:{target_port}/api/localsend/v2/upload"
                f"?sessionId={session_id}&fileId={file_id}&token={file_token}"
            )

            with open(file_path, "rb") as f:
                file_bytes = f.read()

            headers = {
                "Content-Type": mime_type,
                "Content-Length": str(filesize)
            }
            up_resp = requests.post(upload_url, data=file_bytes, headers=headers, timeout=120, verify=False)

            if up_resp.status_code in (200, 204):
                if progress_cb:
                    progress_cb("Envio concluído com sucesso!", 100)
                return True, f"Arquivo '{filename}' enviado com sucesso via LocalSend v2!"
            else:
                raise Exception(f"Falha no upload (HTTP {up_resp.status_code}): {up_resp.text}")

    except Exception as e:
        # Fallback para rota legada /print (canal direto do Impressione)
        if "recusada" in str(e) or "ocupado" in str(e):
            raise e

        if progress_cb:
            progress_cb("Tentando envio via canal direto Impressione...", 75)
        try:
            legacy_url = f"{effective_proto}://{target_ip}:{target_port}/print"
            with open(file_path, "rb") as f:
                files = {"file": (filename, f)}
                data = {"printer_name": printer_name} if printer_name else {}
                resp = requests.post(legacy_url, files=files, data=data, timeout=60, verify=False)
            if resp.status_code == 200:
                if progress_cb:
                    progress_cb("Impresso com sucesso via canal direto!", 100)
                return True, f"Documento '{filename}' impresso com sucesso via canal direto!"
            else:
                raise Exception(f"Erro retornado: {resp.text}")
        except Exception as fallback_err:
            raise Exception(f"Falha ao enviar para {target_ip}:{target_port}: {e}")

# ==============================================================================
# WORKERS EM THREAD SEPARADA (EVITA O ERRO 'NÃO ESTÁ RESPONDENDO' NO QT)
# ==============================================================================
class TransferWorker(QThread):
    progress = Signal(str, int)
    finished = Signal(bool, str)

    def __init__(self, target_ip, target_port, proto, file_path, printer_name):
        super().__init__()
        self.target_ip = target_ip
        self.target_port = target_port
        self.proto = proto
        self.file_path = file_path
        self.printer_name = printer_name

    def run(self):
        try:
            ok, msg = send_file_via_localsend(
                self.target_ip, self.target_port, self.proto,
                self.file_path, printer_name=self.printer_name,
                progress_cb=lambda text, pct: self.progress.emit(text, pct)
            )
            self.finished.emit(True, msg)
        except Exception as e:
            self.finished.emit(False, str(e))

class PrinterFetchWorker(QThread):
    printers_fetched = Signal(str, list, str)  # ip, printers, error

    def __init__(self, ip, port, proto):
        super().__init__()
        self.ip = ip
        self.port = port
        self.proto = proto

    def run(self):
        try:
            effective_proto, info = probe_target(self.ip, self.port, preferred_proto=self.proto)
            printers = info.get("printers", [])
            self.printers_fetched.emit(self.ip, printers, "")
        except Exception as e:
            self.printers_fetched.emit(self.ip, [], str(e))

# ==============================================================================
# INTERFACE GRÁFICA MODERNA (PYSIDE6)
# ==============================================================================
MODERN_STYLESHEET = """
QMainWindow {
    background-color: #F8FAFC;
}
QTabWidget::pane {
    border: 1px solid #E2E8F0;
    border-radius: 8px;
    background-color: #FFFFFF;
    top: -1px;
}
QTabBar::tab {
    background: #EDF2F7;
    color: #4A5568;
    padding: 10px 20px;
    margin-right: 4px;
    border-top-left-radius: 8px;
    border-top-right-radius: 8px;
    font-weight: bold;
    font-size: 13px;
}
QTabBar::tab:selected {
    background: #FFFFFF;
    color: #2563EB;
    border: 1px solid #E2E8F0;
    border-bottom: 2px solid #2563EB;
}
QGroupBox {
    font-weight: bold;
    color: #1E293B;
    border: 1px solid #CBD5E1;
    border-radius: 8px;
    margin-top: 14px;
    padding-top: 14px;
    background-color: #FFFFFF;
}
QGroupBox::title {
    subcontrol-origin: margin;
    left: 12px;
    padding: 0 6px;
    background-color: #FFFFFF;
}
QPushButton {
    background-color: #F1F5F9;
    color: #1E293B;
    border: 1px solid #CBD5E1;
    border-radius: 6px;
    padding: 8px 16px;
    font-weight: 600;
}
QPushButton:hover {
    background-color: #E2E8F0;
    border-color: #94A3B8;
}
QPushButton:pressed {
    background-color: #CBD5E1;
}
QPushButton#PrimaryButton {
    background-color: #2563EB;
    color: #FFFFFF;
    border: none;
    font-size: 14px;
    padding: 12px 20px;
}
QPushButton#PrimaryButton:hover {
    background-color: #1D4ED8;
}
QPushButton#PrimaryButton:pressed {
    background-color: #1E40AF;
}
QLineEdit, QComboBox {
    border: 1px solid #CBD5E1;
    border-radius: 6px;
    padding: 6px 10px;
    background-color: #FFFFFF;
    color: #0F172A;
    font-size: 13px;
}
QLineEdit:focus, QComboBox:focus {
    border: 2px solid #3B82F6;
}
QProgressBar {
    border: 1px solid #E2E8F0;
    border-radius: 6px;
    text-align: center;
    background-color: #F1F5F9;
    color: #1E293B;
    font-weight: bold;
}
QProgressBar::chunk {
    background-color: #10B981;
    border-radius: 5px;
}
QTableWidget {
    border: 1px solid #E2E8F0;
    border-radius: 6px;
    gridline-color: #F1F5F9;
}
QHeaderView::section {
    background-color: #F8FAFC;
    color: #475569;
    padding: 6px;
    border: 1px solid #E2E8F0;
    font-weight: bold;
}
"""

class ImpressioneApp(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Impressione 1.0 LTS - Rede Local & LocalSend Protocol")
        self.resize(800, 600)
        self.setStyleSheet(MODERN_STYLESHEET)

        self.selected_file_path = None
        self.transfer_worker = None
        self.printer_fetch_worker = None

        # Iniciar servidor Flask em background
        self.server_thread = threading.Thread(target=start_flask_server, daemon=True)
        self.server_thread.start()

        # Iniciar serviço de descoberta LocalSend (Multicast UDP)
        discovery_service.devices_updated.connect(self.on_devices_updated)
        discovery_service.start()

        # Interface Principal
        self.tabs = QTabWidget()
        self.setCentralWidget(self.tabs)

        self.init_send_tab()
        self.init_settings_tab()
        self.init_logs_tab()

        self.ui_timer = QTimer(self)
        self.ui_timer.timeout.connect(self.update_periodic_ui)
        self.ui_timer.start(1000)

    # --------------------------------------------------------------------------
    # ABA 1: ENVIAR & IMPRIMIR VIA REDE
    # --------------------------------------------------------------------------
    def init_send_tab(self):
        widget = QWidget()
        layout = QVBoxLayout(widget)
        layout.setContentsMargins(16, 16, 16, 16)
        layout.setSpacing(12)

        # Grupo: Descoberta e Seleção de Dispositivo
        dev_group = QGroupBox("1. Selecione o Dispositivo de Destino (Descoberta Automática LocalSend)")
        dev_layout = QVBoxLayout(dev_group)

        row_dev = QHBoxLayout()
        self.combo_devices = QComboBox()
        self.combo_devices.addItem("-- 🔍 Procurando dispositivos na rede local... --", None)
        self.combo_devices.currentIndexChanged.connect(self.on_device_selected)
        row_dev.addWidget(self.combo_devices, stretch=4)

        btn_refresh = QPushButton("🔄 Buscar (Multicast)")
        btn_refresh.setToolTip("Envia anúncio multicast UDP para encontrar máquinas com LocalSend/Impressione")
        btn_refresh.clicked.connect(self.manual_multicast_search)
        row_dev.addWidget(btn_refresh)

        btn_sweep = QPushButton("🌐 Varredura Sub-rede")
        btn_sweep.setToolTip("Modo Fallback: varre toda a faixa de IPs se o roteador bloquear multicast")
        btn_sweep.clicked.connect(self.manual_subnet_sweep)
        row_dev.addWidget(btn_sweep)

        dev_layout.addLayout(row_dev)

        # Linha para IP manual ou edição direta
        row_ip = QHBoxLayout()
        row_ip.addWidget(QLabel("IP / Hostname:"))
        self.input_manual_ip = QLineEdit("192.168.15.118")
        row_ip.addWidget(self.input_manual_ip, stretch=3)

        row_ip.addWidget(QLabel("Porta:"))
        self.input_manual_port = QLineEdit(str(LOCALSEND_PORT))
        self.input_manual_port.setFixedWidth(75)
        row_ip.addWidget(self.input_manual_port)

        self.btn_fetch_printers = QPushButton("🔍 Consultar Impressoras")
        self.btn_fetch_printers.clicked.connect(self.fetch_remote_printers)
        row_ip.addWidget(self.btn_fetch_printers)
        dev_layout.addLayout(row_ip)

        layout.addWidget(dev_group)

        # Grupo: Impressora no Destino
        print_group = QGroupBox("2. Impressora na Máquina de Destino")
        print_layout = QVBoxLayout(print_group)
        self.remote_printer_combo = QComboBox()
        self.remote_printer_combo.addItem("-- Usar impressora padrão do destino --", "")
        print_layout.addWidget(self.remote_printer_combo)
        layout.addWidget(print_group)

        # Grupo: Arquivo para Impressão
        file_group = QGroupBox("3. Arquivo para Envio & Impressão Remota")
        file_layout = QVBoxLayout(file_group)

        file_btn_layout = QHBoxLayout()
        btn_select_file = QPushButton("📂 Selecionar Documento (PDF, Imagem, TXT)")
        btn_select_file.clicked.connect(self.select_file)
        file_btn_layout.addWidget(btn_select_file)

        self.lbl_file_info = QLabel("Nenhum arquivo selecionado.")
        self.lbl_file_info.setStyleSheet("color: #64748B; font-style: italic;")
        file_btn_layout.addWidget(self.lbl_file_info, stretch=2)
        file_layout.addLayout(file_btn_layout)

        layout.addWidget(file_group)

        # Barra de Progresso e Envio
        self.progress_bar = QProgressBar()
        self.progress_bar.setValue(0)
        self.progress_bar.setVisible(False)
        layout.addWidget(self.progress_bar)

        self.btn_send = QPushButton("🚀 Enviar para Impressão Remota (LocalSend Protocol)")
        self.btn_send.setObjectName("PrimaryButton")
        self.btn_send.clicked.connect(self.send_print_job)
        layout.addWidget(self.btn_send)

        layout.addStretch()
        self.tabs.addTab(widget, "📤 Enviar Impressão")

    # --------------------------------------------------------------------------
    # ABA 2: CONFIGURAÇÕES DO SERVIDOR LOCAL
    # --------------------------------------------------------------------------
    def init_settings_tab(self):
        widget = QWidget()
        layout = QVBoxLayout(widget)
        layout.setContentsMargins(16, 16, 16, 16)
        layout.setSpacing(12)

        server_group = QGroupBox("Identidade na Rede & Servidor de Recepção")
        server_layout = QFormLayout(server_group)

        self.input_alias = QLineEdit(DEVICE_ALIAS)
        self.input_alias.textChanged.connect(self.on_alias_changed)
        server_layout.addRow("Nome deste Computador (Alias LocalSend):", self.input_alias)

        self.chk_server_active = QCheckBox("Manter Servidor Ativo na Rede Local")
        self.chk_server_active.setChecked(True)
        self.chk_server_active.stateChanged.connect(self.toggle_server_status)
        server_layout.addRow(self.chk_server_active)

        self.chk_auto_print = QCheckBox("Imprimir automaticamente documentos recebidos via LocalSend")
        self.chk_auto_print.setChecked(True)
        self.chk_auto_print.stateChanged.connect(self.toggle_auto_print)
        server_layout.addRow(self.chk_auto_print)

        self.printer_combo = QComboBox()
        self.printer_combo.addItem("-- Usar Impressora Padrão do Sistema --", "")
        for p in get_system_printers():
            self.printer_combo.addItem(p, p)
        self.printer_combo.currentIndexChanged.connect(self.change_receive_printer)
        server_layout.addRow("Impressora Física USB Conectada:", self.printer_combo)

        layout.addWidget(server_group)

        sys_group = QGroupBox("Sistema Operacional")
        sys_layout = QFormLayout(sys_group)
        self.chk_autostart = QCheckBox(f"Iniciar automaticamente com o {platform.system()}")
        self.chk_autostart.setChecked(check_autostart_enabled())
        self.chk_autostart.stateChanged.connect(self.toggle_autostart_handler)
        sys_layout.addRow(self.chk_autostart)
        layout.addWidget(sys_group)

        status_group = QGroupBox("Status da Conexão LocalSend")
        status_layout = QVBoxLayout(status_group)
        self.lbl_server_status = QLabel("Carregando status...")
        self.lbl_server_status.setStyleSheet("font-size: 13px; font-weight: bold; color: #15803D;")
        status_layout.addWidget(self.lbl_server_status)
        layout.addWidget(status_group)

        layout.addStretch()
        self.tabs.addTab(widget, "⚙️ Configurações & Servidor")

    # --------------------------------------------------------------------------
    # ABA 3: DISPOSITIVOS & HISTÓRICO
    # --------------------------------------------------------------------------
    def init_logs_tab(self):
        widget = QWidget()
        layout = QVBoxLayout(widget)
        layout.setContentsMargins(16, 16, 16, 16)
        layout.setSpacing(12)

        layout.addWidget(QLabel("<b>Dispositivos Conectados na Rede Local:</b>"))
        self.table_devices = QTableWidget(0, 5)
        self.table_devices.setHorizontalHeaderLabels(["Nome / Alias", "Endereço IP", "Porta", "S.O. / Modelo", "Tipo"])
        self.table_devices.horizontalHeader().setSectionResizeMode(QHeaderView.Stretch)
        layout.addWidget(self.table_devices)

        layout.addWidget(QLabel("<b>Histórico de Atividades & Logs:</b>"))
        self.txt_logs = QTextEdit()
        self.txt_logs.setReadOnly(True)
        self.txt_logs.setStyleSheet("background-color: #0F172A; color: #38BDF8; font-family: monospace; font-size: 12px;")
        layout.addWidget(self.txt_logs)

        self.tabs.addTab(widget, "📋 Dispositivos & Logs")

    # --------------------------------------------------------------------------
    # EVENTOS E MANIPULAÇÃO ASSÍNCRONA SEGURA
    # --------------------------------------------------------------------------
    def on_devices_updated(self):
        devices = discovery_service.get_all_devices()
        current_data = self.combo_devices.currentData()
        current_fp = current_data.get("fingerprint") if isinstance(current_data, dict) else None

        self.combo_devices.blockSignals(True)
        self.combo_devices.clear()

        if not devices:
            self.combo_devices.addItem("-- 🔍 Nenhum outro dispositivo detectado via Multicast --", None)
        else:
            self.combo_devices.addItem("-- Selecione um dispositivo descoberto --", None)
            for d in devices:
                alias = d.get("alias", "Desconhecido")
                ip = d.get("ip", "")
                port = d.get("port", LOCALSEND_PORT)
                model = d.get("deviceModel", "")
                is_imp = d.get("is_impressione", False)
                icon = "🖨️" if is_imp else "📱"
                badge = "[Impressão Direta]" if is_imp else "[LocalSend Oficial]"
                label = f"{icon} {alias} ({ip}:{port}) - {model} {badge}"
                self.combo_devices.addItem(label, d)

        self.combo_devices.addItem("-- ✏️ Digitar IP manualmente --", "manual")

        # Restaurar seleção se ainda existir
        if current_fp:
            for i in range(self.combo_devices.count()):
                item_data = self.combo_devices.itemData(i)
                if isinstance(item_data, dict) and item_data.get("fingerprint") == current_fp:
                    self.combo_devices.setCurrentIndex(i)
                    break

        self.combo_devices.blockSignals(False)

        # Atualizar tabela na aba de dispositivos
        self.table_devices.setRowCount(len(devices))
        for row, d in enumerate(devices):
            self.table_devices.setItem(row, 0, QTableWidgetItem(str(d.get("alias", ""))))
            self.table_devices.setItem(row, 1, QTableWidgetItem(str(d.get("ip", ""))))
            self.table_devices.setItem(row, 2, QTableWidgetItem(str(d.get("port", ""))))
            self.table_devices.setItem(row, 3, QTableWidgetItem(str(d.get("deviceModel", ""))))
            kind = "Impressione (Servidor de Impressão)" if d.get("is_impressione") else "LocalSend Oficial"
            self.table_devices.setItem(row, 4, QTableWidgetItem(kind))

    def on_device_selected(self, index):
        data = self.combo_devices.currentData()
        if isinstance(data, dict):
            ip = data.get("ip", "")
            port = data.get("port", LOCALSEND_PORT)
            self.input_manual_ip.setText(ip)
            self.input_manual_port.setText(str(port))
            
            # Atualizar impressoras se vierem no anúncio
            printers = data.get("printers", [])
            self.remote_printer_combo.clear()
            self.remote_printer_combo.addItem("-- Usar impressora padrão do destino --", "")
            for p in printers:
                self.remote_printer_combo.addItem(p, p)

            # Se for um nó Impressione e a lista estiver vazia, consulta em segundo plano
            if data.get("is_impressione") and not printers:
                self.fetch_remote_printers()

    def manual_multicast_search(self):
        add_log("Disparando busca manual via Multicast UDP...")
        discovery_service.send_announcement(announce=True)
        QMessageBox.information(self, "LocalSend", "Pacote de anúncio multicast transmitido na rede local!")

    def manual_subnet_sweep(self):
        threading.Thread(target=discovery_service.sweep_subnet, daemon=True).start()
        QMessageBox.information(self, "LocalSend Fallback", "Varredura de sub-rede iniciada em segundo plano!\nDispositivos aparecerão em instantes.")

    def fetch_remote_printers(self):
        ip = self.input_manual_ip.text().strip()
        port = int(self.input_manual_port.text().strip() or LOCALSEND_PORT)
        if not ip:
            QMessageBox.warning(self, "Aviso", "Informe o IP de destino primeiro.")
            return

        self.btn_fetch_printers.setEnabled(False)
        self.btn_fetch_printers.setText("Consultando...")

        # Executa consulta em QThread para nunca travar a interface
        data = self.combo_devices.currentData()
        proto = data.get("protocol", "https") if isinstance(data, dict) else "https"
        self.printer_fetch_worker = PrinterFetchWorker(ip, port, proto)
        self.printer_fetch_worker.printers_fetched.connect(self.on_remote_printers_fetched)
        self.printer_fetch_worker.start()

    def on_remote_printers_fetched(self, ip, printers, error):
        self.btn_fetch_printers.setEnabled(True)
        self.btn_fetch_printers.setText("🔍 Consultar Impressoras")

        self.remote_printer_combo.clear()
        self.remote_printer_combo.addItem("-- Usar impressora padrão do destino --", "")
        for p in printers:
            self.remote_printer_combo.addItem(p, p)

        if printers:
            QMessageBox.information(self, "Impressoras Encontradas", f"Encontradas {len(printers)} impressoras na máquina remota ({ip})!")
        elif error:
            add_log(f"Aviso ao consultar impressoras em {ip}: {error}")
            QMessageBox.warning(self, "Aviso", f"Não foi possível obter lista de impressoras ({error}).\nUsando impressora padrão do sistema de destino.")

    def select_file(self):
        file_path, _ = QFileDialog.getOpenFileName(
            self, "Selecionar Arquivo para Impressão", "",
            "Arquivos Suportados (*.pdf *.png *.jpg *.jpeg *.txt);;Todos os Arquivos (*.*)"
        )
        if file_path:
            self.selected_file_path = file_path
            fname = os.path.basename(file_path)
            fsize_kb = os.path.getsize(file_path) / 1024
            self.lbl_file_info.setText(f"Pronto: {fname} ({fsize_kb:.1f} KB)")
            self.lbl_file_info.setStyleSheet("color: #15803D; font-weight: bold;")

    def send_print_job(self):
        if not self.selected_file_path:
            QMessageBox.warning(self, "Aviso", "Selecione um arquivo para imprimir primeiro!")
            return

        target_ip = self.input_manual_ip.text().strip()
        target_port = int(self.input_manual_port.text().strip() or LOCALSEND_PORT)
        target_printer = self.remote_printer_combo.currentData()

        if not target_ip:
            QMessageBox.warning(self, "Aviso", "Informe o endereço IP do destino.")
            return

        data = self.combo_devices.currentData()
        proto = data.get("protocol", "https") if isinstance(data, dict) else "https"

        self.btn_send.setEnabled(False)
        self.progress_bar.setVisible(True)
        self.progress_bar.setValue(10)
        self.btn_send.setText("Iniciando comunicação...")

        # Utiliza TransferWorker via QThread com Signals para total fluidez
        self.transfer_worker = TransferWorker(
            target_ip, target_port, proto,
            self.selected_file_path, target_printer
        )
        self.transfer_worker.progress.connect(self.on_transfer_progress)
        self.transfer_worker.finished.connect(self.on_transfer_finished)
        self.transfer_worker.start()

    def on_transfer_progress(self, msg, pct):
        self.progress_bar.setValue(pct)
        self.btn_send.setText(msg)

    def on_transfer_finished(self, success, message):
        self.btn_send.setEnabled(True)
        self.btn_send.setText("🚀 Enviar para Impressão Remota (LocalSend Protocol)")
        
        if success:
            self.progress_bar.setValue(100)
            add_log(f"Sucesso no envio: {message}")
            QMessageBox.information(self, "Transferência Concluída", message)
        else:
            self.progress_bar.setVisible(False)
            self.progress_bar.setValue(0)
            add_log(f"Falha no envio: {message}")
            QMessageBox.critical(self, "Falha no Envio", f"Não foi possível concluir a transferência:\n\n{message}")

    def on_alias_changed(self, text):
        global DEVICE_ALIAS
        if text.strip():
            DEVICE_ALIAS = text.strip()

    def toggle_server_status(self, state):
        global SERVER_ACTIVE
        SERVER_ACTIVE = (state == Qt.Checked.value)
        add_log(f"Servidor {'ativado' if SERVER_ACTIVE else 'pausado'}.")

    def toggle_auto_print(self, state):
        global AUTO_PRINT_ENABLED
        AUTO_PRINT_ENABLED = (state == Qt.Checked.value)
        add_log(f"Impressão automática ao receber: {AUTO_PRINT_ENABLED}.")

    def change_receive_printer(self, index):
        global SELECTED_PRINTER_FOR_RECEIVE
        SELECTED_PRINTER_FOR_RECEIVE = self.printer_combo.itemData(index)

    def toggle_autostart_handler(self, state):
        toggle_autostart(state == Qt.Checked.value)

    def update_periodic_ui(self):
        status_text = (
            f"● Servidor LocalSend: {'ONLINE' if SERVER_ACTIVE else 'PAUSADO'} | "
            f"IP Local: {get_local_ip()}:{ACTUAL_SERVER_PORT} ({ACTUAL_PROTOCOL.upper()}) | "
            f"Multicast: {MULTICAST_ADDR}:{LOCALSEND_PORT}"
        )
        self.lbl_server_status.setText(status_text)
        color = "#15803D" if SERVER_ACTIVE else "#DC2626"
        self.lbl_server_status.setStyleSheet(f"font-size: 13px; font-weight: bold; color: {color};")

        with logs_lock:
            all_logs = "\n".join(activity_logs)
        if self.txt_logs.toPlainText() != all_logs:
            self.txt_logs.setPlainText(all_logs)
            self.txt_logs.verticalScrollBar().setValue(self.txt_logs.verticalScrollBar().maximum())

# ==============================================================================
# PONTO DE ENTRADA DA APLICAÇÃO
# ==============================================================================
if __name__ == "__main__":
    app = QApplication(sys.argv)
    window = ImpressioneApp()
    window.show()
    sys.exit(app.exec())