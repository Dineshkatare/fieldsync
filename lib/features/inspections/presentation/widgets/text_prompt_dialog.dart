import 'package:material_ui/material_ui.dart';

/// Asks for one piece of text. Returns null if the user cancels.
///
/// The dialog stays open until [validate] returns null for the entered text.
Future<String?> showTextPrompt(
  BuildContext context, {
  required String title,
  required String label,
  required String? Function(String text) validate,
  String initialText = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _TextPromptDialog(
    title: title,
    label: label,
    validate: validate,
    initialText: initialText,
  ),
);

class _TextPromptDialog extends StatefulWidget {
  const new({
    required this.title,
    required this.label,
    required this.validate,
    required this.initialText,
  });

  final String title;
  final String label;
  final String? Function(String text) validate;
  final String initialText;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: widget.label),
          validator: (text) => widget.validate(text ?? ''),
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
