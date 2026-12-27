import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:material_ui/material_ui.dart';

/// One checklist item with its pass / fail / N/A choice.
class ChecklistItemCard extends StatelessWidget {
  const new({required this.item, required this.onAnswer, super.key});

  final ChecklistItem item;

  /// Called with the inspector's choice. Null makes the card read-only.
  final ValueChanged<CheckResult>? onAnswer;

  @override
  Widget build(BuildContext context) {
    final onAnswer = this.onAnswer;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.label, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<CheckResult>(
              // Nothing is selected until the item is answered.
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(value: CheckResult.pass, label: Text('Pass')),
                ButtonSegment(value: CheckResult.fail, label: Text('Fail')),
                ButtonSegment(
                  value: CheckResult.notApplicable,
                  label: Text('N/A'),
                ),
              ],
              selected: {if (item.isAnswered) item.result},
              onSelectionChanged: onAnswer == null
                  ? null
                  // Tapping the current answer reports an empty set. Answer
                  // it again: for a failure, that reopens the note.
                  : (selection) =>
                        onAnswer(selection.firstOrNull ?? item.result),
            ),
            if (item.note case final note?) ...[
              const SizedBox(height: 8),
              Text('Note: $note'),
            ],
          ],
        ),
      ),
    );
  }
}
