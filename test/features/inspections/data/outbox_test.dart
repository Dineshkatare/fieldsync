import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:fieldsync/features/inspections/data/drift_inspection_repository.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every repository write must queue its change in the same transaction.
void main() {
  late AppDatabase database;
  late DriftInspectionRepository repository;
  late DateTime now;

  final created = DateTime.utc(2026, 12, 25, 9, 30, 15, 123);

  setUp(() {
    database = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    now = created;
    var lastKey = 0;
    repository = DriftInspectionRepository(
      database,
      newId: () => 'key-${++lastKey}',
      now: () => now,
    );
  });

  tearDown(() => database.close());

  Inspection inspection({String title = 'Roof check'}) => Inspection(
    id: 'insp-1',
    title: title,
    site: '12 Harbour Rd',
    createdAt: created,
    updatedAt: created,
  );

  ChecklistItem item(
    String id, {
    CheckResult result = CheckResult.unanswered,
  }) => ChecklistItem(
    id: id,
    inspectionId: 'insp-1',
    label: 'Check $id',
    result: result,
  );

  Future<List<OutboxRow>> pending() => database.outboxDao.pending();

  /// The queue as short text, e.g. "upsert inspection insp-1".
  Future<List<String>> summary() async => [
    for (final row in await pending())
      '${row.operation.name} ${row.entity.name} ${row.entityId}',
  ];

  /// Pretends everything queued so far was sent and confirmed.
  Future<void> syncAll() async {
    for (final row in await pending()) {
      await database.outboxDao.confirm(row);
    }
  }

  Object? payloadOf(OutboxRow row) => jsonDecode(row.payload!);

  /// Makes every insert into the outbox fail.
  Future<void> breakOutbox() => database.customStatement(
    'CREATE TRIGGER broken BEFORE INSERT ON outbox '
    "BEGIN SELECT RAISE(ABORT, 'outbox is broken'); END",
  );

  group('writes queue one entry per record', () {
    test('creating queues the inspection before its items', () async {
      await repository.createInspection(inspection(), [item('b'), item('a')]);

      expect(await summary(), [
        'upsert inspection insp-1',
        'upsert checklistItem b',
        'upsert checklistItem a',
      ]);
      final [first, second, _] = await pending();
      expect(payloadOf(first), {
        'id': 'insp-1',
        'title': 'Roof check',
        'site': '12 Harbour Rd',
        'createdAt': '2026-12-25T09:30:15.123Z',
        'updatedAt': '2026-12-25T09:30:15.123Z',
        'status': 'draft',
        'serverVersion': 0,
      });
      expect(payloadOf(second), {
        'id': 'b',
        'inspectionId': 'insp-1',
        'position': 0,
        'label': 'Check b',
        'result': 'unanswered',
        'note': null,
      });
      expect(first.attempts, 0);
      expect(first.createdAt, created);
    });

    test('adding and answering an item', () async {
      await repository.createInspection(inspection(), [item('a')]);
      await syncAll();

      await repository.addChecklistItem(item('b'));
      await repository.saveAnswer(item('a', result: CheckResult.pass));

      expect(await summary(), [
        'upsert checklistItem b',
        'upsert checklistItem a',
      ]);
      final [added, answered] = await pending();
      expect(payloadOf(added), containsPair('position', 1));
      expect(payloadOf(answered), containsPair('result', 'pass'));
    });

    test('replacing a checklist queues only what changed', () async {
      await repository.createInspection(inspection(), [
        item('a'),
        item('b'),
        item('c'),
      ]);
      await syncAll();

      // 'a' is the same, 'c' moved up, 'b' is gone, 'd' is new.
      await repository.saveChecklist('insp-1', [
        item('a'),
        item('c'),
        item('d'),
      ]);

      expect(await summary(), [
        'delete checklistItem b',
        'upsert checklistItem c',
        'upsert checklistItem d',
      ]);
      expect((await pending()).first.payload, isNull);
    });

    test('a photo is queued when new and when uploaded', () async {
      await repository.createInspection(inspection(), []);
      await syncAll();
      const photo = InspectionPhoto(
        id: 'p',
        inspectionId: 'insp-1',
        localPath: '/photos/p.jpg',
      );

      await repository.savePhoto(photo);
      final [queued] = await pending();
      // Nothing about this device, such as the file path.
      expect(payloadOf(queued), {
        'id': 'p',
        'inspectionId': 'insp-1',
        'remoteKey': null,
      });
      await syncAll();

      final uploading = photo.startUpload();
      await repository.savePhoto(uploading);
      expect(await pending(), isEmpty);

      await repository.savePhoto(uploading.markUploaded('insp-1/p.jpg'));
      expect(
        payloadOf((await pending()).single),
        containsPair('remoteKey', 'insp-1/p.jpg'),
      );
    });
  });

  group('several edits before a sync', () {
    test('become one entry with the newest data', () async {
      await repository.saveInspection(inspection());
      final [first] = await pending();
      now = created.add(const Duration(hours: 1));

      await repository.saveInspection(inspection(title: 'Roof'));
      await repository.saveInspection(inspection(title: 'Roof and gutters'));

      final [latest] = await pending();
      expect(payloadOf(latest), containsPair('title', 'Roof and gutters'));
      expect(latest.idempotencyKey, isNot(first.idempotencyKey));
      expect(latest.createdAt, first.createdAt);
    });

    test('keep the inspection ahead of its items', () async {
      await repository.createInspection(inspection(), [item('a')]);

      await repository.saveInspection(inspection(title: 'Renamed'));

      expect(await summary(), [
        'upsert inspection insp-1',
        'upsert checklistItem a',
      ]);
    });

    test('ending in a delete leave only the delete', () async {
      await repository.createInspection(inspection(), [item('a')]);

      await repository.saveChecklist('insp-1', []);

      expect(await summary(), [
        'upsert inspection insp-1',
        'delete checklistItem a',
      ]);
    });

    test('reset the failed attempts', () async {
      await repository.saveInspection(inspection());
      await database.customStatement('UPDATE outbox SET attempts = 3');

      await repository.saveInspection(inspection(title: 'Renamed'));

      expect((await pending()).single.attempts, 0);
    });
  });

  test(
    'an edit made while the old version is being sent stays queued',
    () async {
      await repository.saveInspection(inspection());
      final [sending] = await pending();

      await repository.saveInspection(inspection(title: 'Newer'));
      await database.outboxDao.confirm(sending);

      final [left] = await pending();
      expect(payloadOf(left), containsPair('title', 'Newer'));

      await database.outboxDao.confirm(left);
      expect(await pending(), isEmpty);
    },
  );

  group('nothing is saved if queueing fails', () {
    final broken = throwsA(isA<SqliteException>());

    test('createInspection', () async {
      await breakOutbox();

      await expectLater(
        repository.createInspection(inspection(), [item('a')]),
        broken,
      );

      expect(await repository.findInspection('insp-1'), isNull);
      expect(await repository.checklistFor('insp-1'), isEmpty);
    });

    test('every change to an existing inspection', () async {
      await repository.createInspection(inspection(), [item('a')]);
      await syncAll();
      await breakOutbox();
      const photo = InspectionPhoto(
        id: 'p',
        inspectionId: 'insp-1',
        localPath: '/photos/p.jpg',
      );

      await expectLater(
        repository.saveInspection(inspection(title: 'Renamed')),
        broken,
      );
      await expectLater(
        repository.saveAnswer(item('a', result: CheckResult.pass)),
        broken,
      );
      await expectLater(repository.addChecklistItem(item('b')), broken);
      await expectLater(repository.saveChecklist('insp-1', []), broken);
      await expectLater(repository.savePhoto(photo), broken);

      expect(await repository.findInspection('insp-1'), inspection());
      expect(await repository.checklistFor('insp-1'), [item('a')]);
      expect(await repository.photosFor('insp-1'), isEmpty);
      expect(await pending(), isEmpty);
    });
  });

  test('nothing is queued if the change itself fails', () async {
    await expectLater(
      repository.createInspection(inspection(), [item('a'), item('a')]),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(repository.saveAnswer(item('a')), throwsStateError);

    expect(await pending(), isEmpty);
  });
}
