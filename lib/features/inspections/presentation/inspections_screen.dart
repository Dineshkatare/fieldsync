import 'package:fieldsync/core/router/app_routes.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/inspection_providers.dart';
import 'package:fieldsync/features/inspections/presentation/widgets/message_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Home screen: every inspection on this device, newest change first.
class InspectionsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspections = ref.watch(inspectionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Inspections')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(AppRoutes.newInspection),
        icon: const Icon(Icons.add),
        label: const Text('New inspection'),
      ),
      body: switch (inspections) {
        AsyncValue(value: final list?) when list.isEmpty => const MessageView(
          icon: Icons.assignment_outlined,
          title: 'No inspections yet',
          message: 'Inspections you create will appear here.',
        ),
        AsyncValue(value: final list?) => ListView.builder(
          // Room to scroll the last row out from under the button.
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: list.length,
          itemBuilder: (context, index) => _InspectionTile(list[index]),
        ),
        AsyncError() => MessageView(
          icon: Icons.error_outline,
          title: "Couldn't load your inspections",
          message: "Something went wrong reading this device's storage.",
          onRetry: () => ref.invalidate(inspectionsProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _InspectionTile extends StatelessWidget {
  const new(this.inspection);

  final Inspection inspection;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(inspection.isCompleted ? Icons.task_alt : Icons.edit_note),
      title: Text(inspection.title),
      subtitle: Text(inspection.site),
      trailing: Text(inspection.isCompleted ? 'Completed' : 'Draft'),
      onTap: () => context.go(AppRoutes.inspection(inspection.id)),
    );
  }
}
