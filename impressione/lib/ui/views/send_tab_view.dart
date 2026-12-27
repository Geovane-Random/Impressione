import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../../core/theme/app_theme.dart';
import '../../data/models/device_model.dart';
import '../../data/models/print_job_options.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/client_transfer_service.dart';
import '../view_models/app_view_model.dart';
import '../widgets/compose_card.dart';
import '../widgets/device_card.dart';

class SendTabView extends StatefulWidget {
  final AppViewModel viewModel;

  const SendTabView({super.key, required this.viewModel});

  @override
  State<SendTabView> createState() => _SendTabViewState();
}

class _SendTabViewState extends State<SendTabView> {
  bool _isDraggingFiles = false;
  final TextEditingController _pagesController =
      TextEditingController(text: 'all');
  final TextEditingController _customPaperWidthController =
      TextEditingController(text: '80');
  String _paperSize = 'original';
  String _orientation = 'auto';
  String _scaling = 'fit';

  AppViewModel get viewModel => widget.viewModel;
  bool get _usesThermalPaper =>
      _paperSize == 'thermal_58mm' ||
      _paperSize == 'thermal_80mm' ||
      _paperSize == 'custom_thermal';
  double? get _customPaperWidthMm =>
      double.tryParse(_customPaperWidthController.text.replaceAll(',', '.'));
  bool get _customPaperWidthIsValid {
    final width = _customPaperWidthMm;
    return width != null &&
        width.isFinite &&
        width >= PrintJobOptions.minCustomPaperWidthMm &&
        width <= PrintJobOptions.maxCustomPaperWidthMm;
  }

  @override
  void dispose() {
    _pagesController.dispose();
    _customPaperWidthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;

            return SingleChildScrollView(
              padding: EdgeInsets.all(isNarrow ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cabeçalho da seção de envio adaptativo
                  if (isNarrow)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.sendTitle,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.sendSubtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: viewModel.rescanNetwork,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(l10n.refreshNetwork),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.sendTitle,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.sendSubtitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        OutlinedButton.icon(
                          onPressed: viewModel.rescanNetwork,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(l10n.refreshNetwork),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),

                  // Área de seleção de arquivos
                  _buildFilesSection(context, isNarrow),
                  const SizedBox(height: 20),

                  _buildPrintOptionsSection(context, isNarrow),
                  const SizedBox(height: 20),

                  // Área de seleção de dispositivo de destino
                  _buildDevicesSection(context, isNarrow),
                  const SizedBox(height: 20),

                  // Barra de progresso e botão de disparo
                  _buildActionSection(context),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPrintOptionsSection(BuildContext context, bool isNarrow) {
    final l10n = AppLocalizations.of(context);
    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tune_rounded, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text(
                l10n.printOptionsTitle,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _usesThermalPaper
                ? l10n.thermalOptionsDescription
                : l10n.printOptionsDescription,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: isNarrow ? double.infinity : 210,
                child: TextField(
                  controller: _pagesController,
                  decoration: InputDecoration(
                    labelText: l10n.pages,
                    hintText: l10n.pagesHint,
                    helperText: l10n.pagesHelper,
                    prefixIcon: const Icon(Icons.pages_outlined),
                  ),
                ),
              ),
              SizedBox(
                width: isNarrow ? double.infinity : 170,
                child: DropdownButtonFormField<String>(
                  initialValue: _paperSize,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.paper,
                    prefixIcon: const Icon(Icons.description_outlined),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'original',
                        child: Text(l10n.originalPaper,
                            overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'a4',
                        child: Text(l10n.a4, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'letter',
                        child:
                            Text(l10n.letter, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'legal',
                        child:
                            Text(l10n.legal, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'thermal_58mm',
                        child: Text(l10n.thermal58,
                            overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'thermal_80mm',
                        child: Text(l10n.thermal80,
                            overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'custom_thermal',
                        child: Text(l10n.customThermal,
                            overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _paperSize = value;
                        if (_usesThermalPaper) _orientation = 'auto';
                      });
                    }
                  },
                ),
              ),
              if (_paperSize == 'custom_thermal')
                SizedBox(
                  width: isNarrow ? double.infinity : 170,
                  child: TextField(
                    controller: _customPaperWidthController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.rollWidth,
                      helperText: l10n.rollWidthRange,
                      errorText: _customPaperWidthIsValid
                          ? null
                          : l10n.invalidRollWidth,
                      prefixIcon: const Icon(Icons.straighten_rounded),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              SizedBox(
                width: isNarrow ? double.infinity : 170,
                child: DropdownButtonFormField<String>(
                  initialValue: _orientation,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.orientation,
                    prefixIcon: const Icon(Icons.screen_rotation_outlined),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'auto',
                        child: Text(l10n.automatic,
                            overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'portrait',
                        child: Text(l10n.portrait,
                            overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'landscape',
                        child: Text(l10n.landscape,
                            overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: _usesThermalPaper
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _orientation = value);
                          }
                        },
                ),
              ),
              SizedBox(
                width: isNarrow ? double.infinity : 170,
                child: DropdownButtonFormField<String>(
                  initialValue: _scaling,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.scaling,
                    prefixIcon: const Icon(Icons.fit_screen_outlined),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'fit',
                        child: Text(l10n.fit, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(
                        value: 'fill',
                        child:
                            Text(l10n.fill, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _scaling = value);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilesSection(BuildContext context, bool isNarrow) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final files = viewModel.selectedFiles;

    return ComposeCard(
      child: DropTarget(
        onDragEntered: (_) {
          setState(() => _isDraggingFiles = true);
        },
        onDragExited: (_) {
          setState(() => _isDraggingFiles = false);
        },
        onDragDone: (details) {
          setState(() => _isDraggingFiles = false);
          final droppedFiles = details.files
              .where((item) => item is! DropItemDirectory)
              .map((item) => File(item.path))
              .toList();
          viewModel.addDroppedFiles(droppedFiles);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: _isDraggingFiles
                ? theme.colorScheme.primary.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isDraggingFiles
                  ? theme.colorScheme.primary
                  : Colors.transparent,
              width: 2,
            ),
          ),
          padding: EdgeInsets.all(_isDraggingFiles ? 10 : 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.folder_open_rounded,
                          color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        l10n.filesToSend(files.length),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (files.isNotEmpty)
                        TextButton.icon(
                          onPressed: viewModel.clearFiles,
                          icon:
                              const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: Text(l10n.clearFiles),
                          style: TextButton.styleFrom(
                              foregroundColor: AppTheme.accentRed),
                        ),
                      ElevatedButton.icon(
                        onPressed: viewModel.pickFiles,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(
                          l10n.addFiles,
                          overflow: TextOverflow.ellipsis,
                        ),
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
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _isDraggingFiles
                              ? l10n.dropFilesHere
                              : l10n.dragDropFiles,
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5),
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
                    final sizeKb = file.existsSync()
                        ? (file.lengthSync() / 1024).toStringAsFixed(1)
                        : '0';

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.insert_drive_file_rounded,
                            color: AppTheme.primaryColor),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$sizeKb KB • ${file.path}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          FutureBuilder<int?>(
                            future: viewModel.pageCountForFile(file),
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return Text(l10n.pagesUnavailable);
                              }
                              if (snapshot.connectionState !=
                                  ConnectionState.done) {
                                return Text(l10n.countingPages);
                              }
                              final count = snapshot.data;
                              if (count == null) return const SizedBox.shrink();
                              return Text(
                                l10n.pageCount(count),
                              );
                            },
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => viewModel.removeFile(file),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDevicesSection(BuildContext context, bool isNarrow) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final devices = viewModel.discoveredDevices;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.radar_rounded, color: AppTheme.accentGreen),
                const SizedBox(width: 8),
                Text(
                  l10n.discoveredDevices(devices.length),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => _showManualIpDialog(context),
              icon: const Icon(Icons.link_rounded, size: 18),
              label: Text(l10n.manualIp),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (devices.isEmpty)
          ComposeCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    const CircularProgressIndicator(strokeWidth: 2.5),
                    const SizedBox(height: 16),
                    Text(
                      l10n.searchingDevices,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.ensureNetwork,
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 12.0;
              final maxCrossAxis = isNarrow ? 600.0 : 380.0;
              final columns = (constraints.maxWidth / (maxCrossAxis + spacing))
                  .ceil()
                  .clamp(1, 4);
              final cardWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: devices.map((device) {
                  final isSelected = viewModel.selectedDevice?.id == device.id;
                  return SizedBox(
                    width: cardWidth,
                    child: DeviceCard(
                      device: device,
                      isSelected: isSelected,
                      onSelect: () =>
                          viewModel.selectDevice(isSelected ? null : device),
                    ),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _buildActionSection(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isSending = viewModel.isSending;
    final progress = viewModel.transferProgress;
    final status = viewModel.transferStatus;
    final canSend = viewModel.selectedDevice != null &&
        viewModel.selectedFiles.isNotEmpty &&
        !isSending &&
        (_paperSize != 'custom_thermal' || _customPaperWidthIsValid);

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isSending || status.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    status,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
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
                value: isSending ? progress : (progress >= 1 ? 1.0 : 0.0),
                minHeight: 8,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 16),
          ],
          ElevatedButton.icon(
            onPressed: canSend
                ? () => viewModel.sendFiles(
                      printOptions: PrintJobOptions(
                        pages: _pagesController.text,
                        paperSize: _paperSize,
                        customPaperWidthMm: _customPaperWidthMm ?? 80,
                        orientation: _orientation,
                        scaling: _scaling,
                      ),
                      invalidPageRangeMessage: l10n.invalidPageRange,
                      localizeStatus: (key, {fileName, percent}) =>
                          switch (key) {
                        TransferStatusKey.starting => l10n.transferStarting,
                        TransferStatusKey.awaitingApproval =>
                          l10n.awaitingApproval,
                        TransferStatusKey.handshakeFailed =>
                          l10n.handshakeFailed,
                        TransferStatusKey.sendingFile => l10n.sendingFile(
                            fileName ?? '',
                            percent ?? 0,
                          ),
                        TransferStatusKey.completed => l10n.transferComplete,
                        TransferStatusKey.failed => l10n.transferFailed,
                      },
                    )
                : null,
            icon: isSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(
              isSending
                  ? l10n.sending
                  : (viewModel.selectedDevice == null
                      ? l10n.selectDeviceToSend
                      : l10n.sendToDevice(
                          viewModel.selectedDevice!.alias,
                        )),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _showManualIpDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ipController = TextEditingController();
    final portController =
        TextEditingController(text: '${viewModel.serverPort}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.connectManualIp),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ipController,
              decoration: InputDecoration(
                labelText: l10n.ipAddressExample,
                prefixIcon: const Icon(Icons.lan_outlined),
              ),
              keyboardType: TextInputType.datetime,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: portController,
              decoration: InputDecoration(
                labelText: l10n.port,
                prefixIcon: const Icon(Icons.numbers_rounded),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              final ip = ipController.text.trim();
              final port = int.tryParse(portController.text.trim()) ??
                  viewModel.serverPort;
              if (ip.isNotEmpty) {
                final manualDevice = DeviceModel(
                  alias: l10n.manualNode(ip),
                  ip: ip,
                  port: port,
                );
                viewModel.selectDevice(manualDevice);
                Navigator.pop(ctx);
              }
            },
            child: Text(l10n.connect),
          ),
        ],
      ),
    );
  }
}
