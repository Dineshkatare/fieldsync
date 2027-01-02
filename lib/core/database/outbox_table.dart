import 'package:drift/drift.dart';

/// The kinds of record that are synced. Stored by name, so renaming a value
/// needs a migration.
enum SyncEntity { inspection, checklistItem, photo }

enum SyncOperation { upsert, delete }

/// Local changes the server doesn't have yet.
///
/// A change and its outbox row are written in the same transaction, so a
/// change can never be saved without being queued, or queued without being
/// saved.
///
/// Each record has at most one row. Editing a record that is already waiting
/// replaces the payload, because the server only needs the newest version:
/// ten offline edits become one request. Two details make that safe:
///
/// - The row keeps its [id], and rows are sent in [id] order. An inspection
///   therefore still goes out before the checklist items that refer to it.
/// - The row gets a new [idempotencyKey]. If the older version was being
///   sent at that moment, its confirmation no longer matches the row and
///   can't remove the newer edit.
@DataClassName('OutboxRow')
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entity => textEnum<SyncEntity>()();
  TextColumn get entityId => text()();
  TextColumn get operation => textEnum<SyncOperation>()();

  /// The record as JSON. Null for a delete.
  TextColumn get payload => text().nullable()();

  /// Lets the server recognise a repeated request and apply it only once.
  TextColumn get idempotencyKey => text()();

  /// How often sending this version has failed.
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// When the record first started waiting.
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {entity, entityId},
  ];
}
