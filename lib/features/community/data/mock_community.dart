import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/models.dart';
import '../domain/repository.dart';
import '../domain/rules.dart';

class MockCommunityRepository implements CommunityRepository {
  @override
  final CommunityCatalog catalog;
  final DateTime Function() clock;
  final _accounts = <String, Member>{};
  MockCommunityRepository(this.catalog, {this.clock = DateTime.now});
  static Future<MockCommunityRepository> load() async {
    final seed = await rootBundle.loadString('assets/data/community.json');
    return MockCommunityRepository(CommunityCatalog.fromJson(jsonDecode(seed)));
  }

  @override
  CommunityView view(Eligibility eligibility) {
    final member = _accounts.putIfAbsent(
      eligibility.account.email,
      () => Member('AQ-${7001 + _accounts.length}'),
    );
    final counts = <String, int>{};
    for (final code
        in _accounts.values.map((m) => m.invitedBy).whereType<String>()) {
      counts[code] = (counts[code] ?? 0) + 1;
    }
    return CommunityView(
      catalog,
      eligibility,
      member,
      clock(),
      Map.unmodifiable(counts),
    );
  }

  @override
  Future<bool> submit(Eligibility eligibility, ActionRequest request) async {
    final codes = {
      for (final s in catalog.students) s.code,
      for (final m in _accounts.values)
        if (m.ambassador) m.code,
    };
    final next = view(eligibility).transition(request, codes);
    if (next == null) return false;
    _accounts[eligibility.account.email] = next;
    return true;
  }
}
