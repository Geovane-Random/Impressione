import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/logger_service.dart';
import '../view_models/app_view_model.dart';
import '../widgets/compose_card.dart';

class DevicesLogsTabView extends StatefulWidget {
  final AppViewModel viewModel;

  const DevicesLogsTabView({super.key, required this.viewModel});

  @override
  State<DevicesLogsTabView> createState() => _DevicesLogsTabViewState();
}

class _DevicesLogsTabViewState extends State<DevicesLogsTabView> {
  final ScrollController _scrollController = ScrollController();
  final LoggerService _logger = LoggerService();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;

        return Padding(
          padding: EdgeInsets.all(isNarrow ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isNarrow)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Auditoria e Logs de Atividade',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Monitoramento em tempo real do protocolo Impressione e da fila de impressão.',
                      style: TextStyle(
                        fontSize: 13,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            final allLogs = _logger.logs
                                .map((e) => e.toString())
                                .join('\n');
                            Clipboard.setData(ClipboardData(text: allLogs));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Logs copiados para a área de transferência!')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copiar'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => _logger.clear(),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 16),
                          label: const Text('Limpar'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.accentRed),
                        ),
                      ],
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
                          const Text(
                            'Auditoria e Logs de Atividade',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Monitoramento em tempo real do protocolo Impressione e da fila de impressão.',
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
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            final allLogs = _logger.logs
                                .map((e) => e.toString())
                                .join('\n');
                            Clipboard.setData(ClipboardData(text: allLogs));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Logs copiados para a área de transferência!')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copiar'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => _logger.clear(),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 16),
                          label: const Text('Limpar'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.accentRed),
                        ),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // Terminal de logs
              Expanded(
                child: ComposeCard(
                  backgroundColor: isDark
                      ? const Color(0xFF020617)
                      : const Color(0xFF0F172A),
                  borderColor: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFF334155),
                  child: StreamBuilder<List<LogEntry>>(
                    stream: _logger.stream,
                    initialData: _logger.logs,
                    builder: (context, snapshot) {
                      final logs = snapshot.data ?? [];

                      WidgetsBinding.instance
                          .addPostFrameCallback((_) => _scrollToBottom());

                      if (logs.isEmpty) {
                        return const Center(
                          child: Text(
                            'Aguardando eventos do sistema...',
                            style: TextStyle(
                                color: Color(0xFF64748B),
                                fontFamily: 'monospace'),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        itemCount: logs.length,
                        itemBuilder: (context, index) {
                          final entry = logs[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: SelectableText.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '[${entry.formattedTime}] ',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                    ),
                                  ),
                                  TextSpan(
                                    text: entry.message,
                                    style: TextStyle(
                                      color: entry.isError
                                          ? const Color(0xFFF87171)
                                          : const Color(0xFFE2E8F0),
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                      fontWeight: entry.isError
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
