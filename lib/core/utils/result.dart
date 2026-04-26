import '../errors/failure.dart';

/// A tiny Result/Either for use-case return types so we don't lean on
/// exceptions for expected failures.
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>;
  const factory Result.err(Failure failure) = Err<T>;

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  T? get valueOrNull => switch (this) {
        Ok<T>(value: final v) => v,
        Err<T>() => null,
      };

  Failure? get failureOrNull => switch (this) {
        Err<T>(failure: final f) => f,
        Ok<T>() => null,
      };

  R when<R>({
    required R Function(T value) ok,
    required R Function(Failure failure) err,
  }) =>
      switch (this) {
        Ok<T>(value: final v) => ok(v),
        Err<T>(failure: final f) => err(f),
      };

  Result<R> map<R>(R Function(T) transform) => switch (this) {
        Ok<T>(value: final v) => Ok<R>(transform(v)),
        Err<T>(failure: final f) => Err<R>(f),
      };

  Future<Result<R>> mapAsync<R>(Future<R> Function(T) transform) async =>
      switch (this) {
        Ok<T>(value: final v) => Ok<R>(await transform(v)),
        Err<T>(failure: final f) => Err<R>(f),
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

/// Wraps an async operation that may throw into a [Result].
Future<Result<T>> runCatching<T>(
  Future<T> Function() fn, {
  Failure Function(Object error, StackTrace stack)? onError,
}) async {
  try {
    return Ok(await fn());
  } catch (e, st) {
    final failure = onError?.call(e, st) ?? UnknownFailure(e.toString(), e);
    return Err(failure);
  }
}
