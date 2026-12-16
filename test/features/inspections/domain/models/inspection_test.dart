import 'package:fieldsync/core/result.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/result_helpers.dart';

void main() {
  final created = DateTime.utc(2026, 12, 16, 9);
  final later = DateTime.utc(2026, 12, 16, 10);

  Inspection draft() => expectOk(
    Inspection.create(
      id: 'insp-1',
      title: 'Roof check',
      site: '12 Harbour Rd',
      now: created,
    ),
  );

  group('create', () {
    test('returns a trimmed draft that has never been synced', () {
      final inspection = expectOk(
        Inspection.create(
          id: 'insp-1',
          title: '  Roof check ',
          site: ' 12 Harbour Rd ',
          now: created,
        ),
      );

      expect(inspection.title, 'Roof check');
      expect(inspection.site, '12 Harbour Rd');
      expect(inspection.status, InspectionStatus.draft);
      expect(inspection.createdAt, created);
      expect(inspection.updatedAt, created);
      expect(inspection.serverVersion, 0);
    });

    test('fails when the title is blank', () {
      final failure = expectErr(
        Inspection.create(id: 'i', title: '   ', site: 'Site', now: created),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.message, 'Title is required.');
    });

    test('fails when the site is blank', () {
      final failure = expectErr(
        Inspection.create(id: 'i', title: 'Title', site: '', now: created),
      );

      expect(failure.message, 'Site is required.');
    });
  });

  group('rename', () {
    test('changes the title and updatedAt, keeps everything else', () {
      final original = draft();

      final renamed = expectOk(original.rename(' Roof + gutters ', now: later));

      expect(renamed.title, 'Roof + gutters');
      expect(renamed.updatedAt, later);
      expect(renamed.createdAt, original.createdAt);
      expect(renamed.id, original.id);
      expect(original.title, 'Roof check', reason: 'original is unchanged');
    });

    test('fails when the new title is blank', () {
      expect(
        expectErr(draft().rename('', now: later)),
        isA<ValidationFailure>(),
      );
    });

    test('fails when the inspection is completed', () {
      final completed = expectOk(draft().complete(now: later));

      expect(
        expectErr(completed.rename('New', now: later)).message,
        contains('completed'),
      );
    });
  });

  group('complete', () {
    test('marks the inspection completed and updates updatedAt', () {
      final completed = expectOk(draft().complete(now: later));

      expect(completed.isCompleted, isTrue);
      expect(completed.updatedAt, later);
    });

    test('fails when it is already completed', () {
      final completed = expectOk(draft().complete(now: later));

      expect(
        expectErr(completed.complete(now: later)),
        isA<ValidationFailure>(),
      );
    });
  });

  group('equality', () {
    Inspection base() => Inspection(
      id: 'a',
      title: 't',
      site: 's',
      createdAt: created,
      updatedAt: created,
    );

    test('inspections with the same values are equal', () {
      expect(base(), base());
      expect(base().hashCode, base().hashCode);
    });

    // Guards the hand-written ==: if a new field is added but forgotten in
    // operator ==, the matching line here fails.
    test('any differing field makes them unequal', () {
      final variants = [
        Inspection(
          id: 'b',
          title: 't',
          site: 's',
          createdAt: created,
          updatedAt: created,
        ),
        Inspection(
          id: 'a',
          title: 'x',
          site: 's',
          createdAt: created,
          updatedAt: created,
        ),
        Inspection(
          id: 'a',
          title: 't',
          site: 'x',
          createdAt: created,
          updatedAt: created,
        ),
        Inspection(
          id: 'a',
          title: 't',
          site: 's',
          createdAt: later,
          updatedAt: created,
        ),
        Inspection(
          id: 'a',
          title: 't',
          site: 's',
          createdAt: created,
          updatedAt: later,
        ),
        Inspection(
          id: 'a',
          title: 't',
          site: 's',
          createdAt: created,
          updatedAt: created,
          status: InspectionStatus.completed,
        ),
        Inspection(
          id: 'a',
          title: 't',
          site: 's',
          createdAt: created,
          updatedAt: created,
          serverVersion: 3,
        ),
      ];

      for (final variant in variants) {
        expect(variant, isNot(base()), reason: '$variant');
      }
    });

    test('toString shows the id, title, status and version', () {
      expect(base().toString(), 'Inspection(a, "t", draft, v0)');
    });
  });
}
