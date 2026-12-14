class DeadlineView {
  final String appId;
  final String appType;
  final String organization;
  final String? roleProgram;
  final DateTime? deadline;
  final int? daysLeft;
  final String status;
  final DateTime? dateApplied;
  final String appliedState; // 'Applied' or 'Not applied'
  final int stepsLeft;

  DeadlineView({
    required this.appId,
    required this.appType,
    required this.organization,
    this.roleProgram,
    this.deadline,
    this.daysLeft,
    required this.status,
    this.dateApplied,
    required this.appliedState,
    required this.stepsLeft,
  });

  factory DeadlineView.fromJson(Map<String, dynamic> json) {
    return DeadlineView(
      appId: json['AppId']?.toString() ?? '',
      appType: json['AppType']?.toString() ?? 'Job',
      organization: json['Organization']?.toString() ?? '',
      roleProgram: json['RoleProgram']?.toString(),
      deadline: json['Deadline'] != null
          ? DateTime.tryParse(json['Deadline'].toString())
          : null,
      daysLeft: json['DaysLeft'] != null
          ? int.tryParse(json['DaysLeft'].toString())
          : null,
      status: json['Status']?.toString() ?? 'Planned',
      dateApplied: json['DateApplied'] != null
          ? DateTime.tryParse(json['DateApplied'].toString())
          : null,
      appliedState: json['AppliedState']?.toString() ?? 'Not applied',
      stepsLeft: json['StepsLeft'] != null
          ? int.tryParse(json['StepsLeft'].toString()) ?? 0
          : 0,
    );
  }

  bool get isApplied => appliedState.toLowerCase() == 'applied';
}
