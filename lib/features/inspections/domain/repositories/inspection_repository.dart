import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';

/// Stores inspections on the device. Everything here works offline.
abstract interface class InspectionRepository {
  /// All inspections, most recently updated first. Emits again on changes.
  Stream<List<Inspection>> watchInspections();

  Future<Inspection?> findInspection(String id);

  /// Creates the inspection, or updates it if the id already exists.
  Future<void> saveInspection(Inspection inspection);

  /// The inspection's checklist, in display order.
  Future<List<ChecklistItem>> checklistFor(String inspectionId);

  /// Replaces the whole checklist. The list order becomes the display order.
  Future<void> saveChecklist(String inspectionId, List<ChecklistItem> items);

  /// Saves the answer of one item that is already in a checklist.
  Future<void> saveAnswer(ChecklistItem item);

  Future<List<InspectionPhoto>> photosFor(String inspectionId);

  /// Adds the photo, or updates it if the id already exists.
  Future<void> savePhoto(InspectionPhoto photo);
}
