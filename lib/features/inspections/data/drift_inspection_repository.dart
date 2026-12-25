import 'package:drift/drift.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:fieldsync/features/inspections/data/local/inspections_dao.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';
import 'package:fieldsync/features/inspections/domain/repositories/inspection_repository.dart';

/// [InspectionRepository] backed by the local Drift database.
///
/// This is the only place that translates between rows and domain models, so
/// Drift types never leak into the domain or the UI.
final class DriftInspectionRepository implements InspectionRepository {
  const new(this._dao);

  final InspectionsDao _dao;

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
  Future<void> saveInspection(Inspection inspection) => _dao.upsertInspection(
    InspectionRow(
      id: inspection.id,
      title: inspection.title,
      site: inspection.site,
      createdAt: inspection.createdAt,
      updatedAt: inspection.updatedAt,
      status: inspection.status,
      serverVersion: inspection.serverVersion,
    ),
  );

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
    if (items.any((item) => item.inspectionId != inspectionId)) {
      throw ArgumentError('Some items belong to another inspection.', 'items');
    }

    await _dao.replaceChecklist(inspectionId, [
      for (final (position, item) in items.indexed)
        ChecklistItemRow(
          id: item.id,
          inspectionId: item.inspectionId,
          position: position,
          label: item.label,
          result: item.result,
          note: item.note,
        ),
    ]);
  }

  @override
  Future<void> saveAnswer(ChecklistItem item) async {
    final changed = await _dao.updateChecklistItem(
      item.id,
      // Value(null) clears an old note; leaving it out would keep it.
      ChecklistItemsCompanion(
        result: Value(item.result),
        note: Value(item.note),
      ),
    );
    if (changed == 0) {
      throw StateError('Checklist item ${item.id} is not in the database.');
    }
  }

  @override
  Future<List<InspectionPhoto>> photosFor(String inspectionId) async {
    final rows = await _dao.photosFor(inspectionId);
    return rows.map(_photoFromRow).toList();
  }

  @override
  Future<void> savePhoto(InspectionPhoto photo) => _dao.upsertPhoto(
    PhotoRow(
      id: photo.id,
      inspectionId: photo.inspectionId,
      localPath: photo.localPath,
      uploadState: photo.uploadState,
      remoteKey: photo.remoteKey,
    ),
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
