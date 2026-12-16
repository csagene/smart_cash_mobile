import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/models/smart_models.dart';
import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/pages/bank_shell_page.dart';

/// Fluxo de 1.º Acesso Bancário do FAE:
/// Passo 1: Confirmar NUIT no SCVD
/// Passo 2: Validação Biométrica Facial no SCVD
/// Passo 3: Criar PIN Bancário de 4 dígitos (ativa o FAE como utilizador oficial do Smart Cash)
class FaeFirstAccessPage extends StatefulWidget {
  const FaeFirstAccessPage({
    super.key,
    required this.session,
    required this.apiClient,
  });

  final AppSession session;
  final SmartApiClient apiClient;

  @override
  State<FaeFirstAccessPage> createState() => _FaeFirstAccessPageState();
}

class _FaeFirstAccessPageState extends State<FaeFirstAccessPage> {
  int _step = 0; // 0 = NUIT, 1 = Biometria, 2 = Criar PIN
  final _nuitCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _pinConfirmCtrl = TextEditingController();
  final _picker = ImagePicker();

  FaeProfile? _lookupProfile;
  FaeProfile? _verifiedProfile;
  Uint8List? _selfieBytes;
  String _selfieFilename = 'selfie.jpg';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nuitCtrl.dispose();
    _pinCtrl.dispose();
    _pinConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmNuit() async {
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
      setState(() => _error = 'Erro ao aceder à câmara/galeria: $e');
    }
  }

  Future<void> _verifyBiometrics() async {
    if (_lookupProfile == null || _selfieBytes == null) {
      setState(() => _error = 'Capture primeiro a sua foto facial ao vivo.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final verified = await widget.apiClient.verifyBiometricsMultipart(
        nuit: _lookupProfile!.nuit,
        imageBytes: _selfieBytes!,
        filename: _selfieFilename,
      );
      setState(() {
        _verifiedProfile = verified;
        _step = 2;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _completeActivation() {
    final pin = _pinCtrl.text.trim();
    final confirm = _pinConfirmCtrl.text.trim();
    if (pin.length != 4 || int.tryParse(pin) == null) {
      setState(() => _error = 'O PIN bancário deve ter exatamente 4 dígitos numéricos.');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'Os PINs introduzidos não coincidem.');
      return;
    }
    if (_verifiedProfile == null) return;

    widget.session.activateFaeAccount(_verifiedProfile!, pin);
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => BankShellPage(
          session: widget.session,
          apiClient: widget.apiClient,
        ),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ativação de Conta FAE')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _StepIndicator(currentStep: _step),
            const SizedBox(height: 20),
            if (_step == 0) _buildNuitStep(),
            if (_step == 1) _buildBiometricStep(),
            if (_step == 2) _buildCreatePinStep(),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNuitStep() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '1. Confirmação no Estado (SCVD)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Introduza o seu NUIT para confirmarmos o seu vínculo de Funcionário Público e carregar a sua margem consignável.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _nuitCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'NUIT (9 dígitos)',
                hintText: 'Ex.: 100379120',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _loading ? null : _confirmNuit,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.arrow_forward),
              label: Text(_loading ? 'A consultar SCVD...' : 'Verificar NUIT no SCVD'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBiometricStep() {
    final fae = _lookupProfile!;
    return Column(
      children: [
        Card(
          color: const Color(0xFFECFDF5),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.verified, color: Color(0xFF059669), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(fae.fullName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(fae.employerEntity, style: const TextStyle(fontSize: 12.5)),
                      Text(
                        'NUIT: ${fae.nuit}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF047857), fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '2. Validação Facial Oficial (SCVD)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'A sua selfie é validada diretamente no SCVD (CEDSIF) para ativar a sua conta bancária digital.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 14),
                if (_selfieBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(_selfieBytes!, height: 190, width: double.infinity, fit: BoxFit.cover),
                  )
                else
                  Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.face_retouching_natural, size: 46, color: AppTheme.primaryCrimson),
                        SizedBox(height: 8),
                        Text('Nenhuma foto capturada ainda', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickSelfie(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Câmara'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickSelfie(ImageSource.gallery),
                        icon: const Icon(Icons.photo_outlined),
                        label: const Text('Galeria'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: (_loading || _selfieBytes == null) ? null : _verifyBiometrics,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.verified_user),
                  label: Text(_loading ? 'A validar rosto no SCVD...' : 'Confirmar Biometria'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCreatePinStep() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline, color: AppTheme.primaryCrimson),
                SizedBox(width: 8),
                Text(
                  '3. Criar PIN Bancário (4 dígitos)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Identidade confirmada pelo SCVD! Defina o seu PIN pessoal para aceder à sua conta Smart Cash nos próximos acessos.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _pinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Novo PIN (4 dígitos)',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pinConfirmCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Confirmar PIN (4 dígitos)',
                prefixIcon: Icon(Icons.check_circle_outline),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _completeActivation,
              icon: const Icon(Icons.account_balance),
              label: const Text('Ativar Minha Conta Smart Cash'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const labels = ['1. NUIT', '2. Biometria', '3. PIN'];
    return Row(
      children: List.generate(labels.length, (i) {
        final active = i <= currentStep;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: active ? AppTheme.primaryCrimson : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: active ? AppTheme.primaryCrimson : const Color(0xFFD5E0DC),
              ),
            ),
            child: Text(
              labels[i],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : Colors.grey.shade600,
              ),
            ),
          ),
        );
      }),
    );
  }
}
