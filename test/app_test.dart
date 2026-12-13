import 'package:fieldsync/app.dart';
import 'package:fieldsync/features/inspections/presentation/inspections_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts on the inspections screen', (tester) async {
    await tester.pumpWidget(const FieldsyncApp());

    expect(find.byType(InspectionsScreen), findsOneWidget);
  });
}
