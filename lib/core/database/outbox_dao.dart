import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:fieldsync/core/database/outbox_table.dart';

part 'outbox_dao.g.dart';

/// Adds to and reads the queue of changes waiting to be sent.
///
/// Call the `queue` methods inside the transaction that makes the change.
@DriftAccessor(tables: [Outbox])
class OutboxDao extends DatabaseAccessor<AppDatabase> with _$OutboxDaoMixin {
  new(super.attachedDatabase);

  Future<void> queueUpsert(
    SyncEntity entity,
    String entityId,
    Map<String, Object?> payload, {
    required String idempotencyKey,
    required DateTime now,
  }) => _queue(
    entity,
    entityId,
    SyncOperation.upsert,
    jsonEncode(payload),
    idempotencyKey,
    now,
  );

  /// Also used for records the server may never have seen: the create could
  /// be on its way right now, so skipping the delete would not be safe.
  Future<void> queueDelete(
    SyncEntity entity,
    String entityId, {
    required String idempotencyKey,
    required DateTime now,
  }) =>
      _queue(entity, entityId, SyncOperation.delete, null, idempotencyKey, now);

  Future<void> _queue(
    SyncEntity entity,
    String entityId,
    SyncOperation operation,
    String? payload,
    String idempotencyKey,
    DateTime now,
  ) => into(outbox).insert(
    OutboxCompanion.insert(
      entity: entity,
      entityId: entityId,
      operation: operation,
      payload: Value(payload),
      idempotencyKey: idempotencyKey,
      createdAt: now,
    ),
    // `id` and `createdAt` are left out, so a waiting row keeps its place.
    onConflict: DoUpdate(
      (_) => OutboxCompanion(
        operation: Value(operation),
        payload: Value(payload),
        idempotencyKey: Value(idempotencyKey),
        attempts: const Value(0),
      ),
      target: [outbox.entity, outbox.entityId],
    ),
  );

  /// Everything waiting, in the order it must be sent.
  Future<List<OutboxRow>> pending() =>
      (select(outbox)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  /// Removes [sent] after the server confirmed it, unless the record was
  /// edited again in the meantime.
  Future<void> confirm(OutboxRow sent) =>
      (delete(outbox)..where(
            (t) =>
                t.id.equals(sent.id) &
                t.idempotencyKey.equals(sent.idempotencyKey),
          ))
          .go();
}
