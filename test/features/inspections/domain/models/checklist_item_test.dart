import 'package:fieldsync/core/result.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/result_helpers.dart';

void main() {
  const item = ChecklistItem(
    id: 'item-1',
    inspectionId: 'insp-1',
    label: 'Gutters are clear',
  );

  test('a new item is unanswered and has no note', () {
    expect(item.result, CheckResult.unanswered);
    expect(item.note, isNull);
    expect(item.isAnswered, isFalse);
  });

  group('answer', () {
    test('pass sets the result and keeps id, inspectionId and label', () {
      final answered = expectOk(item.answer(CheckResult.pass));

      expect(answered.result, CheckResult.pass);
      expect(answered.isAnswered, isTrue);
      expect(answered.id, item.id);
      expect(answered.inspectionId, item.inspectionId);
      expect(answered.label, item.label);
      expect(item.result, CheckResult.unanswered, reason: 'original unchanged');
    });

    test('notApplicable counts as answered', () {
      final answered = expectOk(item.answer(CheckResult.notApplicable));

      expect(answered.isAnswered, isTrue);
    });

    test('the note is trimmed', () {
      final answered = expectOk(
        item.answer(CheckResult.pass, note: '  Cleaned last week  '),
      );

      expect(answered.note, 'Cleaned last week');
    });

    test('a blank note is stored as null', () {
      final answered = expectOk(item.answer(CheckResult.pass, note: '   '));

      expect(answered.note, isNull);
    });

    test('fail requires a note explaining why', () {
      final failure = expectErr(item.answer(CheckResult.fail, note: ' '));

      expect(failure, isA<ValidationFailure>());
      expect(failure.message, 'Add a note explaining the failure.');
    });

    test('fail with a note is accepted', () {
      final answered = expectOk(
        item.answer(CheckResult.fail, note: 'Leaves blocking the downpipe'),
      );

      expect(answered.result, CheckResult.fail);
      expect(answered.note, 'Leaves blocking the downpipe');
    });

    test('answering with unanswered is rejected', () {
      final failure = expectErr(item.answer(CheckResult.unanswered));

      expect(failure.message, 'Choose pass, fail or not applicable.');
    });

    test('answering again replaces the previous answer and note', () {
      final first = expectOk(item.answer(CheckResult.fail, note: 'Blocked'));

      final second = expectOk(first.answer(CheckResult.pass));

      expect(second.result, CheckResult.pass);
      expect(second.note, isNull);
    });
  });

  group('equality', () {
    test('items with the same values are equal', () {
      const same = ChecklistItem(
        id: 'item-1',
        inspectionId: 'insp-1',
        label: 'Gutters are clear',
      );

      expect(same, item);
      expect(same.hashCode, item.hashCode);
    });

    test('any differing field makes them unequal', () {
      const variants = [
        ChecklistItem(
          id: 'x',
          inspectionId: 'insp-1',
          label: 'Gutters are clear',
        ),
        ChecklistItem(
          id: 'item-1',
          inspectionId: 'x',
          label: 'Gutters are clear',
        ),
        ChecklistItem(id: 'item-1', inspectionId: 'insp-1', label: 'x'),
        ChecklistItem(
          id: 'item-1',
          inspectionId: 'insp-1',
          label: 'Gutters are clear',
          result: CheckResult.pass,
        ),
        ChecklistItem(
          id: 'item-1',
          inspectionId: 'insp-1',
          label: 'Gutters are clear',
          note: 'x',
        ),
      ];

      for (final variant in variants) {
        expect(variant, isNot(item), reason: '$variant');
      }
    });

    test('toString shows the id, label and result', () {
      expect(
        item.toString(),
        'ChecklistItem(item-1, "Gutters are clear", unanswered)',
      );
    });
  });
}
