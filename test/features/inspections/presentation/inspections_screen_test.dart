import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/presentation/inspection_details_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_inspection_repository.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeInspectionRepository repository;

  setUp(() => repository = FakeInspectionRepository());

  Inspection inspection(
    String id,
    String title, {
    InspectionStatus status = InspectionStatus.draft,
  }) => Inspection(
    id: id,
    title: title,
    site: '12 Harbour Rd',
    createdAt: testNow,
    updatedAt: testNow,
    status: status,
  );

  testWidgets('shows the empty state when there are no inspections', (
    tester,
  ) async {
    await tester.pumpApp(repository);

    expect(find.text('No inspections yet'), findsOneWidget);
  });

  testWidgets('lists inspections with their site and status', (tester) async {
    await repository.saveInspection(inspection('1', 'Roof check'));
    await repository.saveInspection(
      inspection('2', 'Lift check', status: InspectionStatus.completed),
    );

    await tester.pumpApp(repository);

    expect(find.text('Roof check'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Lift check'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('12 Harbour Rd'), findsNWidgets(2));
  });

  testWidgets('updates when the data changes', (tester) async {
    await tester.pumpApp(repository);

    await repository.saveInspection(inspection('1', 'Roof check'));
    await tester.pumpAndSettle();

    expect(find.text('Roof check'), findsOneWidget);
    expect(find.text('No inspections yet'), findsNothing);
  });

  testWidgets('tapping an inspection opens it', (tester) async {
    await repository.saveInspection(inspection('1', 'Roof check'));
    await tester.pumpApp(repository);

    await tester.tap(find.text('Roof check'));
    await tester.pumpAndSettle();

    expect(find.byType(InspectionDetailsScreen), findsOneWidget);
  });

  testWidgets('a failed load can be retried', (tester) async {
    repository.failing = true;
    await tester.pumpApp(repository);
    expect(find.text("Couldn't load your inspections"), findsOneWidget);

    repository.failing = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('No inspections yet'), findsOneWidget);
  });
}
