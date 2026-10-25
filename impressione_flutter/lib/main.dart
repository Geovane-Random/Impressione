import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'ui/view_models/app_view_model.dart';
import 'ui/views/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final viewModel = AppViewModel();
  await viewModel.init();

  runApp(ImpressioneApp(viewModel: viewModel));
}

class ImpressioneApp extends StatelessWidget {
  final AppViewModel viewModel;

  const ImpressioneApp({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Impressione - LocalSend Print Server',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: HomeScreen(viewModel: viewModel),
    );
  }
}

