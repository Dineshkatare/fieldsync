import 'dart:convert';

import 'package:drift_dev/api/migrations_native.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  // Covers every pair of versions, also the ones added later.
  const versions = GeneratedHelper.versions;
  for (final (index, from) in versions.indexed) {
    for (final to in versions.skip(index + 1)) {
      test('v$from to v$to gives the exported schema', () async {
        final schema = await verifier.schemaAt(from);
        final database = AppDatabase(schema.newConnection());
        addTearDown(database.close);

        await verifier.migrateAndValidate(database, to);
      });
    }
  }

  test('v1 to v2 keeps all records and queues them for sync', () async {
    const time = '2026-12-25T09:30:15.123Z';
    const inspection = v1.InspectionsData(
      id: 'insp-1',
      title: 'Roof check',
      site: '12 Harbour Rd',
      createdAt: time,
      updatedAt: time,
      status: 'draft',
      serverVersion: 0,
    );
    const item = v1.ChecklistItemsData(
      id: 'item-1',
      inspectionId: 'insp-1',
      position: 0,
      label: 'Gutters are clear',
      result: 'fail',
      note: 'Blocked',
    );
    const photo = v1.PhotosData(
      id: 'photo-1',
      inspectionId: 'insp-1',
      localPath: '/photos/1.jpg',
      uploadState: 'pending',
    );

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, old) => batch
        ..insert(old.inspections, inspection)
        ..insert(old.checklistItems, item)
        ..insert(old.photos, photo),
      validateItems: (database) async {
        expect(
          (await database.select(database.inspections).getSingle()).toJson(),
          inspection.toJson(),
        );
        expect(
          (await database.select(database.checklistItems).getSingle()).toJson(),
          item.toJson(),
        );
        expect(
          (await database.select(database.photos).getSingle()).toJson(),
          photo.toJson(),
        );

        // Same payloads as outbox_test.dart expects from the repository.
        final queued = await database.select(database.outbox).get();
        expect(
          [for (final row in queued) (row.entity, row.entityId, row.operation)],
          [
            ('inspection', 'insp-1', 'upsert'),
            ('checklistItem', 'item-1', 'upsert'),
            ('photo', 'photo-1', 'upsert'),
          ],
        );
        expect(
          [for (final row in queued) jsonDecode(row.payload!)],
          [
            {
              'id': 'insp-1',
              'title': 'Roof check',
              'site': '12 Harbour Rd',
              'createdAt': time,
              'updatedAt': time,
              'status': 'draft',
              'serverVersion': 0,
            },
            {
              'id': 'item-1',
              'inspectionId': 'insp-1',
              'position': 0,
              'label': 'Gutters are clear',
              'result': 'fail',
              'note': 'Blocked',
            },
            {'id': 'photo-1', 'inspectionId': 'insp-1', 'remoteKey': null},
          ],
        );
        expect({for (final row in queued) row.idempotencyKey}, hasLength(3));
      },
    );
  });
}
