import 'package:fieldsync/core/result.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/presentation/inspection_details_notifier.dart';
import 'package:fieldsync/features/inspections/presentation/widgets/checklist_item_card.dart';
import 'package:fieldsync/features/inspections/presentation/widgets/message_view.dart';
import 'package:fieldsync/features/inspections/presentation/widgets/text_prompt_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows one inspection and lets the inspector work through its checklist.
/// There is no save button: each change is stored as soon as it is made.
class InspectionDetailsScreen extends ConsumerWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(inspectionDetailsProvider(id))) {
      AsyncValue(value: final details?) => _DetailsView(details),
      AsyncError() => _messageScaffold(
        MessageView(
          icon: Icons.error_outline,
          title: "Couldn't load this inspection",
          message: "Something went wrong reading this device's storage.",
          onRetry: () => ref.invalidate(inspectionDetailsProvider(id)),
        ),
      ),
      AsyncData() => _messageScaffold(
        const MessageView(
          icon: Icons.search_off,
          title: 'Inspection not found',
          message: 'It may have been removed from this device.',
        ),
      ),
      _ => _messageScaffold(const Center(child: CircularProgressIndicator())),
    };
  }

  static Widget _messageScaffold(Widget body) => Scaffold(
    appBar: AppBar(title: const Text('Inspection')),
    body: body,
  );
}

class _DetailsView extends ConsumerWidget {
  const new(this.details);

  final InspectionDetails details;

  Inspection get _inspection => details.inspection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final locked = _inspection.isCompleted;
    final answered = details.items.where((item) => item.isAnswered).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(_inspection.title),
        actions: [
          if (!locked)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Rename',
              onPressed: () => _rename(context, ref),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_inspection.site, style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            locked
                ? 'Completed. This inspection can no longer be changed.'
                : 'Draft. $answered of ${details.items.length} items answered.',
          ),
          const SizedBox(height: 16),
          for (final item in details.items)
            ChecklistItemCard(
              key: ValueKey(item.id),
              item: item,
              onAnswer: locked
                  ? null
                  : (result) => _answer(context, ref, item, result),
            ),
          if (!locked) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _addItem(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => _save(context, () => _notifier(ref).complete()),
              child: const Text('Complete inspection'),
            ),
          ],
        ],
      ),
    );
  }

  InspectionDetailsNotifier _notifier(WidgetRef ref) =>
      ref.read(inspectionDetailsProvider(_inspection.id).notifier);

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final title = await showTextPrompt(
      context,
      title: 'Rename inspection',
      label: 'Title',
      initialText: _inspection.title,
      validate: (text) => Inspection.checkTitle(text)?.message,
    );
    if (title == null || !context.mounted) return;
    await _save(context, () => _notifier(ref).rename(title));
  }

  Future<void> _addItem(BuildContext context, WidgetRef ref) async {
    final label = await showTextPrompt(
      context,
      title: 'Add item',
      label: 'What to check',
      validate: (text) =>
          text.trim().isEmpty ? 'Describe what to check.' : null,
    );
    if (label == null || !context.mounted) return;
    await _save(context, () async {
      await _notifier(ref).addItem(label);
      return null;
    });
  }

  Future<void> _answer(
    BuildContext context,
    WidgetRef ref,
    ChecklistItem item,
    CheckResult result,
  ) async {
    String? note;
    if (result == CheckResult.fail) {
      note = await showTextPrompt(
        context,
        title: 'What is wrong?',
        label: 'Note',
        initialText: item.note ?? '',
        // Ask the domain model, so the "a failure needs a note" rule isn't
        // repeated here.
        validate: (text) => switch (item.answer(result, note: text)) {
          Ok() => null,
          Err(:final failure) => failure.message,
        },
      );
      if (note == null || !context.mounted) return;
    }
    await _save(context, () => _notifier(ref).answer(item, result, note: note));
  }

  /// Runs [change] and tells the user if it was refused or not saved.
  Future<void> _save(
    BuildContext context,
    Future<Result<Object>?> Function() change,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    String? problem;
    try {
      if (await change() case Err(:final failure)) problem = failure.message;
    } on Exception {
      problem = "Couldn't save the change. Try again.";
    }
    if (problem != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(problem)));
    }
  }
}
