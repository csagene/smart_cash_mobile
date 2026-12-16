import 'package:flutter/material.dart';

import 'core/network/smart_api_client.dart';
import 'core/session/app_session.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/pages/bank_entry_page.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AppSession _session;
  late final SmartApiClient _apiClient;

  @override
  void initState() {
    super.initState();
    _session = AppSession();
    _apiClient = SmartApiClient(_session);
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Cash — Banco Smart',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: BankEntryPage(session: _session, apiClient: _apiClient),
    );
  }
}
