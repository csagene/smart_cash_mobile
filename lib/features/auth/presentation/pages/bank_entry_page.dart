import 'package:flutter/material.dart';

import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../agent/presentation/pages/agent_login_page.dart';
import '../../../approval/presentation/pages/fae_otp_approval_page.dart';
import '../../../dashboard/presentation/pages/bank_shell_page.dart';
import 'fae_first_access_page.dart';

class BankEntryPage extends StatefulWidget {
  const BankEntryPage({
    super.key,
    required this.session,
    required this.apiClient,
  });

  final AppSession session;
  final SmartApiClient apiClient;

  @override
  State<BankEntryPage> createState() => _BankEntryPageState();
}

class _BankEntryPageState extends State<BankEntryPage> {
  late final TextEditingController _nuitCtrl;
  final _pinCtrl = TextEditingController();
  bool _obscurePin = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nuitCtrl = TextEditingController(text: widget.session.registeredFae?.nuit ?? '');
  }

  @override
  void dispose() {
    _nuitCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  void _openApiUrlDialog(BuildContext context) {
    final controller = TextEditingController(text: widget.session.apiBaseUrl);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configurar Servidor API'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'URL do Smart Gateway',
            hintText: 'http://10.0.2.2:8080',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              widget.session.setApiBaseUrl(controller.text);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('API atualizada: ${widget.session.apiBaseUrl}')),
              );
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _handleLogin() {
    final nuit = _nuitCtrl.text.trim();
    final pin = _pinCtrl.text.trim();

    if (nuit.length < 9) {
      setState(() => _error = 'Introduza um NUIT válido (9 dígitos).');
      return;
    }
    if (pin.length != 4) {
      setState(() => _error = 'Introduza o seu PIN bancário de 4 dígitos.');
      return;
    }

    if (!widget.session.hasRegisteredAccount) {
      setState(() => _error = 'Conta ainda não ativada neste dispositivo. Clique em "1.º Acesso — Ativar Conta FAE (SCVD)".');
      return;
    }

    if (widget.session.registeredFae?.nuit != nuit) {
      setState(() => _error = 'NUIT não corresponde à conta ativada neste dispositivo.');
      return;
    }

    if (widget.session.unlockWithPin(pin)) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BankShellPage(
            session: widget.session,
            apiClient: widget.apiClient,
          ),
        ),
      );
    } else {
      setState(() => _error = 'PIN bancário incorreto. Tente novamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) {
        final registered = widget.session.registeredFae;
        if (registered != null && _nuitCtrl.text.isEmpty) {
          _nuitCtrl.text = registered.nuit;
        }

        return Scaffold(
          backgroundColor: AppTheme.surfaceBg,
          body: Column(
            children: [
              // Cabeçalho Institucional Azul Marinho + Ouro
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 22, 24, 34),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.deepNavy, AppTheme.primaryNavy, AppTheme.royalNavy],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppTheme.gold.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.gold, width: 1.8),
                      ),
                      child: const Icon(Icons.account_balance, color: AppTheme.gold, size: 30),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'BANCO SMART',
                      style: TextStyle(
                        color: AppTheme.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Smart Cash',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      registered != null
                          ? 'Bem-vindo de volta, ${registered.fullName.split(' ').first}'
                          : 'Acesso seguro ao Crédito Consignado FAE',
                      style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
                    ),
                  ],
                ),
              ),

              // Cartão Central de Login Limpo
              Expanded(
                child: SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Entrar na sua Conta',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primaryNavy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Introduza o seu NUIT e PIN bancário de 4 dígitos.',
                                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 18),
                              TextField(
                                controller: _nuitCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'NUIT do FAE',
                                  hintText: 'Ex.: 100379120',
                                  prefixIcon: Icon(Icons.badge_outlined, color: AppTheme.primaryNavy),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _pinCtrl,
                                keyboardType: TextInputType.number,
                                obscureText: _obscurePin,
                                maxLength: 4,
                                decoration: InputDecoration(
                                  labelText: 'PIN Bancário (4 dígitos)',
                                  counterText: '',
                                  prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.primaryNavy),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(() => _obscurePin = !_obscurePin),
                                    icon: Icon(_obscurePin ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  ),
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12.5),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: _handleLogin,
                                child: const Text('Entrar'),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  widget.session.setAgentSession(null);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => FaeFirstAccessPage(
                                        session: widget.session,
                                        apiClient: widget.apiClient,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.verified_user_outlined, color: AppTheme.goldDark),
                                label: const Text('1.º Acesso — Ativar Conta FAE (SCVD)'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Barra Limpa de Atalhos no Rodapé
              Container(
                padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE3E8F0))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _FooterShortcut(
                      icon: Icons.support_agent_outlined,
                      label: 'Modo Agente',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AgentLoginPage(
                              session: widget.session,
                              apiClient: widget.apiClient,
                            ),
                          ),
                        );
                      },
                    ),
                    _FooterShortcut(
                      icon: Icons.mark_chat_read_outlined,
                      label: 'Aprovar OTP',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FaeOtpApprovalPage(
                              session: widget.session,
                              apiClient: widget.apiClient,
                              initialToken: widget.session.lastSubmission?.webApprovalToken,
                              initialNuit: widget.session.lastSubmission?.nuit,
                            ),
                          ),
                        );
                      },
                    ),
                    _FooterShortcut(
                      icon: Icons.settings_ethernet,
                      label: 'Servidor API',
                      onTap: () => _openApiUrlDialog(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FooterShortcut extends StatelessWidget {
  const _FooterShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.primaryNavy, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
