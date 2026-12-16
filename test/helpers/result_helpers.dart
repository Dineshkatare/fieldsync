import 'package:fieldsync/core/result.dart';
import 'package:flutter_test/flutter_test.dart';

/// Returns the value inside an [Ok], or fails the test with the reason.
T expectOk<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => fail('Expected Ok, got Err: ${failure.message}'),
};

/// Returns the [Failure] inside an [Err], or fails the test.
Failure expectErr<T>(Result<T> result) => switch (result) {
  Err(:final failure) => failure,
  Ok(:final value) => fail('Expected Err, got Ok: $value'),
};
