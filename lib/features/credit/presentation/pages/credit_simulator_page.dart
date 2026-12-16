import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/models/smart_models.dart';
import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../approval/presentation/pages/fae_otp_approval_page.dart';

class CreditSimulatorPage extends StatefulWidget {
  const CreditSimulatorPage({
    super.key,
    required this.session,
    required this.apiClient,
  });

  final AppSession session;
  final SmartApiClient apiClient;

  @override
  State<CreditSimulatorPage> createState() => _CreditSimulatorPageState();
}

class _CreditSimulatorPageState extends State<CreditSimulatorPage> {
  double _amount = 200000;
  int _termMonths = 36;
  String _channel = 'CONTA_BANCO_SMART';
  final _destinationCtrl = TextEditingController();
  final _picker = ImagePicker();

  SimulationResult? _simulation;
  CreditSubmissionResult? _submission;
  DocumentUploadResult? _gedDoc;
  bool _loadingSim = false;
  bool _loadingSubmit = false;
  bool _loadingGed = false;
  String? _error;

  static const _channels = <String, String>{
    'CONTA_BANCO_SMART': 'Conta Banco Smart',
    'NIB_INTERBANCARIO': 'NIB Interbancário',
    'MPESA': 'M-Pesa',
    'EMOLA': 'e-Mola',
    'MKESH': 'm-Kesh',
  };

  @override
  void initState() {
    super.initState();
    _runSimulation();
  }

  @override
  void dispose() {
    _destinationCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSimulation() async {
    final fae = widget.session.faeProfile;
    if (fae == null) return;
    setState(() {
      _loadingSim = true;
      _error = null;
    });
    try {
      final result = await widget.apiClient.simulateCredit(
        requestedAmountMzn: _amount,
        termMonths: _termMonths,
        availableMarginMzn: fae.availableConsignableMarginMzn > 0
            ? fae.availableConsignableMarginMzn
            : 15000.0,
      );
      setState(() => _simulation = result);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingSim = false);
    }
  }

  Future<void> _uploadBiToGed() async {
    final fae = widget.session.faeProfile;
    if (fae == null) return;
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _loadingGed = true;
        _error = null;
      });
      final appId = _submission?.applicationId ?? 'PRE-${fae.nuit}';
      final uploaded = await widget.apiClient.uploadDocumentToGed(
        applicationId: appId,
        nuit: fae.nuit,
        documentType: 'BI',
        fileBytes: bytes,
        filename: picked.name,
      );
      setState(() => _gedDoc = uploaded);
    } catch (e) {
      setState(() => _error = 'Erro no envio ao GED: $e');
    } finally {
      if (mounted) setState(() => _loadingGed = false);
    }
  }

  Future<void> _submitFixation() async {
    final fae = widget.session.faeProfile;
    if (fae == null) return;
    final dest = _destinationCtrl.text.trim();
    if (dest.isEmpty) {
      setState(() => _error = 'Indique a conta, NIB ou número da carteira móvel de destino.');
      return;
    }

    setState(() {
      _loadingSubmit = true;
      _error = null;
    });
    try {
      final result = await widget.apiClient.submitFixation(
        nuit: fae.nuit,
        requestedAmountMzn: _amount,
        termMonths: _termMonths,
        disbursementChannel: _channel,
        destinationAccountOrPhone: dest,
        agentCode: widget.session.agentSession?.agentCode,
      );
      widget.session.setLastSubmission(result);
      if (widget.session.isAgentMode) {
        widget.session.clearFaeSession();
      }
      setState(() => _submission = result);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingSubmit = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fae = widget.session.faeProfile;

    return Scaffold(
      appBar: AppBar(title: const Text('Simulador & Fixação')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_submission != null) ...[
              Card(
                color: const Color(0xFFECFDF5),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Color(0xFF059669), size: 28),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pedido de Fixação Submetido!',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('Pedido Banco Smart: ${_submission!.applicationId}'),
                      Text('Referência de Fixação: ${_submission!.mrfReference}'),
                      Text('Montante: ${_submission!.requestedAmountMzn.toStringAsFixed(2)} MZN (${_submission!.termMonths} meses)'),
                      Text('Canal: ${_submission!.disbursementChannel} (${_submission!.destinationReference})'),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Token Link Seguro FAE:\n${_submission!.webApprovalToken}',
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FaeOtpApprovalPage(
                                  session: widget.session,
                                  apiClient: widget.apiClient,
                                  initialToken: _submission!.webApprovalToken,
                                  initialNuit: _submission!.nuit,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.verified_user),
                          label: const Text('Abrir Aprovação FAE (Biometria + OTP)'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              if (fae != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fae.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        Text('NUIT: ${fae.nuit} • ${fae.employerEntity}', style: const TextStyle(fontSize: 12.5)),
                        const SizedBox(height: 4),
                        Text(
                          'Margem Consignável: ${fae.availableConsignableMarginMzn.toStringAsFixed(2)} MZN',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF146C54)),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Montante: ${_amount.toStringAsFixed(0)} MZN',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      Slider(
                        value: _amount,
                        min: 25000,
                        max: 1000000,
                        divisions: 39,
                        onChanged: (v) => setState(() => _amount = v),
                        onChangeEnd: (_) => _runSimulation(),
                      ),
                      Text(
                        'Prazo: $_termMonths meses',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      Slider(
                        value: _termMonths.toDouble(),
                        min: 6,
                        max: 60,
                        divisions: 9,
                        onChanged: (v) => setState(() => _termMonths = v.round()),
                        onChangeEnd: (_) => _runSimulation(),
                      ),
                      if (_loadingSim)
                        const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                      else if (_simulation != null) ...[
                        const Divider(),
                        _InfoRow('Prestação Mensal', '${_simulation!.monthlyInstallmentMzn.toStringAsFixed(2)} MZN', bold: true),
                        _InfoRow('Taxa Anual', '${_simulation!.annualRatePercent.toStringAsFixed(2)}%'),
                        _InfoRow('Seguro + Imposto Selo', '${(_simulation!.insuranceFeeMzn + _simulation!.stampDutyMzn).toStringAsFixed(2)} MZN'),
                        _InfoRow('Custo Total', '${_simulation!.totalCreditCostMzn.toStringAsFixed(2)} MZN'),
                        const SizedBox(height: 8),
                        Chip(
                          avatar: Icon(
                            _simulation!.eligibleWithinMargin ? Icons.check_circle : Icons.warning,
                            color: _simulation!.eligibleWithinMargin ? Colors.green : Colors.red,
                            size: 18,
                          ),
                          label: Text(
                            _simulation!.eligibleWithinMargin
                                ? 'Elegível dentro da margem consignável'
                                : 'Prestação acima da margem disponível',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Canal de Desembolso (Titularidade FAE)', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _channel,
                        decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Canal'),
                        items: _channels.entries
                            .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                            .toList(),
                        onChanged: (v) => setState(() => _channel = v ?? 'CONTA_BANCO_SMART'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _destinationCtrl,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: 'Conta / NIB / Telefone (M-Pesa, e-Mola, m-Kesh)',
                          hintText: 'Ex.: 841234567 ou NIB 21 dígitos',
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _loadingGed ? null : _uploadBiToGed,
                        icon: _loadingGed
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.upload_file),
                        label: Text(
                          _gedDoc != null
                              ? 'BI Arquivado no GED (${_gedDoc!.gedDocumentId})'
                              : 'Anexar BI / NUIT (Envio direto ao GED)',
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _loadingSubmit ? null : _submitFixation,
                          icon: _loadingSubmit
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.send),
                          label: Text(_loadingSubmit ? 'A submeter pedido...' : 'Submeter Pedido de Fixação'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
