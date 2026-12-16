import 'package:flutter/material.dart';

import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../identity/presentation/pages/scvd_auth_page.dart';

class AgentLoginPage extends StatefulWidget {
  const AgentLoginPage({
    super.key,
    required this.session,
    required this.apiClient,
  });

  final AppSession session;
  final SmartApiClient apiClient;

  @override
  State<AgentLoginPage> createState() => _AgentLoginPageState();
}

class _AgentLoginPageState extends State<AgentLoginPage> {
  final _agentCodeCtrl = TextEditingController();
  final _deviceIdCtrl = TextEditingController(text: 'DEV-ANDROID-01');
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _agentCodeCtrl.dispose();
    _deviceIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _agentCodeCtrl.text.trim();
    final deviceId = _deviceIdCtrl.text.trim();
    if (code.isEmpty || deviceId.isEmpty) {
      setState(() => _error = 'Preencha o código do Agente e o ID do Dispositivo.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final agentSession = await widget.apiClient.loginAgent(
        agentCode: code,
        deviceId: deviceId,
      );
      widget.session.setAgentSession(agentSession);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ScvdAuthPage(
            session: widget.session,
            apiClient: widget.apiClient,
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modo Agente de Suporte')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Autenticação Temporária (TTL + Device Binding)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'O Agente apoia o FAE até à submissão da fixação. A aprovação final (Biometria SCVD + OTP) é exclusiva do FAE.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _agentCodeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Código do Agente (ex.: AGT-1A2B3C)',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _deviceIdCtrl,
                      decoration: const InputDecoration(
                        labelText: 'ID do Dispositivo Autorizado',
                        prefixIcon: Icon(Icons.smartphone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _loading ? null : _submit,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.login),
                        label: Text(_loading ? 'A validar...' : 'Entrar em Modo Agente'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
