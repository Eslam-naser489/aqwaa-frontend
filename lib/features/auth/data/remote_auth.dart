import 'package:dio/dio.dart';

import '../../../core/config.dart';
import '../domain/auth.dart';

class RemoteAuth implements AuthRepository {
  final ApiClient client;
  RemoteAuth(this.client);
  Dio get api => client.dio;
  Future<Result<Account>> _call(
    Future<Response> Function() request, {
    bool signIn = false,
  }) async {
    try {
      final data = (await request()).data as Map<String, dynamic>;
      final account = Account.fromJson(data);
      if (signIn) {
        final token = data['token'] as String;
        api.options.headers['Authorization'] = 'Bearer $token';
      }
      return (value: account, error: null);
    } on DioException catch (e) {
      return (
        value: null,
        error: e.response?.statusCode == 404
            ? Failure.unknown
            : client.mapError(e),
      );
    }
  }

  @override
  Future<Result<Account>> login(String email, String password) => _call(
    () => api.post(
      'fixture/in',
      data: {'email': email.trim(), 'password': password},
    ),
    signIn: true,
  );
  @override
  Future<Result<Account>> register(Account account, String password) => _call(
    () => api.post(
      'fixture/new',
      data: {
        'name': account.name,
        'phone': account.phone,
        'email': account.email,
        'role': account.role.name,
        'password': password,
      },
    ),
    signIn: true,
  );
  @override
  Future<Result<Account>> save(Account a) => _call(
    () => api.put(
      'fixture/self',
      data: {
        'name': a.name,
        'phone': a.phone,
        'stage': a.stage?.name,
        'track': a.track?.name,
      },
    ),
  );
  String? _flow;

  Future<Uri?> socialStart(String provider) async {
    socialCancel();
    if (!const {'google', 'apple'}.contains(provider)) return null;
    try {
      final response = await api.post<Map<String, dynamic>>(
        'fixture/$provider/open',
      );
      final url = Uri.parse(response.data!['url'] as String);
      if (url.scheme != 'https' ||
          url.origin != Uri.parse(api.options.baseUrl).origin ||
          url.userInfo.isNotEmpty ||
          !url.path.startsWith('/fixture/return/')) {
        return null;
      }
      _flow = response.data!['secret'] as String;
      return url;
    } on DioException catch (e) {
      if (e.response?.statusCode == 503) return null;
      rethrow;
    }
  }

  void socialCancel() {
    _flow = null;
  }

  Future<Result<Account>> socialFinish(
    String code,
    Signup? signup,
    String name,
    String phone,
  ) async {
    final secret = _flow;
    if (secret == null) return (value: null, error: Failure.invalidCode);
    final result = await _call(
      () => api.post(
        'fixture/exchange',
        data: {
          'secret': secret,
          'code': code.trim(),
          'role': signup?.role.name,
          'name': name.trim(),
          'phone': phone.trim(),
        },
      ),
      signIn: true,
    );
    if (result.error == Failure.credentials) {
      return (value: null, error: Failure.invalidCode);
    }
    if (result.error == null) socialCancel();
    return result;
  }

  Future<Result<Account>> current() => _call(() => api.get('fixture/self'));
  Future<void> logout() async {
    socialCancel();
    final token = api.options.headers.remove('Authorization');
    if (token == null) return;
    try {
      await api.post(
        'fixture/out',
        options: Options(headers: {'Authorization': token}),
      );
    } on DioException {
      // Local credentials are discarded even when the server cannot be reached.
      return;
    }
  }

  @override
  Future<Result<Account>> demo(Role role) async =>
      (value: null, error: Failure.blocked);
  @override
  Future<Result<bool>> requestCode(String email) async =>
      (value: null, error: Failure.unavailable);
  @override
  Future<Result<bool>> reset(
    String email,
    String code,
    String password,
  ) async => (value: null, error: Failure.unavailable);
}
