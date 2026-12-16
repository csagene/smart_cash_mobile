import 'package:flutter/material.dart';

import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../approval/presentation/pages/fae_otp_approval_page.dart';
import '../../../auth/presentation/pages/bank_entry_page.dart';
import '../../../credit/presentation/pages/credit_simulator_page.dart';

class BankShellPage extends StatefulWidget {
  const BankShellPage({
    super.key,
    required this.session,
    required this.apiClient,
  });

  final AppSession session;
  final SmartApiClient apiClient;

  @override
  State<BankShellPage> createState() => _BankShellPageState();
}

class _BankShellPageState extends State<BankShellPage> {
  int _tabIndex = 0;

  void _lockAndGoToEntry() {
    widget.session.lockApp();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => BankEntryPage(
          session: widget.session,
          apiClient: widget.apiClient,
        ),
      ),
      (_) => false,
    );
  }

  void _openChangePinDialog() {
    final pinCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alterar PIN Bancário'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          decoration: const InputDecoration(labelText: 'Novo PIN (4 dígitos)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final p = pinCtrl.text.trim();
              if (p.length == 4 && int.tryParse(p) != null) {
                widget.session.updatePin(p);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PIN bancário atualizado com sucesso.')),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) {
        final pages = [
          _buildHomeTab(),
          CreditSimulatorPage(session: widget.session, apiClient: widget.apiClient),
          FaeOtpApprovalPage(
            session: widget.session,
            apiClient: widget.apiClient,
            initialToken: widget.session.lastSubmission?.webApprovalToken,
            initialNuit: widget.session.faeProfile?.nuit ?? widget.session.lastSubmission?.nuit,
          ),
          _buildProfileTab(),
        ];

        return Scaffold(
          body: IndexedStack(index: _tabIndex, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: Colors.white,
            indicatorColor: AppTheme.primaryEmerald.withValues(alpha: 0.14),
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home, color: AppTheme.primaryEmerald),
                label: 'Início',
              ),
              NavigationDestination(
                icon: Icon(Icons.calculate_outlined),
                selectedIcon: Icon(Icons.calculate, color: AppTheme.primaryEmerald),
                label: 'Crédito',
              ),
              NavigationDestination(
                icon: Icon(Icons.verified_user_outlined),
                selectedIcon: Icon(Icons.verified_user, color: AppTheme.primaryEmerald),
                label: 'Aprovações',
              ),
              NavigationDestination(
                icon: Icon(Icons.shield_outlined),
                selectedIcon: Icon(Icons.shield, color: AppTheme.primaryEmerald),
                label: 'Segurança',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHomeTab() {
    final fae = widget.session.faeProfile ?? widget.session.registeredFae;
    final hide = widget.session.hideBalances;
    final history = widget.session.submissionHistory;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'BANCO SMART',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppTheme.primaryEmerald, letterSpacing: 1.2),
            ),
            Text(
              'Olá, ${fae?.fullName.split(' ').first ?? "Cliente"}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Bloquear aplicativo (PIN)',
            onPressed: _lockAndGoToEntry,
            icon: const Icon(Icons.lock_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            // Cartão Virtual Bancário
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF073B2E), AppTheme.primaryEmerald, AppTheme.secondaryEmerald],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryEmerald.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.accentGold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.accentGold.withValues(alpha: 0.6)),
                        ),
                        child: const Text(
                          'CONTA FAE VERIFICADA • SCVD',
                          style: TextStyle(color: AppTheme.accentGold, fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        onPressed: widget.session.toggleHideBalances,
                        icon: Icon(
                          hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Margem Consignável Disponível',
                    style: TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hide
                        ? '•••••• MZN'
                        : '${(fae?.availableConsignableMarginMzn ?? 0).toStringAsFixed(2)} MZN',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(color: Colors.white24, height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Rendimento Líquido', style: TextStyle(color: Colors.white60, fontSize: 11)),
                          Text(
                            hide ? '•••••• MZN' : '${(fae?.netMonthlyIncomeMzn ?? 0).toStringAsFixed(2)} MZN',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('NUIT', style: TextStyle(color: Colors.white60, fontSize: 11)),
                          Text(
                            fae?.nuit ?? '—',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Ações Rápidas', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ActionCircle(
                  icon: Icons.calculate_outlined,
                  label: 'Simular',
                  onTap: () => setState(() => _tabIndex = 1),
                ),
                _ActionCircle(
                  icon: Icons.upload_file_outlined,
                  label: 'Docs GED',
                  onTap: () => setState(() => _tabIndex = 1),
                ),
                _ActionCircle(
                  icon: Icons.verified_user_outlined,
                  label: 'Aprovar OTP',
                  onTap: () => setState(() => _tabIndex = 2),
                ),
                _ActionCircle(
                  icon: Icons.lock_outline,
                  label: 'Segurança',
                  onTap: () => setState(() => _tabIndex = 3),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const Text('Pedidos de Fixação Recentes', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (history.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 38, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      const Text('Ainda sem pedidos submetidos', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                        'Aceda à aba Crédito para simular e submeter o seu pedido de consignação.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...history.map((item) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primaryEmerald.withValues(alpha: 0.12),
                        child: const Icon(Icons.description_outlined, color: AppTheme.primaryEmerald),
                      ),
                      title: Text(
                        '${item.requestedAmountMzn.toStringAsFixed(2)} MZN • ${item.termMonths}m',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${item.applicationId} • ${item.disbursementChannel}'),
                      trailing: TextButton(
                        onPressed: () => setState(() => _tabIndex = 2),
                        child: const Text('Aprovar'),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab() {
    final fae = widget.session.faeProfile ?? widget.session.registeredFae;
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil & Segurança')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppTheme.primaryEmerald,
                      child: Text(
                        (fae?.fullName.isNotEmpty == true ? fae!.fullName[0] : 'F').toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fae?.fullName ?? 'Utilizador FAE', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          Text('NUIT: ${fae?.nuit ?? "—"}', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                          Text(fae?.employerEntity ?? '', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.pin_outlined, color: AppTheme.primaryEmerald),
                    title: const Text('Alterar PIN Bancário (4 dígitos)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openChangePinDialog,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_outline, color: AppTheme.primaryEmerald),
                    title: const Text('Bloquear Aplicativo Agora'),
                    subtitle: const Text('Exige PIN no próximo acesso'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _lockAndGoToEntry,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: const Text('Desativar Conta neste Dispositivo', style: TextStyle(color: Colors.red)),
                    onTap: () {
                      widget.session.logoutAll();
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BankEntryPage(
                            session: widget.session,
                            apiClient: widget.apiClient,
                          ),
                        ),
                        (_) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCircle extends StatelessWidget {
  const _ActionCircle({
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
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFD5E0DC)),
              ),
              child: Icon(icon, color: AppTheme.primaryEmerald, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
