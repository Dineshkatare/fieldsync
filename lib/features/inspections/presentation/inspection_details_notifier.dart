import 'package:fieldsync/core/result.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/repositories/inspection_repository.dart';
import 'package:fieldsync/features/inspections/inspection_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show AsyncNotifierProviderFamily;

typedef InspectionDetails = ({
  Inspection inspection,
  List<ChecklistItem> items,
});

/// One inspection with its checklist, or null if the id doesn't exist.
final AsyncNotifierProviderFamily<
  InspectionDetailsNotifier,
  InspectionDetails?,
  String
>
inspectionDetailsProvider = AsyncNotifierProvider.autoDispose.family(
  InspectionDetailsNotifier.new,
);

/// Loads and changes one inspection.
///
/// Every change is written to the database straight away, so nothing is lost
/// if the app is killed. The screen updates only after the write succeeded,
/// so it never shows something that wasn't saved.
///
/// Broken business rules come back as an [Err]. A failed write throws.
class InspectionDetailsNotifier extends AsyncNotifier<InspectionDetails?> {
  new(this.id);

  final String id;

  InspectionRepository get _repository =>
      ref.read(inspectionRepositoryProvider);

  @override
  Future<InspectionDetails?> build() async {
    final repository = ref.watch(inspectionRepositoryProvider);
    final inspection = await repository.findInspection(id);
    if (inspection == null) return null;
    return (inspection: inspection, items: await repository.checklistFor(id));
  }

  Future<Result<Inspection>> rename(String title) => _saveInspection(
    _loaded.inspection.rename(title, now: ref.read(clockProvider)()),
  );

  Future<Result<Inspection>> complete() => _saveInspection(
    _loaded.inspection.complete(
      items: _loaded.items,
      now: ref.read(clockProvider)(),
    ),
  );

  Future<Result<ChecklistItem>> answer(
    ChecklistItem item,
    CheckResult result, {
    String? note,
  }) async {
    _checkNotCompleted();
    final answered = item.answer(result, note: note);
    if (answered case Ok(:final value)) {
      await _repository.saveAnswer(value);
      _update(
        (details) => (
          inspection: details.inspection,
          items: [
            for (final old in details.items)
              if (old.id == value.id) value else old,
          ],
        ),
      );
    }
    return answered;
  }

  Future<void> addItem(String label) async {
    _checkNotCompleted();
    final item = ChecklistItem(
      id: ref.read(newIdProvider)(),
      inspectionId: id,
      label: label.trim(),
    );
    await _repository.addChecklistItem(item);
    _update(
      (details) =>
          (inspection: details.inspection, items: [...details.items, item]),
    );
  }

  Future<Result<Inspection>> _saveInspection(Result<Inspection> result) async {
    if (result case Ok(:final value)) {
      await _repository.saveInspection(value);
      _update((details) => (inspection: value, items: details.items));
    }
    return result;
  }

  InspectionDetails get _loaded =>
      state.value ?? (throw StateError('Inspection $id is not loaded.'));

  // The screen hides these actions once the inspection is completed, so
  // getting here is a bug in the UI, not something to tell the user.
  void _checkNotCompleted() {
    if (_loaded.inspection.isCompleted) {
      throw StateError('Inspection $id is completed and cannot be changed.');
    }
  }

  /// Applies [change] to the newest state, because another change may have
  /// finished while this one was being written.
  void _update(InspectionDetails Function(InspectionDetails) change) {
    // The user may have left the screen during the write.
    if (ref.mounted) state = AsyncData(change(_loaded));
  }
}
