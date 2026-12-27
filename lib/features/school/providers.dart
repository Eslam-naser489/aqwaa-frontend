import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter/foundation.dart';

import '../auth/domain/auth.dart';
import 'data/store.dart';
import 'domain/repository.dart';

final schoolProvider = FutureProvider<MockSchool>((ref) {
  return MockSchool.load();
});

class DeskController extends ChangeNotifier {
  final SchoolRepository repo;
  DeskController(this.repo);
  bool _closed = false;
  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  bool execute(bool Function(SchoolRepository) command) {
    final success = command(repo);
    if (success) {
      notifyListeners();
      repo.flush().then((_) {
        if (!_closed && repo.storageFailed) notifyListeners();
      });
    }
    return success;
  }
}

final deskProvider = ChangeNotifierProvider.autoDispose
    .family<DeskController, Account>((ref, user) {
      return DeskController(
        ref.watch(schoolProvider).requireValue.workspace(user),
      );
    });
