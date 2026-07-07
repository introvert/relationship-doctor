/// A typed error thrown when the API returns a non-null `error` envelope or a
/// transport-level failure occurs.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.code,
    this.statusCode,
    this.details,
  });

  final String message;
  final String? code;
  final int? statusCode;
  final Object? details;

  /// True when the failure is an authentication problem the app should react to
  /// by signing the user out / redirecting to auth.
  bool get isUnauthorized => statusCode == 401 || code == 'unauthorized';

  @override
  String toString() => 'ApiException($code, $statusCode): $message';
}
