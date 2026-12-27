import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/printer_settings_service.dart';
import '../view_models/app_view_model.dart';
import '../widgets/compose_card.dart';
import 'privacy_policy_page.dart';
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
    final l10n = AppLocalizations.of(context);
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
            l10n.openPrintSettingsError(error.message ?? error.code),
          ),
        ),
      );
    } on ProcessException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.openPrinterSettingsError(error),
          ),
        ),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.openPrinterSettingsError(error.message)),
        ),
      );
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.printSettingsUnavailable),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final l10n = AppLocalizations.of(context);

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
                  Text(
                    l10n.settingsTitle,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.settingsSubtitle,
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

                  if (vm.supportsGoldIcon) ...[
                    _buildSupportConfig(context, vm),
                    const SizedBox(height: 16),
                  ],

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
    final l10n = AppLocalizations.of(context);
    final isIsolated = vm.isolateFromLocalSend;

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
                    const Icon(Icons.shield_rounded,
                        color: AppTheme.primaryColor),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.networkIsolation,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: isIsolated ? l10n.isolated : l10n.hybrid,
                color:
                    isIsolated ? AppTheme.primaryColor : AppTheme.accentAmber,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.isolateOfficialLocalSend,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(l10n.isolateDescription),
            value: isIsolated,
            onChanged: (val) => vm.setIsolateFromLocalSend(val),
          ),
        ],
      ),
    );
  }

  Widget _buildServerConfig(BuildContext context, AppViewModel vm) {
    final l10n = AppLocalizations.of(context);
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
                    const Icon(Icons.dns_rounded,
                        color: AppTheme.secondaryColor),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.networkServer,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: vm.isServerRunning ? l10n.online : l10n.offline,
                color: vm.isServerRunning
                    ? AppTheme.accentGreen
                    : AppTheme.accentRed,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.enableReceiveServer,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(l10n.enableReceiveServerDescription),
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
                    Text(l10n.localIpAddress,
                        style: const TextStyle(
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
                    Text(l10n.activePort,
                        style: const TextStyle(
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
    final l10n = AppLocalizations.of(context);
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
                        l10n.printerConfiguration,
                        style: const TextStyle(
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
                label: Text(l10n.refreshNetwork),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (vm.printers.isEmpty && !Platform.isAndroid)
            Text(
              l10n.noPhysicalPrinters,
              style: const TextStyle(
                  color: AppTheme.accentAmber, fontWeight: FontWeight.w600),
            )
          else if (vm.printers.isNotEmpty) ...[
            Text(l10n.defaultPrinterForReceiving,
                style: const TextStyle(fontWeight: FontWeight.w600)),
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
                    '${p.name}${p.isDefault ? " ${l10n.defaultFromOs}" : ""}',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) vm.selectPrinter(val);
              },
            ),
          ],
          if (Platform.isAndroid) Text(l10n.androidPrinterNote),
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
                        ? l10n.manageAndroidPrintServices
                        : l10n.manageSystemPrinters,
                  ),
                ),
              ),
            ),
          if (vm.supportsWindowsPrinter)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.windowsPrinterTitle,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(l10n.windowsPrinterDescription),
              value: vm.windowsPrinterEnabled,
              onChanged: (value) async {
                try {
                  await vm.setWindowsPrinterEnabled(value);
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.windowsPrinterUpdateError(error),
                      ),
                    ),
                  );
                }
              },
            ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.autoPrintOnReceive,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(l10n.autoPrintSettingsDescription),
            value: vm.autoPrint,
            onChanged: (val) => vm.setAutoPrint(val),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.directPrint,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(l10n.directPrintDescription),
            value: vm.directPrint,
            onChanged: (val) => vm.setDirectPrint(val),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.deleteTemporaryFile,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(l10n.deleteTemporaryFileDescription),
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
              label: Text(l10n.testPrint),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartupConfig(BuildContext context, AppViewModel vm) {
    final l10n = AppLocalizations.of(context);
    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.power_settings_new_rounded,
                  color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text(
                l10n.startupConfiguration,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.launchAtStartup,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(l10n.launchAtStartupDescription),
            value: vm.launchAtStartup,
            onChanged: (value) async {
              try {
                await vm.setLaunchAtStartup(value);
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      l10n.launchAtStartupError(error),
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
    final l10n = AppLocalizations.of(context);
    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.badge_rounded, color: AppTheme.primaryLight),
              const SizedBox(width: 8),
              Text(
                l10n.networkDeviceName,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aliasController,
                  decoration: InputDecoration(
                    hintText: l10n.enterNodeName,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () {
                  vm.setAlias(_aliasController.text);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.deviceNameUpdated),
                    ),
                  );
                },
                child: Text(l10n.save),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutConfig(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.aboutLicenses,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.versionDisplay,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.aboutDescription,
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
                    applicationName: l10n.appName,
                    applicationVersion: l10n.applicationVersion,
                    applicationIcon: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icons/app_icon_256.png',
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                    applicationLegalese: l10n.applicationLegalese,
                  );
                },
                icon: const Icon(Icons.info_rounded, size: 18),
                label: Text(l10n.aboutApp),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  showLicensePage(
                    context: context,
                    applicationName: l10n.appName,
                    applicationVersion: l10n.applicationVersion,
                    applicationLegalese: l10n.licensePageLegalese,
                  );
                },
                icon: const Icon(Icons.description_outlined, size: 18),
                label: Text(l10n.viewLicenses),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PrivacyPolicyPage(
                        isEnglish: l10n.localeName == 'en',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                label: Text(l10n.privacyPolicyAction),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSupportConfig(BuildContext context, AppViewModel vm) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final storeMessage = switch (vm.goldIconStoreStatus) {
      GoldIconStoreStatus.unavailable ||
      GoldIconStoreStatus.error =>
        l10n.goldIconStoreUnavailable,
      GoldIconStoreStatus.productNotFound => l10n.goldIconProductUnavailable,
      _ => null,
    };
    final canPurchase = vm.goldIconStoreStatus == GoldIconStoreStatus.ready &&
        vm.goldIconProductPrice != null &&
        !vm.isGoldIconPurchasePending;

    return ComposeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.volunteer_activism_rounded,
                  color: AppTheme.accentAmber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.supportProjectTitle,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.supportProjectDescription),
          const SizedBox(height: 12),
          if (vm.goldIconPurchased)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.goldIconEnable),
              subtitle: Text(l10n.goldIconUnlocked),
              value: vm.goldIconEnabled,
              onChanged: vm.setGoldIconEnabled,
            )
          else
            FilledButton.icon(
              onPressed: canPurchase ? vm.purchaseGoldIcon : null,
              icon: vm.isGoldIconPurchasePending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.workspace_premium_rounded),
              label: Text(
                vm.goldIconProductPrice != null
                    ? l10n.goldIconPurchaseButton(vm.goldIconProductPrice!)
                    : switch (vm.goldIconStoreStatus) {
                        GoldIconStoreStatus.unavailable ||
                        GoldIconStoreStatus.error =>
                          l10n.goldIconStoreUnavailable,
                        GoldIconStoreStatus.productNotFound =>
                          l10n.goldIconProductUnavailable,
                        _ => l10n.goldIconProductLoading,
                      },
              ),
            ),
          if (storeMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              storeMessage,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          if (vm.goldIconPurchaseError != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.goldIconPurchaseError(vm.goldIconPurchaseError!),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          if (vm.goldIconRestoreError != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.goldIconRestoreError(vm.goldIconRestoreError!),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          if (vm.goldIconChangeError != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.goldIconChangeError(vm.goldIconChangeError!),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: !vm.goldIconStoreAvailable || vm.isRestoringGoldIcon
                ? null
                : vm.restoreGoldIconPurchase,
            icon: vm.isRestoringGoldIcon
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.restore_rounded),
            label: Text(
              vm.isRestoringGoldIcon
                  ? l10n.goldIconRestoring
                  : l10n.restorePurchases,
            ),
          ),
        ],
      ),
    );
  }
}
