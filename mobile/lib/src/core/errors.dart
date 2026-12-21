import '../models/exam.dart';

class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthException extends AppException {
  const AuthException(super.message, {super.statusCode});
}

class NotFoundException extends AppException {
  const NotFoundException(super.message) : super(statusCode: 404);
}

class NetworkException extends AppException {
  const NetworkException(super.message);
}

class ImportValidationException extends AppException {
  const ImportValidationException({
    required String message,
    required this.errors,
    int? statusCode = 422,
  }) : super(message, statusCode: statusCode);

  final List<ImportErrorDetail> errors;
}
