import 'package:fieldsync/app.dart';
import 'package:fieldsync/core/router/app_router.dart';
import 'package:fieldsync/features/inspections/inspection_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_inspection_repository.dart';

/// The time in every widget test.
final testNow = DateTime.utc(2026, 12, 27, 9);

extension PumpApp on WidgetTester {
  /// Starts the real app (router included) on [repository], and opens
  /// [location] if given. New records get the ids id-1, id-2, ...
  Future<void> pumpApp(
    FakeInspectionRepository repository, {
    String? location,
  }) async {
    var lastId = 0;
    await pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          inspectionRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(() => testNow),
          newIdProvider.overrideWithValue(() => 'id-${++lastId}'),
        ],
        child: const FieldsyncApp(),
      ),
    );
    if (location != null) container().read(routerProvider).go(location);
    await pumpAndSettle();
  }
}
