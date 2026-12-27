import 'catalog.dart';

abstract final class PointValues {
  static const lesson = 10;
  static const quiz = 20;
  static const attendance = 30;
}

sealed class Activity {
  final Course course;
  const Activity(this.course);
}

class Enroll extends Activity {
  const Enroll(super.course);
}

class Complete extends Activity {
  final Lesson lesson;
  const Complete(super.course, this.lesson);
}

class Grade extends Activity {
  final Lesson lesson;
  final int percent;
  const Grade(super.course, this.lesson, this.percent);
}

class Submit extends Activity {
  final Lesson lesson;
  final String filename;
  const Submit(super.course, this.lesson, this.filename);
}

DateTime day(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month, date.day + offset);

class Progress {
  final List<String> enrolled;
  final Map<String, DateTime> done;
  final Map<String, int> scores;
  final Map<String, DateTime> passed;
  final Map<String, String> submissions;
  const Progress({
    this.enrolled = const [],
    this.done = const {},
    this.scores = const {},
    this.passed = const {},
    this.submissions = const {},
  });
  Progress record(Activity event, DateTime now) {
    final id = event.course.id;
    final finished = {...done};
    final grades = {...scores};
    final passes = {...passed};
    final files = {...submissions};
    switch (event) {
      case Complete():
        finished.putIfAbsent(event.lesson.id, () => day(now));
      case Grade():
        grades[event.lesson.id] = event.percent;
        if (event.percent >= 75) {
          passes.putIfAbsent(event.lesson.id, () => now);
        }
      case Submit():
        files[event.lesson.id] = event.filename;
      case Enroll():
        break;
    }
    return Progress(
      enrolled: List.unmodifiable([id, ...enrolled.where((e) => e != id)]),
      done: Map.unmodifiable(finished),
      scores: Map.unmodifiable(grades),
      passed: Map.unmodifiable(passes),
      submissions: Map.unmodifiable(files),
    );
  }

  int get points =>
      done.length * PointValues.lesson + passed.length * PointValues.quiz;
  double get exactAverage => scores.isEmpty
      ? 0
      : scores.values.reduce((a, b) => a + b) / scores.length;
  int get average => exactAverage.round();
  int count(Course c) => c.lessons.where((l) => done.containsKey(l.id)).length;
  double fraction(Course c) => count(c) / c.lessons.length;
  Lesson resume(Course c) => c.lessons.firstWhere(
    (l) => !done.containsKey(l.id),
    orElse: () => c.lessons.first,
  );
  int streak(DateTime now) {
    final days = done.values.toSet();
    var offset = days.contains(day(now)) ? 0 : -1;
    var length = 0;
    while (days.contains(day(now, offset--))) {
      length++;
    }
    return length;
  }

  List<int> week(DateTime now) => [
    for (int i = -6; i <= 0; i++)
      done.values.where((d) => d == day(now, i)).length,
  ];
}

typedef Review = ({Course course, Lesson lesson});

class Dashboard {
  final Catalog catalog;
  final Progress progress;
  final List<Review> review;
  Dashboard(this.catalog, this.progress, this.review);
  List<Course> get enrolled =>
      progress.enrolled.map(catalog.find).whereType<Course>().toList();
  List<Course> get active =>
      enrolled.where((c) => progress.fraction(c) < 1).toList();
  int get completed => enrolled.length - active.length;
  double get hours =>
      enrolled
          .expand((c) => c.lessons)
          .where((l) => progress.done.containsKey(l.id))
          .fold<int>(0, (sum, l) => sum + l.seconds) /
      3600;
  double get fraction {
    final total = enrolled.expand((c) => c.lessons).length;
    return total == 0
        ? 0
        : enrolled.fold<int>(0, (n, c) => n + progress.count(c)) / total;
  }
}
