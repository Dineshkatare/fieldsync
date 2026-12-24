import 'package:meta/meta.dart';

/// Where a photo is in its trip from the device to the server.
///
/// ```text
/// pending ──► uploading ──► uploaded
///                ▲   │
///                │   ▼
///               failed
/// ```
enum UploadState { pending, uploading, uploaded, failed }

/// A photo taken during an inspection.
///
/// The file is saved on the device first ([localPath]) and uploaded later by
/// the sync engine, so taking a photo never waits for the network.
/// [remoteKey] is the server's storage key for the file. It is set exactly
/// when the photo is [UploadState.uploaded].
///
/// Only the sync engine moves a photo between states. A move the diagram
/// above doesn't allow is a bug in our code, not a user mistake, so it
/// throws a [StateError] instead of returning a `Result`.
@immutable
final class const InspectionPhoto({
  required final String id,
  required final String inspectionId,
  required final String localPath,
  final UploadState uploadState = UploadState.pending,
  final String? remoteKey,
}) {
  this
    : assert(
        (uploadState == UploadState.uploaded) == (remoteKey != null),
        'remoteKey must be set exactly when the photo is uploaded.',
      );

  /// The sync engine starts sending the file. Also used to retry a failure.
  InspectionPhoto startUpload() => _moveTo(
    UploadState.uploading,
    allowedFrom: const {UploadState.pending, UploadState.failed},
  );

  /// The server stored the file under [remoteKey].
  InspectionPhoto markUploaded(String remoteKey) => _moveTo(
    UploadState.uploaded,
    allowedFrom: const {UploadState.uploading},
    remoteKey: remoteKey,
  );

  /// The upload failed. The photo stays on the device and can be retried.
  InspectionPhoto markFailed() =>
      _moveTo(UploadState.failed, allowedFrom: const {UploadState.uploading});

  InspectionPhoto _moveTo(
    UploadState next, {
    required Set<UploadState> allowedFrom,
    String? remoteKey,
  }) {
    if (!allowedFrom.contains(uploadState)) {
      throw StateError(
        'Photo $id cannot go from ${uploadState.name} to ${next.name}.',
      );
    }

    return InspectionPhoto(
      id: id,
      inspectionId: inspectionId,
      localPath: localPath,
      uploadState: next,
      remoteKey: remoteKey,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is InspectionPhoto &&
      other.id == id &&
      other.inspectionId == inspectionId &&
      other.localPath == localPath &&
      other.uploadState == uploadState &&
      other.remoteKey == remoteKey;

  @override
  int get hashCode =>
      Object.hash(id, inspectionId, localPath, uploadState, remoteKey);

  @override
  String toString() => 'InspectionPhoto($id, ${uploadState.name})';
}
