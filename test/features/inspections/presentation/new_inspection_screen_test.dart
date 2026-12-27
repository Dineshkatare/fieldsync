import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/presentation/inspection_details_screen.dart';
import 'package:fieldsync/features/inspections/presentation/new_inspection_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_inspection_repository.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeInspectionRepository repository;

  setUp(() => repository = FakeInspectionRepository());

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> openForm(WidgetTester tester) =>
      tester.pumpApp(repository, location: '/inspections/new');

  Future<void> addItem(WidgetTester tester, String label) async {
    await tester.enterText(field('Add an item to check'), label);
    await tester.tap(find.byTooltip('Add item'));
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Create inspection'));
    await tester.pumpAndSettle();
  }

  testWidgets('a blank title and site show messages and save nothing', (
    tester,
  ) async {
    await openForm(tester);
    await tester.enterText(field('Title'), '   ');

    await submit(tester);

    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('Site is required.'), findsOneWidget);
    expect(repository.inspections, isEmpty);
  });

  testWidgets('saves the inspection with its checklist and opens it', (
    tester,
  ) async {
    await openForm(tester);
    await tester.enterText(field('Title'), ' Roof check ');
    await tester.enterText(field('Site'), '12 Harbour Rd');
    await addItem(tester, 'Gutters are clear');
    await addItem(tester, 'No loose tiles');

    await submit(tester);

    expect(
      repository.inspections['id-1'],
      Inspection(
        id: 'id-1',
        title: 'Roof check',
        site: '12 Harbour Rd',
        createdAt: testNow,
        updatedAt: testNow,
      ),
    );
    expect(repository.checklists['id-1'], const [
      ChecklistItem(
        id: 'id-2',
        inspectionId: 'id-1',
        label: 'Gutters are clear',
      ),
      ChecklistItem(id: 'id-3', inspectionId: 'id-1', label: 'No loose tiles'),
    ]);
    expect(find.byType(InspectionDetailsScreen), findsOneWidget);
  });

  testWidgets('several items can be typed without tapping the field again', (
    tester,
  ) async {
    await openForm(tester);
    await tester.showKeyboard(field('Add an item to check'));

    // Goes through the open keyboard connection, like real typing.
    // `tester.enterText` would open a new one and hide a lost connection.
    for (final label in ['Gutters are clear', 'No loose tiles']) {
      tester.testTextInput.enterText(label);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    expect(find.byTooltip('Remove "Gutters are clear"'), findsOneWidget);
    expect(find.byTooltip('Remove "No loose tiles"'), findsOneWidget);
  });

  testWidgets('removed items are not saved; a typed one is', (tester) async {
    await openForm(tester);
    await tester.enterText(field('Title'), 'Roof check');
    await tester.enterText(field('Site'), '12 Harbour Rd');
    await addItem(tester, 'Mistake');
    await tester.tap(find.byTooltip('Remove "Mistake"'));
    await tester.pump();
    // Typed, but "Add item" was never tapped.
    await tester.enterText(field('Add an item to check'), 'No loose tiles');

    await submit(tester);

    final labels = repository.checklists['id-1']!.map((item) => item.label);
    expect(labels, ['No loose tiles']);
  });

  testWidgets('a failed save keeps the form and can be retried', (
    tester,
  ) async {
    await openForm(tester);
    await tester.enterText(field('Title'), 'Roof check');
    await tester.enterText(field('Site'), '12 Harbour Rd');

    repository.failing = true;
    await submit(tester);

    expect(
      find.text("Couldn't save the inspection. Try again."),
      findsOneWidget,
    );
    expect(find.byType(NewInspectionScreen), findsOneWidget);
    expect(find.text('Roof check'), findsOneWidget);

    repository.failing = false;
    await submit(tester);

    expect(repository.inspections, hasLength(1));
  });
}
