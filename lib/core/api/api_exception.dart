class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  const ApiException({
    required this.message,
    this.statusCode,
    this.data,
  });

  factory ApiException.badRequest([String message = 'Bad request.']) {
    return ApiException(message: message, statusCode: 400);
  }
  factory ApiException.unauthorized(
    [String message = 'Unauthorized request.']
  ) {
    return ApiException(message: message, statusCode: 401);
  }

  factory ApiException.forbidden(
    [String message = 'You do not have permission to do this.']
  ) {
    return ApiException(message: message, statusCode: 403);
  }

  factory ApiException.notFound(
    [String message = 'Requested resource was not found.']
  ) {
    return ApiException(message: message, statusCode: 404);
  }

  factory ApiException.validation(
    [String message = 'Invalid request data.']
  ) {
    return ApiException(message: message, statusCode: 422);
  }

  factory ApiException.server(
    [String message = 'Server error. Please try again later.']
  ) {
    return ApiException(message: message, statusCode: 500);
  }

  factory ApiException.network(
    [String message = 'Network request failed. Check your internet connection.']
  ) {
    return ApiException(message: message);
  }

  factory ApiException.timeout(
    [String message = 'Request timed out. Please try again.']
  ) {
    return ApiException(message: message);
  }

  factory ApiException.unknown([String message = 'Something went wrong.']) {
    return ApiException(message: message);
  }

  @override
  String toString() => message;
}