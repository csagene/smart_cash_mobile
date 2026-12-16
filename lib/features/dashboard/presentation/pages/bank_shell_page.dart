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
            indicatorColor: AppTheme.brandOrange.withValues(alpha: 0.16),
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded, color: AppTheme.brandOrange),
                label: 'Início',
              ),
              NavigationDestination(
                icon: Icon(Icons.calculate_outlined),
                selectedIcon: Icon(Icons.calculate_rounded, color: AppTheme.brandOrange),
                label: 'Crédito',
              ),
              NavigationDestination(
                icon: Icon(Icons.verified_user_outlined),
                selectedIcon: Icon(Icons.verified_user_rounded, color: AppTheme.brandOrange),
                label: 'Aprovações',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded, color: AppTheme.brandOrange),
                label: 'Mais',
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
    final firstName = fae?.fullName.split(' ').first ?? 'Cliente';

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Cabeçalho curvo vibrante estilo BIM
          Container(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 16, 26),
            decoration: const BoxDecoration(
              gradient: AppTheme.navyOrangeGradient,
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/banco_smart_logo.jpg',
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'BANCO SMART • SMART CASH',
                            style: TextStyle(color: AppTheme.brandOrangeLight, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1),
                          ),
                          Text(
                            'Olá, $firstName',
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: widget.session.toggleHideBalances,
                      icon: Icon(
                        hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Bloquear (PIN)',
                      onPressed: _lockAndGoToEntry,
                      icon: const Icon(Icons.lock_outline, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Cartão de Margem / Conta
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.brandOrangeLight.withValues(alpha: 0.65)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Margem Consignável Disponível',
                            style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              gradient: AppTheme.orangeGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'CONTA FAE',
                              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hide
                            ? '•••••• MZN'
                            : '${(fae?.availableConsignableMarginMzn ?? 0).toStringAsFixed(2)} MZN',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            hide
                                ? 'Rendimento: ••••••'
                                : 'Líquido: ${(fae?.netMonthlyIncomeMzn ?? 0).toStringAsFixed(2)} MZN',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'NUIT: ${fae?.nuit ?? "—"}',
                            style: const TextStyle(color: AppTheme.brandOrangeLight, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Operações Favoritas (grelha colorida estilo BIM)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Operações Rápidas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.02,
                  children: [
                    _ColorfulOpCard(
                      icon: Icons.calculate_rounded,
                      label: 'Simular\nCrédito',
                      color: AppTheme.primaryNavy,
                      bg: const Color(0xFFE8EEF7),
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                    _ColorfulOpCard(
                      icon: Icons.send_rounded,
                      label: 'Pedir\nFixação',
                      color: AppTheme.brandOrange,
                      bg: AppTheme.orangeSoft,
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                    _ColorfulOpCard(
                      icon: Icons.upload_file_rounded,
                      label: 'Enviar\nDocs GED',
                      color: const Color(0xFF1D4ED8),
                      bg: const Color(0xFFEFF6FF),
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                    _ColorfulOpCard(
                      icon: Icons.verified_user_rounded,
                      label: 'Aprovar\ncom OTP',
                      color: const Color(0xFF047857),
                      bg: const Color(0xFFECFDF5),
                      onTap: () => setState(() => _tabIndex = 2),
                    ),
                    _ColorfulOpCard(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Carteiras\n& NIB',
                      color: const Color(0xFFB45309),
                      bg: const Color(0xFFFFFBEB),
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                    _ColorfulOpCard(
                      icon: Icons.shield_rounded,
                      label: 'PIN &\nSegurança',
                      color: const Color(0xFF334155),
                      bg: const Color(0xFFF1F5F9),
                      onTap: () => setState(() => _tabIndex = 3),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Últimos Pedidos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                if (history.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.orangeSoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.auto_awesome, color: AppTheme.brandOrange),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Pronto para o seu crédito?', style: TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text(
                                  'Toque em Simular Crédito para calcular a prestação e receber na Conta Smart, NIB ou Carteira Móvel.',
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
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
                            backgroundColor: const Color(0xFFE8EEF7),
                            child: const Icon(Icons.description_rounded, color: AppTheme.primaryNavy),
                          ),
                          title: Text(
                            '${item.requestedAmountMzn.toStringAsFixed(2)} MZN • ${item.termMonths} meses',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          subtitle: Text('${item.applicationId} • ${item.disbursementChannel}'),
                          trailing: FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(76, 36),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: () => setState(() => _tabIndex = 2),
                            child: const Text('OTP', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    final fae = widget.session.faeProfile ?? widget.session.registeredFae;
    return Scaffold(
      appBar: AppBar(title: const Text('Mais & Segurança')),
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
                      backgroundColor: AppTheme.brandOrange,
                      child: Text(
                        (fae?.fullName.isNotEmpty == true ? fae!.fullName[0] : 'F').toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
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
                    leading: const Icon(Icons.pin_outlined, color: AppTheme.primaryNavy),
                    title: const Text('Alterar PIN Bancário (4 dígitos)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openChangePinDialog,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_outline, color: AppTheme.brandOrange),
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
            const SizedBox(height: 24),
            Center(
              child: Text(
                '© 2026 Banco Smart • Todos os direitos reservados',
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorfulOpCard extends StatelessWidget {
  const _ColorfulOpCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
