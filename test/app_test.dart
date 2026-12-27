import 'package:fieldsync/features/inspections/presentation/inspection_details_screen.dart';
import 'package:fieldsync/features/inspections/presentation/inspections_screen.dart';
import 'package:fieldsync/features/inspections/presentation/new_inspection_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_inspection_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets('app starts on the inspections screen', (tester) async {
    await tester.pumpApp(FakeInspectionRepository());

    expect(find.byType(InspectionsScreen), findsOneWidget);
  });

  testWidgets('/inspections/new opens the form, not an inspection', (
    tester,
  ) async {
    await tester.pumpApp(
      FakeInspectionRepository(),
      location: '/inspections/new',
    );

    expect(find.byType(NewInspectionScreen), findsOneWidget);
    expect(find.byType(InspectionDetailsScreen), findsNothing);
  });
}
