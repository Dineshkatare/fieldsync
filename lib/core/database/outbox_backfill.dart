import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// Queues everything saved before the outbox existed (schema v1). Without
/// this, those records would never be sent unless someone edited them.
///
/// Reads raw columns instead of the app's row classes: those describe the
/// newest schema, while this step must keep working on a v1 database forever.
Future<void> queueExistingRecords(GeneratedDatabase database) async {
  final now = DateTime.now().toUtc().toIso8601String();

  Future<void> queueAll(String entity, String query) async {
    for (final row in await database.customSelect(query).get()) {
      await database.customInsert(
        'INSERT INTO outbox '
        '(entity, entity_id, operation, payload, idempotency_key, created_at) '
        "VALUES (?, ?, 'upsert', ?, ?, ?)",
        variables: [
          Variable(entity),
          Variable(row.read<String>('id')),
          Variable(jsonEncode(row.data)),
          Variable(const Uuid().v7()),
          Variable(now),
        ],
      );
    }
  }

  // Inspections first: the other records refer to them.
  await queueAll(
    'inspection',
    'SELECT id, title, site, created_at AS createdAt, '
        'updated_at AS updatedAt, status, server_version AS serverVersion '
        'FROM inspections ORDER BY created_at, id',
  );
  await queueAll(
    'checklistItem',
    'SELECT id, inspection_id AS inspectionId, position, label, result, note '
        'FROM checklist_items ORDER BY inspection_id, position',
  );
  await queueAll(
    'photo',
    'SELECT id, inspection_id AS inspectionId, remote_key AS remoteKey '
        'FROM photos ORDER BY rowid',
  );
}
