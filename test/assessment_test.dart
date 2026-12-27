import 'dart:io';

import 'package:aqwaa/features/content/data/native.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/learning/domain/catalog.dart';
import 'package:aqwaa/features/school/data/store.dart';
import 'package:aqwaa/features/school/domain/repository.dart';
import 'package:aqwaa/features/content/domain/media.dart';
import 'package:aqwaa/features/assessment/domain/exam.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('native storage copies binary files, reads back and removes', () async {
    final dir = await Directory.systemTemp.createTemp('aqwaa-studio-');
    addTearDown(() async {
      await Directory('${dir.path}/aqwaa-content').delete();
      await dir.delete();
    });
    final storage = LocalStorage(directory: dir);
    const id = '1024-456.mp4';
    final data = await File('assets/lessons/math-0.mp4').readAsBytes();
    expect(MediaRef.accepts(MediaKind.video, data), true);
    await storage.write(id, data);
    expect(await LocalStorage(directory: dir).read(id), orderedEquals(data));
    await storage.remove(id);
    await expectLater(storage.read(id), throwsA(isA<FileSystemException>()));
    await expectLater(storage.read('../other'), throwsFormatException);
  });
  late MockSchool db;
  late SchoolRepository teacher, student, admin, parent;
  late String course;
  var now = DateTime.utc(2026, 1, 1);
  const pupil = Account('Omar', 'student@aqwaa.test', '', Role.student);
  const tutor = Account('Tutor', 'teacher@aqwaa.test', '', Role.teacher);
  final binary = Question(QuestionKind.binary, '1 + 1 = 2', [
    'true',
    'false',
  ], 0);
  final essay = Question(QuestionKind.essay, 'Explain', [], -1);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await MockSchool.load();
    db.clock = () => now;
    teacher = db.workspace(tutor);
    admin = db.workspace(
      const Account('M', 'admin@aqwaa.test', '', Role.admin),
    );
    parent = db.workspace(
      const Account('P', 'parent@aqwaa.test', '', Role.parent),
    );
    student = db.workspace(pupil);
    course = teacher.courses.first.course.id;
  });
  Exam draft({int limit = 1}) {
    expect(teacher.saveItem(course, null, binary), isTrue);
    expect(teacher.saveItem(course, null, essay), isTrue);
    final ids = teacher.bank.map((e) => e.id).toList();
    expect(teacher.saveExam(course, null, 'Exam', 1, 80, limit, ids), isTrue);
    return teacher.exams.single;
  }

  test(
    'draft lesson, attachments, publishing, objective edits and ownership',
    () async {
      const media = MediaRef('100-123.pdf', 'file.pdf', MediaKind.pdf);
      expect(teacher.saveContent('flutter', null, 'New', 'Body', []), false);
      expect(parent.saveContent(course, null, 'New', 'Body', []), false);
      expect(admin.saveContent('flutter', null, 'New', 'Body', [media]), true);
      expect(teacher.saveContent(course, null, 'Test', 'Body', [media]), true);
      final l = teacher.courses.first.course.lessons.last;
      expect(db.catalog.find(course)!.lessons.any((e) => e.id == l.id), false);
      expect(teacher.addQuestion(course, l.id, essay), false);
      expect(teacher.addQuestion(course, l.id, binary), true);
      expect(teacher.courses.first.course.lessons.last.visible, false);
      expect(admin.publishLesson(course, l.id, true), true);
      expect(student.changeQuestion(course, l.id, 0, null), false);
      expect(teacher.changeQuestion(course, l.id, 0, null), true);
      expect(
        teacher.saveContent(course, l.id, 'Edited', 'Text', [media]),
        true,
      );
      await teacher.flush();
      final copy = await MockSchool.load();
      final saved = copy.catalog.find(course)!.lessons.last;
      expect(saved.title.first, 'Edited');
      expect(saved.questions, isEmpty);
      expect(saved.media.single.name, 'file.pdf');
      expect(teacher.publishLesson(course, l.id, false), true);
      expect(db.catalog.find(course)!.lessons.any((e) => e.id == l.id), false);
    },
  );
  test(
    'invalid settings, duplicate choices, inactive teachers and role checks',
    () {
      expect(
        teacher.saveItem(
          course,
          null,
          Question(QuestionKind.choice, '?', ['a', 'a'], 0),
        ),
        false,
      );
      final e = draft();
      final ids = [e.items.first.id];
      expect(teacher.saveExam(course, null, 'x', 0, 50, 1, ids), false);
      expect(teacher.saveExam(course, null, 'x', 3, 110, 1, ids), false);
      expect(teacher.saveExam(course, null, 'x', 3, 50, 0, ids), false);
      expect(
        teacher.saveExam(course, null, 'x', 3, 50, 1, [...ids, ...ids]),
        false,
      );
      expect(parent.bank, isEmpty);
      expect(student.exams, isEmpty);
      expect(student.publishExam(e.id, true), false);
      expect(teacher.startExam(e.id), isNull);
      expect(admin.publishExam(e.id, true), true);
      expect(parent.startExam(e.id), isNull);
      expect(
        db
            .workspace(
              const Account('Pending', 't9@aqwaa.test', '', Role.teacher),
            )
            .exams,
        isEmpty,
      );
      expect(teacher.deleteDraft(e.id), false);
      expect(teacher.saveExam(course, e.id, 'Changed', 4, 20, 1, ids), false);
    },
  );
  test(
    'published snapshots, essay review, result persistence and attempt cap',
    () async {
      final e = draft();
      expect(teacher.publishExam(e.id, true), true);
      final first = e.items.first.id, last = e.items.last.id;
      expect(teacher.saveItem(course, first, essay), true);
      expect(admin.removeItem(last), true);
      final a = student.startExam(e.id)!;
      expect(a.exam.items.first.question.kind, QuestionKind.binary);
      expect(a.exam.items.first.question.correct, -1);
      expect(student.exams.single.items.first.question.correct, -1);
      expect(teacher.attempts, isEmpty);
      expect(student.startExam(e.id)!.id, a.id);
      expect(student.respond(a.id, first, '3'), false);
      expect(student.respond(a.id, first, '0'), true);
      expect(student.respond(a.id, last, 'Proof'), true);
      expect(parent.respond(a.id, last, 'other'), false);
      expect(student.finishExam(a.id), true);
      expect(student.startExam(e.id), isNull);
      expect(student.attempts.single.percent(now), isNull);
      expect(student.gradeEssays(a.id, {last: 100}), false);
      expect(teacher.gradeEssays(a.id, {last: 101}), false);
      expect(teacher.gradeEssays(a.id, {last: 60}), true);
      expect(admin.gradeEssays(a.id, {last: 100}), false);
      expect(student.attempts.single.percent(now), 80);
      await teacher.flush();
      final restored = (await MockSchool.load()).workspace(pupil);
      expect(restored.attempts.single.percent(now), 80);
      expect(restored.startExam(e.id), isNull);
    },
  );
  test(
    'close permits resumption only, expiration ignores late answers',
    () async {
      final e = draft(limit: 2);
      teacher.publishExam(e.id, true);
      final a = student.startExam(e.id)!;
      student.respond(a.id, e.items.first.id, '0');
      admin.publishExam(e.id, false);
      expect(student.startExam(e.id)?.id, a.id);
      now = a.deadline;
      expect(student.respond(a.id, e.items.last.id, 'late'), false);
      expect(teacher.attempts.single.percent(now), 50);
      expect(student.startExam(e.id), isNull);
      admin.publishExam(e.id, true);
      expect(student.startExam(e.id)!.id, isNot(a.id));
      await student.flush();
    },
  );
  test('media validates size and type before storage', () {
    expect(
      MediaRef.accepts(MediaKind.pdf, Uint8List.fromList('%PDF-1.6'.codeUnits)),
      true,
    );
    expect(
      MediaRef.accepts(
        MediaKind.image,
        Uint8List.fromList('%PDF-1.6'.codeUnits),
      ),
      false,
    );
    expect(
      MediaRef.accepts(
        MediaKind.video,
        Uint8List.fromList([0, 0, 0, 20, ...'ftyp'.codeUnits]),
      ),
      true,
    );
    expect(
      MediaRef.accepts(
        MediaKind.image,
        Uint8List(MediaRef.limit(MediaKind.image) + 1),
      ),
      false,
    );
  });
}
