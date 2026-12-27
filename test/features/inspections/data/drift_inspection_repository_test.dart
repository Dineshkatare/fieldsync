import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:fieldsync/features/inspections/data/drift_inspection_repository.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

DriftInspectionRepository repositoryFor(AppDatabase database) =>
    DriftInspectionRepository(
      database,
      newId: const Uuid().v7,
      now: () => DateTime.utc(2026, 12, 27),
    );

void main() {
  late AppDatabase database;
  late DriftInspectionRepository repository;

  setUp(() {
    database = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    repository = repositoryFor(database);
  });

  tearDown(() => database.close());

  // Milliseconds are included on purpose: they must survive the round trip.
  final created = DateTime.utc(2026, 12, 25, 9, 30, 15, 123);

  Inspection inspection({
    String id = 'insp-1',
    String title = 'Roof check',
    DateTime? updatedAt,
    InspectionStatus status = InspectionStatus.draft,
  }) => Inspection(
    id: id,
    title: title,
    site: '12 Harbour Rd',
    createdAt: created,
    updatedAt: updatedAt ?? created,
    status: status,
    serverVersion: 4,
  );

  ChecklistItem item(String id, {String inspectionId = 'insp-1'}) =>
      ChecklistItem(id: id, inspectionId: inspectionId, label: 'Check $id');

  InspectionPhoto photo(String id) => InspectionPhoto(
    id: id,
    inspectionId: 'insp-1',
    localPath: '/photos/$id.jpg',
  );

  group('createInspection', () {
    test('saves the inspection and its checklist in order', () async {
      final original = inspection();
      final items = [item('b'), item('a')];

      await repository.createInspection(original, items);

      expect(await repository.findInspection('insp-1'), original);
      expect(await repository.checklistFor('insp-1'), items);
    });

    test('saves nothing if one checklist item fails', () async {
      await expectLater(
        repository.createInspection(inspection(), [item('a'), item('a')]),
        throwsA(isA<Exception>()),
      );

      expect(await repository.findInspection('insp-1'), null);
    });

    test("refuses another inspection's items", () async {
      expect(
        () => repository.createInspection(inspection(), [
          item('a', inspectionId: 'insp-2'),
        ]),
        throwsArgumentError,
      );
    });
  });

  group('addChecklistItem', () {
    test('adds to the end and keeps earlier answers', () async {
      const answered = ChecklistItem(
        id: 'a',
        inspectionId: 'insp-1',
        label: 'Check a',
        result: CheckResult.pass,
      );
      await repository.createInspection(inspection(), [answered]);

      await repository.addChecklistItem(item('b'));

      expect(await repository.checklistFor('insp-1'), [answered, item('b')]);
    });

    test('keeps the order of items added at the same time', () async {
      await repository.createInspection(inspection(), []);

      await Future.wait([
        for (final id in ['c', 'a', 'b']) repository.addChecklistItem(item(id)),
      ]);

      expect(await repository.checklistFor('insp-1'), [
        item('c'),
        item('a'),
        item('b'),
      ]);
    });
  });

  test('data is still there after the app restarts', () async {
    final folder = Directory.systemTemp.createTempSync('fieldsync_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/fieldsync.sqlite');

    final before = AppDatabase(NativeDatabase(file));
    await repositoryFor(before).createInspection(inspection(), [item('a')]);
    await before.close();

    final after = AppDatabase(NativeDatabase(file));
    final reopened = repositoryFor(after);
    final found = await reopened.findInspection('insp-1');
    final checklist = await reopened.checklistFor('insp-1');
    await after.close();

    expect(found, inspection());
    expect(checklist, [item('a')]);
  });

  group('inspections', () {
    test('a saved inspection is read back unchanged', () async {
      final original = inspection(status: InspectionStatus.completed);

      await repository.saveInspection(original);

      expect(await repository.findInspection('insp-1'), original);
    });

    test('an unknown id returns null', () async {
      expect(await repository.findInspection('missing'), isNull);
    });

    test('saving again updates it and keeps checklist and photos', () async {
      await repository.saveInspection(inspection());
      await repository.saveChecklist('insp-1', [item('a')]);
      await repository.savePhoto(photo('p'));

      final renamed = inspection(title: 'Roof and gutters');
      await repository.saveInspection(renamed);

      expect(await repository.findInspection('insp-1'), renamed);
      expect(await repository.checklistFor('insp-1'), [item('a')]);
      expect(await repository.photosFor('insp-1'), [photo('p')]);
    });

    test('watchInspections emits on changes, latest update first', () async {
      final older = inspection(id: 'older');
      final newer = inspection(
        id: 'newer',
        updatedAt: created.add(const Duration(milliseconds: 1)),
      );
      final stream = StreamIterator(repository.watchInspections());
      addTearDown(stream.cancel);

      expect(await stream.moveNext(), isTrue);
      expect(stream.current, isEmpty);

      await repository.saveInspection(newer);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current, [newer]);

      await repository.saveInspection(older);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current, [newer, older]);
    });
  });

  group('checklist', () {
    setUp(() => repository.saveInspection(inspection()));

    test('keeps the list order, not the id order', () async {
      final items = [item('c'), item('a'), item('b')];

      await repository.saveChecklist('insp-1', items);

      expect(await repository.checklistFor('insp-1'), items);
    });

    test('saving again replaces the whole list', () async {
      await repository.saveChecklist('insp-1', [item('a'), item('b')]);
      await repository.saveChecklist('insp-1', [item('c'), item('a')]);

      expect(await repository.checklistFor('insp-1'), [item('c'), item('a')]);
    });

    test('a failed save leaves the old checklist in place', () async {
      await repository.saveChecklist('insp-1', [item('a')]);

      await expectLater(
        repository.saveChecklist('insp-1', [item('x'), item('x')]),
        throwsA(isA<SqliteException>()),
      );

      expect(await repository.checklistFor('insp-1'), [item('a')]);
    });

    test('rejects items from another inspection', () {
      expect(
        repository.saveChecklist('insp-1', [item('a', inspectionId: 'other')]),
        throwsArgumentError,
      );
    });

    test('saveAnswer updates one item and keeps its place', () async {
      await repository.saveChecklist('insp-1', [item('b'), item('a')]);
      const failed = ChecklistItem(
        id: 'b',
        inspectionId: 'insp-1',
        label: 'Check b',
        result: CheckResult.fail,
        note: 'Broken',
      );

      await repository.saveAnswer(failed);

      expect(await repository.checklistFor('insp-1'), [failed, item('a')]);
    });

    test('saveAnswer clears an old note', () async {
      await repository.saveChecklist('insp-1', [
        const ChecklistItem(
          id: 'a',
          inspectionId: 'insp-1',
          label: 'Check a',
          result: CheckResult.fail,
          note: 'Broken',
        ),
      ]);
      const passed = ChecklistItem(
        id: 'a',
        inspectionId: 'insp-1',
        label: 'Check a',
        result: CheckResult.pass,
      );

      await repository.saveAnswer(passed);

      expect(await repository.checklistFor('insp-1'), [passed]);
    });

    test('saveAnswer throws for an item that was never saved', () {
      expect(repository.saveAnswer(item('missing')), throwsStateError);
    });
  });

  group('photos', () {
    test('are read back in the order they were first saved', () async {
      await repository.saveInspection(inspection());
      await repository.savePhoto(photo('z'));
      await repository.savePhoto(photo('a'));

      final uploaded = photo('z').startUpload().markUploaded('insp-1/z.jpg');
      await repository.savePhoto(uploaded);

      expect(await repository.photosFor('insp-1'), [uploaded, photo('a')]);
    });
  });

  group('foreign keys', () {
    test('a photo needs an existing inspection', () {
      expect(repository.savePhoto(photo('p')), throwsA(isA<SqliteException>()));
    });

    test('deleting an inspection deletes its checklist and photos', () async {
      await repository.saveInspection(inspection());
      await repository.saveChecklist('insp-1', [item('a')]);
      await repository.savePhoto(photo('p'));

      await database.delete(database.inspections).go();

      expect(await repository.checklistFor('insp-1'), isEmpty);
      expect(await repository.photosFor('insp-1'), isEmpty);
    });
  });
}
