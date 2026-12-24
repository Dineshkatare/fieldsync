import 'package:fieldsync/features/inspections/domain/models/inspection_photo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const photo = InspectionPhoto(
    id: 'photo-1',
    inspectionId: 'insp-1',
    localPath: '/photos/photo-1.jpg',
  );

  test('a new photo is pending and has no remote key', () {
    expect(photo.uploadState, UploadState.pending);
    expect(photo.remoteKey, isNull);
  });

  group('upload flow', () {
    test('pending → uploading → uploaded sets the remote key', () {
      final uploading = photo.startUpload();
      final uploaded = uploading.markUploaded('insp-1/photo-1.jpg');

      expect(uploading.uploadState, UploadState.uploading);
      expect(uploaded.uploadState, UploadState.uploaded);
      expect(uploaded.remoteKey, 'insp-1/photo-1.jpg');
      expect(uploaded.id, photo.id);
      expect(uploaded.inspectionId, photo.inspectionId);
      expect(uploaded.localPath, photo.localPath);
    });

    test('a failed upload can be retried', () {
      final failed = photo.startUpload().markFailed();
      final retrying = failed.startUpload();

      expect(failed.uploadState, UploadState.failed);
      expect(failed.remoteKey, isNull);
      expect(retrying.uploadState, UploadState.uploading);
    });
  });

  group('moves the diagram does not allow throw a StateError', () {
    final uploading = photo.startUpload();
    final uploaded = uploading.markUploaded('key');

    test('uploaded or failed before the upload started', () {
      expect(() => photo.markUploaded('key'), throwsStateError);
      expect(photo.markFailed, throwsStateError);
    });

    test('starting an upload that is already running', () {
      expect(uploading.startUpload, throwsStateError);
    });

    test('anything after the photo is uploaded', () {
      expect(uploaded.startUpload, throwsStateError);
      expect(uploaded.markFailed, throwsStateError);
      expect(() => uploaded.markUploaded('other'), throwsStateError);
    });

    test('the error names the photo and both states', () {
      expect(
        uploaded.startUpload,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'Photo photo-1 cannot go from uploaded to uploading.',
          ),
        ),
      );
    });
  });

  test('remoteKey without the uploaded state is rejected', () {
    expect(
      () => InspectionPhoto(
        id: 'p',
        inspectionId: 'i',
        localPath: '/p.jpg',
        remoteKey: 'key',
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  group('equality', () {
    test('photos with the same values are equal', () {
      const same = InspectionPhoto(
        id: 'photo-1',
        inspectionId: 'insp-1',
        localPath: '/photos/photo-1.jpg',
      );

      expect(same, photo);
      expect(same.hashCode, photo.hashCode);
    });

    test('any differing field makes them unequal', () {
      const variants = [
        InspectionPhoto(
          id: 'x',
          inspectionId: 'insp-1',
          localPath: '/photos/photo-1.jpg',
        ),
        InspectionPhoto(
          id: 'photo-1',
          inspectionId: 'x',
          localPath: '/photos/photo-1.jpg',
        ),
        InspectionPhoto(id: 'photo-1', inspectionId: 'insp-1', localPath: 'x'),
        InspectionPhoto(
          id: 'photo-1',
          inspectionId: 'insp-1',
          localPath: '/photos/photo-1.jpg',
          uploadState: UploadState.failed,
        ),
      ];

      for (final variant in variants) {
        expect(variant, isNot(photo), reason: '$variant');
      }
    });

    // remoteKey can only differ between uploaded photos, so it gets its own
    // check.
    test('uploaded photos with different remote keys are unequal', () {
      final uploading = photo.startUpload();

      expect(uploading.markUploaded('a'), isNot(uploading.markUploaded('b')));
    });

    test('toString shows the id and upload state', () {
      expect(photo.toString(), 'InspectionPhoto(photo-1, pending)');
    });
  });
}
