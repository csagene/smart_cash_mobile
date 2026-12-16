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
  String _pinInput = '';
  String? _pinError;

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

  void _onPinDigit(String digit) {
    if (_pinInput.length >= 4) return;
    setState(() {
      _pinInput += digit;
      _pinError = null;
    });
    if (_pinInput.length == 4) {
      if (widget.session.unlockWithPin(_pinInput)) {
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
        setState(() {
          _pinError = 'PIN bancário incorreto. Tente novamente.';
          _pinInput = '';
        });
      }
    }
  }

  void _onPinBackspace() {
    if (_pinInput.isEmpty) return;
    setState(() {
      _pinInput = _pinInput.substring(0, _pinInput.length - 1);
      _pinError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) {
        final hasAccount = widget.session.hasRegisteredAccount;
        return Scaffold(
          body: Column(
            children: [
              _BankHeroHeader(
                hasAccount: hasAccount,
                userName: widget.session.registeredFae?.fullName,
                onSettingsTap: () => _openApiUrlDialog(context),
              ),
              Expanded(
                child: hasAccount ? _buildPinUnlockBody() : _buildFirstVisitBody(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPinUnlockBody() {
    final fae = widget.session.registeredFae!;
    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  'Introduza o seu PIN de 4 dígitos',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'NUIT ${fae.nuit} • Conta Verificada SCVD',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _pinInput.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? AppTheme.primaryEmerald : Colors.transparent,
                        border: Border.all(
                          color: filled ? AppTheme.primaryEmerald : const Color(0xFF94A3B8),
                          width: 2,
                        ),
                      ),
                    );
                  }),
                ),
                if (_pinError != null) ...[
                  const SizedBox(height: 10),
                  Text(_pinError!, style: const TextStyle(color: Colors.red, fontSize: 12.5)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          _PinKeypad(
            onDigit: _onPinDigit,
            onBackspace: _onPinBackspace,
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () {
              widget.session.logoutAll();
              setState(() {
                _pinInput = '';
                _pinError = null;
              });
            },
            child: const Text('Entrar com outra conta / Novo utilizador'),
          ),
        ],
      ),
    );
  }

  Widget _buildFirstVisitBody(BuildContext context) {
    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          const Text(
            'Acesso Seguro ao Banco Smart',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.darkSlate),
          ),
          const SizedBox(height: 4),
          Text(
            'Ative a sua conta FAE no primeiro acesso com validação oficial no SCVD e PIN bancário.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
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
              icon: const Icon(Icons.verified_user_outlined),
              label: const Text('Ativar Conta FAE (1.º Acesso)'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickServiceTile(
                  icon: Icons.support_agent_outlined,
                  title: 'Agente de Suporte',
                  subtitle: 'Modo assistido (TTL)',
                  color: const Color(0xFF1D4ED8),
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
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickServiceTile(
                  icon: Icons.mark_chat_read_outlined,
                  title: 'Aprovar com OTP',
                  subtitle: 'Link seguro FAE',
                  color: const Color(0xFFB45309),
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
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppTheme.primaryEmerald, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Segurança de Nível Bancário',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Biometria SCVD (CEDSIF) • PIN 4 dígitos • Auditoria SHA-256',
                        style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BankHeroHeader extends StatelessWidget {
  const _BankHeroHeader({
    required this.hasAccount,
    required this.userName,
    required this.onSettingsTap,
  });

  final bool hasAccount;
  final String? userName;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(22, MediaQuery.of(context).padding.top + 14, 16, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF073B2E), AppTheme.primaryEmerald, AppTheme.secondaryEmerald],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentGold.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accentGold.withValues(alpha: 0.6)),
                ),
                child: const Icon(Icons.account_balance, color: AppTheme.accentGold, size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BANCO SMART',
                      style: TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    Text(
                      'Smart Cash',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Configurar URL da API',
                onPressed: onSettingsTap,
                icon: const Icon(Icons.tune, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            hasAccount ? 'Bem-vindo de volta,\n${userName ?? "Cliente FAE"}' : 'Crédito Consignado\n100% Digital ao FAE',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasAccount
                ? 'A sua conta Smart Cash está protegida por PIN e validação SCVD.'
                : 'Consulte a sua margem no Estado, simule e receba sem sair de casa.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _QuickServiceTile extends StatelessWidget {
  const _QuickServiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinKeypad extends StatelessWidget {
  const _PinKeypad({required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'del'],
    ];
    return Column(
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row.map((key) {
              if (key.isEmpty) return const SizedBox(width: 68, height: 56);
              if (key == 'del') {
                return SizedBox(
                  width: 68,
                  height: 56,
                  child: IconButton(
                    onPressed: onBackspace,
                    icon: const Icon(Icons.backspace_outlined),
                  ),
                );
              }
              return SizedBox(
                width: 68,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.darkSlate,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  onPressed: () => onDigit(key),
                  child: Text(
                    key,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
