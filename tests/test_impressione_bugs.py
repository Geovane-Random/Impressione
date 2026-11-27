"""
Testes automatizados para os bugs corrigidos no Impressione 1.0 LTS.
Executa via: python tests/test_impressione_bugs.py

Cobertura:
  BUG-01  reusePort não suportado no Windows
  BUG-02  Incorrect use of ParentDataWidget (Flexible em label de ElevatedButton)
  BUG-03  RenderFlex overflow 13px nos DeviceCards
  BUG-04  Modo isolado: dispositivos não descobertos
  BUG-05  Modo isolado: prepare-upload rejeitado (403) sem is_impressione/signature
  BUG-06  Configurações não persistem entre reinicializações
  BUG-07  Switch animation trava (notifyListeners() tardio)
  BUG-08  Servidor não religar após desligar (race condition no toggleServer)
"""

import ast
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FLUTTER_LIB = os.path.join(ROOT, "impressione_flutter", "lib")
SERVICES_DIR = os.path.join(FLUTTER_LIB, "services")
VIEWS_DIR = os.path.join(FLUTTER_LIB, "ui", "views")
VM_DIR = os.path.join(FLUTTER_LIB, "ui", "view_models")
WIDGETS_DIR = os.path.join(FLUTTER_LIB, "ui", "widgets")


def read(path: str) -> str:
    with open(path, encoding="utf-8") as f:
        return f.read()


# ---------------------------------------------------------------------------
# BUG-01 – reusePort no Windows
# ---------------------------------------------------------------------------
class TestBug01ReusePortWindows(unittest.TestCase):
    """reusePort: !Platform.isWindows  evita crash no Windows."""

    def test_discovery_service_no_unconditional_reusePort_true(self):
        src = read(os.path.join(SERVICES_DIR, "discovery_service.dart"))
        # Não deve existir `reusePort: true` sem a guarda de plataforma
        self.assertNotIn(
            "reusePort: true",
            src,
            "discovery_service.dart não deve usar reusePort: true incondicionalmente",
        )

    def test_discovery_service_has_platform_guard(self):
        src = read(os.path.join(SERVICES_DIR, "discovery_service.dart"))
        self.assertIn(
            "Platform.isWindows",
            src,
            "discovery_service.dart deve checar Platform.isWindows antes de usar reusePort",
        )


# ---------------------------------------------------------------------------
# BUG-02 – ParentDataWidget (Flexible em label de ElevatedButton)
# ---------------------------------------------------------------------------
class TestBug02ParentDataWidget(unittest.TestCase):
    """ElevatedButton.icon label NÃO pode ter Flexible como filho direto."""

    def _assert_no_flexible_in_button_label(self, path: str):
        src = read(path)
        # Detecta padrão: label: Flexible( ou label: const Flexible(
        pattern = re.compile(r"label\s*:\s*(?:const\s+)?Flexible\s*\(")
        matches = pattern.findall(src)
        self.assertEqual(
            matches,
            [],
            f"{os.path.basename(path)}: label de botão não pode ser Flexible. "
            f"Encontrado: {matches}",
        )

    def test_send_tab_view(self):
        self._assert_no_flexible_in_button_label(
            os.path.join(VIEWS_DIR, "send_tab_view.dart")
        )

    def test_receive_tab_view(self):
        self._assert_no_flexible_in_button_label(
            os.path.join(VIEWS_DIR, "receive_tab_view.dart")
        )

    def test_settings_tab_view(self):
        self._assert_no_flexible_in_button_label(
            os.path.join(VIEWS_DIR, "settings_tab_view.dart")
        )


# ---------------------------------------------------------------------------
# BUG-03 – RenderFlex overflow nos DeviceCards
# ---------------------------------------------------------------------------
class TestBug03DeviceCardOverflow(unittest.TestCase):
    """DeviceCard deve usar mainAxisSize: MainAxisSize.min para não estourar."""

    def test_device_card_column_has_min_axis_size(self):
        src = read(os.path.join(WIDGETS_DIR, "device_card.dart"))
        self.assertIn(
            "mainAxisSize: MainAxisSize.min",
            src,
            "device_card.dart: Column deve ter mainAxisSize: MainAxisSize.min "
            "para evitar overflow dentro de cards com largura fixa",
        )

    def test_send_tab_uses_wrap_not_fixed_height_grid(self):
        src = read(os.path.join(VIEWS_DIR, "send_tab_view.dart"))
        # GridView com extent fixo era o causador; agora deve usar Wrap
        self.assertNotIn(
            "GridView.builder",
            src,
            "send_tab_view.dart: usar GridView.builder com altura fixa causa overflow; "
            "usar Wrap com LayoutBuilder",
        )
        self.assertIn("Wrap(", src, "send_tab_view.dart deve usar Wrap para layout dos cards")


# ---------------------------------------------------------------------------
# BUG-04 – Descoberta modo isolado
# ---------------------------------------------------------------------------
class TestBug04IsolatedDiscovery(unittest.TestCase):
    """discovery_service.dart deve tentar todas as interfaces de rede."""

    def test_iterates_network_interfaces(self):
        src = read(os.path.join(SERVICES_DIR, "discovery_service.dart"))
        self.assertIn(
            "NetworkInterface.list",
            src,
            "discovery_service.dart deve listar todas as interfaces para juntar multicast",
        )

    def test_has_directed_broadcast_or_subnet_sweep(self):
        src = read(os.path.join(SERVICES_DIR, "discovery_service.dart"))
        has_broadcast = "255" in src or "broadcast" in src.lower()
        has_sweep = "sweepSubnet" in src or "sweep" in src.lower()
        self.assertTrue(
            has_broadcast or has_sweep,
            "discovery_service.dart deve ter varredura de sub-rede ou broadcast dirigido como fallback",
        )

    def test_isolated_port_constant_differs_from_localsend(self):
        constants_path = os.path.join(
            FLUTTER_LIB, "core", "constants", "network_constants.dart"
        )
        src = read(constants_path)
        # Porta Impressione isolada deve ser diferente da LocalSend (53317)
        self.assertIn(
            "53388",
            src,
            "network_constants.dart deve definir porta isolada 53388 diferente da LocalSend 53317",
        )


# ---------------------------------------------------------------------------
# BUG-05 – prepare-upload rejeitado sem is_impressione/signature
# ---------------------------------------------------------------------------
class TestBug05PrepareUploadPayload(unittest.TestCase):
    """client_transfer_service.dart deve enviar is_impressione e signature."""

    def test_prepare_upload_has_is_impressione(self):
        src = read(os.path.join(SERVICES_DIR, "client_transfer_service.dart"))
        self.assertIn(
            "is_impressione",
            src,
            "client_transfer_service.dart: payload de prepare-upload deve incluir is_impressione",
        )

    def test_prepare_upload_has_signature(self):
        src = read(os.path.join(SERVICES_DIR, "client_transfer_service.dart"))
        self.assertIn(
            "signature",
            src,
            "client_transfer_service.dart: payload de prepare-upload deve incluir signature",
        )


# ---------------------------------------------------------------------------
# BUG-06 – Persistência de configurações
# ---------------------------------------------------------------------------
class TestBug06SettingsPersistence(unittest.TestCase):
    """settings_service.dart deve existir e persistir campos críticos."""

    def setUp(self):
        self.src = read(os.path.join(SERVICES_DIR, "settings_service.dart"))

    def test_settings_service_exists(self):
        self.assertIn("class SettingsService", self.src)

    def test_persists_isolate_mode(self):
        self.assertIn("isolateFromLocalSend", self.src)

    def test_persists_server_enabled(self):
        self.assertIn("serverEnabled", self.src)

    def test_persists_fingerprint(self):
        self.assertIn("fingerprint", self.src)

    def test_persists_selected_printer(self):
        self.assertIn("selectedPrinter", self.src)

    def test_uses_json_file(self):
        self.assertTrue(
            "jsonDecode" in self.src or "json.decode" in self.src,
            "settings_service.dart deve usar JSON para persistência",
        )

    def test_app_view_model_loads_settings_on_init(self):
        vm = read(os.path.join(VM_DIR, "app_view_model.dart"))
        self.assertIn(
            "_loadSavedSettings",
            vm,
            "app_view_model.dart deve chamar _loadSavedSettings() no init()",
        )
        self.assertIn(
            "_persistSettings",
            vm,
            "app_view_model.dart deve ter _persistSettings() para salvar estado",
        )


# ---------------------------------------------------------------------------
# BUG-07 – Switch animation (notifyListeners tardio)
# ---------------------------------------------------------------------------
class TestBug07SwitchAnimation(unittest.TestCase):
    """
    setIsolateFromLocalSend e toggleServer devem chamar notifyListeners()
    ANTES do primeiro await para a animação do Switch funcionar.
    """

    def _get_method_body(self, src: str, method_name: str) -> str:
        """Extrai o corpo de um método Dart de forma simples."""
        idx = src.find(f"Future<void> {method_name}(")
        if idx == -1:
            idx = src.find(f"void {method_name}(")
        self.assertNotEqual(idx, -1, f"Método {method_name} não encontrado")
        # Avança até o '{' de abertura do corpo
        brace_start = src.index("{", idx)
        depth = 0
        end = brace_start
        for i, ch in enumerate(src[brace_start:], brace_start):
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        return src[brace_start : end + 1]

    def test_set_isolate_notifies_before_await(self):
        vm = read(os.path.join(VM_DIR, "app_view_model.dart"))
        body = self._get_method_body(vm, "setIsolateFromLocalSend")
        notify_pos = body.find("notifyListeners()")
        await_pos = body.find("await ")
        self.assertGreater(
            notify_pos,
            0,
            "setIsolateFromLocalSend deve chamar notifyListeners()",
        )
        self.assertLess(
            notify_pos,
            await_pos,
            "setIsolateFromLocalSend: notifyListeners() deve vir ANTES do primeiro await",
        )

    def test_toggle_server_notifies_before_await(self):
        vm = read(os.path.join(VM_DIR, "app_view_model.dart"))
        body = self._get_method_body(vm, "toggleServer")
        notify_pos = body.find("notifyListeners()")
        await_pos = body.find("await ")
        self.assertGreater(
            notify_pos,
            0,
            "toggleServer deve chamar notifyListeners()",
        )
        self.assertLess(
            notify_pos,
            await_pos,
            "toggleServer: notifyListeners() deve vir ANTES do primeiro await",
        )

    def test_receive_tab_switch_uses_server_enabled(self):
        """Switch no banner de receive_tab deve usar serverEnabled (valor otimista)."""
        src = read(os.path.join(VIEWS_DIR, "receive_tab_view.dart"))
        # Verifica que o Switch não usa isRunning como value
        # (isRunning é atualizado só depois do await startServer())
        lines = src.splitlines()
        in_switch = False
        for i, line in enumerate(lines):
            if "Switch(" in line:
                in_switch = True
            if in_switch and "value:" in line:
                self.assertNotIn(
                    "isRunning",
                    line,
                    f"receive_tab_view.dart linha {i+1}: Switch.value deve usar "
                    "serverEnabled (atualizado otimisticamente), não isRunning",
                )
                in_switch = False

    def test_settings_tab_switch_uses_server_enabled(self):
        """SwitchListTile no settings_tab deve usar serverEnabled."""
        src = read(os.path.join(VIEWS_DIR, "settings_tab_view.dart"))
        # O SwitchListTile de servidor usa vm.serverEnabled
        self.assertIn(
            "vm.serverEnabled",
            src,
            "settings_tab_view.dart: SwitchListTile do servidor deve usar vm.serverEnabled",
        )


# ---------------------------------------------------------------------------
# BUG-08 – Servidor não religar (race condition)
# ---------------------------------------------------------------------------
class TestBug08ServerToggleRaceCondition(unittest.TestCase):
    """
    toggleServer deve aguardar stopServer() ANTES de chamar startServer(),
    garantindo que o singleton ServerService._isRunning seja false antes de
    tentar religar (evita o guard `if (_isRunning) return true` bloquear).
    """

    def _get_method_body(self, src: str, method_name: str) -> str:
        idx = src.find(f"Future<void> {method_name}(")
        self.assertNotEqual(idx, -1, f"Método {method_name} não encontrado")
        brace_start = src.index("{", idx)
        depth = 0
        end = brace_start
        for i, ch in enumerate(src[brace_start:], brace_start):
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        return src[brace_start : end + 1]

    def test_stop_is_awaited_before_start(self):
        vm = read(os.path.join(VM_DIR, "app_view_model.dart"))
        body = self._get_method_body(vm, "toggleServer")
        # await stopServer deve aparecer antes de await startServer no corpo
        stop_pos = body.find("await stopServer()")
        start_pos = body.find("await startServer()")
        self.assertGreater(stop_pos, 0, "toggleServer deve ter 'await stopServer()'")
        self.assertGreater(start_pos, 0, "toggleServer deve ter 'await startServer()'")
        self.assertLess(
            stop_pos,
            start_pos,
            "toggleServer: await stopServer() deve aparecer ANTES de await startServer() "
            "para evitar race condition com ServerService._isRunning",
        )

    def test_no_unawaited_persist_before_stop(self):
        """
        _persistSettings NÃO pode ser unawaited antes do stopServer,
        pois isso causava a race condition original.
        """
        vm = read(os.path.join(VM_DIR, "app_view_model.dart"))
        body = self._get_method_body(vm, "toggleServer")
        # unawaited(_persistSettings) não deve aparecer antes de stopServer
        unawaited_pos = body.find("unawaited(_persistSettings())")
        stop_pos = body.find("await stopServer()")
        if unawaited_pos != -1 and stop_pos != -1:
            self.assertGreater(
                unawaited_pos,
                stop_pos,
                "toggleServer: unawaited(_persistSettings()) não pode preceder stopServer(); "
                "isso causava race condition",
            )

    def test_server_service_start_guard(self):
        """ServerService.start() tem guard _isRunning para evitar dupla ligação."""
        src = read(os.path.join(SERVICES_DIR, "server_service.dart"))
        self.assertIn(
            "_isRunning",
            src,
            "server_service.dart deve ter guard _isRunning em start()",
        )

    def test_server_service_stop_resets_running_flag(self):
        """ServerService.stop() deve zerar _isRunning."""
        src = read(os.path.join(SERVICES_DIR, "server_service.dart"))
        # Dentro do stop(), _isRunning = false deve existir
        stop_idx = src.find("Future<void> stop()")
        self.assertNotEqual(stop_idx, -1, "server_service.dart deve ter método stop()")
        stop_body_start = src.index("{", stop_idx)
        stop_body_end = src.index("}", stop_body_start)
        stop_body = src[stop_body_start:stop_body_end]
        self.assertIn(
            "_isRunning = false",
            stop_body,
            "ServerService.stop() deve setar _isRunning = false",
        )


# ---------------------------------------------------------------------------
# Runner
# ---------------------------------------------------------------------------
if __name__ == "__main__":
    loader = unittest.TestLoader()
    suite = loader.loadTestsFromModule(sys.modules[__name__])
    runner = unittest.TextTestRunner(verbosity=2)
    result = runner.run(suite)
    sys.exit(0 if result.wasSuccessful() else 1)
