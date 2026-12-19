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

class CreditTypeParam {
  const CreditTypeParam({
    required this.id,
    required this.code,
    required this.description,
    required this.referenceInterestRate,
    required this.minimumAmortizationTime,
    required this.maximumAmortizationTime,
    required this.maximumEffortRate,
  });

  final int id;
  final String code;
  final String description;
  final double referenceInterestRate;
  final int minimumAmortizationTime;
  final int maximumAmortizationTime;
  final double maximumEffortRate;

  factory CreditTypeParam.fromJson(Map<String, dynamic> json) {
    return CreditTypeParam(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      referenceInterestRate: _toDouble(json['referenceInterestRate']),
      minimumAmortizationTime: (json['minimumAmortizationTime'] as num?)?.toInt() ?? 6,
      maximumAmortizationTime: (json['maximumAmortizationTime'] as num?)?.toInt() ?? 60,
      maximumEffortRate: _toDouble(json['maximumEffortRate']),
    );
  }
}

class CreditProductParam {
  const CreditProductParam({
    required this.id,
    required this.code,
    required this.description,
    required this.creditTypeId,
    required this.creditTypeCode,
    required this.creditTypeDescription,
    required this.bankName,
    required this.interestRate,
    required this.minimumPrincipal,
    required this.maximumPrincipal,
    required this.minimumPaymentPeriod,
    required this.maximumPaymentPeriod,
    required this.insurancePercent,
    required this.stampDutyPercent,
    required this.processingFeePercent,
    required this.physicalGuaranteeThreshold,
    required this.maximumEffortRate,
  });

  final int id;
  final String code;
  final String description;
  final int creditTypeId;
  final String creditTypeCode;
  final String creditTypeDescription;
  final String bankName;
  final double interestRate;
  final double minimumPrincipal;
  final double maximumPrincipal;
  final int minimumPaymentPeriod;
  final int maximumPaymentPeriod;
  final double insurancePercent;
  final double stampDutyPercent;
  final double processingFeePercent;
  final double physicalGuaranteeThreshold;
  final double maximumEffortRate;

  factory CreditProductParam.fromJson(Map<String, dynamic> json) {
    return CreditProductParam(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      creditTypeId: (json['creditTypeId'] as num?)?.toInt() ?? 0,
      creditTypeCode: (json['creditTypeCode'] ?? '').toString(),
      creditTypeDescription: (json['creditTypeDescription'] ?? '').toString(),
      bankName: (json['bankName'] ?? 'Banco Smart').toString(),
      interestRate: _toDouble(json['interestRate']),
      minimumPrincipal: _toDouble(json['minimumPrincipal']),
      maximumPrincipal: _toDouble(json['maximumPrincipal']),
      minimumPaymentPeriod: (json['minimumPaymentPeriod'] as num?)?.toInt() ?? 6,
      maximumPaymentPeriod: (json['maximumPaymentPeriod'] as num?)?.toInt() ?? 60,
      insurancePercent: _toDouble(json['insurancePercent']),
      stampDutyPercent: _toDouble(json['stampDutyPercent']),
      processingFeePercent: _toDouble(json['processingFeePercent']),
      physicalGuaranteeThreshold: _toDouble(json['physicalGuaranteeThreshold']),
      maximumEffortRate: _toDouble(json['maximumEffortRate']),
    );
  }
}

class SimulationCatalog {
  const SimulationCatalog({
    required this.institutionName,
    required this.creditTypes,
    required this.products,
  });

  final String institutionName;
  final List<CreditTypeParam> creditTypes;
  final List<CreditProductParam> products;

  factory SimulationCatalog.fromJson(Map<String, dynamic> json) {
    final typesJson = (json['creditTypes'] as List<dynamic>? ?? const []);
    final productsJson = (json['products'] as List<dynamic>? ?? const []);
    return SimulationCatalog(
      institutionName: (json['institutionName'] ?? 'Banco Smart').toString(),
      creditTypes: typesJson
          .map((e) => CreditTypeParam.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      products: productsJson
          .map((e) => CreditProductParam.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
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
    required this.processingFeeMzn,
    required this.monthlyInstallmentMzn,
    required this.totalCreditCostMzn,
    required this.effortRatePercent,
    required this.maximumEffortRatePercent,
    required this.eligibleWithinMargin,
    required this.withinProductLimits,
    required this.requiresPhysicalGuarantee,
    required this.bankName,
    required this.productCode,
    required this.productDescription,
    required this.creditTypeDescription,
    this.validationMessage,
  });

  final double requestedAmountMzn;
  final int termMonths;
  final double annualRatePercent;
  final double insuranceFeeMzn;
  final double stampDutyMzn;
  final double processingFeeMzn;
  final double monthlyInstallmentMzn;
  final double totalCreditCostMzn;
  final double effortRatePercent;
  final double maximumEffortRatePercent;
  final bool eligibleWithinMargin;
  final bool withinProductLimits;
  final bool requiresPhysicalGuarantee;
  final String bankName;
  final String productCode;
  final String productDescription;
  final String creditTypeDescription;
  final String? validationMessage;

  factory SimulationResult.fromJson(Map<String, dynamic> json) {
    return SimulationResult(
      requestedAmountMzn: _toDouble(json['requestedAmountMzn']),
      termMonths: (json['termMonths'] as num?)?.toInt() ?? 12,
      annualRatePercent: _toDouble(json['annualRatePercent']),
      insuranceFeeMzn: _toDouble(json['insuranceFeeMzn']),
      stampDutyMzn: _toDouble(json['stampDutyMzn']),
      processingFeeMzn: _toDouble(json['processingFeeMzn']),
      monthlyInstallmentMzn: _toDouble(json['monthlyInstallmentMzn']),
      totalCreditCostMzn: _toDouble(json['totalCreditCostMzn']),
      effortRatePercent: _toDouble(json['effortRatePercent']),
      maximumEffortRatePercent: _toDouble(json['maximumEffortRatePercent']),
      eligibleWithinMargin: json['eligibleWithinMargin'] == true,
      withinProductLimits: json['withinProductLimits'] != false,
      requiresPhysicalGuarantee: json['requiresPhysicalGuarantee'] == true,
      bankName: (json['bankName'] ?? 'Banco Smart').toString(),
      productCode: (json['productCode'] ?? 'SMART_CONSUMO_FAE').toString(),
      productDescription: (json['productDescription'] ?? 'Crédito Consignado FAE').toString(),
      creditTypeDescription: (json['creditTypeDescription'] ?? 'Crédito Consumo').toString(),
      validationMessage: json['validationMessage']?.toString(),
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
