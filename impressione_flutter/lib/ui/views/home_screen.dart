import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../view_models/app_view_model.dart';
import '../widgets/status_chip.dart';
import 'devices_logs_tab_view.dart';
import 'receive_tab_view.dart';
import 'send_tab_view.dart';
import 'settings_tab_view.dart';

class HomeScreen extends StatefulWidget {
  final AppViewModel viewModel;

  const HomeScreen({super.key, required this.viewModel});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 720;

            final views = [
              SendTabView(viewModel: vm),
              ReceiveTabView(viewModel: vm),
              SettingsTabView(viewModel: vm),
              DevicesLogsTabView(viewModel: vm),
            ];

            if (isDesktop) {
              return Scaffold(
                body: Row(
                  children: [
                    // Navigation Rail Lateral para Desktop
                    NavigationRail(
                      selectedIndex: _currentIndex,
                      onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
                      minWidth: 72,
                      minExtendedWidth: 220,
                      extended: constraints.maxWidth >= 960,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.print_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            if (constraints.maxWidth >= 960) ...[
                              const SizedBox(width: 12),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Impressione',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  Text(
                                    '1.0 LTS • Flutter',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      trailing: Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusChip(
                                  label: vm.isServerRunning ? 'Ativo' : 'Parado',
                                  color: vm.isServerRunning ? AppTheme.accentGreen : AppTheme.accentRed,
                                ),
                                const SizedBox(height: 8),
                                if (vm.isolateFromLocalSend)
                                  const StatusChip(
                                    label: 'Isolado',
                                    color: AppTheme.primaryColor,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.send_outlined),
                          selectedIcon: Icon(Icons.send_rounded),
                          label: Text('Enviar'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.inbox_outlined),
                          selectedIcon: Icon(Icons.inbox_rounded),
                          label: Text('Receber'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.tune_outlined),
                          selectedIcon: Icon(Icons.tune_rounded),
                          label: Text('Configurações'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.terminal_outlined),
                          selectedIcon: Icon(Icons.terminal_rounded),
                          label: Text('Logs'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1, thickness: 1),
                    // Conteúdo Principal
                    Expanded(
                      child: views[_currentIndex],
                    ),
                  ],
                ),
              );
            }

            // Layout Mobile / Janela Estreita
            return Scaffold(
              appBar: AppBar(
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.print_rounded, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 8),
                    const Text('Impressione', style: TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: StatusChip(
                      label: vm.isServerRunning ? 'Online' : 'Offline',
                      color: vm.isServerRunning ? AppTheme.accentGreen : AppTheme.accentRed,
                    ),
                  ),
                ],
              ),
              body: views[_currentIndex],
              bottomNavigationBar: NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.send_outlined),
                    selectedIcon: Icon(Icons.send_rounded),
                    label: 'Enviar',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.inbox_outlined),
                    selectedIcon: Icon(Icons.inbox_rounded),
                    label: 'Receber',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune_rounded),
                    label: 'Configurações',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.terminal_outlined),
                    selectedIcon: Icon(Icons.terminal_rounded),
                    label: 'Logs',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
