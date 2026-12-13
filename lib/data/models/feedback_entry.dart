import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// Supported feedback classification categories.
enum FeedbackCategory {
  bug('Bug Report'),
  crash('App Crash'),
  uiUx('UI / UX Issue'),
  performance('Performance'),
  featureRequest('Feature Request');

  const FeedbackCategory(this.label);
  final String label;

  static FeedbackCategory fromName(String value) {
    return FeedbackCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => FeedbackCategory.bug,
    );
  }
}

/// Severity levels for triaging collected feedback.
enum FeedbackSeverity {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const FeedbackSeverity(this.label);
  final String label;

  static FeedbackSeverity fromName(String value) {
    return FeedbackSeverity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => FeedbackSeverity.medium,
    );
  }
}

/// Immutable domain model representing a single user feedback submission.
class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    this.id,
    required this.userId,
    required this.reporterName,
    required this.reporterEmail,
    required this.category,
    required this.severity,
    required this.title,
    required this.description,
    this.stepsToReproduce,
    this.mediaPaths = const [],
    required this.deviceModel,
    required this.osVersion,
    required this.appVersion,
    required this.checksum,
    required this.createdAt,
  });

  final int? id;
  final String userId;
  final String reporterName;
  final String reporterEmail;
  final FeedbackCategory category;
  final FeedbackSeverity severity;
  final String title;
  final String description;
  final String? stepsToReproduce;
  final List<String> mediaPaths;
  final String deviceModel;
  final String osVersion;
  final String appVersion;
  final String checksum;
  final DateTime createdAt;

  /// CSV header columns matching [toCsvRow].
  static const List<String> csvHeaders = [
    'ID',
    'User ID',
    'Reporter Name',
    'Reporter Email',
    'Category',
    'Severity',
    'Title',
    'Description',
    'Steps To Reproduce',
    'Media Count',
    'Media Paths',
    'Device Model',
    'OS Version',
    'App Version',
    'SHA-256 Checksum',
    'Created At (UTC)',
  ];

  /// Computes a deterministic SHA-256 integrity digest over the payload.
  static String generateChecksum({
    required String userId,
    required String reporterEmail,
    required String title,
    required String description,
    required DateTime createdAt,
  }) {
    final payload = [
      userId,
      reporterEmail,
      title,
      description,
      createdAt.toUtc().toIso8601String(),
    ].join('|');
    return sha256.convert(utf8.encode(payload)).toString();
  }

  /// Serializes this entry into a SQLite-compatible column map.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'reporter_name': reporterName,
      'reporter_email': reporterEmail,
      'category': category.name,
      'severity': severity.name,
      'title': title,
      'description': description,
      'steps_to_reproduce': stepsToReproduce,
      'media_paths': jsonEncode(mediaPaths),
      'device_model': deviceModel,
      'os_version': osVersion,
      'app_version': appVersion,
      'checksum': checksum,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  /// Reconstructs a [FeedbackEntry] from a SQLite row map.
  factory FeedbackEntry.fromMap(Map<String, Object?> map) {
    final rawPaths = map['media_paths'] as String? ?? '[]';
    final decoded = jsonDecode(rawPaths) as List<dynamic>;
    return FeedbackEntry(
      id: map['id'] as int?,
      userId: map['user_id'] as String,
      reporterName: map['reporter_name'] as String,
      reporterEmail: map['reporter_email'] as String,
      category: FeedbackCategory.fromName(map['category'] as String),
      severity: FeedbackSeverity.fromName(map['severity'] as String),
      title: map['title'] as String,
      description: map['description'] as String,
      stepsToReproduce: map['steps_to_reproduce'] as String?,
      mediaPaths: decoded.map((e) => e.toString()).toList(),
      deviceModel: map['device_model'] as String,
      osVersion: map['os_version'] as String,
      appVersion: map['app_version'] as String,
      checksum: map['checksum'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
    );
  }

  /// Converts this entry into a single CSV row matching [csvHeaders].
  List<dynamic> toCsvRow() {
    final formattedDate =
        DateFormat('yyyy-MM-dd HH:mm:ss').format(createdAt.toUtc());
    return [
      id ?? '',
      userId,
      reporterName,
      reporterEmail,
      category.label,
      severity.label,
      title,
      description,
      stepsToReproduce ?? '',
      mediaPaths.length,
      mediaPaths.join('; '),
      deviceModel,
      osVersion,
      appVersion,
      checksum,
      formattedDate,
    ];
  }

  FeedbackEntry copyWith({
    int? id,
    String? userId,
    String? reporterName,
    String? reporterEmail,
    FeedbackCategory? category,
    FeedbackSeverity? severity,
    String? title,
    String? description,
    String? stepsToReproduce,
    List<String>? mediaPaths,
    String? deviceModel,
    String? osVersion,
    String? appVersion,
    String? checksum,
    DateTime? createdAt,
  }) {
    return FeedbackEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      reporterName: reporterName ?? this.reporterName,
      reporterEmail: reporterEmail ?? this.reporterEmail,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      title: title ?? this.title,
      description: description ?? this.description,
      stepsToReproduce: stepsToReproduce ?? this.stepsToReproduce,
      mediaPaths: mediaPaths ?? this.mediaPaths,
      deviceModel: deviceModel ?? this.deviceModel,
      osVersion: osVersion ?? this.osVersion,
      appVersion: appVersion ?? this.appVersion,
      checksum: checksum ?? this.checksum,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        reporterName,
        reporterEmail,
        category,
        severity,
        title,
        description,
        stepsToReproduce,
        mediaPaths,
        deviceModel,
        osVersion,
        appVersion,
        checksum,
        createdAt,
      ];
}
