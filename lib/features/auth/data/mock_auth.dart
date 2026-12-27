import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/config.dart';
import '../domain/auth.dart';

class MockAuthRepository implements AuthRepository {
  bool Function(String)? allowed;
  void Function(Account)? onSave;
  String? Function(String)? directoryName;
  Account _account(String email) {
    final user = _people[email] ?? (throw Failure.unavailable);
    final name = directoryName?.call(email);
    if (name == null || name == user.name) return user;
    return _people[email] = Account(
      name,
      email,
      user.phone,
      user.role,
      stage: user.stage,
      track: user.track,
    );
  }

  bool Function(Account)? permitSignup;
  void Function(Account)? registered;
  final _people = <String, Account>{};
  final _passwords = <String, String>{};
  String? _pending;
  MockAuthRepository(Iterable<Account> seeds) {
    for (final user in seeds) {
      _people[user.email] = user;
      _passwords[user.email] = 'Aqwaa123';
    }
  }
  static Future<MockAuthRepository> load() async {
    final json = jsonDecode(
      await rootBundle.loadString('assets/data/users.json'),
    ) as List;
    return MockAuthRepository(json.map((row) => Account.fromJson(row)));
  }

  Future<Result<T>> _run<T>(T Function() action) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    try {
      return (value: action(), error: null);
    } on Failure catch (e) {
      return (value: null, error: e);
    }
  }

  @override
  Future<Result<Account>> login(String email, String password) => _run(() {
    if (_passwords[email] != password) throw Failure.credentials;
    if (allowed?.call(email) == false) throw Failure.blocked;
    return _account(email);
  });
  @override
  Future<Result<Account>> demo(Role role) => _run(() {
    final email = '${role.name}@aqwaa.test';
    if (allowed?.call(email) == false) throw Failure.blocked;
    return _account(email);
  });
  @override
  Future<Result<Account>> register(Account account, String password) =>
      _run(() {
        if (!Signup.permits(account.role)) throw Failure.credentials;
        if (_people.containsKey(account.email)) throw Failure.duplicate;
        if (permitSignup?.call(account) == false) throw Failure.blocked;
        registered?.call(account);
        _passwords[account.email] = password;
        return _people[account.email] = account;
      });
  @override
  Future<Result<bool>> requestCode(String email) => _run(() {
    if (!_people.containsKey(email)) throw Failure.unknown;
    _pending = email;
    return true;
  });
  @override
  Future<Result<bool>> reset(String email, String code, String password) =>
      _run(() {
        if (_pending != email || code != '123456') throw Failure.invalidCode;
        _passwords[email] = password;
        _pending = null;
        return true;
      });
  @override
  Future<Result<Account>> save(Account account) => _run(() {
    if (_people[account.email]?.role != account.role ||
        allowed?.call(account.email) == false) {
      throw Failure.blocked;
    }
    onSave?.call(account);
    return _people[account.email] = account;
  });
}
