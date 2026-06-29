// cspell:disable
// ignore_for_file: one_member_abstracts
// ============================================================
// BASE USE CASE — Clean Architecture contract
// Every business logic operation extends one of these.
// ============================================================

/// Async use case with typed input params and output.
/// Pattern: UI → UseCase(params) → Repository → Result
abstract class UseCase<R, P> {
  Future<R> call(P params);
}

/// Async use case with no input parameters.
abstract class UseCaseNoParams<R> {
  Future<R> call();
}

/// Synchronous use case (for pure transformations).
abstract class SyncUseCase<R, P> {
  R call(P params);
}

/// Streaming use case — emits multiple values over time.
abstract class StreamUseCase<R, P> {
  Stream<R> call(P params);
}

/// Sentinel: use when a UseCase needs no input.
class NoParams {
  const NoParams();
}
