part of 'store.dart';

abstract class _Scope {
  MockSchool get db;
  Account get user;
  Person? get self;
  bool get admin;
  bool get teacher;
  bool _owns(String id);
  bool _manage(String id) =>
      db._courses.containsKey(id) && (admin || _owns(id));
  bool get storageFailed => db._library.failed;
  Future<void> flush() => db._library.pending;
}

class _Workspace extends _Scope with _Assessments implements SchoolRepository {
  @override
  final MockSchool db;
  @override
  final Account user;
  _Workspace(this.db, this.user);
  @override
  Person? get self => db.person(user.email);
  @override
  bool get admin => user.role == Role.admin;
  @override
  bool get teacher =>
      user.role == Role.teacher &&
      self?.role == Role.teacher &&
      self?.active == true;
  bool get parent => user.role == Role.parent;
  @override
  bool get canOpenSections => switch (user.role) {
    Role.admin => true,
    Role.teacher => teacher,
    Role.parent => db._people[family.child]?.active == true,
    Role.student => false,
  };
  @override
  Platform get settings => db.settings;
  @override
  Label? lessonTitle(String id) => db.catalog.courses
      .expand((c) => c.lessons)
      .where((l) => l.id == id)
      .firstOrNull
      ?.title;
  @override
  Family get family => parent
      ? db._families[user.email] ?? Family(phone: user.phone)
      : const Family();
  bool _visible(String id) =>
      admin ||
      (teacher && (db._studentsByTeacher[self!.id]?.contains(id) ?? false)) ||
      (parent && family.child == id && db._people[id]?.active == true);
  @override
  List<Person> people(Role role) => db._people.values
      .where(
        (p) =>
            p.role == role &&
            (admin || role == Role.student && _visible(p.id) && p.active),
      )
      .toList();
  @override
  Pupil? status(String id) => _visible(id) ? db._pupils[id] : null;
  @override
  List<CourseRecord> get courses => db._courses.values
      .where((c) => admin || teacher && c.owner == self!.id)
      .toList();
  @override
  bool _owns(String id) => teacher && db._courses[id]?.owner == self!.id;
  bool _teaches(String lesson) =>
      courses.any((c) => c.course.lessons.any((l) => l.id == lesson));
  @override
  List<Work> get assignments => db._work
      .where((w) => _visible(w.student) && (!teacher || _teaches(w.lesson)))
      .toList();
  @override
  List<Mail> get messages =>
      teacher ? db._mail.where((m) => m.teacher == self!.id).toList() : [];
  @override
  List<ReviewRow> get reviews =>
      teacher ? db._reviews.where((r) => r.teacher == self!.id).toList() : [];
  @override
  List<Meeting> get meetings =>
      db._meetings.where((m) => admin || _owns(m.course)).toList();
  @override
  Map<String, int> get payouts => {
    for (final row in db._payouts.entries)
      if (_owns(row.key)) row.key: row.value,
  };
  @override
  List<Plan> get plans => db.prices;
  @override
  String? subscription(String student) =>
      admin ? db._receipts[student]?.plan.id : null;
  @override
  List<int> get revenue => admin ? List.unmodifiable(db._revenue) : [];
  @override
  int get studentCount => admin
      ? db._baseStudents + db._pupils.length
      : people(Role.student).length;
  @override
  int get teacherCount =>
      admin ? db._baseTeachers + people(Role.teacher).length : 0;
  @override
  int get courseCount =>
      admin ? db._baseCourses + db._courses.length : courses.length;

  @override
  bool link(String id) {
    if (user.id != null) return false;
    final key = id.trim().toUpperCase();
    if (!parent ||
        !db._pupils.containsKey(key) ||
        db._people[key]?.active != true) {
      return false;
    }
    db._families[user.email] = Family(child: key, phone: family.phone);
    return true;
  }

  @override
  bool setReports(bool enabled, String phone) {
    if (!parent ||
        family.child == null ||
        enabled && !Checks.phone(phone.trim())) {
      return false;
    }
    db._families[user.email] = Family(
      child: family.child,
      phone: phone.trim(),
      enabled: enabled,
    );
    return true;
  }

  @override
  bool savePerson(Role role, String? id, String name, String email) {
    if (!admin ||
        ![Role.student, Role.teacher].contains(role) ||
        name.trim().length < 2) {
      return false;
    }
    if (id != null) {
      final current = db._people[id];
      if (current == null || current.role != role) return false;
      db._people[id] = current.change(name: name.trim());
      for (final record in courses.where((c) => c.owner == id)) {
        db._sync(
          CourseRecord(
            Course.fromJson({
              ...record.course.toJson(),
              'teacher': name.trim(),
            }),
            id,
            record.plan,
          ),
        );
      }
      return true;
    }
    final address = email.trim().toLowerCase();
    if (!Checks.email(address) ||
        db.person(address) != null ||
        db._removed.contains(address) ||
        ['admin@aqwaa.test', 'parent@aqwaa.test'].contains(address)) {
      return false;
    }
    db.registered(Account(name.trim(), address, '', role));
    return true;
  }

  @override
  bool setAccess(String id, Access access) {
    final person = db._people[id];
    if (!admin || person == null || access == Access.pending) return false;
    db._people[id] = person.change(access: access);
    return true;
  }

  @override
  bool remove(String id) {
    if (!admin) return false;
    final p = db._people.remove(id);
    if (p == null) return false;
    db._removed.add(p.email);
    db._pupils.remove(id);
    db._receipts.remove(id);
    db._work.removeWhere((w) => w.student == id);
    db._mail.removeWhere((m) => m.student == id || m.teacher == id);
    db._families.removeWhere((_, family) => family.child == id);
    return true;
  }

  @override
  bool configure(Platform settings) {
    if (!admin || !settings.valid) return false;
    db.settings = settings;
    return true;
  }

  @override
  bool reprice(String id, int value) {
    final old = db._prices[id];
    if (!admin || old == null || value <= 0 || value > 1000000) return false;
    db._prices[id] = Plan.fromJson({...old.toJson(), 'price': value});
    return true;
  }

  @override
  bool subscribe(String student, String? plan) {
    if (!admin || !db._pupils.containsKey(student)) return false;
    if (plan == null) {
      db._receipts.remove(student);
      return true;
    }
    final selected = db._prices[plan];
    if (selected == null) return false;
    db._receipts[student] = Receipt(
      selected,
      PaymentMethod.wallet,
      'DEMO-$student',
    );
    return true;
  }

  @override
  bool saveCourse(String? id, CourseInput input, {String? owner}) {
    final old = db._courses[id];
    final instructor = admin ? db._people[owner] : self;
    if (id == null
        ? (!(admin || teacher) ||
              instructor?.role != Role.teacher ||
              instructor?.active != true ||
              (!admin && owner != null && owner != self?.id))
        : old == null || !(_owns(id) || admin)) {
      return false;
    }
    if (input.title.trim().isEmpty ||
        input.price < 0 ||
        !db._prices.containsKey(input.plan)) {
      return false;
    }
    final c = old?.course;
    final title = input.title.trim();
    final course = Course.fromJson({
      'id': id ?? 'new-${db._sequence++}',
      'teacher': c?.teacher ?? instructor!.name,
      'rating': c?.rating ?? 0,
      'price': input.price,
      'plan': input.plan,
      'track': input.track.name,
      'stages': c != null && c.stages.first == input.stage
          ? c.stages.map((s) => s.name).toList()
          : [input.stage.name],
      'title': c != null && c.title.contains(title) ? c.title : [title, title],
      'lessons': c?.lessons.map((l) => l.toJson()).toList() ?? [],
    });
    db._sync(CourseRecord(course, old?.owner ?? instructor!.id, input.plan));
    return true;
  }

  bool _update(String course, List<Json> lessons) {
    final record = db._courses[course]!;
    db._sync(
      CourseRecord(
        Course.fromJson({...record.course.toJson(), 'lessons': lessons}),
        record.owner,
        record.plan,
      ),
    );
    return true;
  }

  @override
  bool addLesson(String course, String title, String filename) {
    if (!_manage(course) || title.trim().isEmpty || filename.isEmpty) {
      return false;
    }
    return _update(course, [
      for (final l in db._courses[course]!.course.lessons) l.toJson(),
      {
        'id': 'lesson-${db._sequence++}',
        'title': [title, title],
        'summary': [title, title],
        'videoName': filename,
        'seconds': 0,
        'questions': [],
      },
    ]);
  }

  bool _patchLesson(String course, String lesson, Json Function(Lesson) patch) {
    if (!_manage(course)) return false;
    final list = db._courses[course]!.course.lessons;
    if (!list.any((l) => l.id == lesson)) return false;
    return _update(course, [
      for (final l in list)
        if (l.id == lesson) {...l.toJson(), ...patch(l)} else l.toJson(),
    ]);
  }

  @override
  bool addQuestion(String course, String lesson, Question question) {
    if (!question.valid || question.kind == QuestionKind.essay) return false;
    return _patchLesson(
      course,
      lesson,
      (l) => {
        if (!l.custom && l.videoName != null) 'visible': true,
        'questions': [
          for (final q in l.questions) q.toJson(),
          question.toJson(),
        ],
      },
    );
  }

  @override
  bool saveContent(
    String course,
    String? lesson,
    String title,
    String body,
    List<MediaRef> media,
  ) {
    if (!_manage(course) ||
        title.trim().isEmpty ||
        media.where((m) => m.kind == MediaKind.video).length > 1) {
      return false;
    }
    final rows = db._courses[course]!.course.lessons;
    final old = rows.where((l) => l.id == lesson).firstOrNull;
    if (lesson != null && old == null) return false;
    if (body.trim().isEmpty && media.isEmpty && (old == null || old.custom)) {
      return false;
    }
    final label = title.trim();
    final summary = body.trim();
    final row = <String, dynamic>{
      if (old != null)
        ...old.toJson()
      else ...{
        'id': 'lesson-${db._sequence++}',
        'custom': true,
        'visible': false,
        'seconds': 0,
        'questions': [],
      },
      'title': old?.title.contains(label) == true ? old!.title : [label, label],
      'summary': old?.summary.contains(summary) == true
          ? old!.summary
          : [summary, summary],
      'media': [for (final m in media) m.toJson()],
      'videoName': media
          .where((m) => m.kind == MediaKind.video)
          .firstOrNull
          ?.name,
    };
    return _update(course, [
      for (final l in rows)
        if (l == old) row else l.toJson(),
      if (old == null) row,
    ]);
  }

  @override
  bool publishLesson(String course, String lesson, bool visible) {
    if (!_manage(course)) return false;
    final lessons = db._courses[course]!.course.lessons;
    if (!visible && !lessons.any((l) => l.visible && l.id != lesson)) {
      return false;
    }
    return _patchLesson(course, lesson, (_) => {'visible': visible});
  }

  @override
  bool changeQuestion(
    String course,
    String lesson,
    int index,
    Question? replacement,
  ) {
    if (!_manage(course) ||
        replacement != null &&
            (!replacement.valid || replacement.kind == QuestionKind.essay)) {
      return false;
    }
    final l = db._courses[course]!.course.lessons
        .where((v) => v.id == lesson)
        .firstOrNull;
    if (l == null || index < 0 || index >= l.questions.length) return false;
    final questions = l.questions.toList();
    if (replacement == null) {
      questions.removeAt(index);
    } else {
      questions[index] = replacement;
    }
    return _patchLesson(
      course,
      lesson,
      (_) => {
        'questions': [for (final q in questions) q.toJson()],
      },
    );
  }

  @override
  bool assign(String course, String lesson, String text) =>
      text.trim().isNotEmpty &&
      _patchLesson(course, lesson, (_) => {'task': text.trim()});
  @override
  bool schedule(Meeting meeting) {
    if (!_owns(meeting.course) ||
        !db._courses[meeting.course]!.published ||
        !meeting.time.isAfter(DateTime.now()) ||
        !Checks.zoom(meeting.url) ||
        meetings.any((m) => m.time == meeting.time)) {
      return false;
    }
    db._meetings.add(meeting);
    return true;
  }

  @override
  bool mark(Work work, int score, String note) {
    if (!teacher || !assignments.contains(work) || !Checks.grade(score)) {
      return false;
    }
    db._work[db._work.indexOf(work)] = work.graded(score, note.trim());
    return true;
  }

  @override
  bool reply(String student, String text) {
    if (!teacher ||
        !_visible(student) ||
        text.trim().isEmpty ||
        !db._pupils.containsKey(student)) {
      return false;
    }
    final id = self!.id;
    db._mail.add((
      student: student,
      teacher: id,
      body: [text.trim(), text.trim()],
      outgoing: true,
    ));
    db._inboxes[db._people[student]!.email]?.call('direct-$id', text.trim());
    return true;
  }
}
