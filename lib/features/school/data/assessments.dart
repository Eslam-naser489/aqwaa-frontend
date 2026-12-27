part of 'store.dart';

mixin _Assessments on _Scope implements AssessmentRepository {
  _Library get _lib => db._library;
  bool get _student =>
      user.role == Role.student &&
      self?.role == Role.student &&
      self?.active == true;
  String _id() => 'a-${db._sequence++}';
  bool _save() {
    _lib.persist(db._sequence);
    return true;
  }

  @override
  List<BankItem> get bank =>
      _lib.bank.values.where((i) => _manage(i.course)).toList();
  @override
  bool saveItem(String course, String? id, Question question) {
    if (!_manage(course) ||
        !question.valid ||
        id != null && _lib.bank[id]?.course != course) {
      return false;
    }
    final key = id ?? _id();
    _lib.bank[key] = BankItem(key, course, question);
    return _save();
  }

  @override
  bool removeItem(String id) {
    if (!bank.any((i) => i.id == id)) return false;
    _lib.bank.remove(id);
    return _save();
  }

  @override
  List<Exam> get exams => [
    for (final e in _lib.exams.values)
      if (_manage(e.course) ||
          _student &&
              e.state != ExamState.draft &&
              db._courses[e.course]?.published == true)
        _student ? e.forStudent : e,
  ];
  @override
  bool saveExam(
    String course,
    String? id,
    String title,
    int minutes,
    int pass,
    int limit,
    List<String> ids,
  ) {
    final old = _lib.exams[id];
    if (!_manage(course) ||
        id != null &&
            (old?.course != course || old?.state != ExamState.draft)) {
      return false;
    }
    final questions = <BankItem>[];
    for (final item in ids) {
      final q = _lib.bank[item];
      if (q == null || q.course != course) return false;
      questions.add(q);
    }
    final exam = Exam(
      id ?? _id(),
      course,
      title.trim(),
      minutes,
      pass,
      limit,
      questions,
    );
    if (!exam.valid) return false;
    _lib.exams[exam.id] = exam;
    return _save();
  }

  @override
  bool deleteDraft(String id) {
    final e = _lib.exams[id];
    if (e == null || !_manage(e.course) || e.state != ExamState.draft) {
      return false;
    }
    _lib.exams.remove(id);
    return _save();
  }

  @override
  bool publishExam(String id, bool open) {
    final e = _lib.exams[id];
    if (e == null ||
        !_manage(e.course) ||
        !e.valid ||
        db._courses[e.course]?.published != true ||
        (!open && e.state != ExamState.open)) {
      return false;
    }
    _lib.exams[id] = e.change(open ? ExamState.open : ExamState.closed);
    return _save();
  }

  Sitting _copy(Sitting a) => _student
      ? a.studentView(db.clock())
      : Sitting.fromJson(a.toJson(), a.exam);
  @override
  List<Sitting> get attempts => [
    for (final a in _lib.sittings.values)
      if (_student && a.student == self!.id ||
          _manage(a.exam.course) && a.finished(db.clock()))
        _copy(a),
  ];
  @override
  Sitting? startExam(String id) {
    if (!_student) return null;
    final e = _lib.exams[id];
    if (e == null ||
        e.state == ExamState.draft ||
        db._courses[e.course]?.published != true) {
      return null;
    }
    final prior = attempts.where((a) => a.exam.id == id);
    final active = prior.where((a) => !a.finished(db.clock())).firstOrNull;
    if (active != null) return active;
    if (e.state != ExamState.open || prior.length >= e.limit) return null;
    final attempt = Sitting(
      _id(),
      self!.id,
      self!.name,
      e,
      db.clock().add(Duration(minutes: e.minutes)),
    );
    _lib.sittings[attempt.id] = attempt;
    _save();
    return _copy(attempt);
  }

  Sitting? _current(String id) {
    final a = _lib.sittings[id];
    if (!_student ||
        a == null ||
        a.student != self!.id ||
        a.finished(db.clock())) {
      return null;
    }
    return a;
  }

  @override
  bool respond(String attempt, String item, String value) {
    if (_current(attempt)?.respond(item, value, db.clock()) != true) {
      return false;
    }
    return _save();
  }

  @override
  bool finishExam(String attempt) {
    final a = _current(attempt);
    if (a == null) return false;
    a.submit();
    return _save();
  }

  @override
  bool gradeEssays(String attempt, Map<String, int> marks) {
    final a = _lib.sittings[attempt];
    if (a == null || !_manage(a.exam.course) || !a.grade(marks, db.clock())) {
      return false;
    }
    return _save();
  }
}
