import 'package:fieldsync/core/database/app_database.dart';
import 'package:fieldsync/features/inspections/data/drift_inspection_repository.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/repositories/inspection_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

// Where the feature's parts are wired together. Screens depend on the
// InspectionRepository interface and never see Drift; tests override
// `inspectionRepositoryProvider` with a fake.

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final inspectionRepositoryProvider = Provider<InspectionRepository>(
  (ref) => DriftInspectionRepository(
    ref.watch(databaseProvider),
    newId: ref.watch(newIdProvider),
    now: ref.watch(clockProvider),
  ),
);

/// All inspections, updated by the database whenever one changes.
final StreamProvider<List<Inspection>> inspectionsProvider =
    StreamProvider.autoDispose(
      (ref) => ref.watch(inspectionRepositoryProvider).watchInspections(),
    );

/// The current time in UTC. Tests override it with a fixed time.
final clockProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

/// Makes ids on the device, so new records never wait for a server.
///
/// UUID v7 starts with a timestamp, so new ids sort after older ones, which
/// keeps database indexes compact.
final newIdProvider = Provider<String Function()>((ref) => const Uuid().v7);
