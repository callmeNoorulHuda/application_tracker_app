import 'dart:math';

class Application {
  final String appId;
  final String appType;
  final String organization;
  final String? roleProgram;
  final DateTime? deadline;
  final DateTime? dateApplied;
  final String status;
  final String? resumeUsed;
  final String? otherDocs;
  final String? optionsChosen;
  final String? applicationLink;
  final String? contact;
  final DateTime? followUpDate;
  final String? notes;
  final DateTime createdAt;

  Application({
    required this.appId,
    required this.appType,
    required this.organization,
    this.roleProgram,
    this.deadline,
    this.dateApplied,
    required this.status,
    this.resumeUsed,
    this.otherDocs,
    this.optionsChosen,
    this.applicationLink,
    this.contact,
    this.followUpDate,
    this.notes,
    required this.createdAt,
  });

  static String generateId() {
    final random = Random();
    const chars = 'abcdef0123456789';
    final hex = List.generate(
      12,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
    return 'a$hex';
  }

  factory Application.fromJson(Map<String, dynamic> json) {
    return Application(
      appId: json['AppId']?.toString() ?? '',
      appType: json['AppType']?.toString() ?? 'Job',
      organization: json['Organization']?.toString() ?? '',
      roleProgram: json['RoleProgram']?.toString(),
      deadline: json['Deadline'] != null
          ? DateTime.tryParse(json['Deadline'].toString())
          : null,
      dateApplied: json['DateApplied'] != null
          ? DateTime.tryParse(json['DateApplied'].toString())
          : null,
      status: json['Status']?.toString() ?? 'Planned',
      resumeUsed: json['ResumeUsed']?.toString(),
      otherDocs: json['OtherDocs']?.toString(),
      optionsChosen: json['OptionsChosen']?.toString(),
      applicationLink: json['ApplicationLink']?.toString(),
      contact: json['Contact']?.toString(),
      followUpDate: json['FollowUpDate'] != null
          ? DateTime.tryParse(json['FollowUpDate'].toString())
          : null,
      notes: json['Notes']?.toString(),
      createdAt: json['CreatedAt'] != null
          ? DateTime.parse(json['CreatedAt'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'AppId': appId,
      'AppType': appType,
      'Organization': organization,
      'RoleProgram': roleProgram,
      'Deadline': deadline?.toIso8601String().split('T').first,
      'DateApplied': dateApplied?.toIso8601String().split('T').first,
      'Status': status,
      'ResumeUsed': resumeUsed,
      'OtherDocs': otherDocs,
      'OptionsChosen': optionsChosen,
      'ApplicationLink': applicationLink,
      'Contact': contact,
      'FollowUpDate': followUpDate?.toIso8601String().split('T').first,
      'Notes': notes,
      'CreatedAt': createdAt.toIso8601String(),
    };
  }

  Application copyWith({
    String? appType,
    String? organization,
    String? roleProgram,
    DateTime? deadline,
    bool clearDeadline = false,
    DateTime? dateApplied,
    bool clearDateApplied = false,
    String? status,
    String? resumeUsed,
    String? otherDocs,
    String? optionsChosen,
    String? applicationLink,
    String? contact,
    DateTime? followUpDate,
    bool clearFollowUpDate = false,
    String? notes,
  }) {
    return Application(
      appId: appId,
      appType: appType ?? this.appType,
      organization: organization ?? this.organization,
      roleProgram: roleProgram ?? this.roleProgram,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      dateApplied: clearDateApplied ? null : (dateApplied ?? this.dateApplied),
      status: status ?? this.status,
      resumeUsed: resumeUsed ?? this.resumeUsed,
      otherDocs: otherDocs ?? this.otherDocs,
      optionsChosen: optionsChosen ?? this.optionsChosen,
      applicationLink: applicationLink ?? this.applicationLink,
      contact: contact ?? this.contact,
      followUpDate: clearFollowUpDate
          ? null
          : (followUpDate ?? this.followUpDate),
      notes: notes ?? this.notes,
      createdAt: createdAt,
    );
  }

  bool get isApplied {
    if (dateApplied != null) return true;
    const appliedStatuses = [
      'Applied',
      'Under Review',
      'Interview / Test',
      'Offer',
      'Accepted',
      'Rejected',
      'Waitlisted',
    ];
    return appliedStatuses.contains(status);
  }
}

class AppConstants {
  static const List<String> types = [
    'Job',
    'Internship',
    'MS Program',
    'Scholarship',
    'Fellowship',
    'Other',
  ];

  static const List<String> statuses = [
    'Planned',
    'Applied',
    'Under Review',
    'Interview / Test',
    'Offer',
    'Accepted',
    'Rejected',
    'Waitlisted',
    'Withdrawn',
  ];

  static const List<String> defaultStepsList = [
    'Update resume / CV',
    'Cover letter or SOP',
    'Transcripts and documents',
    'Recommendation letters',
    'Fill application form',
    'Final submit',
  ];
}
