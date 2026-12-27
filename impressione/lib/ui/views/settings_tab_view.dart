import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../services/printer_settings_service.dart';
import '../view_models/app_view_model.dart';
import '../widgets/compose_card.dart';
import '../widgets/status_chip.dart';

class SettingsTabView extends StatefulWidget {
  final AppViewModel viewModel;

  const SettingsTabView({super.key, required this.viewModel});

  @override
  State<SettingsTabView> createState() => _SettingsTabViewState();
}

class _SettingsTabViewState extends State<SettingsTabView> {
  static const _androidPrintSettingsChannel =
      MethodChannel('com.impressione.app/print_settings');
  final PrinterSettingsService _printerSettingsService =
      PrinterSettingsService();
  late TextEditingController _aliasController;

  @override
  void initState() {
    super.initState();
    _aliasController = TextEditingController(text: widget.viewModel.alias);
  }

  @override
  void dispose() {
    _aliasController.dispose();
    super.dispose();
  }

  Future<void> _openPrinterSettings() async {
    try {
      if (Platform.isAndroid) {
        await _androidPrintSettingsChannel
            .invokeMethod<void>('openPrintSettings');
      } else {
        await _printerSettingsService.open();
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível abrir as configurações de impressão: ${error.message ?? error.code}',
          ),
        ),
      );
    } on ProcessException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível abrir as configurações de impressoras: $error',
          ),
        ),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Configurações de impressão não disponíveis neste Android.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;

            return SingleChildScrollView(
              padding: EdgeInsets.all(isNarrow ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Configurações',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ajuste o isolamento de rede, servidor e preferências de impressão.',
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Card de Isolamento de Rede
                  _buildIsolationConfig(context, vm),
                  const SizedBox(height: 16),

                  // Card do Servidor HTTP
                  _buildServerConfig(context, vm),
                  const SizedBox(height: 16),

                  if (vm.supportsLaunchAtStartup) ...[
                    _buildStartupConfig(context, vm),
                    const SizedBox(height: 16),
                  ],

                  // Card de Impressão
                  _buildPrinterConfig(context, vm),
                  const SizedBox(height: 16),

                  // Card de Identidade
                  _buildIdentityConfig(context, vm),
                  const SizedBox(height: 16),

                  // Card Sobre e Licenças
                  _buildAboutConfig(context),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildIsolationConfig(BuildContext context, AppViewModel vm) {
    final isIsolated = vm.isolateFromLocalSend;

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.shield_rounded, color: AppTheme.primaryColor),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Isolamento de Rede',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: isIsolated ? 'Isolado' : 'Híbrido',
                color:
                    isIsolated ? AppTheme.primaryColor : AppTheme.accentAmber,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Isolar do LocalSend Oficial',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text(
              'Opera em porta e canal Multicast próprios do Impressione (53388 / 224.0.0.188). '
              'Impede que instâncias oficiais do LocalSend interfiram na rede ou causem conflitos de porta.',
            ),
            value: isIsolated,
            onChanged: (val) => vm.setIsolateFromLocalSend(val),
          ),
        ],
      ),
    );
  }

  Widget _buildServerConfig(BuildContext context, AppViewModel vm) {
    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.dns_rounded, color: AppTheme.secondaryColor),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Servidor de Rede',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: vm.isServerRunning ? 'Online' : 'Offline',
                color: vm.isServerRunning
                    ? AppTheme.accentGreen
                    : AppTheme.accentRed,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ativar Servidor de Recebimento',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text(
                'Permite que outros aparelhos na rede enviem arquivos para impressão.'),
            value: vm.serverEnabled,
            onChanged: (val) => vm.toggleServer(val),
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Endereço IP Local',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(
                      vm.localIp,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontFamily: 'monospace'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Porta Ativa',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(
                      '${vm.serverPort}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontFamily: 'monospace'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrinterConfig(BuildContext context, AppViewModel vm) {
    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.print_rounded, color: AppTheme.accentGreen),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Configuração da Impressora',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: vm.refreshPrinters,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Atualizar'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (vm.printers.isEmpty && !Platform.isAndroid)
            const Text(
              'Nenhuma impressora física detectada no sistema operacional.',
              style: TextStyle(
                  color: AppTheme.accentAmber, fontWeight: FontWeight.w600),
            )
          else if (vm.printers.isNotEmpty) ...[
            const Text('Impressora Padrão para Recebimento:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue:
                  vm.selectedPrinter.isNotEmpty ? vm.selectedPrinter : null,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.local_printshop_outlined),
              ),
              items: vm.printers.map((p) {
                return DropdownMenuItem<String>(
                  value: p.name,
                  child: Text(
                    '${p.name}${p.isDefault ? " (Padrão do SO)" : ""}',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) vm.selectPrinter(val);
              },
            ),
          ],
          if (Platform.isAndroid)
            const Text(
              'As impressoras são detectadas e selecionadas pelo diálogo nativo do Android.',
            ),
          if (Platform.isAndroid || PrinterSettingsService.isDesktopSupported)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  onPressed: _openPrinterSettings,
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: Text(
                    Platform.isAndroid
                        ? 'Gerenciar serviços de impressão'
                        : 'Gerenciar impressoras do sistema',
                  ),
                ),
              ),
            ),
          if (vm.supportsWindowsPrinter)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Disponibilizar como impressora no Windows',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Registra uma fila IPP do Impressione. O Windows pode pedir confirmação administrativa; '
                'o app precisa estar aberto ou iniciar com o Windows.',
              ),
              value: vm.windowsPrinterEnabled,
              onChanged: (value) async {
                try {
                  await vm.setWindowsPrinterEnabled(value);
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Não foi possível atualizar a fila do Windows: $error',
                      ),
                    ),
                  );
                }
              },
            ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Impressão Automática ao Receber',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text(
                'Imprime documentos e imagens imediatamente no spooler assim que o upload for finalizado.'),
            value: vm.autoPrint,
            onChanged: (val) => vm.setAutoPrint(val),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Impressão Direta',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text(
                'Envia direto para a impressora. Desative para abrir a pré-visualização e ajustar a impressão.'),
            value: vm.directPrint,
            onChanged: (val) => vm.setDirectPrint(val),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Excluir Arquivo Temporário Após Impressão',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text(
                'Remove o arquivo da pasta temporária após envio bem-sucedido para a fila de impressão.'),
            value: vm.deleteAfterPrint,
            onChanged: (val) => vm.setDeleteAfterPrint(val),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed:
                  vm.selectedPrinter.isNotEmpty ? () => vm.testPrint() : null,
              icon: const Icon(Icons.text_snippet_outlined, size: 18),
              label: const Text('Imprimir Página de Teste'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartupConfig(BuildContext context, AppViewModel vm) {
    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.power_settings_new_rounded,
                  color: AppTheme.primaryColor),
              SizedBox(width: 8),
              Text(
                'Inicialização do Sistema',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Iniciar com o sistema',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Abre o Impressione ao entrar na sua sessão do Windows, Linux ou macOS.',
            ),
            value: vm.launchAtStartup,
            onChanged: (value) async {
              try {
                await vm.setLaunchAtStartup(value);
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Não foi possível alterar a inicialização automática: $error',
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityConfig(BuildContext context, AppViewModel vm) {
    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_rounded, color: AppTheme.primaryLight),
              SizedBox(width: 8),
              Text(
                'Nome do Dispositivo na Rede (Alias)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aliasController,
                  decoration: const InputDecoration(
                    hintText: 'Digite o nome do nó',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () {
                  vm.setAlias(_aliasController.text);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Nome do dispositivo atualizado com sucesso!')),
                  );
                },
                child: const Text('Salvar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutConfig(BuildContext context) {
    final theme = Theme.of(context);

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppTheme.primaryColor),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Sobre e Licenças',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Impressione 1.5 (1.5.0+2)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Distribuído sob a Apache License, Version 2.0.\n'
            'Camada de rede e descoberta adaptada do LocalSend (Apache 2.0) '
            'para fluxos de impressão em rede local.',
            style: TextStyle(
              fontSize: 13,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Impressione',
                    applicationVersion: '1.5 (1.5.0+2)',
                    applicationIcon: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icons/app_icon_256.png',
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                    applicationLegalese:
                        'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\n'
                        'Licenciado sob Apache License, Version 2.0.\n'
                        'Camada de rede/descoberta atribuída ao LocalSend (Apache 2.0) '
                        'e adaptada para impressão em rede local.',
                  );
                },
                icon: const Icon(Icons.info_rounded, size: 18),
                label: const Text('Sobre o App'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  showLicensePage(
                    context: context,
                    applicationName: 'Impressione',
                    applicationVersion: '1.5 (1.5.0+2)',
                    applicationLegalese:
                        'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\n'
                        'Licenciado sob Apache License, Version 2.0.\n'
                        'Consulte LICENSE e NOTICE na raiz do repositório para os termos '
                        'completos e atribuição ao LocalSend (Apache 2.0).',
                  );
                },
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Ver Licenças e Avisos'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
