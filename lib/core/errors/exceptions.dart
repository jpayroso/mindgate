class AppException implements Exception {
  const AppException(this.message, [this.cause]);
  final String message;
  final Object? cause;
  @override
  String toString() => '$runtimeType($message)';
}

class NotAuthenticatedException extends AppException {
  const NotAuthenticatedException() : super('User is not authenticated');
}

class PlatformChannelException extends AppException {
  const PlatformChannelException(super.message, [super.cause]);
}

class StorageException extends AppException {
  const StorageException(super.message, [super.cause]);
}
