import 'package:fieldsync/core/result.dart';
import 'package:fieldsync/features/inspections/domain/models/checklist_item.dart';
import 'package:meta/meta.dart';

enum InspectionStatus { draft, completed }

/// A site inspection.
///
/// Immutable: every change returns a new [Inspection], so old copies held
/// by the UI or the sync engine never change under their feet.
///
/// - [id] is a UUID generated on the device, so an inspection can be created
///   offline, before the server has ever seen it.
/// - [serverVersion] is the last version the server confirmed (0 = never
///   synced). Local edits leave it alone; the sync engine compares it with
///   the server's version to detect conflicts.
/// - Times are passed in (`now`) instead of read from the clock, so tests
///   are predictable. Callers pass UTC.
@immutable
final class const Inspection({
  required final String id,
  required final String title,
  required final String site,
  required final DateTime createdAt,
  required final DateTime updatedAt,
  final InspectionStatus status = InspectionStatus.draft,
  final int serverVersion = 0,
}) {
  /// Starts a new draft inspection.
  ///
  /// Returns a [ValidationFailure] if [title] or [site] is blank. Leading
  /// and trailing spaces are removed.
  static Result<Inspection> create({
    required String id,
    required String title,
    required String site,
    required DateTime now,
  }) {
    final failure = checkTitle(title) ?? checkSite(site);
    if (failure != null) return Err(failure);

    return Ok(
      Inspection(
        id: id,
        title: title.trim(),
        site: site.trim(),
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  /// What is wrong with [title], or null if it is fine.
  ///
  /// Forms call this to show the message next to the field, so the rule and
  /// its wording live in one place.
  static ValidationFailure? checkTitle(String title) =>
      title.trim().isEmpty ? ValidationFailure('Title is required.') : null;

  /// What is wrong with [site], or null if it is fine.
  static ValidationFailure? checkSite(String site) =>
      site.trim().isEmpty ? ValidationFailure('Site is required.') : null;

  bool get isCompleted => status == InspectionStatus.completed;

  /// Gives the inspection a new title. Completed inspections are locked.
  Result<Inspection> rename(String newTitle, {required DateTime now}) {
    if (isCompleted) return Err(_lockedFailure);
    final failure = checkTitle(newTitle);
    if (failure != null) return Err(failure);

    return Ok(_copyWith(title: newTitle.trim(), updatedAt: now));
  }

  /// Marks the inspection as completed, which locks it against edits.
  ///
  /// [items] is this inspection's checklist, and every item must be answered
  /// first. An empty checklist is allowed (e.g. a photo-only inspection).
  /// Passing another inspection's items is a bug in the caller, so it
  /// throws instead of returning a [Failure].
  Result<Inspection> complete({
    required List<ChecklistItem> items,
    required DateTime now,
  }) {
    if (isCompleted) return Err(_lockedFailure);
    if (items.any((item) => item.inspectionId != id)) {
      throw ArgumentError('Some items belong to another inspection.', 'items');
    }
    if (!items.every((item) => item.isAnswered)) {
      return Err(
        ValidationFailure('Answer every checklist item before completing.'),
      );
    }

    return Ok(_copyWith(status: InspectionStatus.completed, updatedAt: now));
  }

  static final _lockedFailure = ValidationFailure(
    'This inspection is completed and can no longer be changed.',
  );

  // Private on purpose: outside code changes an inspection only through the
  // methods above, so the business rules can't be skipped. `updatedAt` is
  // required so no change can forget to record when it happened.
  Inspection _copyWith({
    required DateTime updatedAt,
    String? title,
    InspectionStatus? status,
  }) {
    return Inspection(
      id: id,
      title: title ?? this.title,
      site: site,
      createdAt: createdAt,
      updatedAt: updatedAt,
      status: status ?? this.status,
      serverVersion: serverVersion,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Inspection &&
      other.id == id &&
      other.title == title &&
      other.site == site &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.status == status &&
      other.serverVersion == serverVersion;

  @override
  int get hashCode =>
      Object.hash(id, title, site, createdAt, updatedAt, status, serverVersion);

  @override
  String toString() =>
      'Inspection($id, "$title", ${status.name}, v$serverVersion)';
}
