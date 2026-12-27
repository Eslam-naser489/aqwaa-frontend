import 'dart:convert';

import '../../../core/config.dart';

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../assessment/domain/exam.dart';
import '../../assessment/domain/repository.dart';
import '../../content/domain/media.dart';

import 'package:flutter/services.dart';

import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/domain/progress.dart';
import '../../billing/domain/payment.dart';
import '../../chat/domain/chat.dart';
import '../../teachers/domain/teachers.dart';
import '../domain/models.dart';
import '../domain/repository.dart';
part 'workspace.dart';
part 'assessments.dart';
part 'library.dart';

class MockSchool {
  final _library = _Library();
  DateTime Function() clock = DateTime.now;
  final _studentsByTeacher = <String, Set<String>>{};
  final _people = <String, Person>{};
  final _pupils = <String, Pupil>{};
  final _courses = <String, CourseRecord>{};
  final _work = <Work>[];
  final _mail = <Mail>[];
  final _reviews = <ReviewRow>[];
  final _meetings = <Meeting>[];
  final _families = <String, Family>{};
  final _receipts = <String, Receipt>{};
  final _removed = <String>{};
  final _published = <Course>[];
  final _inboxes = <String, void Function(String, String)>{};
  final _payouts = <String, int>{};
  final _prices = <String, Plan>{};
  late final Catalog catalog;
  late final List<int> _revenue;
  late final int _baseStudents, _baseTeachers, _baseCourses;
  Platform settings = const Platform();
  int _sequence = 2000;
  static Future<MockSchool> load() async {
    Future<Json> read(String id) async => jsonDecode(
      await rootBundle.loadString('assets/data/$id.json', cache: false),
    );
    final rows = await Future.wait([
      read('school'),
      read('learning'),
      read('campus'),
    ]);
    final school = MockSchool(
      rows[0],
      Catalog.fromJson(rows[1], DateTime.now()),
      rows[2],
    );
    await school._library.open(school);
    return school;
  }

  MockSchool(Json seed, Catalog source, Json campus) {
    catalog = Catalog.withCourses(source, _published);
    for (final j in campus['plans']) {
      final plan = Plan.fromJson(j);
      _prices[plan.id] = plan;
    }
    for (final j in seed['pupils']) {
      final id = j['id'] as String;
      _people[id] = Person(id, j['name'], j['email'], Role.student);
      _pupils[id] = Pupil(
        trackedDays: 5,
        progress: j['progress'],
        inactive: j['days'],
        absences: List<int>.unmodifiable(j['absences']),
        grades: {'math-0': j['quiz']},
      );
      if (j['plan'] != null && id != 'S1001') {
        _receipts[id] = Receipt(
          _prices[j['plan']]!,
          PaymentMethod.wallet,
          'DEMO-$id',
        );
      }
    }
    _studentsByTeacher['t1'] = _pupils.keys.toSet();
    for (final row in campus['teachers']) {
      final id = row['id'] as String;
      final name = source.find(row['courses'].first)!.teacher;
      _people[id] = Person(
        id,
        name,
        id == 't1' ? 'teacher@aqwaa.test' : '$id@aqwaa.test',
        Role.teacher,
      );
      for (final cid in row['courses']) {
        final c = source.find(cid)!;
        _courses[c.id] = CourseRecord(c, id, switch (c.track) {
          Track.school => 'basic',
          Track.career => 'career',
          _ => 'premium',
        });
      }
    }
    _people['t9'] = const Person(
      't9',
      'إيمان حسن',
      't9@aqwaa.test',
      Role.teacher,
      access: Access.pending,
    );
    _published.addAll(source.courses);
    for (final row in seed['work']) {
      _work.add(
        Work(
          row['student'],
          row['lesson'],
          row['file'],
          Label.from(row['title']),
          grade: row['grade'],
          note: Label.from(row['note'] ?? ['', '']),
        ),
      );
    }
    for (final row in seed['messages']) {
      _mail.add((
        student: row['student'] as String,
        teacher: 't1',
        body: Label.from(row['body']),
        outgoing: false,
      ));
    }
    for (final row in seed['ratings']) {
      _reviews.add((
        teacher: 't1',
        score: (row['score'] as num).toDouble(),
        body: Label.from(row['body']),
      ));
    }
    for (final row in seed['payouts']) {
      _payouts[row['course']] = row['amount'];
    }
    _revenue = List<int>.from(seed['revenue']);
    _baseStudents = (seed['totals']['students'] as int) - _pupils.length;
    _baseTeachers =
        (seed['totals']['teachers'] as int) - _people.length + _pupils.length;
    _baseCourses = (seed['totals']['courses'] as int) - _courses.length;
  }
  Person? person(String email) =>
      _people[_remoteIds[email]] ??
      _people.values.where((p) => p.email == email).firstOrNull;
  SchoolRepository workspace(Account user) => _Workspace(this, user);
  bool mayRegister(Account account) =>
      settings.signup &&
      person(account.email) == null &&
      !_removed.contains(account.email);
  final _remoteIds = <String, String>{};
  void syncRemote(Account a) {
    final id = a.id!;
    _remoteIds[a.email] = id;
    _people[id] = Person(
      id,
      a.name,
      a.email,
      a.role,
      access: a.approved ? Access.active : Access.pending,
    );
    if (a.role == Role.student) _pupils.putIfAbsent(id, () => const Pupil());
    if (a.role == Role.parent) {
      final child = a.childId;
      _families[a.email] = Family(child: child, phone: a.phone);
      if (child != null) {
        _people[child] = Person(
          child,
          a.childName ?? '',
          _people[child]?.email ?? '',
          Role.student,
        );
        _pupils.putIfAbsent(child, () => const Pupil());
      }
    }
  }

  void registered(Account account) {
    if (account.role != Role.student && account.role != Role.teacher) return;
    final teacher = account.role == Role.teacher;
    final id = '${teacher ? 't' : 'S'}${_sequence++}';
    _people[id] = Person(
      id,
      account.name,
      account.email,
      account.role,
      access: teacher ? Access.pending : Access.active,
    );
    if (!teacher) _pupils[id] = const Pupil();
  }

  void profileSaved(Account account) {
    final p = person(account.email);
    if (p != null && p.role == Role.student) {
      _people[p.id] = p.change(name: account.name);
    }
  }

  bool allowed(String email) =>
      !_removed.contains(email) && person(email)?.access != Access.suspended;
  List<Plan> get prices => List.unmodifiable(_prices.values);
  List<Meeting> get schedule => List.unmodifiable(_meetings);
  Receipt? current(String email) => _receipts[person(email)?.id];
  void purchased(String email, Receipt receipt) {
    final id = person(email)?.id;
    if (id == null) return;
    _receipts[id] = receipt;
    _revenue.last += receipt.plan.price;
  }

  void updateProgress(String email, Dashboard data, Activity? event) {
    final id = person(email)?.id;
    if (id == null || !_pupils.containsKey(id)) return;
    final owner = _courses[event?.course.id]?.owner;
    if (owner != null) (_studentsByTeacher[owner] ??= {}).add(id);
    final prior = _pupils[id]!;
    _pupils[id] = Pupil(
      progress: (data.fraction * 100).round(),
      inactive: 0,
      trackedDays: prior.trackedDays,
      absences: prior.absences,
      grades: {...prior.grades, ...data.progress.scores},
    );
    if (event is Submit) {
      _work.removeWhere((w) => w.student == id && w.lesson == event.lesson.id);
      _work.add(Work(id, event.lesson.id, event.filename, event.lesson.title));
    }
  }

  void attachInbox(String email, void Function(String, String) callback) {
    _inboxes[email] = callback;
    final id = person(email)?.id;
    for (final mail in _mail) {
      if (mail.student == id && mail.outgoing) {
        callback('direct-${mail.teacher}', mail.body.first);
      }
    }
  }

  void incoming(String email, String room, Message m) {
    final student = person(email);
    if (student == null || !room.startsWith('direct-')) return;
    (_studentsByTeacher[room.substring(7)] ??= {}).add(student.id);
    _mail.add((
      student: student.id,
      teacher: room.substring(7),
      body: m.body,
      outgoing: false,
    ));
  }

  void rated(String course, FeedbackScore score) {
    final teacher = _courses[course]?.owner;
    if (teacher != null) {
      _reviews.add((
        teacher: teacher,
        score: (score.clarity + score.punctuality + score.interaction) / 3,
        body: [score.comment, score.comment],
      ));
    }
  }

  List<Json> roster(List rows) => [
    for (final row in [
      ...rows,
      for (final p in _people.values)
        if (p.role == Role.teacher &&
            !rows.any((row) => row['id'] == p.id) &&
            _courses.values.any((c) => c.owner == p.id && c.published))
          {
            'id': p.id,
            'years': 0,
            'students': _studentsByTeacher[p.id]?.length ?? 0,
          },
    ])
      if (_people[row['id']]?.active == true)
        {
          ...row as Json,
          'courses': [
            for (final record in _courses.values)
              if (record.owner == row['id'] && record.published)
                record.course.id,
          ],
        },
  ];
  void _sync(CourseRecord record, {bool save = true}) {
    if (save) {
      _library.changed[record.course.id] = record;
      _library.persist(_sequence);
    }
    _courses[record.course.id] = record;
    if (!record.published) return;
    final row = record.course.toJson();
    row['lessons'] = record.course.lessons
        .where((l) => l.visible)
        .map((l) => l.toJson())
        .toList();
    final index = _published.indexWhere((c) => c.id == record.course.id);
    final published = Course.fromJson(row);
    if (index < 0) {
      _published.add(published);
    } else {
      _published[index] = published;
    }
  }
}
