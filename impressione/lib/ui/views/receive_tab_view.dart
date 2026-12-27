import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/received_file.dart';
import '../../l10n/generated/app_localizations.dart';
import '../view_models/app_view_model.dart';
import '../widgets/compose_card.dart';
import '../widgets/status_chip.dart';

class ReceiveTabView extends StatelessWidget {
  final AppViewModel viewModel;

  const ReceiveTabView({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final receivedFiles = viewModel.receivedFiles;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;

            return SingleChildScrollView(
              padding: EdgeInsets.all(isNarrow ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cabeçalho da Aba de Recebimento adaptativo
                  if (isNarrow)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.receiveTitle,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.receiveSubtitle,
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
                            onPressed: viewModel.openReceivedFolder,
                            icon:
                                const Icon(Icons.folder_open_rounded, size: 18),
                            label: Text(l10n.openReceivedFolder),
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
                                l10n.receiveTitle,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.receiveSubtitle,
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
                          onPressed: viewModel.openReceivedFolder,
                          icon: const Icon(Icons.folder_open_rounded, size: 18),
                          label: Text(l10n.openReceivedFolder),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),

                  // Card de Status do Servidor de Recebimento
                  _buildServerBanner(context, isNarrow),
                  const SizedBox(height: 20),

                  // Card Seletor Rápido de Impressora
                  _buildPrinterQuickSelect(context),
                  const SizedBox(height: 20),

                  // Lista de Arquivos Recebidos
                  _buildReceivedFilesList(context, receivedFiles),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildServerBanner(BuildContext context, bool isNarrow) {
    final l10n = AppLocalizations.of(context);
    final isRunning = viewModel.isServerRunning;
    final isIsolated = viewModel.isolateFromLocalSend;

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isRunning
                          ? AppTheme.accentGreen.withValues(alpha: 0.12)
                          : AppTheme.accentRed.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isRunning
                          ? Icons.sensors_rounded
                          : Icons.sensors_off_rounded,
                      color:
                          isRunning ? AppTheme.accentGreen : AppTheme.accentRed,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRunning
                            ? l10n.receiveServerActive
                            : l10n.receiveServerStopped,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${viewModel.localIp}:${viewModel.serverPort}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(
                    label: isIsolated
                        ? l10n.isolatedFromLocalSend
                        : l10n.hybridMode,
                    color: isIsolated
                        ? AppTheme.primaryColor
                        : AppTheme.accentAmber,
                    icon: isIsolated
                        ? Icons.security_rounded
                        : Icons.public_rounded,
                  ),
                  Switch(
                    value: viewModel.serverEnabled,
                    onChanged: (val) => viewModel.toggleServer(val),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrinterQuickSelect(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final printers = viewModel.printers;

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.print_rounded,
                        color: AppTheme.accentGreen),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.destinationPrinter,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: viewModel.refreshPrinters,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(l10n.refreshNetwork),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (printers.isEmpty)
            Text(
              l10n.noPrintersFound,
              style: const TextStyle(
                  color: AppTheme.accentAmber, fontWeight: FontWeight.w600),
            )
          else ...[
            DropdownButtonFormField<String>(
              initialValue: viewModel.selectedPrinter.isNotEmpty
                  ? viewModel.selectedPrinter
                  : null,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.local_printshop_outlined),
                labelText: l10n.selectedPrinter,
              ),
              items: printers.map((p) {
                return DropdownMenuItem<String>(
                  value: p.name,
                  child: Text(
                    '${p.name}${p.isDefault ? " ${l10n.defaultFromOs}" : ""}',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) viewModel.selectPrinter(val);
              },
            ),
          ],
          const SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.autoPrintOnReceive,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(l10n.autoPrintOnReceiveDescription),
            value: viewModel.autoPrint,
            onChanged: (val) => viewModel.setAutoPrint(val),
          ),
        ],
      ),
    );
  }

  Widget _buildReceivedFilesList(
      BuildContext context, List<ReceivedFile> receivedFiles) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.history_rounded, color: AppTheme.secondaryColor),
            const SizedBox(width: 8),
            Text(
              l10n.receivedQueue(receivedFiles.length),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (receivedFiles.isEmpty)
          ComposeCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_rounded,
                      size: 48,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.noReceivedDocuments,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.receivedEmptyHint,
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
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: receivedFiles.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = receivedFiles[index];
              final sizeKb = (item.size / 1024).toStringAsFixed(1);
              final timeFormatted = DateFormat(
                'HH:mm:ss',
                Localizations.localeOf(context).toString(),
              ).format(item.receivedAt);

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isTight = constraints.maxWidth < 450;

                  final fileHeader = Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: item.printed
                              ? AppTheme.accentGreen.withValues(alpha: 0.12)
                              : AppTheme.secondaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          item.printed
                              ? Icons.check_circle_outline_rounded
                              : Icons.description_rounded,
                          color: item.printed
                              ? AppTheme.accentGreen
                              : AppTheme.secondaryColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.fileName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.receivedFileInfo(
                                sizeKb,
                                timeFormatted,
                                item.senderAlias,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  final statusAndButtons = Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      if (item.printed)
                        StatusChip(
                          label: l10n.printedOn(
                            item.printedOn ?? viewModel.selectedPrinter,
                          ),
                          color: AppTheme.accentGreen,
                          icon: Icons.print_rounded,
                        )
                      else
                        StatusChip(
                          label: l10n.savedToDisk,
                          color: AppTheme.secondaryColor,
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.openFile,
                            icon:
                                const Icon(Icons.visibility_rounded, size: 20),
                            onPressed: () => viewModel.openFile(item.filePath),
                          ),
                          const SizedBox(width: 4),
                          ElevatedButton.icon(
                            onPressed: () =>
                                _showPrintConfirmDialog(context, item),
                            icon: const Icon(Icons.print_rounded, size: 16),
                            label:
                                Text(item.printed ? l10n.reprint : l10n.print),
                          ),
                        ],
                      ),
                    ],
                  );

                  if (isTight) {
                    return ComposeCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          fileHeader,
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 12),
                          statusAndButtons,
                        ],
                      ),
                    );
                  }

                  return ComposeCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fileHeader,
                        const SizedBox(height: 10),
                        statusAndButtons,
                      ],
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  void _showPrintConfirmDialog(BuildContext context, ReceivedFile item) {
    final l10n = AppLocalizations.of(context);
    String selectedDialogPrinter = viewModel.selectedPrinter;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(l10n.printDocument),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.fileName(item.fileName),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                Text(l10n.choosePrinter),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedDialogPrinter.isNotEmpty
                      ? selectedDialogPrinter
                      : null,
                  items: viewModel.printers.map((p) {
                    return DropdownMenuItem(
                      value: p.name,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedDialogPrinter = val);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.cancel),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  viewModel.printReceivedFile(item,
                      targetPrinter: selectedDialogPrinter);
                },
                icon: const Icon(Icons.print_rounded, size: 16),
                label: Text(l10n.dispatch),
              ),
            ],
          );
        },
      ),
    );
  }
}
