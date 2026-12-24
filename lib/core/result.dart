/// Why an operation failed, in a way the caller is expected to handle.
///
/// `sealed` means every subtype is declared in this file, so a `switch` over
/// a [Failure] is checked by the compiler: adding a new kind of failure
/// breaks every switch that forgot to handle it.
sealed class Failure(final String message);

/// Input broke a business rule, e.g. an empty title.
final class ValidationFailure(super.message) extends Failure;

/// The outcome of an operation that can fail in an expected way.
///
/// Return a [Result] instead of throwing when the caller must decide what to
/// do with the failure (show a message, retry later). Programming errors,
/// like a broken invariant, should still throw.
sealed class Result<T> {
  const new();
}

final class const Ok<T>(final T value) extends Result<T>;

final class const Err<T>(final Failure failure) extends Result<T>;
