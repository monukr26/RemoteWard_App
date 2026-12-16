import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_app/data/models/feedback_entry.dart';

void main() {
  group('FeedbackEntry', () {
    final createdAt = DateTime.utc(2026, 12, 13, 12, 0, 0);
    const uuid = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
    final hash = FeedbackEntry.computeIntegrityHash(
      entryUuid: uuid,
      deviceOwnerName: 'Monu',
      deviceOwnerEmail: 'monu@example.com',
      userName: 'Alex Rivera',
      userEmail: 'alex@example.com',
      userContact: '+1-555-0100',
      bugTitle: 'CSV, "Quotes" & Multiline',
      bugDescription: 'Line 1, with comma\nLine 2 "quoted"',
      userDevice: 'Google Pixel 9 (Android 15, SDK 35)',
      mediaPaths: const ['content://media/1', 'content://media/2'],
      syncStatus: 'PENDING',
      createdAt: createdAt,
    );

    final entry = FeedbackEntry(
      id: 7,
      entryUuid: uuid,
      deviceOwnerName: 'Monu',
      deviceOwnerEmail: 'monu@example.com',
      userName: 'Alex Rivera',
      userEmail: 'alex@example.com',
      userContact: '+1-555-0100',
      bugTitle: 'CSV, "Quotes" & Multiline',
      bugDescription: 'Line 1, with comma\nLine 2 "quoted"',
      userDevice: 'Google Pixel 9 (Android 15, SDK 35)',
      mediaPaths: const ['content://media/1', 'content://media/2'],
      integrityHash: hash,
      createdAt: createdAt,
    );

    test('round-trips through toMap and fromMap', () {
      final restored = FeedbackEntry.fromMap(entry.toMap());
      expect(restored, equals(entry));
      expect(restored.syncStatus, equals('PENDING'));
    });

    test('maps strictly to the 5 required CSV columns and encodes safely', () {
      expect(
        FeedbackEntry.csvHeaders,
        equals([
          'Device Owner',
          'User Details',
          'Bug/Issue',
          'User Device',
          'Description and Media Links',
        ]),
      );

      final row = entry.toCsvRow();
      expect(row, hasLength(5));
      expect(row[0], 'Monu (monu@example.com)');
      expect(row[1], 'Alex Rivera | alex@example.com | +1-555-0100');
      expect(row[2], 'CSV, "Quotes" & Multiline');
      expect(row[3], 'Google Pixel 9 (Android 15, SDK 35)');
      expect(
        row[4],
        'Line 1, with comma\nLine 2 "quoted" | Media: content://media/1; content://media/2',
      );

      final encoded = const CsvEncoder().convert([FeedbackEntry.csvHeaders, row]);
      final decoded = const CsvDecoder().convert(encoded);
      expect(decoded, hasLength(2));
      expect(decoded[1], equals(row));
    });

    test('uses None when mediaPaths is empty', () {
      final noMedia = entry.copyWith(mediaPaths: const []);
      expect(
        noMedia.toCsvRow()[4],
        'Line 1, with comma\nLine 2 "quoted" | Media: None',
      );
    });
  });
}
