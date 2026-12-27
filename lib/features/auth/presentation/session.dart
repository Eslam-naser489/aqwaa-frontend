import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config.dart';
import '../data/mock_auth.dart';
import '../data/remote_auth.dart';

import 'dart:async';

import '../domain/auth.dart';
import '../../school/providers.dart';

final sessionProvider = ChangeNotifierProvider((ref) {
  final session = Session();
  session.loadAuth = () async {
    final school = await ref.read(schoolProvider.future);
    if (!AppConfig.mock) {
      final auth = RemoteAuth(ApiClient());
      session.remote = auth;
      session.sync = school.syncRemote;
      session.canOpenSections = (a) => switch (a.role) {
        Role.admin => true,
        Role.teacher => a.approved,
        Role.parent => a.childId != null,
        _ => false,
      };
      return auth;
    }
    final auth = await MockAuthRepository.load();
    session.canOpenSections = (user) => school.workspace(user).canOpenSections;
    auth.allowed = school.allowed;
    auth.onSave = school.profileSaved;
    auth.directoryName = (email) => school.person(email)?.name;
    auth.permitSignup = school.mayRegister;
    auth.registered = school.registered;
    return auth;
  };
  return session..init();
});

class Session extends ChangeNotifier {
  Future<AuthRepository> Function() loadAuth = MockAuthRepository.load;
  late AuthRepository repo;
  SharedPreferences? prefs;
  bool ready = false,
      failed = false,
      seen = false,
      dark = false,
      english = false,
      busy = false;
  Account? user;
  bool Function(Account) canOpenSections = (_) => false;
  Stage? stage;
  String? pending;
  Future<void> init() async {
    failed = false;
    notifyListeners();
    try {
      repo = await loadAuth();
      prefs = await SharedPreferences.getInstance();
      dark = prefs!.getBool('dark') ?? false;
      english = prefs!.getBool('english') ?? false;
      seen = prefs!.getBool('seen') ?? false;
      await Future<void>.delayed(const Duration(milliseconds: 750));
      ready = true;
    } catch (_) {
      failed = true;
    }
    notifyListeners();
  }

  void language() {
    english = !english;
    prefs?.setBool('english', english);
    notifyListeners();
  }

  void theme() {
    dark = !dark;
    prefs?.setBool('dark', dark);
    notifyListeners();
  }

  void finish() {
    seen = true;
    prefs?.setBool('seen', true);
    notifyListeners();
  }

  RemoteAuth? remote;
  void Function(Account)? sync;
  Timer? _check;
  bool _closed = false;
  Future<void> refreshUser() async {
    final before = user;
    if (before == null || remote == null || busy) return;
    final result = await remote!.current();
    if (_closed || !identical(user, before) || busy) return;
    if (result.error == Failure.credentials ||
        result.error == Failure.blocked) {
      logout();
      return;
    }
    final updated = result.value;
    if (updated != null && !mapEquals(before.toJson(), updated.toJson())) {
      sync?.call(updated);
      user = updated;
      stage = updated.stage;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    _check?.cancel();
    remote?.api.close();
    super.dispose();
  }

  void logout() {
    _check?.cancel();
    if (remote != null) unawaited(remote!.logout());
    user = null;
    stage = null;
    pending = null;
    notifyListeners();
  }

  void select(Stage value) {
    stage = value;
    notifyListeners();
  }

  Future<Failure?> run<T>(
    Future<Result<T>> Function() request,
    void Function(T) accept,
  ) async {
    if (busy) return null;
    busy = true;
    notifyListeners();
    try {
      final result = await request();
      if (result.error == null) accept(result.value as T);
      return result.error;
    } catch (_) {
      return Failure.unavailable;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<Failure?> authenticate(Future<Result<Account>> Function() request) =>
      run(request, (account) {
        sync?.call(account);
        if (remote != null) {
          _check?.cancel();
          _check = Timer.periodic(
            const Duration(seconds: 30),
            (_) => refreshUser(),
          );
        }
        user = account;
        stage = account.stage;
        pending = null;
      });
  Future<Failure?> updateProfile(String name, String phone) {
    final current = user!;
    return authenticate(
      () => repo.save(
        Account(
          name.trim(),
          current.email,
          phone.trim(),
          current.role,
          stage: current.stage,
          track: current.track,
        ),
      ),
    );
  }

  Future<Failure?> choose(Track track) =>
      authenticate(() => repo.save(Account.preferences(user!, stage!, track)));
  Future<Failure?> code(String email) =>
      run(() => repo.requestCode(email), (_) => pending = email);
  Future<Failure?> reset(String code, String password) =>
      run(() => repo.reset(pending!, code, password), (_) => pending = null);
}
