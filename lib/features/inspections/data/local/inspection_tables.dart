import 'package:drift/drift.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';

// The generated row classes are named `...Row` so they don't clash with the
// domain models.
//
// Enums are stored by name, so reordering an enum is safe but renaming a
// value needs a migration.

@DataClassName('InspectionRow')
class Inspections extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get site => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get status => textEnum<InspectionStatus>()();
  IntColumn get serverVersion => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ChecklistItemRow')
@TableIndex(
  name: 'checklist_items_by_inspection',
  columns: {#inspectionId, #position},
)
class ChecklistItems extends Table {
  TextColumn get id => text()();
  TextColumn get inspectionId =>
      text().references(Inspections, #id, onDelete: KeyAction.cascade)();

  /// Place in the checklist, starting at 0.
  IntColumn get position => integer()();
  TextColumn get label => text()();
  TextColumn get result => textEnum<CheckResult>()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PhotoRow')
@TableIndex(name: 'photos_by_inspection', columns: {#inspectionId})
class Photos extends Table {
  TextColumn get id => text()();
  TextColumn get inspectionId =>
      text().references(Inspections, #id, onDelete: KeyAction.cascade)();
  TextColumn get localPath => text()();
  TextColumn get uploadState => textEnum<UploadState>()();
  TextColumn get remoteKey => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
