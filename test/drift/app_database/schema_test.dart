import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:fieldsync/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

void main() {
  // Fails when a table changes without a new schemaVersion and a new export,
  // i.e. when existing users would end up with a different database.
  test('a new database matches the exported schema', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await SchemaVerifier(GeneratedHelper())
        .migrateAndValidate(database, database.schemaVersion);
  });
}
