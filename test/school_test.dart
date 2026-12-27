import 'dart:convert';
import 'dart:io' show File;

import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/billing/domain/payment.dart';
import 'package:aqwaa/features/learning/domain/catalog.dart';
import 'package:aqwaa/features/school/data/store.dart';
import 'package:aqwaa/features/school/domain/models.dart';
import 'package:aqwaa/features/school/domain/repository.dart';
import 'package:aqwaa/features/school/providers.dart';
import 'package:aqwaa/features/campus.dart';
import 'package:aqwaa/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Json read(String name) =>
      jsonDecode(File('assets/data/$name.json').readAsStringSync());
  late MockSchool db;
  late SchoolRepository admin, teacher, parent;
  const account = Account('Mohamed', 'teacher@aqwaa.test', '', Role.teacher);
  const guardian = Account(
    'Mona',
    'parent@aqwaa.test',
    '01000000001',
    Role.parent,
  );
  const manager = Account('Sara', 'admin@aqwaa.test', '', Role.admin);
  const course = (
    title: 'Algebra II',
    track: Track.school,
    stage: Stage.middle,
    price: 250,
    plan: 'premium',
  );
  setUp(() {
    db = MockSchool(
      read('school'),
      Catalog.fromJson(read('learning'), DateTime.now()),
      read('campus'),
    );
    admin = db.workspace(manager);
    teacher = db.workspace(account);
    parent = db.workspace(guardian);
  });
  test('parent can view one linked student and cannot mutate grades', () {
    expect(parent.status('S1001'), isNull);
    expect(parent.link('UNKNOWN'), isFalse);
    expect(parent.link('s1001'), isTrue);
    expect(parent.status('S1002'), isNull);
    expect(parent.status('S1001')!.attendance, 80);
    expect(parent.setReports(true, '123'), isFalse);
    expect(parent.setReports(true, '01012345678'), isTrue);
    expect(parent.family.enabled, isTrue);
    final w = teacher.assignments.first;
    expect(parent.mark(w, 20, ''), isFalse);
    expect(teacher.mark(w, 101, ''), isFalse);
    expect(teacher.mark(w, 98, 'Good'), isTrue);
    expect(parent.assignments.first.grade, 98);
    expect(parent.assignments.first.note.first, 'Good');
    expect(parent.link('S1002'), isTrue);
    expect(parent.family.enabled, isFalse);
    expect(parent.assignments.every((w) => w.student == 'S1002'), isTrue);
  });
  test('teacher content respects ownership and draft publication', () {
    expect(teacher.saveCourse('flutter', course), isFalse);
    expect(teacher.saveCourse(null, course), isTrue);
    final id = teacher.courses.last.course.id;
    expect(db.catalog.find(id), isNull);
    expect(teacher.addLesson(id, 'Intro', 'lesson.mp4'), isTrue);
    final lesson = teacher.courses.last.course.lessons.single.id;
    expect(db.catalog.find(id), isNull);
    expect(teacher.assign(id, lesson, 'Solve the equation'), isTrue);
    expect(
      teacher.addQuestion(
        id,
        lesson,
        Question.fromJson({
          'prompt': '2+2',
          'options': ['4', '3'],
          'correct': 0,
        }),
      ),
      isTrue,
    );
    expect(db.catalog.find(id)!.lessons.single.task, 'Solve the equation');
    final time = DateTime.now().add(const Duration(days: 2));
    expect(
      teacher.schedule((
        course: id,
        time: time,
        url: Uri.parse('https://zoom.us.invalid/test'),
      )),
      isFalse,
    );
    expect(
      teacher.schedule((
        course: id,
        time: time,
        url: Uri.parse('https://zoom.us/test'),
      )),
      isTrue,
    );
    expect(db.schedule.single.course, id);
    expect(
      teacher.schedule((
        course: id,
        time: time,
        url: Uri.parse('https://zoom.us/test'),
      )),
      isFalse,
    );
  });
  test('admin accounts, approval, suspension, removal and settings', () {
    expect(
      [
        admin.studentCount,
        admin.teacherCount,
        admin.courseCount,
        admin.revenue.last,
      ],
      [1250, 45, 120, 125500],
    );
    expect(teacher.remove('S1001'), isFalse);
    expect(
      admin.savePerson(Role.teacher, null, 'New Teacher', 'new@test.io'),
      isTrue,
    );
    final person = admin.people(Role.teacher).last;
    final desk = db.workspace(
      Account(person.name, person.email, '', Role.teacher),
    );
    expect(desk.saveCourse(null, course), isFalse);
    expect(admin.setAccess(person.id, Access.active), isTrue);
    expect(desk.saveCourse(null, course), isTrue);
    expect(desk.status('S1001'), isNull);
    expect(desk.reply('S1001', 'Hey'), isFalse);
    expect(admin.settings.low(const Pupil()), isFalse);
    expect(admin.setAccess(person.id, Access.suspended), isTrue);
    expect(db.allowed(person.email), isFalse);
    expect(admin.remove(person.id), isTrue);
    expect(admin.teacherCount, 45);
    expect(admin.configure(const Platform(threshold: 101)), isFalse);
    expect(admin.configure(const Platform(signup: false)), isTrue);
    expect(db.mayRegister(account), isFalse);
    expect(admin.settings.low(admin.status('S1003')!), isTrue);
    expect(admin.settings.churn(admin.status('S1003')!), isTrue);
  });
  test('staff updates reach the student payment service and inbox', () async {
    rootBundle.evict('assets/data/campus.json');
    final scope = ProviderContainer(
      overrides: [schoolProvider.overrideWith((ref) async => db)],
    );
    addTearDown(scope.dispose);
    final campus = await scope.read(
      campusProvider((email: 'student@aqwaa.test', catalog: db.catalog)).future,
    );
    expect(teacher.reprice('basic', 100), isFalse);
    expect(admin.reprice('basic', 110), isTrue);
    expect(campus.billing.plans.first.price, 110);
    expect(admin.subscribe('S1001', 'premium'), isTrue);
    expect(campus.billing.current!.plan.id, 'premium');
    expect(admin.subscribe('S1001', null), isTrue);
    expect(campus.billing.current, isNull);
    final paid = campus.checkout('basic', PaymentMethod.wallet);

    expect((await paid)?.plan.price, 110);
    expect(admin.revenue.last, 125610);
    expect(admin.subscription('S1001'), 'basic');
    expect(teacher.reply('S1001', 'Welcome!'), isTrue);
    final messages = await campus.chat.watch('direct-t1').first;
    expect(messages.last.body.first, 'Welcome!');
  });
  for (final width in [360.0, 1150.0]) {
    testWidgets(
      'teacher marks work, parent views report and admin edits plans $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 820);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        rootBundle.evict('assets/data/users.json');
        SharedPreferences.setMockInitialValues({'seen': true});
        await tester.pumpWidget(const ProviderScope(child: Academy()));
        await tester.pumpAndSettle();
        Future<void> press(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        Future<void> tap(String s) => press(find.text(s).first);
        Future<void> logout() => width < 800
            ? press(find.byTooltip('تسجيل الخروج'))
            : tap('تسجيل الخروج');
        Future<void> navigate(String s) async {
          if (width < 800) await tap('المزيد');
          await press(find.widgetWithText(ListTile, s).last);
        }

        await tap('معلّم');
        await tap('حفظ الدرجة');
        await tester.enterText(find.byType(TextFormField).first, '93');
        await tester.enterText(find.byType(TextFormField).last, 'أحسنت');
        await tap('حفظ');
        await navigate('الكورسات');
        await tap('إنشاء كورس');
        await tester.enterText(find.byType(TextFormField).first, 'كورس تجريبي');
        await tap('حفظ');
        expect(find.text('كورس تجريبي'), findsOneWidget);
        await logout();
        await tap('ولي أمر');
        await tester.enterText(find.byType(TextFormField), 'S1001');
        await tap('ربط طالب');
        expect(find.text('أحمد محمود'), findsOneWidget);
        await navigate('التقرير الأسبوعي');
        expect(find.textContaining('أحسنت'), findsOneWidget);
        await navigate('الإعدادات');
        await press(find.byType(Switch));
        await tap('حفظ');
        await logout();
        await tap('الإدارة');
        expect(find.text('125,500'), findsOneWidget);
        await navigate('الاشتراكات');
        await tap('تعديل');
        await tester.enterText(find.byType(TextFormField).first, '155');
        await tap('حفظ');
        expect(find.text('155 جنيه'), findsOneWidget);
        await navigate('التقارير');
        expect(find.text('تنبيهات المتابعة'), findsOneWidget);
      },
    );
  }
}
