import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/device_model.dart';
import '../../l10n/generated/app_localizations.dart';
import 'compose_card.dart';
import 'status_chip.dart';

class DeviceCard extends StatelessWidget {
  final DeviceModel device;
  final bool isSelected;
  final VoidCallback onSelect;

  const DeviceCard({
    super.key,
    required this.device,
    required this.isSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return ComposeCard(
      isSelected: isSelected,
      onTap: onSelect,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primary.withValues(alpha: 0.15)
                      : (device.isImpressione
                          ? AppTheme.accentGreen.withValues(alpha: 0.12)
                          : theme.colorScheme.secondary
                              .withValues(alpha: 0.12)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  device.isImpressione
                      ? Icons.print_rounded
                      : (device.deviceType == 'mobile'
                          ? Icons.smartphone_rounded
                          : Icons.computer_rounded),
                  color: isSelected
                      ? theme.colorScheme.primary
                      : (device.isImpressione
                          ? AppTheme.accentGreen
                          : theme.colorScheme.secondary),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.alias,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${device.ip}:${device.port}',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        fontFamily: 'monospace',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.primaryColor,
                  size: 22,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (device.isImpressione)
                const StatusChip(
                  label: 'Impressione',
                  color: AppTheme.accentGreen,
                  icon: Icons.print_outlined,
                )
              else
                const StatusChip(
                  label: 'LocalSend',
                  color: AppTheme.secondaryColor,
                  icon: Icons.share_rounded,
                ),
              if (device.defaultPrinter.isNotEmpty)
                StatusChip(
                  label: device.defaultPrinter,
                  color: AppTheme.primaryColor,
                  icon: Icons.local_printshop_outlined,
                ),
              if (device.autoPrint)
                StatusChip(
                  label: l10n.autoPrintTag,
                  color: AppTheme.accentAmber,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
