import 'package:material_ui/material_ui.dart';

/// Home screen. For now it only shows the empty state; the list of
/// inspections arrives with the data layer.
class InspectionsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Inspections')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.assignment_outlined, size: 48),
              const SizedBox(height: 16),
              Text('No inspections yet', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'Inspections you create will appear here.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
