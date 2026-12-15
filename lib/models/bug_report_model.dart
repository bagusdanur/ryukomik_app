class BugReportModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String status;
  final String severity;
  final String deviceInfo;
  final String appVersion;
  final String screenshotUrl;
  final String adminNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BugReportModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.status,
    required this.severity,
    required this.deviceInfo,
    required this.appVersion,
    required this.screenshotUrl,
    required this.adminNote,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BugReportModel.fromMap(Map<dynamic, dynamic> map) {
    return BugReportModel(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      status: map['status']?.toString() ?? 'open',
      severity: map['severity']?.toString() ?? 'low',
      deviceInfo: map['device_info']?.toString() ?? '',
      appVersion: map['app_version']?.toString() ?? '',
      screenshotUrl: map['screenshot_url']?.toString() ?? '',
      adminNote: map['admin_note']?.toString() ?? '',
      createdAt: _dateFromValue(map['created_at']) ?? DateTime.now(),
      updatedAt: _dateFromValue(map['updated_at']) ?? DateTime.now(),
    );
  }

  BugReportModel copyWith({
    String? status,
    String? adminNote,
    DateTime? updatedAt,
  }) {
    return BugReportModel(
      id: id,
      userId: userId,
      title: title,
      description: description,
      status: status ?? this.status,
      severity: severity,
      deviceInfo: deviceInfo,
      appVersion: appVersion,
      screenshotUrl: screenshotUrl,
      adminNote: adminNote ?? this.adminNote,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class BugReportStatsModel {
  final int open;
  final int inProgress;
  final int resolved;
  final int closed;

  const BugReportStatsModel({
    required this.open,
    required this.inProgress,
    required this.resolved,
    required this.closed,
  });

  int get total => open + inProgress + resolved + closed;

  factory BugReportStatsModel.empty() {
    return const BugReportStatsModel(
      open: 0,
      inProgress: 0,
      resolved: 0,
      closed: 0,
    );
  }

  factory BugReportStatsModel.fromReports(List<BugReportModel> reports) {
    var open = 0;
    var inProgress = 0;
    var resolved = 0;
    var closed = 0;

    for (final report in reports) {
      switch (report.status) {
        case 'in_progress':
          inProgress++;
        case 'resolved':
          resolved++;
        case 'closed':
          closed++;
        default:
          open++;
      }
    }

    return BugReportStatsModel(
      open: open,
      inProgress: inProgress,
      resolved: resolved,
      closed: closed,
    );
  }
}

DateTime? _dateFromValue(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
