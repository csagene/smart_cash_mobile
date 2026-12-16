import 'package:flutter/material.dart';

import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../agent/presentation/pages/agent_login_page.dart';
import '../../../approval/presentation/pages/fae_otp_approval_page.dart';
import '../../../identity/presentation/pages/scvd_auth_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    super.key,
    required this.session,
    required this.apiClient,
  });

  final AppSession session;
  final SmartApiClient apiClient;

  void _openApiUrlDialog(BuildContext context) {
    final controller = TextEditingController(text: session.apiBaseUrl);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Endereço da API (Gateway)'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'URL Base',
            hintText: 'http://10.0.2.2:8080',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              session.setApiBaseUrl(controller.text);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('API configurada: ${session.apiBaseUrl}')),
              );
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Smart Cash',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                tooltip: 'Configurar URL da API',
                icon: const Icon(Icons.settings_ethernet),
                onPressed: () => _openApiUrlDialog(context),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.primary, const Color(0xFF0B4636)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'BANCO SMART • CRÉDITO DIGITAL FAE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Crédito Consignado sem sair de casa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Validação biométrica direta no SCVD (CEDSIF), simulação transparente e desembolso célere.',
                        style: TextStyle(color: Colors.white70, fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Escolha como pretende aceder',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                _EntryCard(
                  icon: Icons.badge_outlined,
                  title: 'Sou Funcionário Público (FAE)',
                  subtitle: 'Validar NUIT e rosto no SCVD, simular crédito e submeter pedido de fixação.',
                  accentColor: colors.primary,
                  onTap: () {
                    session.setAgentSession(null);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ScvdAuthPage(session: session, apiClient: apiClient),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _EntryCard(
                  icon: Icons.support_agent_outlined,
                  title: 'Sou Agente de Suporte',
                  subtitle: 'Acesso temporário (TTL + Device Binding) para apoiar FAEs no terreno.',
                  accentColor: const Color(0xFF1D4ED8),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AgentLoginPage(session: session, apiClient: apiClient),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _EntryCard(
                  icon: Icons.verified_user_outlined,
                  title: 'Aprovar Pedido (Link Seguro + OTP)',
                  subtitle: 'Recebeu um token de fixação? Valide biometria no SCVD e confirme com OTP SMS.',
                  accentColor: const Color(0xFFB45309),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FaeOtpApprovalPage(
                          session: session,
                          apiClient: apiClient,
                          initialToken: session.lastSubmission?.webApprovalToken,
                          initialNuit: session.lastSubmission?.nuit,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    'Gateway: ${session.apiBaseUrl}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }
}
