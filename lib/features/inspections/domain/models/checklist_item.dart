import 'package:fieldsync/core/result.dart';
import 'package:meta/meta.dart';

enum CheckResult { unanswered, pass, fail, notApplicable }

/// One line of an inspection's checklist, e.g. "Gutters are clear".
///
/// An item starts [CheckResult.unanswered]. The inspector changes it only
/// through [answer], which enforces the rules: a failure must say what was
/// wrong, so whoever fixes it later knows what to look for.
@immutable
final class const ChecklistItem({
  required final String id,
  required final String inspectionId,
  required final String label,
  final CheckResult result = CheckResult.unanswered,
  final String? note,
}) {
  bool get isAnswered => result != CheckResult.unanswered;

  /// Records the inspector's answer, replacing any earlier answer and note.
  ///
  /// The note is trimmed, and a blank note is stored as `null`.
  Result<ChecklistItem> answer(CheckResult newResult, {String? note}) {
    if (newResult == CheckResult.unanswered) {
      return Err(ValidationFailure('Choose pass, fail or not applicable.'));
    }
    final cleanNote = switch (note?.trim()) {
      null || '' => null,
      final text => text,
    };
    if (newResult == CheckResult.fail && cleanNote == null) {
      return Err(ValidationFailure('Add a note explaining the failure.'));
    }

    return Ok(
      ChecklistItem(
        id: id,
        inspectionId: inspectionId,
        label: label,
        result: newResult,
        note: cleanNote,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChecklistItem &&
      other.id == id &&
      other.inspectionId == inspectionId &&
      other.label == label &&
      other.result == result &&
      other.note == note;

  @override
  int get hashCode => Object.hash(id, inspectionId, label, result, note);

  @override
  String toString() => 'ChecklistItem($id, "$label", ${result.name})';
}
