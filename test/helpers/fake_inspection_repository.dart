import 'dart:async';

import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection.dart';
import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';
import 'package:fieldsync/features/inspections/domain/repositories/inspection_repository.dart';

/// Keeps everything in memory, so widget tests need no database.
class FakeInspectionRepository implements InspectionRepository {
  final Map<String, Inspection> inspections = {};
  final Map<String, List<ChecklistItem>> checklists = {};
  final StreamController<void> _changes = StreamController.broadcast();

  /// While true, every read and write fails like a broken disk would.
  bool failing = false;

  void _check() {
    if (failing) throw Exception('disk error');
  }

  @override
  Stream<List<Inspection>> watchInspections() async* {
    _check();
    yield inspections.values.toList();
    yield* _changes.stream.map((_) => inspections.values.toList());
  }

  @override
  Future<Inspection?> findInspection(String id) async {
    _check();
    return inspections[id];
  }

  @override
  Future<void> createInspection(
    Inspection inspection,
    List<ChecklistItem> items,
  ) async {
    _check();
    inspections[inspection.id] = inspection;
    checklists[inspection.id] = [...items];
    _changes.add(null);
  }

  @override
  Future<void> saveInspection(Inspection inspection) async {
    _check();
    inspections[inspection.id] = inspection;
    _changes.add(null);
  }

  @override
  Future<List<ChecklistItem>> checklistFor(String inspectionId) async {
    _check();
    return [...?checklists[inspectionId]];
  }

  @override
  Future<void> addChecklistItem(ChecklistItem item) async {
    _check();
    checklists[item.inspectionId]!.add(item);
  }

  @override
  Future<void> saveAnswer(ChecklistItem item) async {
    _check();
    final items = checklists[item.inspectionId]!;
    items[items.indexWhere((old) => old.id == item.id)] = item;
  }

  @override
  Future<void> saveChecklist(String inspectionId, List<ChecklistItem> items) =>
      throw UnimplementedError();

  @override
  Future<List<InspectionPhoto>> photosFor(String inspectionId) =>
      throw UnimplementedError();

  @override
  Future<void> savePhoto(InspectionPhoto photo) => throw UnimplementedError();
}
