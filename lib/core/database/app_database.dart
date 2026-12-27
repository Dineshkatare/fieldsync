import 'package:drift/drift.dart';
import 'package:drift/internal/versioned_schema.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:fieldsync/core/database/app_database.steps.dart';
import 'package:fieldsync/core/database/outbox_backfill.dart';
import 'package:fieldsync/core/database/outbox_dao.dart';
import 'package:fieldsync/core/database/outbox_table.dart';
import 'package:fieldsync/features/inspections/data/local/inspection_tables.dart';
import 'package:fieldsync/features/inspections/data/local/inspections_dao.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// The app's single SQLite database, the source of truth while offline.
///
/// After changing a table: raise [schemaVersion], then run
/// `dart run drift_dev make-migrations` and write the migration step.
@DriftDatabase(
  tables: [Inspections, ChecklistItems, Photos, Outbox],
  daos: [InspectionsDao, OutboxDao],
)
class AppDatabase extends _$AppDatabase {
  /// Tests pass an in-memory [executor]; the app uses the file on disk.
  new([QueryExecutor? executor]) : super(executor ?? _openOnDevice());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // One transaction, which also covers the stored version number. If the
    // app is killed halfway, the next start repeats the whole upgrade.
    onUpgrade: (m, from, to) => transaction(
      () => VersionedSchema.runMigrationSteps(
        migrator: m,
        from: from,
        to: to,
        steps: migrationSteps(
          from1To2: (m, schema) async {
            await m.createTable(schema.outbox);
            await queueExistingRecords(m.database);
          },
        ),
      ),
    ),
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless each connection turns them on.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openOnDevice() => driftDatabase(
    name: 'fieldsync',
    native: const DriftNativeOptions(
      databaseDirectory: getApplicationSupportDirectory,
    ),
  );
}
