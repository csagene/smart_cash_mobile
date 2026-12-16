import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../models/smart_models.dart';

class AppSession extends ChangeNotifier {
  String _apiBaseUrl = ApiConfig.defaultBaseUrl;
  AgentSession? _agentSession;
  FaeProfile? _faeProfile;
  CreditSubmissionResult? _lastSubmission;

  String get apiBaseUrl => _apiBaseUrl;
  AgentSession? get agentSession => _agentSession;
  FaeProfile? get faeProfile => _faeProfile;
  CreditSubmissionResult? get lastSubmission => _lastSubmission;

  bool get isAgentMode => _agentSession != null;

  String? get activeBearerToken => _faeProfile?.sessionJwt ?? _agentSession?.token;

  void setApiBaseUrl(String url) {
    _apiBaseUrl = url.trim().replaceAll(RegExp(r'/$'), '');
    notifyListeners();
  }

  void setAgentSession(AgentSession? session) {
    _agentSession = session;
    notifyListeners();
  }

  void setFaeProfile(FaeProfile? profile) {
    _faeProfile = profile;
    notifyListeners();
  }

  void setLastSubmission(CreditSubmissionResult? submission) {
    _lastSubmission = submission;
    notifyListeners();
  }

  /// Limpa os dados do FAE do dispositivo (obrigatório ao fim do atendimento pelo Agente).
  void clearFaeSession() {
    _faeProfile = null;
    notifyListeners();
  }

  void logoutAll() {
    _agentSession = null;
    _faeProfile = null;
    _lastSubmission = null;
    notifyListeners();
  }
}
