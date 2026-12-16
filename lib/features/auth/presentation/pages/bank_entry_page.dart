import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/models/smart_models.dart';
import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../agent/presentation/pages/agent_login_page.dart';
import '../../../approval/presentation/pages/fae_otp_approval_page.dart';
import '../../../dashboard/presentation/pages/bank_shell_page.dart';
import '../../../liveness/presentation/pages/liveness_capture_page.dart';

/// Ecrã Principal Bancário em 2 Passos (Centralizado):
/// Passo 1: Introduzir NUIT e confirmar FAE no SCVD
/// Passo 2: Validação Facial (Selfie) no SCVD e entrada direta no Dashboard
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
  int _step = 0; // 0 = NUIT, 1 = Face SCVD
  final _nuitCtrl = TextEditingController();

  FaeProfile? _lookupProfile;
  Uint8List? _selfieBytes;
  String _selfieFilename = 'liveness_selfie.jpg';
  bool _livenessPassed = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nuitCtrl.dispose();
    super.dispose();
  }

  void _openApiUrlDialog(BuildContext context) {
    final controller = TextEditingController(text: widget.session.apiBaseUrl);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configurar Servidor API'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'URL do Servidor (Gateway ou smart-auth)',
                hintText: 'http://10.0.2.2:8080',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('Wi-Fi :8080'),
                  onPressed: () => controller.text = 'http://192.168.1.200:8080',
                ),
                ActionChip(
                  label: const Text('Wi-Fi :8081'),
                  onPressed: () => controller.text = 'http://192.168.1.200:8081',
                ),
                ActionChip(
                  label: const Text('Emulador :8080'),
                  onPressed: () => controller.text = 'http://10.0.2.2:8080',
                ),
                ActionChip(
                  label: const Text('Localhost :8080'),
                  onPressed: () => controller.text = 'http://localhost:8080',
                ),
              ],
            ),
          ],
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

  Future<void> _continueWithNuit() async {
    final nuit = _nuitCtrl.text.trim();
    if (nuit.length < 9) {
      setState(() => _error = 'Introduza um NUIT válido (9 dígitos).');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.apiClient.lookupFaeByNuit(nuit);
      setState(() {
        _lookupProfile = profile;
        _step = 1;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startStrongLiveness() async {
    if (_lookupProfile == null) return;
    final result = await Navigator.push<LivenessCaptureResult>(
      context,
      MaterialPageRoute(
        builder: (_) => LivenessCapturePage(nuit: _lookupProfile!.nuit),
      ),
    );
    if (result == null) return;
    setState(() {
      _selfieBytes = result.imageBytes;
      _selfieFilename = result.filename;
      _livenessPassed = true;
      _error = null;
    });
  }

  Future<void> _enterWithFaceScvd() async {
    if (_lookupProfile == null || _selfieBytes == null || !_livenessPassed) {
      setState(() => _error = 'Conclua primeiro a Prova de Vida Ativa (câmara ao vivo).');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      widget.session.setAgentSession(null);
      final verified = await widget.apiClient.verifyBiometricsMultipart(
        nuit: _lookupProfile!.nuit,
        imageBytes: _selfieBytes!,
        filename: _selfieFilename,
      );
      widget.session.setFaeProfile(verified);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BankShellPage(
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
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/banco_smart_hero_bg.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.deepNavy.withValues(alpha: 0.78),
                  AppTheme.primaryNavy.withValues(alpha: 0.62),
                  AppTheme.brandOrangeDark.withValues(alpha: 0.40),
                  AppTheme.deepNavy.withValues(alpha: 0.94),
                ],
                stops: const [0.0, 0.35, 0.68, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          // Topo: Logotipo Laranja Banco Smart
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 14, 16, 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppTheme.brandOrangeLight.withValues(alpha: 0.85),
                                      width: 1.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.brandOrange.withValues(alpha: 0.35),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.asset(
                                      'assets/images/banco_smart_logo.jpg',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'BANCO SMART',
                                        style: TextStyle(
                                          color: AppTheme.brandOrangeLight,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.8,
                                        ),
                                      ),
                                      Text(
                                        'Smart Cash',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                          height: 1.05,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Configurar Servidor API',
                                  onPressed: () => _openApiUrlDialog(context),
                                  icon: const Icon(Icons.tune, color: Colors.white),
                                ),
                              ],
                            ),
                          ),

                          // Espaço flexível superior para centralizar o cartão no ecrã
                          const Spacer(flex: 2),

                          // Mensagem de Boas-vindas fora do card (sobre a fotografia)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bem-vindo ao Smart Cash',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      height: 1.15,
                                      shadows: [
                                        Shadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 2)),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 5),
                                  Text(
                                    'Crédito Digital para Funcionários do Estado',
                                    style: TextStyle(
                                      color: Color(0xFFFFE5D0),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Cartão Central em 2 Passos (Passo 1: NUIT → Passo 2: Face SCVD)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.96),
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Indicador de 2 passos
                                  Row(
                                    children: [
                                      _StepPill(label: '1. NUIT', active: _step == 0, completed: _step > 0),
                                      const SizedBox(width: 8),
                                      _StepPill(label: '2. Reconhecimento Facial', active: _step == 1, completed: false),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  if (_step == 0) ...[
                                    Text(
                                      'Introduza o seu NUIT de Funcionário Público para continuar.',
                                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.primaryNavy),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: _nuitCtrl,
                                      keyboardType: TextInputType.number,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _continueWithNuit(),
                                      decoration: const InputDecoration(
                                        labelText: 'NUIT do FAE',
                                        hintText: 'Ex.: 100379120',
                                        prefixIcon: Icon(Icons.badge_outlined, color: AppTheme.brandOrange),
                                      ),
                                    ),
                                    if (_error != null) ...[
                                      const SizedBox(height: 10),
                                      Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12)),
                                    ],
                                    const SizedBox(height: 18),
                                    _OrangeGradientButton(
                                      loading: _loading,
                                      icon: Icons.arrow_forward_rounded,
                                      label: _loading ? 'A verificar dados...' : 'Continuar',
                                      onPressed: _continueWithNuit,
                                    ),
                                  ] else ...[
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Validação Facial',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.primaryNavy,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => setState(() {
                                            _step = 0;
                                            _error = null;
                                          }),
                                          child: const Text('Alterar NUIT'),
                                        ),
                                      ],
                                    ),
                                    if (_lookupProfile != null)
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        margin: const EdgeInsets.only(bottom: 12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.verified, color: Color(0xFF059669), size: 20),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                '${_lookupProfile!.fullName}\n${_lookupProfile!.employerEntity} • NUIT ${_lookupProfile!.nuit}',
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (_selfieBytes != null)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(14),
                                          child: Image.memory(
                                            _selfieBytes!,
                                            height: 140,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: _startStrongLiveness,
                                        icon: Icon(
                                          _livenessPassed ? Icons.verified_user : Icons.face_retouching_natural,
                                          color: _livenessPassed ? const Color(0xFF059669) : AppTheme.brandOrange,
                                        ),
                                        label: Text(
                                          _livenessPassed
                                              ? 'Prova de Vida Aprovada (Repetir ao Vivo)'
                                              : 'Iniciar Prova de Vida Forte (Câmara)',
                                        ),
                                      ),
                                    ),
                                    if (_error != null) ...[
                                      const SizedBox(height: 10),
                                      Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12)),
                                    ],
                                    const SizedBox(height: 16),
                                    _OrangeGradientButton(
                                      loading: _loading,
                                      icon: Icons.face_retouching_natural,
                                      label: _loading ? 'A validar identidade...' : 'Entrar com Reconhecimento Facial',
                                      onPressed: _enterWithFaceScvd,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),

                          // Espaço flexível inferior para manter o cartão centralizado
                          const Spacer(flex: 3),

                          // Barra de Atalhos Rápidos no Rodapé
                          Container(
                            margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppTheme.deepNavy.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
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

                          // Copyright institucional no rodapé
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: Text(
                              '© 2026 Banco Smart • Todos os direitos reservados',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.label,
    required this.active,
    required this.completed,
  });

  final String label;
  final bool active;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final bg = completed
        ? const Color(0xFFECFDF5)
        : (active ? AppTheme.orangeSoft : const Color(0xFFF1F5F9));
    final fg = completed
        ? const Color(0xFF059669)
        : (active ? AppTheme.brandOrangeDark : const Color(0xFF64748B));
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? AppTheme.brandOrange : Colors.transparent),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
        ),
      ),
    );
  }
}

class _OrangeGradientButton extends StatelessWidget {
  const _OrangeGradientButton({
    required this.loading,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final bool loading;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        gradient: AppTheme.orangeGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandOrange.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: loading ? null : onPressed,
        icon: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Icon(icon),
        label: Text(
          label,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.brandOrangeLight, size: 21),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
