/// Sealed base class for all domain-level failures in NovaPOS.
/// Instead of raw exceptions, every repository/use-case wraps errors in these types.
sealed class AppFailure {
  final String message;
  const AppFailure(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// Database read/write failures (SQLite errors, missing tables, etc.)
class DatabaseFailure extends AppFailure {
  const DatabaseFailure(super.message);
}

/// Authentication / authorization failures
class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

/// Input validation errors (empty cart, insufficient payment, etc.)
class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

/// Network / sync errors
class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}

/// Printer-related failures
class PrinterFailure extends AppFailure {
  const PrinterFailure(super.message);
}

/// Unknown / unexpected errors
class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message);
}

/// Converts any raw [Exception] or [Error] to an [AppFailure].
AppFailure mapExceptionToFailure(Object e) {
  if (e is AppFailure) return e;
  final msg = e.toString();
  if (msg.contains('SQLITE') || msg.contains('database')) {
    return DatabaseFailure(msg);
  }
  if (msg.contains('network') || msg.contains('SocketException')) {
    return NetworkFailure(msg);
  }
  return UnknownFailure(msg);
}
