import '../../learning/domain/catalog.dart';

enum ExamState { draft, open, closed }

class BankItem {
  final String id, course;
  final Question question;
  const BankItem(this.id, this.course, this.question);
  BankItem.fromJson(Json j)
    : this(j['id'], j['course'], Question.fromJson(j['question']));
  Json toJson() => {'id': id, 'course': course, 'question': question.toJson()};
}

class Exam {
  final String id, course, title;
  final int minutes, pass, limit;
  final ExamState state;
  final List<BankItem> items;
  Exam(
    this.id,
    this.course,
    this.title,
    this.minutes,
    this.pass,
    this.limit,
    List<BankItem> selected, [
    this.state = ExamState.draft,
  ]) : items = List.unmodifiable(selected);
  bool get valid =>
      title.trim().isNotEmpty &&
      minutes >= 1 &&
      minutes <= 360 &&
      pass >= 1 &&
      pass <= 100 &&
      limit >= 1 &&
      limit <= 20 &&
      items.isNotEmpty &&
      items.map((e) => e.id).toSet().length == items.length &&
      items.every((i) => i.question.valid);
  late final Exam forStudent = Exam(id, course, title, minutes, pass, limit, [
    for (final i in items)
      BankItem(
        i.id,
        i.course,
        Question(i.question.kind, i.question.prompt, i.question.options, -1),
      ),
  ], state);
  Exam change(ExamState value) =>
      Exam(id, course, title, minutes, pass, limit, items, value);
  Exam.fromJson(Json j)
    : this(
        j['id'],
        j['course'],
        j['title'],
        j['minutes'],
        j['pass'],
        j['limit'],
        [for (final item in j['items']) BankItem.fromJson(item)],
        ExamState.values.byName(j['state']),
      );
  Json toJson() => {
    'id': id,
    'course': course,
    'title': title,
    'minutes': minutes,
    'pass': pass,
    'limit': limit,
    'state': state.name,
    'items': items.map((e) => e.toJson()).toList(),
  };
}

class Sitting {
  final String id, student, name;
  final Exam exam;
  final DateTime deadline;
  final Map<String, String> _answers;
  final Map<String, int> _marks;
  bool _submitted;
  bool _readOnly = false;
  int? _result;
  Sitting studentView(DateTime now) {
    final copy = Sitting(
      id,
      student,
      name,
      exam.forStudent,
      deadline,
      answers: _answers,
      submitted: finished(now),
    );
    copy._readOnly = true;
    copy._result = percent(now);
    return copy;
  }

  Sitting(
    this.id,
    this.student,
    this.name,
    this.exam,
    this.deadline, {
    Map<String, String> answers = const {},
    Map<String, int> marks = const {},
    this._submitted = false,
  }) : _answers = {...answers},
       _marks = {...marks};
  Sitting.fromJson(Json j, Exam exam)
    : this(
        j['id'],
        j['student'],
        j['name'],
        exam,
        DateTime.parse(j['deadline']),
        answers: Map<String, String>.from(j['answers']),
        marks: Map<String, int>.from(j['marks']),
        submitted: j['submitted'],
      );
  Json toJson() => {
    'id': id,
    'student': student,
    'name': name,
    'exam': exam.id,
    'deadline': deadline.toUtc().toIso8601String(),
    'answers': {..._answers},
    'marks': {..._marks},
    'submitted': _submitted,
  };
  String answer(String key) => _answers[key] ?? '';
  bool finished(DateTime now) => _submitted || !now.isBefore(deadline);
  bool respond(String key, String value, DateTime now) {
    if (_readOnly || finished(now)) return false;
    final q = exam.items.where((e) => e.id == key).firstOrNull?.question;
    if (q == null || value.length > 5000) return false;
    if (q.kind != QuestionKind.essay &&
        !q.options.asMap().keys.any((i) => '$i' == value)) {
      return false;
    }
    _answers[key] = value;
    return true;
  }

  void submit() {
    _submitted = true;
  }

  Iterable<BankItem> get essays => exam.items.where(
    (i) =>
        i.question.kind == QuestionKind.essay && answer(i.id).trim().isNotEmpty,
  );
  bool grade(Map<String, int> marks, DateTime now) {
    if (_readOnly ||
        !finished(now) ||
        essays.isEmpty ||
        _marks.isNotEmpty ||
        marks.length != essays.length ||
        essays.any((i) => !marks.containsKey(i.id)) ||
        marks.values.any((v) => v < 0 || v > 100)) {
      return false;
    }
    _submitted = true;
    _marks.addAll(marks);
    return true;
  }

  int? percent(DateTime now) {
    if (_readOnly) return _result;
    if (!finished(now) || essays.any((i) => !_marks.containsKey(i.id))) {
      return null;
    }
    int points = 0;
    for (final i in exam.items) {
      points += i.question.kind == QuestionKind.essay
          ? _marks[i.id] ?? 0
          : answer(i.id) == i.question.correct.toString()
          ? 100
          : 0;
    }
    return (points / exam.items.length).round();
  }
}
