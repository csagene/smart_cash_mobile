class AgentSession {
  const AgentSession({
    required this.agentCode,
    required this.role,
    required this.expiresOn,
    required this.token,
  });

  final String agentCode;
  final String role;
  final String expiresOn;
  final String token;

  factory AgentSession.fromJson(Map<String, dynamic> json) {
    return AgentSession(
      agentCode: (json['agentCode'] ?? '').toString(),
      role: (json['role'] ?? 'ROLE_SUPPORT_AGENT').toString(),
      expiresOn: (json['expiresOn'] ?? '').toString(),
      token: (json['token'] ?? '').toString(),
    );
  }
}

class FaeProfile {
  const FaeProfile({
    required this.nuit,
    required this.fullName,
    required this.employerEntity,
    required this.activeEmployment,
    required this.netMonthlyIncomeMzn,
    required this.availableConsignableMarginMzn,
    this.sessionJwt,
    this.biometricValidated = false,
    this.biometricScore,
  });

  final String nuit;
  final String fullName;
  final String employerEntity;
  final bool activeEmployment;
  final double netMonthlyIncomeMzn;
  final double availableConsignableMarginMzn;
  final String? sessionJwt;
  final bool biometricValidated;
  final double? biometricScore;

  factory FaeProfile.fromJson(Map<String, dynamic> json) {
    return FaeProfile(
      nuit: (json['nuit'] ?? '').toString(),
      fullName: (json['fullName'] ?? 'Funcionário Público').toString(),
      employerEntity: (json['employerEntity'] ?? 'Estado de Moçambique').toString(),
      activeEmployment: json['activeEmployment'] == true,
      netMonthlyIncomeMzn: _toDouble(json['netMonthlyIncomeMzn']),
      availableConsignableMarginMzn: _toDouble(json['availableConsignableMarginMzn']),
      sessionJwt: json['sessionJwt']?.toString(),
      biometricValidated: json['biometricValidatedByScvd'] == true,
      biometricScore: json['biometricScore'] != null ? _toDouble(json['biometricScore']) : null,
    );
  }
}

class SimulationResult {
  const SimulationResult({
    required this.requestedAmountMzn,
    required this.termMonths,
    required this.annualRatePercent,
    required this.insuranceFeeMzn,
    required this.stampDutyMzn,
    required this.monthlyInstallmentMzn,
    required this.totalCreditCostMzn,
    required this.eligibleWithinMargin,
    required this.requiresPhysicalGuarantee,
  });

  final double requestedAmountMzn;
  final int termMonths;
  final double annualRatePercent;
  final double insuranceFeeMzn;
  final double stampDutyMzn;
  final double monthlyInstallmentMzn;
  final double totalCreditCostMzn;
  final bool eligibleWithinMargin;
  final bool requiresPhysicalGuarantee;

  factory SimulationResult.fromJson(Map<String, dynamic> json) {
    return SimulationResult(
      requestedAmountMzn: _toDouble(json['requestedAmountMzn']),
      termMonths: (json['termMonths'] as num?)?.toInt() ?? 12,
      annualRatePercent: _toDouble(json['annualRatePercent']),
      insuranceFeeMzn: _toDouble(json['insuranceFeeMzn']),
      stampDutyMzn: _toDouble(json['stampDutyMzn']),
      monthlyInstallmentMzn: _toDouble(json['monthlyInstallmentMzn']),
      totalCreditCostMzn: _toDouble(json['totalCreditCostMzn']),
      eligibleWithinMargin: json['eligibleWithinMargin'] == true,
      requiresPhysicalGuarantee: json['requiresPhysicalGuarantee'] == true,
    );
  }
}

class CreditSubmissionResult {
  const CreditSubmissionResult({
    required this.applicationId,
    required this.nuit,
    required this.requestedAmountMzn,
    required this.termMonths,
    required this.monthlyInstallmentMzn,
    required this.disbursementChannel,
    required this.destinationReference,
    required this.mrfReference,
    required this.webApprovalToken,
    required this.status,
  });

  final String applicationId;
  final String nuit;
  final double requestedAmountMzn;
  final int termMonths;
  final double monthlyInstallmentMzn;
  final String disbursementChannel;
  final String destinationReference;
  final String mrfReference;
  final String webApprovalToken;
  final String status;

  factory CreditSubmissionResult.fromJson(Map<String, dynamic> json) {
    return CreditSubmissionResult(
      applicationId: (json['applicationId'] ?? '').toString(),
      nuit: (json['nuit'] ?? '').toString(),
      requestedAmountMzn: _toDouble(json['requestedAmountMzn']),
      termMonths: (json['termMonths'] as num?)?.toInt() ?? 12,
      monthlyInstallmentMzn: _toDouble(json['monthlyInstallmentMzn']),
      disbursementChannel: (json['disbursementChannel'] ?? '').toString(),
      destinationReference: (json['destinationReference'] ?? '').toString(),
      mrfReference: (json['mrfReference'] ?? '').toString(),
      webApprovalToken: (json['webApprovalToken'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
    );
  }
}

class DocumentUploadResult {
  const DocumentUploadResult({
    required this.gedDocumentId,
    required this.documentType,
    required this.originalFilename,
    required this.sha256Checksum,
    required this.gedStatus,
  });

  final String gedDocumentId;
  final String documentType;
  final String originalFilename;
  final String sha256Checksum;
  final String gedStatus;

  factory DocumentUploadResult.fromJson(Map<String, dynamic> json) {
    return DocumentUploadResult(
      gedDocumentId: (json['gedDocumentId'] ?? '').toString(),
      documentType: (json['documentType'] ?? '').toString(),
      originalFilename: (json['originalFilename'] ?? '').toString(),
      sha256Checksum: (json['sha256Checksum'] ?? '').toString(),
      gedStatus: (json['gedStatus'] ?? '').toString(),
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
