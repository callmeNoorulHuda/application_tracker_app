class ApplicationStep {
  final int stepId;
  final String appId;
  final String stepText;
  final bool isDone;

  ApplicationStep({
    required this.stepId,
    required this.appId,
    required this.stepText,
    required this.isDone,
  });

  factory ApplicationStep.fromJson(Map<String, dynamic> json) {
    return ApplicationStep(
      stepId: json['StepId'] is int
          ? json['StepId']
          : int.tryParse(json['StepId']?.toString() ?? '0') ?? 0,
      appId: json['AppId']?.toString() ?? '',
      stepText: json['StepText']?.toString() ?? '',
      isDone:
          json['IsDone'] == true ||
          json['IsDone'] == 1 ||
          json['IsDone'].toString().toLowerCase() == 'true',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'StepId': stepId,
      'AppId': appId,
      'StepText': stepText,
      'IsDone': isDone ? 1 : 0,
    };
  }

  ApplicationStep copyWith({String? stepText, bool? isDone}) {
    return ApplicationStep(
      stepId: stepId,
      appId: appId,
      stepText: stepText ?? this.stepText,
      isDone: isDone ?? this.isDone,
    );
  }
}
