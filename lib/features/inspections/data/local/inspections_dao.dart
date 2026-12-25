import 'package:drift/drift.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:fieldsync/features/inspections/data/local/inspection_tables.dart';

part 'inspections_dao.g.dart';

/// SQL for the inspection tables. Works with database rows only; mapping to
/// domain models is the repository's job.
@DriftAccessor(tables: [Inspections, ChecklistItems, Photos])
class InspectionsDao extends DatabaseAccessor<AppDatabase>
    with _$InspectionsDaoMixin {
  new(super.attachedDatabase);

  Stream<List<InspectionRow>> watchInspections() =>
      (select(inspections)..orderBy([
            (t) => OrderingTerm.desc(t.updatedAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
          .watch();

  Future<InspectionRow?> findInspection(String id) =>
      (select(inspections)..where((t) => t.id.equals(id))).getSingleOrNull();

  // An upsert, not INSERT OR REPLACE: REPLACE deletes the old row first,
  // which would cascade and wipe the inspection's checklist and photos.
  Future<void> upsertInspection(InspectionRow row) =>
      into(inspections).insertOnConflictUpdate(row);

  Future<List<ChecklistItemRow>> checklistFor(String inspectionId) =>
      (select(checklistItems)
            ..where((t) => t.inspectionId.equals(inspectionId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .get();

  /// Makes [rows] the inspection's whole checklist, all or nothing.
  Future<void> replaceChecklist(
    String inspectionId,
    List<ChecklistItemRow> rows,
  ) => transaction(() async {
    await (delete(
      checklistItems,
    )..where((t) => t.inspectionId.equals(inspectionId))).go();
    await batch((b) => b.insertAll(checklistItems, rows));
  });

  /// Saves an answer and returns how many rows changed (0 = unknown id).
  Future<int> updateChecklistItem(String id, ChecklistItemsCompanion changes) =>
      (update(checklistItems)..where((t) => t.id.equals(id))).write(changes);

  /// Photos in the order they were first saved on this device.
  Future<List<PhotoRow>> photosFor(String inspectionId) =>
      (select(photos)
            ..where((t) => t.inspectionId.equals(inspectionId))
            ..orderBy([(t) => OrderingTerm.asc(photos.rowId)]))
          .get();

  Future<void> upsertPhoto(PhotoRow row) =>
      into(photos).insertOnConflictUpdate(row);
}
