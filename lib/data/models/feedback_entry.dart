import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';

/// Immutable domain model representing a collected user feedback submission.
class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    this.id,
    required this.entryUuid,
    required this.deviceOwnerName,
    required this.deviceOwnerEmail,
    required this.userName,
    required this.userEmail,
    required this.userContact,
    required this.bugTitle,
    required this.bugDescription,
    required this.userDevice,
    this.mediaPaths = const [],
    required this.integrityHash,
    this.syncStatus = 'PENDING',
    required this.createdAt,
  });

  final int? id;
  final String entryUuid;
  final String deviceOwnerName;
  final String deviceOwnerEmail;
  final String userName;
  final String userEmail;
  final String userContact;
  final String bugTitle;
  final String bugDescription;
  final String userDevice;
  final List<String> mediaPaths;
  final String integrityHash;
  final String syncStatus;
  final DateTime createdAt;

  /// Strict 5-column CSV header schema matching [toCsvRow].
  static const List<String> csvHeaders = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  /// Computes a deterministic SHA-256 integrity hash over all entry fields
  /// for tamper detection.
  static String computeIntegrityHash({
    required String entryUuid,
    required String deviceOwnerName,
    required String deviceOwnerEmail,
    required String userName,
    required String userEmail,
    required String userContact,
    required String bugTitle,
    required String bugDescription,
    required String userDevice,
    required List<String> mediaPaths,
    required String syncStatus,
    required DateTime createdAt,
  }) {
    final canonicalPayload = jsonEncode({
      'entryUuid': entryUuid,
      'deviceOwnerName': deviceOwnerName,
      'deviceOwnerEmail': deviceOwnerEmail,
      'userName': userName,
      'userEmail': userEmail,
      'userContact': userContact,
      'bugTitle': bugTitle,
      'bugDescription': bugDescription,
      'userDevice': userDevice,
      'mediaPaths': mediaPaths,
      'syncStatus': syncStatus,
      'createdAt': createdAt.toUtc().toIso8601String(),
    });
    return sha256.convert(utf8.encode(canonicalPayload)).toString();
  }

  /// Generates a deterministic unique identifier using high-resolution clock
  /// and SHA-256 digesting.
  static String generateUuid(String seed) {
    final raw = '${DateTime.now().microsecondsSinceEpoch}:$seed';
    final hex = sha256.convert(utf8.encode(raw)).toString();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  /// Serializes this entry into a SQLite column map.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'entry_uuid': entryUuid,
      'device_owner_name': deviceOwnerName,
      'device_owner_email': deviceOwnerEmail,
      'user_name': userName,
      'user_email': userEmail,
      'user_contact': userContact,
      'bug_title': bugTitle,
      'bug_description': bugDescription,
      'user_device': userDevice,
      'media_paths': jsonEncode(mediaPaths),
      'integrity_hash': integrityHash,
      'sync_status': syncStatus,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  /// Reconstructs a [FeedbackEntry] from a SQLite row map.
  factory FeedbackEntry.fromMap(Map<String, dynamic> map) {
    final rawMedia = map['media_paths'] as String? ?? '[]';
    final decodedMedia = jsonDecode(rawMedia) as List<dynamic>;
    return FeedbackEntry(
      id: map['id'] as int?,
      entryUuid: map['entry_uuid'] as String,
      deviceOwnerName: map['device_owner_name'] as String,
      deviceOwnerEmail: map['device_owner_email'] as String,
      userName: map['user_name'] as String,
      userEmail: map['user_email'] as String,
      userContact: map['user_contact'] as String,
      bugTitle: map['bug_title'] as String,
      bugDescription: map['bug_description'] as String,
      userDevice: map['user_device'] as String,
      mediaPaths: decodedMedia.map((item) => item.toString()).toList(),
      integrityHash: map['integrity_hash'] as String,
      syncStatus: map['sync_status'] as String? ?? 'PENDING',
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
    );
  }

  /// Maps this entry strictly to the 5 CSV columns defined in [csvHeaders].
  List<dynamic> toCsvRow() {
    final mediaLinks = mediaPaths.isEmpty ? 'None' : mediaPaths.join('; ');
    return [
      '$deviceOwnerName ($deviceOwnerEmail)',
      '$userName | $userEmail | $userContact',
      bugTitle,
      userDevice,
      '$bugDescription | Media: $mediaLinks',
    ];
  }

  FeedbackEntry copyWith({
    int? id,
    String? entryUuid,
    String? deviceOwnerName,
    String? deviceOwnerEmail,
    String? userName,
    String? userEmail,
    String? userContact,
    String? bugTitle,
    String? bugDescription,
    String? userDevice,
    List<String>? mediaPaths,
    String? integrityHash,
    String? syncStatus,
    DateTime? createdAt,
  }) {
    return FeedbackEntry(
      id: id ?? this.id,
      entryUuid: entryUuid ?? this.entryUuid,
      deviceOwnerName: deviceOwnerName ?? this.deviceOwnerName,
      deviceOwnerEmail: deviceOwnerEmail ?? this.deviceOwnerEmail,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userContact: userContact ?? this.userContact,
      bugTitle: bugTitle ?? this.bugTitle,
      bugDescription: bugDescription ?? this.bugDescription,
      userDevice: userDevice ?? this.userDevice,
      mediaPaths: mediaPaths ?? this.mediaPaths,
      integrityHash: integrityHash ?? this.integrityHash,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        entryUuid,
        deviceOwnerName,
        deviceOwnerEmail,
        userName,
        userEmail,
        userContact,
        bugTitle,
        bugDescription,
        userDevice,
        mediaPaths,
        integrityHash,
        syncStatus,
        createdAt,
      ];
}
