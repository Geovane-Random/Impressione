import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../../core/theme/app_theme.dart';
import '../../data/models/device_model.dart';
import '../view_models/app_view_model.dart';
import '../widgets/compose_card.dart';
import '../widgets/device_card.dart';

class SendTabView extends StatelessWidget {
  final AppViewModel viewModel;

  const SendTabView({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabeçalho da seção de envio
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Enviar Documentos',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Selecione os arquivos e o nó de destino na rede local.',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: viewModel.rescanNetwork,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Atualizar Rede'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Área de seleção de arquivos
              _buildFilesSection(context),
              const SizedBox(height: 24),

              // Área de seleção de dispositivo de destino
              _buildDevicesSection(context),
              const SizedBox(height: 24),

              // Barra de progresso e botão de disparo
              _buildActionSection(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilesSection(BuildContext context) {
    final theme = Theme.of(context);
    final files = viewModel.selectedFiles;

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.folder_open_rounded, color: AppTheme.primaryColor),
                  const SizedBox(width: 8),
                  Text(
                    'Arquivos para Envio (${files.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              Row(
                children: [
                  if (files.isNotEmpty)
                    TextButton.icon(
                      onPressed: viewModel.clearFiles,
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                      label: const Text('Limpar'),
                      style: TextButton.styleFrom(foregroundColor: AppTheme.accentRed),
                    ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: viewModel.pickFiles,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Adicionar Arquivos'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (files.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Icon(
                      Icons.upload_file_rounded,
                      size: 48,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Nenhum arquivo adicionado ainda.',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: files.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final file = files[index];
                final name = p.basename(file.path);
                final sizeKb = file.existsSync() ? (file.lengthSync() / 1024).toStringAsFixed(1) : '0';

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.insert_drive_file_rounded, color: AppTheme.primaryColor),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text('$sizeKb KB • ${file.path}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => viewModel.removeFile(file),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildDevicesSection(BuildContext context) {
    final theme = Theme.of(context);
    final devices = viewModel.discoveredDevices;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.radar_rounded, color: AppTheme.accentGreen),
                const SizedBox(width: 8),
                Text(
                  'Nós Descobertos na Rede (${devices.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => _showManualIpDialog(context),
              icon: const Icon(Icons.link_rounded, size: 18),
              label: const Text('Digitar IP Manual'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (devices.isEmpty)
          ComposeCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    const CircularProgressIndicator(strokeWidth: 2.5),
                    const SizedBox(height: 16),
                    const Text(
                      'Buscando dispositivos LocalSend e Impressione na rede local...',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Certifique-se de que o app de destino está aberto na mesma rede Wi-Fi/Ethernet.',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 380,
              mainAxisExtent: 135,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index];
              final isSelected = viewModel.selectedDevice?.id == device.id;
              return DeviceCard(
                device: device,
                isSelected: isSelected,
                onSelect: () => viewModel.selectDevice(isSelected ? null : device),
              );
            },
          ),
      ],
    );
  }

  Widget _buildActionSection(BuildContext context) {
    final isSending = viewModel.isSending;
    final progress = viewModel.transferProgress;
    final status = viewModel.transferStatus;
    final canSend = viewModel.selectedDevice != null &&
        viewModel.selectedFiles.isNotEmpty &&
        !isSending;

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isSending || status.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  status,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: isSending ? progress : (status.contains('sucesso') ? 1.0 : 0.0),
                minHeight: 8,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 16),
          ],
          ElevatedButton.icon(
            onPressed: canSend ? () => viewModel.sendFiles() : null,
            icon: isSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(
              isSending
                  ? 'Transferindo...'
                  : (viewModel.selectedDevice == null
                      ? 'Selecione um nó de destino para enviar'
                      : 'Enviar para ${viewModel.selectedDevice!.alias}'),
            ),
          ),
        ],
      ),
    );
  }

  void _showManualIpDialog(BuildContext context) {
    final ipController = TextEditingController();
    final portController = TextEditingController(text: '53317');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Conectar via IP Manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ipController,
              decoration: const InputDecoration(
                labelText: 'Endereço IP (ex: 192.168.1.50)',
                prefixIcon: Icon(Icons.lan_outlined),
              ),
              keyboardType: TextInputType.datetime,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: portController,
              decoration: const InputDecoration(
                labelText: 'Porta',
                prefixIcon: Icon(Icons.numbers_rounded),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final ip = ipController.text.trim();
              final port = int.tryParse(portController.text.trim()) ?? 53317;
              if (ip.isNotEmpty) {
                final manualDevice = DeviceModel(
                  alias: 'Nó Manual ($ip)',
                  ip: ip,
                  port: port,
                );
                viewModel.selectDevice(manualDevice);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Conectar'),
          ),
        ],
      ),
    );
  }
}
