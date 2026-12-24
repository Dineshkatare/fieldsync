import 'package:fieldsync/core/result.dart';
import 'package:flutter_test/flutter_test.dart';

String describe(Result<int> result) => switch (result) {
  Ok(:final value) => 'ok $value',
  Err(failure: ValidationFailure(:final message)) => 'invalid: $message',
};

void main() {
  test('Ok carries the value', () {
    expect(describe(const Ok(42)), 'ok 42');
  });

  test('Err carries the failure and its message', () {
    expect(describe(Err(ValidationFailure('too short'))), 'invalid: too short');
  });
}
