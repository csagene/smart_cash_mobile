import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../liveness/presentation/pages/liveness_capture_page.dart';

class FaeOtpApprovalPage extends StatefulWidget {
  const FaeOtpApprovalPage({
    super.key,
    required this.session,
    required this.apiClient,
    this.initialToken,
    this.initialNuit,
  });

  final AppSession session;
  final SmartApiClient apiClient;
  final String? initialToken;
  final String? initialNuit;

  @override
  State<FaeOtpApprovalPage> createState() => _FaeOtpApprovalPageState();
}

class _FaeOtpApprovalPageState extends State<FaeOtpApprovalPage> {
  late final TextEditingController _tokenCtrl;
  late final TextEditingController _nuitCtrl;
  final _otpCtrl = TextEditingController();

  Uint8List? _selfieBytes;
  bool _biometricsVerified = false;
  bool _otpRequested = false;
  String? _devOtpHint;
  String? _finalStatus;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tokenCtrl = TextEditingController(text: widget.initialToken ?? '');
    _nuitCtrl = TextEditingController(text: widget.initialNuit ?? '');
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    _nuitCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _startStrongLiveness() async {
    final nuit = _nuitCtrl.text.trim().isNotEmpty ? _nuitCtrl.text.trim() : 'FAE';
    final result = await Navigator.push<LivenessCaptureResult>(
      context,
      MaterialPageRoute(builder: (_) => LivenessCapturePage(nuit: nuit)),
    );
    if (result == null) return;
    setState(() {
      _selfieBytes = result.imageBytes;
      _error = null;
    });
  }

  Future<void> _verifyLinkBiometrics() async {
    final token = _tokenCtrl.text.trim();
    final nuit = _nuitCtrl.text.trim();
    if (token.isEmpty || nuit.isEmpty) {
      setState(() => _error = 'Informe o Token do Link Seguro e o NUIT do FAE.');
      return;
    }
    if (_selfieBytes == null) {
      setState(() => _error = 'Conclua obrigatoriamente a Prova de Vida Forte ao vivo antes de validar.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.apiClient.verifyWebApprovalBiometrics(
        token: token,
        faeNuit: nuit,
        imageBytes: _selfieBytes!,
      );
      setState(() => _biometricsVerified = true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestOtp(String decision) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.apiClient.requestWebApprovalOtp(
        token: _tokenCtrl.text.trim(),
        decision: decision,
      );
      setState(() {
        _otpRequested = true;
        _devOtpHint = res['devPreviewOtp']?.toString();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmOtp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.apiClient.confirmWebApprovalOtp(
        token: _tokenCtrl.text.trim(),
        otpCode: _otpCtrl.text.trim(),
      );
      setState(() => _finalStatus = res['finalStatus']?.toString() ?? 'CONFIRMED');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aprovação Expressa FAE (OTP)')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_finalStatus != null)
              Card(
                color: const Color(0xFFECFDF5),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.verified, color: Color(0xFF059669), size: 48),
                      const SizedBox(height: 10),
                      const Text(
                        'Decisão Confirmada no SCVD!',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text('Estado Final: $_finalStatus', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('1.º Validação Biométrica Obrigatória (SCVD)', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tokenCtrl,
                        decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Token do Link Seguro'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _nuitCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'NUIT do FAE'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _startStrongLiveness,
                        icon: const Icon(Icons.face_retouching_natural),
                        label: Text(
                          _selfieBytes != null
                              ? 'Prova de Vida Aprovada (Repetir ao Vivo)'
                              : 'Iniciar Prova de Vida Forte (Câmara)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loading ? null : _verifyLinkBiometrics,
                          child: const Text('Validar Biometria no SCVD'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_biometricsVerified) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('2.º Decisão do FAE → Enviar OTP SMS', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _loading ? null : () => _requestOtp('APPROVE'),
                                icon: const Icon(Icons.check),
                                label: const Text('Aprovar'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _loading ? null : () => _requestOtp('REJECT'),
                                icon: const Icon(Icons.close, color: Colors.red),
                                label: const Text('Rejeitar', style: TextStyle(color: Colors.red)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_otpRequested) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('3.º Introduza o Código OTP (6 dígitos)', style: TextStyle(fontWeight: FontWeight.w700)),
                        if (_devOtpHint != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Código OTP (ambiente dev): $_devOtpHint',
                              style: const TextStyle(color: Color(0xFF146C54), fontWeight: FontWeight.w700),
                            ),
                          ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _otpCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Código OTP'),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _loading ? null : _confirmOtp,
                            child: const Text('Confirmar OTP & Enviar ao SCVD'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ),
    );
  }
}
