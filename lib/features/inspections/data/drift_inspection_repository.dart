import 'package:drift/drift.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:fieldsync/core/database/outbox_dao.dart';
import 'package:fieldsync/core/database/outbox_table.dart';
import 'package:fieldsync/features/inspections/data/local/inspections_dao.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';
import 'package:fieldsync/features/inspections/domain/repositories/inspection_repository.dart';

/// [InspectionRepository] backed by the local Drift database.
///
/// This is the only place that translates between rows and domain models, so
/// Drift types never leak into the domain or the UI.
///
/// Every write also queues the change in the outbox, in the same
/// transaction, so it can be sent to the server later.
final class DriftInspectionRepository implements InspectionRepository {
  const new(this._database, {required this._newId, required this._now});

  final AppDatabase _database;
  final String Function() _newId;
  final DateTime Function() _now;

  InspectionsDao get _dao => _database.inspectionsDao;
  OutboxDao get _outbox => _database.outboxDao;

  @override
  Stream<List<Inspection>> watchInspections() => _dao.watchInspections().map(
    (rows) => rows.map(_inspectionFromRow).toList(),
  );

  @override
  Future<Inspection?> findInspection(String id) async {
    final row = await _dao.findInspection(id);
    return row == null ? null : _inspectionFromRow(row);
  }

  @override
  Future<void> createInspection(
    Inspection inspection,
    List<ChecklistItem> items,
  ) async {
    final row = _inspectionToRow(inspection);
    final itemRows = _checklistToRows(inspection.id, items);
    await _database.transaction(() async {
      await _dao.insertInspection(row, itemRows);
      await _queueInspection(row);
      for (final itemRow in itemRows) {
        await _queueChecklistItem(itemRow);
      }
    });
  }

  @override
  Future<void> saveInspection(Inspection inspection) =>
      _database.transaction(() async {
        final row = _inspectionToRow(inspection);
        await _dao.upsertInspection(row);
        await _queueInspection(row);
      });

  @override
  Future<List<ChecklistItem>> checklistFor(String inspectionId) async {
    final rows = await _dao.checklistFor(inspectionId);
    return rows.map(_checklistItemFromRow).toList();
  }

  @override
  Future<void> saveChecklist(
    String inspectionId,
    List<ChecklistItem> items,
  ) async {
    final rows = _checklistToRows(inspectionId, items);
    await _database.transaction(() async {
      final oldRows = await _dao.checklistFor(inspectionId);
      await _dao.replaceChecklist(inspectionId, rows);

      // Only real differences are queued, not every item in the list.
      final newIds = {for (final row in rows) row.id};
      for (final old in oldRows) {
        if (!newIds.contains(old.id)) {
          await _outbox.queueDelete(
            SyncEntity.checklistItem,
            old.id,
            idempotencyKey: _newId(),
            now: _now(),
          );
        }
      }
      final unchanged = oldRows.toSet();
      for (final row in rows) {
        if (!unchanged.contains(row)) await _queueChecklistItem(row);
      }
    });
  }

  @override
  Future<void> addChecklistItem(ChecklistItem item) =>
      _database.transaction(() async {
        final row = await _dao.appendChecklistItem(
          item.inspectionId,
          (position) => _checklistItemToRow(item, position),
        );
        await _queueChecklistItem(row);
      });

  @override
  Future<void> saveAnswer(ChecklistItem item) =>
      _database.transaction(() async {
        final row = await _dao.updateChecklistItem(
          item.id,
          // Value(null) clears an old note; leaving it out would keep it.
          ChecklistItemsCompanion(
            result: Value(item.result),
            note: Value(item.note),
          ),
        );
        if (row == null) {
          throw StateError('Checklist item ${item.id} is not in the database.');
        }
        await _queueChecklistItem(row);
      });

  @override
  Future<List<InspectionPhoto>> photosFor(String inspectionId) async {
    final rows = await _dao.photosFor(inspectionId);
    return rows.map(_photoFromRow).toList();
  }

  @override
  Future<void> savePhoto(InspectionPhoto photo) =>
      _database.transaction(() async {
        final old = await _dao.findPhoto(photo.id);
        await _dao.upsertPhoto(
          PhotoRow(
            id: photo.id,
            inspectionId: photo.inspectionId,
            localPath: photo.localPath,
            uploadState: photo.uploadState,
            remoteKey: photo.remoteKey,
          ),
        );

        // The file path and upload progress only matter on this device, so
        // a photo is queued when it is new or its server key changed.
        if (old != null && old.remoteKey == photo.remoteKey) return;
        await _outbox.queueUpsert(
          SyncEntity.photo,
          photo.id,
          {
            'id': photo.id,
            'inspectionId': photo.inspectionId,
            'remoteKey': photo.remoteKey,
          },
          idempotencyKey: _newId(),
          now: _now(),
        );
      });

  Future<void> _queueInspection(InspectionRow row) => _outbox.queueUpsert(
    SyncEntity.inspection,
    row.id,
    row.toJson(serializer: _json),
    idempotencyKey: _newId(),
    now: _now(),
  );

  Future<void> _queueChecklistItem(ChecklistItemRow row) => _outbox.queueUpsert(
    SyncEntity.checklistItem,
    row.id,
    row.toJson(serializer: _json),
    idempotencyKey: _newId(),
    now: _now(),
  );

  // Dates as ISO text, like in the database, instead of a bare number.
  static const _json = ValueSerializer.defaults(
    serializeDateTimeValuesAsString: true,
  );

  static InspectionRow _inspectionToRow(Inspection inspection) => InspectionRow(
    id: inspection.id,
    title: inspection.title,
    site: inspection.site,
    createdAt: inspection.createdAt,
    updatedAt: inspection.updatedAt,
    status: inspection.status,
    serverVersion: inspection.serverVersion,
  );

  static List<ChecklistItemRow> _checklistToRows(
    String inspectionId,
    List<ChecklistItem> items,
  ) {
    if (items.any((item) => item.inspectionId != inspectionId)) {
      throw ArgumentError('Some items belong to another inspection.', 'items');
    }
    return [
      for (final (position, item) in items.indexed)
        _checklistItemToRow(item, position),
    ];
  }

  static ChecklistItemRow _checklistItemToRow(
    ChecklistItem item,
    int position,
  ) => ChecklistItemRow(
    id: item.id,
    inspectionId: item.inspectionId,
    position: position,
    label: item.label,
    result: item.result,
    note: item.note,
  );

  static Inspection _inspectionFromRow(InspectionRow row) => Inspection(
    id: row.id,
    title: row.title,
    site: row.site,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    status: row.status,
    serverVersion: row.serverVersion,
  );

  static ChecklistItem _checklistItemFromRow(ChecklistItemRow row) =>
      ChecklistItem(
        id: row.id,
        inspectionId: row.inspectionId,
        label: row.label,
        result: row.result,
        note: row.note,
      );

  static InspectionPhoto _photoFromRow(PhotoRow row) => InspectionPhoto(
    id: row.id,
    inspectionId: row.inspectionId,
    localPath: row.localPath,
    uploadState: row.uploadState,
    remoteKey: row.remoteKey,
  );
}
