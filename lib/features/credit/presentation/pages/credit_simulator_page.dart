import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/models/smart_models.dart';
import '../../../../core/network/smart_api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/app_theme.dart';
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
  SimulationCatalog? _catalog;
  CreditTypeParam? _selectedType;
  CreditProductParam? _selectedProduct;

  double _amount = 200000;
  int _termMonths = 36;
  String _channel = 'CONTA_BANCO_SMART';
  final _destinationCtrl = TextEditingController();
  final _picker = ImagePicker();

  SimulationResult? _simulation;
  CreditSubmissionResult? _submission;
  DocumentUploadResult? _gedDoc;
  bool _loadingCatalog = true;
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
    _loadCatalogAndSimulate();
  }

  @override
  void dispose() {
    _destinationCtrl.dispose();
    super.dispose();
  }

  List<CreditProductParam> get _productsForSelectedType {
    final cat = _catalog;
    final type = _selectedType;
    if (cat == null) return const [];
    if (type == null) return cat.products;
    return cat.products.where((p) => p.creditTypeId == type.id).toList();
  }

  double get _minAmount => _selectedProduct?.minimumPrincipal ?? 25000.0;
  double get _maxAmount {
    final max = _selectedProduct?.maximumPrincipal ?? 1500000.0;
    return max > _minAmount ? max : _minAmount + 10000.0;
  }

  int get _minTerm => _selectedProduct?.minimumPaymentPeriod ?? 6;
  int get _maxTerm {
    final max = _selectedProduct?.maximumPaymentPeriod ?? 60;
    return max > _minTerm ? max : _minTerm + 6;
  }

  void _clampInputsToProduct() {
    if (_amount < _minAmount) _amount = _minAmount;
    if (_amount > _maxAmount) _amount = _maxAmount;
    if (_termMonths < _minTerm) _termMonths = _minTerm;
    if (_termMonths > _maxTerm) _termMonths = _maxTerm;
  }

  Future<void> _loadCatalogAndSimulate() async {
    setState(() {
      _loadingCatalog = true;
      _error = null;
    });
    try {
      final catalog = await widget.apiClient.fetchSimulationCatalog();
      if (!mounted) return;
      final firstType = catalog.creditTypes.isNotEmpty ? catalog.creditTypes.first : null;
      final matchingProducts = firstType != null
          ? catalog.products.where((p) => p.creditTypeId == firstType.id).toList()
          : catalog.products;
      final firstProduct = matchingProducts.isNotEmpty
          ? matchingProducts.first
          : (catalog.products.isNotEmpty ? catalog.products.first : null);

      setState(() {
        _catalog = catalog;
        _selectedType = firstType;
        _selectedProduct = firstProduct;
        _clampInputsToProduct();
        _loadingCatalog = false;
      });
      await _runSimulation();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingCatalog = false;
        _error = e.toString();
      });
      await _runSimulation();
    }
  }

  void _selectCreditType(CreditTypeParam type) {
    final products = _catalog?.products.where((p) => p.creditTypeId == type.id).toList() ?? const [];
    setState(() {
      _selectedType = type;
      _selectedProduct = products.isNotEmpty ? products.first : null;
      _clampInputsToProduct();
    });
    _runSimulation();
  }

  void _selectProduct(CreditProductParam product) {
    setState(() {
      _selectedProduct = product;
      _clampInputsToProduct();
    });
    _runSimulation();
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
        productCode: _selectedProduct?.code,
        creditTypeId: _selectedType?.id,
        monthlySalaryMzn: fae.netMonthlyIncomeMzn > 0 ? fae.netMonthlyIncomeMzn : null,
      );
      if (!mounted) return;
      setState(() => _simulation = result);
    } catch (e) {
      if (!mounted) return;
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
      setState(() => _error = 'Erro no envio documental: $e');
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
        productCode: _selectedProduct?.code,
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
    final products = _productsForSelectedType;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulador Banco Smart'),
        actions: [
          IconButton(
            tooltip: 'Actualizar parâmetros',
            onPressed: _loadCatalogAndSimulate,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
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
                        Text(fae.fullName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text('NUIT: ${fae.nuit} • ${fae.employerEntity}', style: const TextStyle(fontSize: 12.5)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Salário Líquido: ${fae.netMonthlyIncomeMzn.toStringAsFixed(0)} MZN',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Margem: ${fae.availableConsignableMarginMzn.toStringAsFixed(0)} MZN',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.brandOrange,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),

              // Bloco 1: Selecção Parametrizada (Tipo de Crédito + Produto Banco Smart)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.tune_rounded, color: AppTheme.brandOrange, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Produto de Crédito Banco Smart',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_loadingCatalog)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (_catalog != null && _catalog!.creditTypes.isNotEmpty) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _catalog!.creditTypes.map((type) {
                              final selected = _selectedType?.id == type.id;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(type.description),
                                  selected: selected,
                                  selectedColor: AppTheme.brandOrange,
                                  labelStyle: TextStyle(
                                    color: selected ? Colors.white : AppTheme.deepNavy,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                  onSelected: (_) => _selectCreditType(type),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        if (products.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int>(
                            key: ValueKey(_selectedProduct?.id),
                            initialValue: _selectedProduct?.id,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: 'Linha / Produto Banco Smart',
                            ),
                            items: products
                                .map(
                                  (p) => DropdownMenuItem<int>(
                                    value: p.id,
                                    child: Text(
                                      '${p.description} (${p.interestRate.toStringAsFixed(1)}%/ano)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (id) {
                              if (id == null) return;
                              final picked = products.firstWhere((p) => p.id == id);
                              _selectProduct(picked);
                            },
                          ),
                          if (_selectedProduct != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Limites: ${_minAmount.toStringAsFixed(0)} a ${_maxAmount.toStringAsFixed(0)} MZN • '
                              '$_minTerm a $_maxTerm meses • Esforço máx.: ${_selectedProduct!.maximumEffortRate.toStringAsFixed(0)}%',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                            ),
                          ],
                        ],
                      ] else
                        const Text(
                          'A utilizar parâmetros padrão do Banco Smart.',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Bloco 2: Sliders Dinâmicos + Resultado da Simulação
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Montante: ${_amount.toStringAsFixed(0)} MZN',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      Slider(
                        value: _amount.clamp(_minAmount, _maxAmount),
                        min: _minAmount,
                        max: _maxAmount,
                        divisions: 40,
                        activeColor: AppTheme.brandOrange,
                        onChanged: (v) => setState(() => _amount = (v / 1000).round() * 1000.0),
                        onChangeEnd: (_) => _runSimulation(),
                      ),
                      Text(
                        'Prazo: $_termMonths meses',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      Slider(
                        value: _termMonths.toDouble().clamp(_minTerm.toDouble(), _maxTerm.toDouble()),
                        min: _minTerm.toDouble(),
                        max: _maxTerm.toDouble(),
                        divisions: (_maxTerm - _minTerm) > 0 ? (_maxTerm - _minTerm) : 1,
                        activeColor: AppTheme.brandOrange,
                        onChanged: (v) => setState(() => _termMonths = v.round()),
                        onChangeEnd: (_) => _runSimulation(),
                      ),
                      if (_loadingSim)
                        const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                      else if (_simulation != null) ...[
                        const Divider(),
                        _InfoRow('Instituição', _simulation!.bankName),
                        _InfoRow('Produto', _simulation!.productDescription),
                        _InfoRow(
                          'Prestação Mensal',
                          '${_simulation!.monthlyInstallmentMzn.toStringAsFixed(2)} MZN',
                          bold: true,
                        ),
                        _InfoRow('Taxa de Juro Anual', '${_simulation!.annualRatePercent.toStringAsFixed(2)}%'),
                        if (_simulation!.effortRatePercent > 0)
                          _InfoRow(
                            'Taxa de Esforço',
                            '${_simulation!.effortRatePercent.toStringAsFixed(1)}% (Máx. ${_simulation!.maximumEffortRatePercent.toStringAsFixed(0)}%)',
                          ),
                        _InfoRow('Seguro + Imposto Selo', '${(_simulation!.insuranceFeeMzn + _simulation!.stampDutyMzn).toStringAsFixed(2)} MZN'),
                        if (_simulation!.processingFeeMzn > 0)
                          _InfoRow('Comissão de Abertura', '${_simulation!.processingFeeMzn.toStringAsFixed(2)} MZN'),
                        _InfoRow('Custo Total do Crédito', '${_simulation!.totalCreditCostMzn.toStringAsFixed(2)} MZN', bold: true),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Chip(
                              avatar: Icon(
                                _simulation!.eligibleWithinMargin ? Icons.check_circle : Icons.warning,
                                color: _simulation!.eligibleWithinMargin ? Colors.green : Colors.red,
                                size: 18,
                              ),
                              label: Text(
                                _simulation!.eligibleWithinMargin
                                    ? 'Elegível dentro dos limites'
                                    : (_simulation!.validationMessage ?? 'Acima da margem disponível'),
                              ),
                            ),
                            if (_simulation!.requiresPhysicalGuarantee)
                              const Chip(
                                avatar: Icon(Icons.assignment_late, color: Colors.deepOrange, size: 18),
                                label: Text('Requer entrega de livrança/garantia'),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Bloco 3: Canal de Desembolso + GED + Submissão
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
                              ? 'BI Arquivado (${_gedDoc!.gedDocumentId})'
                              : 'Anexar BI / NUIT',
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
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
