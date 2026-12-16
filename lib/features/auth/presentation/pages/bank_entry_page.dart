import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/models/smart_models.dart';
import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../agent/presentation/pages/agent_login_page.dart';
import '../../../approval/presentation/pages/fae_otp_approval_page.dart';
import '../../../dashboard/presentation/pages/bank_shell_page.dart';

/// Ecrã Principal Bancário — Entrada Direta do FAE com NUIT + Face (SCVD).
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
  final _nuitCtrl = TextEditingController();
  final _picker = ImagePicker();

  FaeProfile? _lookupProfile;
  Uint8List? _selfieBytes;
  String _selfieFilename = 'selfie.jpg';
  bool _loadingLookup = false;
  bool _loadingFace = false;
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

  Future<void> _lookupNuit() async {
    final nuit = _nuitCtrl.text.trim();
    if (nuit.length < 9) {
      setState(() => _error = 'Introduza um NUIT válido (9 dígitos).');
      return;
    }
    setState(() {
      _loadingLookup = true;
      _error = null;
      _lookupProfile = null;
    });
    try {
      final profile = await widget.apiClient.lookupFaeByNuit(nuit);
      setState(() => _lookupProfile = profile);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingLookup = false);
    }
  }

  Future<void> _pickSelfie(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _selfieBytes = bytes;
        _selfieFilename = picked.name;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Não foi possível aceder à câmara/galeria: $e');
    }
  }

  Future<void> _enterWithFaceScvd() async {
    final nuit = _nuitCtrl.text.trim();
    if (nuit.length < 9) {
      setState(() => _error = 'Introduza o seu NUIT (9 dígitos).');
      return;
    }
    if (_selfieBytes == null) {
      setState(() => _error = 'Capture a sua foto facial para autenticação no SCVD.');
      return;
    }
    setState(() {
      _loadingFace = true;
      _error = null;
    });
    try {
      widget.session.setAgentSession(null);
      final verified = await widget.apiClient.verifyBiometricsMultipart(
        nuit: nuit,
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
      if (mounted) setState(() => _loadingFace = false);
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
                  AppTheme.primaryNavy.withValues(alpha: 0.60),
                  AppTheme.brandOrangeDark.withValues(alpha: 0.42),
                  AppTheme.deepNavy.withValues(alpha: 0.94),
                ],
                stops: const [0.0, 0.34, 0.66, 1.0],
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
                          // Cabeçalho com Logotipo Laranja Banco Smart
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 14, 16, 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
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

                          const Spacer(),

                          // Mensagem Hero
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Crédito Digital\npara Funcionários do Estado',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 23,
                                      fontWeight: FontWeight.w900,
                                      height: 1.15,
                                      shadows: [
                                        Shadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 2)),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Entre diretamente com o seu NUIT e Reconhecimento Facial (SCVD)',
                                    style: TextStyle(color: Color(0xFFFFE5D0), fontSize: 12.5, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Cartão Direto: NUIT + Face (SCVD)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Container(
                              padding: const EdgeInsets.all(20),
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
                                  const Text(
                                    'Acesso Direto FAE (NUIT + Face)',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryNavy,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _nuitCtrl,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'NUIT do FAE',
                                            hintText: 'Ex.: 100379120',
                                            prefixIcon: Icon(Icons.badge_outlined, color: AppTheme.brandOrange),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        height: 52,
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(64, 52),
                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                          ),
                                          onPressed: _loadingLookup ? null : _lookupNuit,
                                          child: _loadingLookup
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child: CircularProgressIndicator(strokeWidth: 2),
                                                )
                                              : const Icon(Icons.search, color: AppTheme.brandOrange),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_lookupProfile != null) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.all(10),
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
                                              '${_lookupProfile!.fullName} • ${_lookupProfile!.employerEntity}',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () => _pickSelfie(ImageSource.camera),
                                          icon: const Icon(Icons.camera_alt_outlined, color: AppTheme.brandOrange),
                                          label: Text(_selfieBytes != null ? 'Selfie OK' : 'Tirar Selfie'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () => _pickSelfie(ImageSource.gallery),
                                          icon: const Icon(Icons.photo_library_outlined, color: AppTheme.primaryNavy),
                                          label: const Text('Galeria'),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_error != null) ...[
                                    const SizedBox(height: 10),
                                    Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12)),
                                  ],
                                  const SizedBox(height: 14),
                                  Container(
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
                                      onPressed: _loadingFace ? null : _enterWithFaceScvd,
                                      icon: _loadingFace
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                            )
                                          : const Icon(Icons.face_retouching_natural),
                                      label: Text(
                                        _loadingFace ? 'A validar no SCVD...' : 'Entrar com Face (SCVD)',
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Barra de Atalhos Rápidos no Rodapé
                          Container(
                            margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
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
