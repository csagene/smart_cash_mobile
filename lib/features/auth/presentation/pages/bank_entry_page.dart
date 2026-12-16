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
              _BimStyleHeader(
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
                const Text(
                  'Introduza o seu PIN de 4 dígitos',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.darkSlate),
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
                        color: filled ? AppTheme.primaryCrimson : Colors.transparent,
                        border: Border.all(
                          color: filled ? AppTheme.primaryCrimson : const Color(0xFFCBD5E1),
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
          _PinKeypad(onDigit: _onPinDigit, onBackspace: _onPinBackspace),
          const SizedBox(height: 12),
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
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          // Cartão principal de ação (estilo BIM)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryCrimson.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.fingerprint, color: AppTheme.primaryCrimson, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Primeiro Acesso FAE',
                              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              'Valide no SCVD e crie o seu PIN',
                              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Acesso Rápido',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.darkSlate),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ColorQuickTile(
                  icon: Icons.support_agent,
                  title: 'Agente de Suporte',
                  subtitle: 'Modo assistido',
                  bg: const Color(0xFFEFF6FF),
                  color: AppTheme.accentBlue,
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
                child: _ColorQuickTile(
                  icon: Icons.mark_chat_read,
                  title: 'Aprovar com OTP',
                  subtitle: 'Link seguro FAE',
                  bg: const Color(0xFFFFF7ED),
                  color: const Color(0xFFEA580C),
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
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E293B), Color(0xFF334155)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_rounded, color: AppTheme.accentGold, size: 26),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Proteção Bancária Smart Cash',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Biometria SCVD (CEDSIF) • PIN 4 dígitos • Auditoria SHA-256',
                        style: TextStyle(color: Colors.white70, fontSize: 11.5),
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

class _BimStyleHeader extends StatelessWidget {
  const _BimStyleHeader({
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
      padding: EdgeInsets.fromLTRB(22, MediaQuery.of(context).padding.top + 14, 16, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.deepCrimson, AppTheme.primaryCrimson, AppTheme.vibrantRose],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.account_balance, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BANCO SMART',
                      style: TextStyle(
                        color: Color(0xFFFFD6E5),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    Text(
                      'Smart Cash',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Configurar URL da API',
                onPressed: onSettingsTap,
                icon: const Icon(Icons.tune, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            hasAccount
                ? 'Olá, ${userName ?? "Cliente FAE"}'
                : 'O seu Banco Digital\nsempre consigo',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasAccount
                ? 'Aceda à sua conta FAE com o seu PIN pessoal.'
                : 'Crédito consignado ao FAE com validação biométrica no SCVD.',
            style: const TextStyle(color: Color(0xFFFFE4EE), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ColorQuickTile extends StatelessWidget {
  const _ColorQuickTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bg,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color bg;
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
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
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
              if (key.isEmpty) return const SizedBox(width: 70, height: 56);
              if (key == 'del') {
                return SizedBox(
                  width: 70,
                  height: 56,
                  child: IconButton(
                    onPressed: onBackspace,
                    icon: const Icon(Icons.backspace_outlined, color: AppTheme.primaryCrimson),
                  ),
                );
              }
              return SizedBox(
                width: 70,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.darkSlate,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                  ),
                  onPressed: () => onDigit(key),
                  child: Text(key, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
