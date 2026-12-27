import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';

enum Access { active, pending, suspended }

class Person {
  final String id, name, email;
  final Role role;
  final Access access;
  const Person(
    this.id,
    this.name,
    this.email,
    this.role, {
    this.access = Access.active,
  });
  Person change({String? name, Access? access}) =>
      Person(id, name ?? this.name, email, role, access: access ?? this.access);
  bool get active => access == Access.active;
}

class Pupil {
  final int progress, inactive, trackedDays;
  final List<int> absences;
  final Map<String, int> grades;
  const Pupil({
    this.progress = 0,
    this.trackedDays = 0,
    this.inactive = 0,
    this.absences = const [],
    this.grades = const {},
  });
  int get attendance => trackedDays == 0
      ? 0
      : (100 * (trackedDays - absences.length) / trackedDays).round();
  int get average => grades.isEmpty
      ? 0
      : (grades.values.reduce((a, b) => a + b) / grades.length).round();
}

class Work {
  final String student, lesson, file;
  final Label title, note;
  final int? grade;
  const Work(
    this.student,
    this.lesson,
    this.file,
    this.title, {
    this.note = const ['', ''],
    this.grade,
  });
  Work graded(int value, String feedback) => Work(
    student,
    lesson,
    file,
    title,
    grade: value,
    note: [feedback, feedback],
  );
}

class Family {
  final String? child;
  final String phone;
  final bool enabled;
  const Family({this.child, this.phone = '', this.enabled = false});
}

class Platform {
  final String title;
  final int threshold, days;
  final bool signup;
  const Platform({
    this.title = 'AQWAA Academy',
    this.threshold = 75,
    this.days = 14,
    this.signup = true,
  });
  bool get valid =>
      title.trim().isNotEmpty &&
      threshold >= 0 &&
      threshold <= 100 &&
      days > 0 &&
      days <= 365;
  bool low(Pupil p) => p.trackedDays > 0 && p.attendance < threshold;
  bool churn(Pupil p) => p.inactive >= days;
}

typedef Meeting = ({String course, DateTime time, Uri url});
typedef Mail = ({String student, String teacher, Label body, bool outgoing});
typedef ReviewRow = ({String teacher, double score, Label body});
typedef CourseInput = ({
  String title,
  Stage stage,
  Track track,
  int price,
  String plan,
});

class CourseRecord {
  final Course course;
  final String owner, plan;
  const CourseRecord(this.course, this.owner, this.plan);
  bool get published => course.lessons.any((l) => l.visible);
}

abstract final class Checks {
  static bool email(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
  static bool phone(String value) =>
      RegExp(r'^\+?[0-9٠-٩]{8,15}$').hasMatch(value);
  static bool zoom(Uri url) =>
      url.scheme == 'https' &&
      url.userInfo.isEmpty &&
      (url.host == 'zoom.us' || url.host.endsWith('.zoom.us')) &&
      url.path.length > 1;
  static bool grade(int? value) => value != null && value >= 0 && value <= 100;
}
