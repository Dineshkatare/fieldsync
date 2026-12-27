import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/presentation/inspection_details_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_inspection_repository.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeInspectionRepository repository;

  setUp(() => repository = FakeInspectionRepository());

  const gutters = ChecklistItem(
    id: 'a',
    inspectionId: '1',
    label: 'Gutters are clear',
  );

  Future<void> open(
    WidgetTester tester, {
    List<ChecklistItem> items = const [gutters],
    InspectionStatus status = InspectionStatus.draft,
  }) async {
    final created = testNow.subtract(const Duration(days: 1));
    await repository.createInspection(
      Inspection(
        id: '1',
        title: 'Roof check',
        site: '12 Harbour Rd',
        createdAt: created,
        updatedAt: created,
        status: status,
      ),
      items,
    );
    await tester.pumpApp(repository, location: '/inspections/1');
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  ChecklistItem savedItem() => repository.checklists['1']!.first;

  testWidgets('answering an item saves it straight away', (tester) async {
    await open(tester);
    expect(find.text('Draft. 0 of 1 items answered.'), findsOneWidget);

    await tap(tester, 'Pass');

    expect(savedItem().result, CheckResult.pass);
    expect(find.text('Draft. 1 of 1 items answered.'), findsOneWidget);
  });

  testWidgets('a failure is saved only with a note', (tester) async {
    await open(tester);

    await tap(tester, 'Fail');
    await tap(tester, 'Save');
    expect(find.text('Add a note explaining the failure.'), findsOneWidget);
    expect(savedItem(), gutters);

    await tester.enterText(find.byType(TextFormField), 'Blocked by leaves');
    await tap(tester, 'Save');

    expect(savedItem().result, CheckResult.fail);
    expect(find.text('Note: Blocked by leaves'), findsOneWidget);
  });

  testWidgets('cancelling the note leaves the item unanswered', (tester) async {
    await open(tester);

    await tap(tester, 'Fail');
    await tap(tester, 'Cancel');

    expect(savedItem(), gutters);
    expect(find.text('Draft. 0 of 1 items answered.'), findsOneWidget);
  });

  testWidgets('tapping Fail again edits the note', (tester) async {
    await open(tester);
    await tap(tester, 'Fail');
    await tester.enterText(find.byType(TextFormField), 'Blocked');
    await tap(tester, 'Save');

    await tap(tester, 'Fail');
    expect(find.widgetWithText(TextFormField, 'Blocked'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Blocked by leaves');
    await tap(tester, 'Save');

    expect(savedItem().note, 'Blocked by leaves');
  });

  testWidgets('renames the inspection and records when', (tester) async {
    await open(tester);

    await tester.tap(find.byTooltip('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Roof and gutters');
    await tap(tester, 'Save');

    expect(repository.inspections['1']!.title, 'Roof and gutters');
    expect(repository.inspections['1']!.updatedAt, testNow);
    expect(find.text('Roof and gutters'), findsOneWidget);
  });

  testWidgets('adds an item to the checklist', (tester) async {
    await open(tester);

    await tap(tester, 'Add item');
    await tap(tester, 'Save');
    expect(find.text('Describe what to check.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), ' No loose tiles ');
    await tap(tester, 'Save');

    expect(repository.checklists['1']!.last.label, 'No loose tiles');
    expect(find.text('No loose tiles'), findsOneWidget);
  });

  testWidgets('completing needs every item answered', (tester) async {
    await open(tester);

    await tap(tester, 'Complete inspection');
    expect(
      find.text('Answer every checklist item before completing.'),
      findsOneWidget,
    );
    expect(repository.inspections['1']!.isCompleted, false);

    await tap(tester, 'N/A');
    await tap(tester, 'Complete inspection');

    expect(repository.inspections['1']!.isCompleted, true);
  });

  testWidgets('a completed inspection is read-only', (tester) async {
    await open(tester, status: InspectionStatus.completed);

    await tap(tester, 'Pass');

    expect(savedItem(), gutters);
    expect(find.byTooltip('Rename'), findsNothing);
    expect(find.text('Add item'), findsNothing);
    expect(find.text('Complete inspection'), findsNothing);
    final notifier = tester.container().read(
      inspectionDetailsProvider('1').notifier,
    );
    await expectLater(
      notifier.answer(gutters, CheckResult.pass),
      throwsStateError,
    );
    await expectLater(notifier.addItem('Late item'), throwsStateError);
  });

  testWidgets('a failed save says so and shows the old answer', (tester) async {
    await open(tester);
    repository.failing = true;

    await tap(tester, 'Pass');

    expect(find.text("Couldn't save the change. Try again."), findsOneWidget);
    expect(find.text('Draft. 0 of 1 items answered.'), findsOneWidget);
  });

  testWidgets('an unknown id shows "not found"', (tester) async {
    await tester.pumpApp(repository, location: '/inspections/nope');

    expect(find.text('Inspection not found'), findsOneWidget);
  });

  testWidgets('a failed load can be retried', (tester) async {
    repository.failing = true;
    await tester.pumpApp(repository, location: '/inspections/1');
    expect(find.text("Couldn't load this inspection"), findsOneWidget);

    repository.failing = false;
    await tap(tester, 'Try again');

    expect(find.text('Inspection not found'), findsOneWidget);
  });
}
