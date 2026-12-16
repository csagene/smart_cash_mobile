import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/models/smart_models.dart';
import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../credit/presentation/pages/credit_simulator_page.dart';
import '../../../liveness/presentation/pages/liveness_capture_page.dart';

class ScvdAuthPage extends StatefulWidget {
  const ScvdAuthPage({
    super.key,
    required this.session,
    required this.apiClient,
  });

  final AppSession session;
  final SmartApiClient apiClient;

  @override
  State<ScvdAuthPage> createState() => _ScvdAuthPageState();
}

class _ScvdAuthPageState extends State<ScvdAuthPage> {
  final _nuitCtrl = TextEditingController();

  FaeProfile? _lookupProfile;
  Uint8List? _selfieBytes;
  String _selfieFilename = 'liveness_selfie.jpg';
  bool _loadingLookup = false;
  bool _loadingBio = false;
  String? _error;

  @override
  void dispose() {
    _nuitCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupFae() async {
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
      _error = null;
    });
  }

  Future<void> _verifyBiometrics() async {
    if (_lookupProfile == null || _selfieBytes == null) {
      setState(() => _error = 'Confirme primeiro o NUIT e capture a foto facial.');
      return;
    }
    setState(() {
      _loadingBio = true;
      _error = null;
    });
    try {
      final verified = await widget.apiClient.verifyBiometricsMultipart(
        nuit: _lookupProfile!.nuit,
        imageBytes: _selfieBytes!,
        filename: _selfieFilename,
        agentCode: widget.session.agentSession?.agentCode,
      );
      widget.session.setFaeProfile(verified);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CreditSimulatorPage(
            session: widget.session,
            apiClient: widget.apiClient,
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingBio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.session.agentSession;
    return Scaffold(
      appBar: AppBar(title: const Text('Identificação SCVD (FAE)')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (agent != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.support_agent, color: Color(0xFF1D4ED8)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Modo Agente Ativo: ${agent.agentCode} (válido até ${agent.expiresOn})',
                        style: const TextStyle(
                          color: Color(0xFF1E3A8A),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Passo 1 — Confirmar Vínculo FAE no SCVD',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nuitCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'NUIT do Funcionário Público',
                        hintText: 'Ex.: 100379120',
                        prefixIcon: Icon(Icons.numbers),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: _loadingLookup ? null : _lookupFae,
                        icon: _loadingLookup
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.search),
                        label: Text(_loadingLookup ? 'A consultar SCVD...' : 'Consultar FAE no SCVD'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_lookupProfile != null) ...[
              const SizedBox(height: 14),
              Card(
                color: const Color(0xFFECFDF5),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified, color: Color(0xFF059669)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _lookupProfile!.fullName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Entidade: ${_lookupProfile!.employerEntity}'),
                      const SizedBox(height: 4),
                      Text(
                        'Rendimento Líquido: ${_lookupProfile!.netMonthlyIncomeMzn.toStringAsFixed(2)} MZN',
                      ),
                      Text(
                        'Margem Consignável: ${_lookupProfile!.availableConsignableMarginMzn.toStringAsFixed(2)} MZN',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF047857)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Passo 2 — Validação Biométrica Facial (SCVD)',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A foto é enviada diretamente ao SCVD para autenticação facial oficial.',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 12),
                      if (_selfieBytes != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            _selfieBytes!,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _startStrongLiveness,
                          icon: const Icon(Icons.face_retouching_natural),
                          label: Text(
                            _selfieBytes != null
                                ? 'Prova de Vida Aprovada (Repetir ao Vivo)'
                                : 'Iniciar Prova de Vida Forte (Apenas Câmara)',
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: (_loadingBio || _selfieBytes == null) ? null : _verifyBiometrics,
                          icon: _loadingBio
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.face_retouching_natural),
                          label: Text(_loadingBio ? 'A validar no SCVD...' : 'Validar Rosto & Avançar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C))),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
