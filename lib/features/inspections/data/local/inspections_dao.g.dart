// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inspections_dao.dart';

// ignore_for_file: type=lint
mixin _$InspectionsDaoMixin on DatabaseAccessor<AppDatabase> {
  $InspectionsTable get inspections => attachedDatabase.inspections;
  $ChecklistItemsTable get checklistItems => attachedDatabase.checklistItems;
  $PhotosTable get photos => attachedDatabase.photos;
  InspectionsDaoManager get managers => InspectionsDaoManager(this);
}

class InspectionsDaoManager {
  final _$InspectionsDaoMixin _db;
  InspectionsDaoManager(this._db);
  $$InspectionsTableTableManager get inspections =>
      $$InspectionsTableTableManager(_db.attachedDatabase, _db.inspections);
  $$ChecklistItemsTableTableManager get checklistItems =>
      $$ChecklistItemsTableTableManager(
        _db.attachedDatabase,
        _db.checklistItems,
      );
  $$PhotosTableTableManager get photos =>
      $$PhotosTableTableManager(_db.attachedDatabase, _db.photos);
}
