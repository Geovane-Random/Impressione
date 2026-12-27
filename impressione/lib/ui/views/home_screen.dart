import 'dart:collection';

import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/received_file.dart';
import '../../l10n/generated/app_localizations.dart';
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

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Queue<ReceivedFile> _pendingFileNotices = Queue<ReceivedFile>();
  final Set<String> _knownReceivedPaths = {};
  ReceivedFile? _showingNotice;
  Object? _showingNoticeToken;
  bool _isAppResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isAppResumed =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed ||
            WidgetsBinding.instance.lifecycleState == null;
    _rememberReceivedFiles(widget.viewModel);
    widget.viewModel.addListener(_onViewModelChanged);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel == widget.viewModel) return;
    oldWidget.viewModel.removeListener(_onViewModelChanged);
    ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
    _showingNotice = null;
    _showingNoticeToken = null;
    _pendingFileNotices.clear();
    _knownReceivedPaths.clear();
    _rememberReceivedFiles(widget.viewModel);
    widget.viewModel.addListener(_onViewModelChanged);
  }

  void _rememberReceivedFiles(AppViewModel viewModel) {
    _knownReceivedPaths
        .addAll(viewModel.receivedFiles.map((file) => file.filePath));
  }

  void _onViewModelChanged() {
    final newFiles = widget.viewModel.receivedFiles
        .where((file) => _knownReceivedPaths.add(file.filePath))
        .toList()
        .reversed;
    _pendingFileNotices.addAll(newFiles);
    _scheduleNextNotice();
  }

  void _scheduleNextNotice() {
    if (!_isAppResumed || !mounted || _pendingFileNotices.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showNextNotice());
  }

  void _showNextNotice() {
    if (!_isAppResumed ||
        !mounted ||
        _showingNotice != null ||
        _pendingFileNotices.isEmpty) {
      return;
    }

    final file = _pendingFileNotices.removeFirst();
    final token = Object();
    final l10n = AppLocalizations.of(context);
    _showingNotice = file;
    _showingNoticeToken = token;
    final colorScheme = Theme.of(context).colorScheme;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      _pendingFileNotices.addFirst(file);
      _showingNotice = null;
      _showingNoticeToken = null;
      return;
    }

    messenger
        .showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
            backgroundColor: colorScheme.surface,
            content: Row(
              children: [
                Icon(Icons.mark_email_unread_rounded,
                    color: colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.receivedNoticeTitle,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${file.fileName} • ${file.senderAlias}',
                        style: TextStyle(color: colorScheme.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: l10n.view,
              textColor: colorScheme.primary,
              onPressed: () => setState(() => _currentIndex = 1),
            ),
          ),
        )
        .closed
        .then((_) {
      if (!mounted || !identical(_showingNoticeToken, token)) return;
      _showingNotice = null;
      _showingNoticeToken = null;
      _scheduleNextNotice();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed == resumed) return;
    _isAppResumed = resumed;

    if (!resumed) {
      final showingNotice = _showingNotice;
      if (showingNotice != null) {
        _pendingFileNotices.addFirst(showingNotice);
        _showingNotice = null;
        _showingNoticeToken = null;
        ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
      }
    } else {
      _scheduleNextNotice();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final l10n = AppLocalizations.of(context);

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
                      onDestinationSelected: (idx) =>
                          setState(() => _currentIndex = idx),
                      minWidth: 72,
                      minExtendedWidth: 220,
                      extended: constraints.maxWidth >= 960,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                'assets/icons/app_icon_256.png',
                                width: 40,
                                height: 40,
                                fit: BoxFit.cover,
                              ),
                            ),
                            if (constraints.maxWidth >= 960) ...[
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Impressione',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  Text(
                                    l10n.appVersionShort,
                                    style: const TextStyle(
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
                                  label: vm.isServerRunning
                                      ? l10n.active
                                      : l10n.stopped,
                                  color: vm.isServerRunning
                                      ? AppTheme.accentGreen
                                      : AppTheme.accentRed,
                                ),
                                const SizedBox(height: 8),
                                if (vm.isolateFromLocalSend)
                                  StatusChip(
                                    label: l10n.isolated,
                                    color: AppTheme.primaryColor,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      destinations: [
                        NavigationRailDestination(
                          icon: const Icon(Icons.send_outlined),
                          selectedIcon: const Icon(Icons.send_rounded),
                          label: Text(l10n.navSend),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.inbox_outlined),
                          selectedIcon: const Icon(Icons.inbox_rounded),
                          label: Text(l10n.navReceive),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.tune_outlined),
                          selectedIcon: const Icon(Icons.tune_rounded),
                          label: Text(l10n.navSettings),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.terminal_outlined),
                          selectedIcon: const Icon(Icons.terminal_rounded),
                          label: Text(l10n.navLogs),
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Image.asset(
                        'assets/icons/app_icon_256.png',
                        width: 30,
                        height: 30,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('Impressione',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: StatusChip(
                      label: vm.isServerRunning ? l10n.online : l10n.offline,
                      color: vm.isServerRunning
                          ? AppTheme.accentGreen
                          : AppTheme.accentRed,
                    ),
                  ),
                ],
              ),
              body: views[_currentIndex],
              bottomNavigationBar: NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: (idx) =>
                    setState(() => _currentIndex = idx),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.send_outlined),
                    selectedIcon: const Icon(Icons.send_rounded),
                    label: l10n.navSend,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.inbox_outlined),
                    selectedIcon: const Icon(Icons.inbox_rounded),
                    label: l10n.navReceive,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.tune_outlined),
                    selectedIcon: const Icon(Icons.tune_rounded),
                    label: l10n.navSettings,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.terminal_outlined),
                    selectedIcon: const Icon(Icons.terminal_rounded),
                    label: l10n.navLogs,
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
