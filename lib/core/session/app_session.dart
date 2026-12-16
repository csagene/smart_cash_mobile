import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../models/smart_models.dart';

class AppSession extends ChangeNotifier {
  String _apiBaseUrl = ApiConfig.defaultBaseUrl;
  AgentSession? _agentSession;
  FaeProfile? _faeProfile;
  FaeProfile? _registeredFae;
  String? _userPin;
  bool _isLocked = false;
  bool _hideBalances = false;
  CreditSubmissionResult? _lastSubmission;
  final List<CreditSubmissionResult> _submissionHistory = [];

  String get apiBaseUrl => _apiBaseUrl;
  AgentSession? get agentSession => _agentSession;
  FaeProfile? get faeProfile => _faeProfile;
  FaeProfile? get registeredFae => _registeredFae;
  bool get hasRegisteredAccount => _registeredFae != null && _userPin != null;
  bool get isLocked => _isLocked;
  bool get hideBalances => _hideBalances;
  bool get isAgentMode => _agentSession != null;
  CreditSubmissionResult? get lastSubmission => _lastSubmission;
  List<CreditSubmissionResult> get submissionHistory => List.unmodifiable(_submissionHistory);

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

  /// Regista o FAE como utilizador oficial da conta Smart Cash após 1.º acesso SCVD + PIN.
  void activateFaeAccount(FaeProfile profile, String pin) {
    _registeredFae = profile;
    _faeProfile = profile;
    _userPin = pin;
    _isLocked = false;
    notifyListeners();
  }

  bool unlockWithPin(String pin) {
    if (_userPin != null && _userPin == pin && _registeredFae != null) {
      _faeProfile = _registeredFae;
      _isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void updatePin(String newPin) {
    _userPin = newPin;
    notifyListeners();
  }

  void toggleHideBalances() {
    _hideBalances = !_hideBalances;
    notifyListeners();
  }

  void lockApp() {
    _isLocked = true;
    notifyListeners();
  }

  void setLastSubmission(CreditSubmissionResult? submission) {
    _lastSubmission = submission;
    if (submission != null) {
      _submissionHistory.insert(0, submission);
    }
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
    _registeredFae = null;
    _userPin = null;
    _isLocked = false;
    notifyListeners();
  }
}
