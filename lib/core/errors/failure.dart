import 'package:equatable/equatable.dart';

/// Domain-level, user-presentable error.
sealed class Failure extends Equatable {
  const Failure(this.message, [this.cause]);
  final String message;
  final Object? cause;

  @override
  List<Object?> get props => [runtimeType, message];
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong', super.cause]);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Network unavailable', super.cause]);
}

class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Authentication failed', super.cause]);
}

class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Local storage error', super.cause]);
}

class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Permission not granted', super.cause]);
}

class PlatformFailure extends Failure {
  const PlatformFailure([super.message = 'Platform channel error', super.cause]);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, [super.cause]);
}
