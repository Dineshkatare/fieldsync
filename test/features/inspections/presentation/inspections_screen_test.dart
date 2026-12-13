import 'package:fieldsync/features/inspections/presentation/inspections_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the empty state when there are no inspections', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: InspectionsScreen()));

    expect(find.text('Inspections'), findsOneWidget);
    expect(find.text('No inspections yet'), findsOneWidget);
  });
}
