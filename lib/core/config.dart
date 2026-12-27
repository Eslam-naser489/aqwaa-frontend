import 'package:dio/dio.dart';

class AppConfig {
  static final bool mock = const bool.hasEnvironment('MOCK')
      ? const bool.fromEnvironment('MOCK')
      : true;
  static const baseUrl = 'https://fixture.invalid/';
}

enum Failure {
  credentials,
  duplicate,
  unknown,
  invalidCode,
  unavailable,
  blocked,
  invalid,
}

typedef Result<T> = ({T? value, Failure? error});

class ApiClient {
  final Dio dio;
  ApiClient({String baseUrl = AppConfig.baseUrl})
    : dio = Dio(
        BaseOptions(
          baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          followRedirects: false,
        ),
      ) {
    final uri = Uri.parse(baseUrl);
    if (uri.scheme != 'https' &&
        !(uri.scheme == 'http' &&
            const {
              'localhost',
              '127.0.0.1',
              '::1',
              '10.0.2.2',
            }.contains(uri.host))) {
      throw ArgumentError('Use HTTPS or a local development server.');
    }
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.uri.origin != uri.origin) {
            return handler.reject(DioException(requestOptions: options));
          }
          handler.next(options);
        },
      ),
    );
  }
  Failure mapError(DioException error) => switch (error.response?.statusCode) {
    400 => Failure.invalid,
    401 => Failure.credentials,
    403 => Failure.blocked,
    409 => Failure.duplicate,
    _ => Failure.unavailable,
  };
}
