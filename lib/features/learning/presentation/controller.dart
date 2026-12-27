import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../auth/domain/auth.dart';
import '../domain/repository.dart';
import '../domain/progress.dart';
import '../data/mock_learning.dart';
import '../../school/providers.dart';

final repositoryProvider = Provider<LearningRepository>((ref) {
  return MockLearningRepository(
    sharedCatalog: () async => (await ref.read(schoolProvider.future)).catalog,
    onChange: (email, data, event) => ref
        .read(schoolProvider)
        .requireValue
        .updateProgress(email, data, event),
  );
});
final learningProvider = ChangeNotifierProvider.autoDispose
    .family<LearningController, Account>(
      (ref, user) =>
          LearningController(user, ref.watch(repositoryProvider))..reload(),
    );

class LearningController extends ChangeNotifier {
  final Account user;
  final LearningRepository repository;
  LearningController(this.user, this.repository);
  Dashboard? data;
  bool busy = false, failed = false, _disposed = false;
  Future<bool> reload() => _execute(null);
  Future<bool> apply(Activity event) => _execute(event);
  Future<bool> _execute(Activity? event) async {
    if (busy) return false;
    busy = true;
    failed = false;
    notifyListeners();
    try {
      final result = await (event == null
          ? repository.load(user)
          : repository.record(user, event));
      failed = result.error != null;
      if (!failed) data = result.value;
    } catch (_) {
      failed = true;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
    return !failed;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
