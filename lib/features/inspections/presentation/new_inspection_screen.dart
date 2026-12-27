import 'package:fieldsync/core/result.dart';
import 'package:fieldsync/core/router/app_routes.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/inspection_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Form for a new inspection: title, site and the checklist to work through.
class NewInspectionScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<NewInspectionScreen> createState() =>
      _NewInspectionScreenState();
}

class _NewInspectionScreenState extends ConsumerState<NewInspectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _site = TextEditingController();
  final _newItem = TextEditingController();
  final _newItemFocus = FocusNode();
  final List<String> _itemLabels = [];
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _site.dispose();
    _newItem.dispose();
    _newItemFocus.dispose();
    super.dispose();
  }

  void _addItem() {
    final label = _newItem.text.trim();
    if (label.isEmpty) return;
    setState(() {
      _itemLabels.add(label);
      _newItem.clear();
    });
    // Ready for the next item without another tap.
    _newItemFocus.requestFocus();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final newId = ref.read(newIdProvider);
    final created = Inspection.create(
      id: newId(),
      title: _title.text,
      site: _site.text,
      now: ref.read(clockProvider)(),
    );
    switch (created) {
      case Err(:final failure):
        _showMessage(failure.message);
      case Ok(value: final inspection):
        // Text still in the item field counts too: the user typed it.
        final lastLabel = _newItem.text.trim();
        final items = [
          for (final label in [
            ..._itemLabels,
            if (lastLabel.isNotEmpty) lastLabel,
          ])
            ChecklistItem(
              id: newId(),
              inspectionId: inspection.id,
              label: label,
            ),
        ];
        await _store(inspection, items);
    }
  }

  Future<void> _store(Inspection inspection, List<ChecklistItem> items) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(inspectionRepositoryProvider)
          .createInspection(inspection, items);
      if (mounted) context.go(AppRoutes.inspection(inspection.id));
    } on Exception {
      // The form keeps its text, so the user can simply try again.
      if (mounted) {
        setState(() => _saving = false);
        _showMessage("Couldn't save the inspection. Try again.");
      }
    }
  }

  void _showMessage(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New inspection')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (text) => Inspection.checkTitle(text ?? '')?.message,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _site,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Site'),
              validator: (text) => Inspection.checkSite(text ?? '')?.message,
            ),
            const SizedBox(height: 32),
            Text('Checklist', style: Theme.of(context).textTheme.titleMedium),
            // In a Column of their own, so the text field below keeps its place
            // in the ListView. If it moved, Flutter would rebuild it from
            // scratch and it would lose the keyboard after every added item.
            Column(
              children: [
                for (final (index, label) in _itemLabels.indexed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Remove "$label"',
                      onPressed: () =>
                          setState(() => _itemLabels.removeAt(index)),
                    ),
                  ),
              ],
            ),
            TextField(
              controller: _newItem,
              focusNode: _newItemFocus,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Add an item to check',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: 'Add item',
                  onPressed: _addItem,
                ),
              ),
              onSubmitted: (_) => _addItem(),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Create inspection'),
            ),
          ],
        ),
      ),
    );
  }
}
