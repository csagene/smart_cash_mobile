import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/smart_models.dart';
import '../session/app_session.dart';

class ApiException implements Exception {
  const ApiException(this.message, [this.statusCode]);

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class SmartApiClient {
  SmartApiClient(this.session);

  static const Duration _timeout = Duration(seconds: 35);
  final AppSession session;

  Future<T> _guard<T>(String label, Future<T> Function() action) async {
    debugPrint('[SmartCash API] ▶ $label | baseUrl=${session.apiBaseUrl}');
    try {
      final result = await action().timeout(_timeout);
      debugPrint('[SmartCash API] ✔ $label concluído com sucesso.');
      return result;
    } on TimeoutException catch (e, st) {
      debugPrint('[SmartCash API] ✖ TIMEOUT em $label (${session.apiBaseUrl}): $e\n$st');
      throw ApiException(
        'Tempo limite excedido ao ligar a ${session.apiBaseUrl}. '
        'Verifique se o servidor está ativo ou altere o IP/porta no ícone de configurações.',
      );
    } on SocketException catch (e, st) {
      debugPrint('[SmartCash API] ✖ SOCKET EXCEPTION em $label (${session.apiBaseUrl}): $e\n$st');
      throw ApiException(
        'Sem ligação ao servidor ${session.apiBaseUrl} (${e.osError?.message ?? e.message}). '
        'Se estiver num telemóvel físico, configure o IP Wi-Fi do computador no ícone de configurações.',
      );
    } on http.ClientException catch (e, st) {
      debugPrint('[SmartCash API] ✖ CLIENT EXCEPTION em $label (${session.apiBaseUrl}): $e\n$st');
      throw ApiException('Erro de comunicação com ${session.apiBaseUrl}: ${e.message}');
    } catch (e, st) {
      debugPrint('[SmartCash API] ✖ ERRO em $label: $e\n$st');
      rethrow;
    }
  }

  Uri _uri(String path) => Uri.parse('${session.apiBaseUrl}$path');

  Map<String, String> _jsonHeaders({String? idempotencyKey}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = session.activeBearerToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }
    return headers;
  }

  Map<String, dynamic> _parseBody(http.Response res) {
    debugPrint('[SmartCash API] ◀ HTTP ${res.statusCode} ${res.request?.url} | body=${res.body}');
    final Map<String, dynamic> decoded = res.body.isNotEmpty
        ? (jsonDecode(res.body) as Map<String, dynamic>)
        : <String, dynamic>{};
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }
    final msg = (decoded['message'] ?? decoded['error'] ?? 'Erro HTTP ${res.statusCode}').toString();
    throw ApiException(msg, res.statusCode);
  }

  /// Login Modo Agente de Suporte (TTL + Device Binding)
  Future<AgentSession> loginAgent({
    required String agentCode,
    required String deviceId,
  }) => _guard('POST /api/v1/agents/login', () async {
    final res = await http.post(
      _uri('/api/v1/agents/login'),
      headers: _jsonHeaders(),
      body: jsonEncode({'agentCode': agentCode, 'deviceId': deviceId}),
    );
    final body = _parseBody(res);
    return AgentSession.fromJson(body['data'] as Map<String, dynamic>);
  });

  /// Passo 1 — Confirmar FAE pelo NUIT
  Future<FaeProfile> lookupFaeByNuit(String nuit) => _guard('GET /api/v1/identity/fae/$nuit', () async {
    final res = await http.get(
      _uri('/api/v1/identity/fae/$nuit'),
      headers: _jsonHeaders(),
    );
    final body = _parseBody(res);
    return FaeProfile.fromJson(body['data'] as Map<String, dynamic>);
  });

  /// Passo 2 — Validação Biométrica Facial (multipart/form-data)
  Future<FaeProfile> verifyBiometricsMultipart({
    required String nuit,
    required Uint8List imageBytes,
    required String filename,
    String? agentCode,
  }) => _guard('POST /api/v1/identity/verify-biometrics', () async {
    final request = http.MultipartRequest('POST', _uri('/api/v1/identity/verify-biometrics'));
    request.fields['nuit'] = nuit;
    if (agentCode != null && agentCode.isNotEmpty) {
      request.fields['agentCode'] = agentCode;
    }
    request.files.add(http.MultipartFile.fromBytes('File', imageBytes, filename: filename));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    final body = _parseBody(res);
    return FaeProfile.fromJson(body['data'] as Map<String, dynamic>);
  });

  /// Passo 3a — Obter Catálogo de Parâmetros de Crédito do Banco Smart
  Future<SimulationCatalog> fetchSimulationCatalog() =>
      _guard('GET /api/v1/simulations/parameters', () async {
        final res = await http.get(
          _uri('/api/v1/simulations/parameters'),
          headers: _jsonHeaders(),
        );
        final body = _parseBody(res);
        return SimulationCatalog.fromJson(body['data'] as Map<String, dynamic>);
      });

  /// Passo 3 — Simular Crédito Consignado FAE (Parametrizado Banco Smart)
  Future<SimulationResult> simulateCredit({
    required double requestedAmountMzn,
    required int termMonths,
    required double availableMarginMzn,
    String? productCode,
    int? creditTypeId,
    double? monthlySalaryMzn,
  }) => _guard('POST /api/v1/simulations', () async {
    final res = await http.post(
      _uri('/api/v1/simulations'),
      headers: _jsonHeaders(),
      body: jsonEncode({
        'requestedAmountMzn': requestedAmountMzn,
        'termMonths': termMonths,
        'availableMarginMzn': availableMarginMzn,
        'operationType': 'NEW_LOAN',
        if (productCode != null && productCode.isNotEmpty) 'productCode': productCode,
        'creditTypeId': ?creditTypeId,
        if (monthlySalaryMzn != null && monthlySalaryMzn > 0) 'monthlySalaryMzn': monthlySalaryMzn,
      }),
    );
    final body = _parseBody(res);
    return SimulationResult.fromJson(body['data'] as Map<String, dynamic>);
  });

  /// Passo 3b — Enviar Documento (BI / NUIT / Declaração) para o GED do Banco Smart
  Future<DocumentUploadResult> uploadDocumentToGed({
    required String applicationId,
    required String nuit,
    required String documentType,
    required Uint8List fileBytes,
    required String filename,
  }) => _guard('POST /api/v1/documents/upload', () async {
    final request = http.MultipartRequest('POST', _uri('/api/v1/documents/upload'));
    final token = session.activeBearerToken;
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields['applicationId'] = applicationId;
    request.fields['nuit'] = nuit;
    request.fields['documentType'] = documentType;
    request.files.add(http.MultipartFile.fromBytes('file', fileBytes, filename: filename));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    final body = _parseBody(res);
    return DocumentUploadResult.fromJson(body['data'] as Map<String, dynamic>);
  });

  /// Passo 4 — Submeter Pedido de Fixação
  Future<CreditSubmissionResult> submitFixation({
    required String nuit,
    required double requestedAmountMzn,
    required int termMonths,
    required String disbursementChannel,
    required String destinationAccountOrPhone,
    String? agentCode,
    String? productCode,
  }) => _guard('POST /api/v1/credits', () async {
    final idempotencyKey = 'MOB-${DateTime.now().millisecondsSinceEpoch}';
    final res = await http.post(
      _uri('/api/v1/credits'),
      headers: _jsonHeaders(idempotencyKey: idempotencyKey),
      body: jsonEncode({
        'nuit': nuit,
        'requestedAmountMzn': requestedAmountMzn,
        'termMonths': termMonths,
        'disbursementChannel': disbursementChannel,
        'destinationAccountOrPhone': destinationAccountOrPhone,
        'operationType': 'NEW_LOAN',
        if (agentCode != null && agentCode.isNotEmpty) 'agentCode': agentCode,
        if (productCode != null && productCode.isNotEmpty) 'productCode': productCode,
      }),
    );
    final body = _parseBody(res);
    return CreditSubmissionResult.fromJson(body['data'] as Map<String, dynamic>);
  });

  /// Passo 5a — Link Web do FAE: 1.º Validar Biometria Facial
  Future<Map<String, dynamic>> verifyWebApprovalBiometrics({
    required String token,
    required String faeNuit,
    required Uint8List imageBytes,
  }) => _guard('POST /api/v1/web-approval/$token/verify-biometrics', () async {
    final res = await http.post(
      _uri('/api/v1/web-approval/$token/verify-biometrics'),
      headers: _jsonHeaders(),
      body: jsonEncode({
        'facialImageBase64': base64Encode(imageBytes),
        'livenessPassed': true,
        'faeNuit': faeNuit,
      }),
    );
    final body = _parseBody(res);
    return body['data'] as Map<String, dynamic>;
  });

  /// Passo 5b — Link Web do FAE: Solicitar OTP SMS para APPROVE ou REJECT
  Future<Map<String, dynamic>> requestWebApprovalOtp({
    required String token,
    required String decision,
  }) => _guard('POST /api/v1/web-approval/$token/request-otp', () async {
    final res = await http.post(
      _uri('/api/v1/web-approval/$token/request-otp'),
      headers: _jsonHeaders(),
      body: jsonEncode({'decision': decision}),
    );
    final body = _parseBody(res);
    return Map<String, dynamic>.from(body['data'] as Map);
  });

  /// Passo 5c — Link Web do FAE: Confirmar código OTP
  Future<Map<String, dynamic>> confirmWebApprovalOtp({
    required String token,
    required String otpCode,
  }) => _guard('POST /api/v1/web-approval/$token/confirm-otp', () async {
    final res = await http.post(
      _uri('/api/v1/web-approval/$token/confirm-otp'),
      headers: _jsonHeaders(),
      body: jsonEncode({'otpCode': otpCode}),
    );
    final body = _parseBody(res);
    return body['data'] as Map<String, dynamic>;
  });
}
