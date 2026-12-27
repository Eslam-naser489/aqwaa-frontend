part of 'store.dart';

// Only store authored content and exam records. No sign-in credentials.
class _Library {
  static final key = AppConfig.mock
      ? 'aqwaa.library.v1'
      : 'aqwaa.remote.library.v1';
  final changed = <String, CourseRecord>{};
  final bank = <String, BankItem>{};
  final exams = <String, Exam>{};
  final sittings = <String, Sitting>{};
  SharedPreferences? prefs;
  bool failed = false;
  Future<void> pending = Future.value();
  int _revision = 0;
  Future<void> open(MockSchool db) async {
    try {
      prefs = await SharedPreferences.getInstance();
      final text = prefs!.getString(key);
      if (text == null) return;
      final data = jsonDecode(text) as Json;
      db._sequence = data['next'];
      for (final row in data['courses']) {
        final record = CourseRecord(
          Course.fromJson(row['course']),
          row['owner'],
          row['plan'],
        );
        changed[record.course.id] = record;
        db._sync(record, save: false);
      }
      for (final item in data['bank']) {
        bank[item['id']] = BankItem.fromJson(item);
      }
      for (final exam in data['exams']) {
        exams[exam['id']] = Exam.fromJson(exam);
      }
      for (final attempt in data['attempts']) {
        sittings[attempt['id']] = Sitting.fromJson(
          attempt,
          exams[attempt['exam']]!,
        );
      }
    } catch (_) {
      failed = true;
      prefs = null;
    }
  }

  void persist(int next) {
    if (prefs == null) return;
    final revision = ++_revision;
    pending = pending.then((_) async {
      if (revision != _revision) return;
      try {
        final text = jsonEncode({
          'next': next,
          'courses': [
            for (final r in changed.values)
              {'owner': r.owner, 'course': r.course.toJson(), 'plan': r.plan},
          ],
          'bank': bank.values.toList(),
          'exams': exams.values.toList(),
          'attempts': sittings.values.toList(),
        });
        failed = !await prefs!.setString(key, text);
      } catch (_) {
        failed = true;
      }
    });
  }
}
