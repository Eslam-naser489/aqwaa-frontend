import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/config.dart';
import '../../auth/domain/auth.dart';
import '../domain/catalog.dart';
import '../domain/progress.dart';
import '../domain/repository.dart';

class MockLearningRepository implements LearningRepository {
  final Future<Catalog> Function()? sharedCatalog;
  final void Function(String, Dashboard, Activity?)? onChange;
  final DateTime Function() clock;
  final Future<String> Function() read;
  MockLearningRepository({
    this.sharedCatalog,
    this.onChange,
    this.clock = DateTime.now,
    Future<String> Function()? source,
  }) : read =
           source ?? (() => rootBundle.loadString('assets/data/learning.json'));
  final _records = <String, Progress>{};
  Catalog? _catalog;

  Progress _seed(Account user, Catalog catalog) {
    if (user.email != 'student@aqwaa.test') return const Progress();
    final course = catalog.suggest(user);
    return const Progress().record(
      Complete(course, course.lessons.first),
      day(clock(), -1),
    );
  }

  @override
  Future<Result<Dashboard>> load(Account user) => _resolve(user, null);
  @override
  Future<Result<Dashboard>> record(Account user, Activity event) =>
      _resolve(user, event);
  Future<Result<Dashboard>> _resolve(Account user, Activity? event) async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      final catalog = _catalog ??=
          await sharedCatalog?.call() ??
          Catalog.fromJson(jsonDecode(await read()), clock());
      var progress = _records[user.email] ?? _seed(user, catalog);
      if (event != null) progress = progress.record(event, clock());
      _records[user.email] = progress;
      final review = <Review>[
        for (final c in catalog.courses)
          for (final l in c.lessons)
            if ((progress.scores[l.id] ?? 100) < 75) (course: c, lesson: l),
      ];
      final data = Dashboard(catalog, progress, List.unmodifiable(review));
      onChange?.call(user.email, data, event);
      return (value: data, error: null);
    } catch (_) {
      return (value: null, error: Failure.unavailable);
    }
  }
}
