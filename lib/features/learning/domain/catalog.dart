import 'dart:collection';

import '../../auth/domain/auth.dart';
import '../../content/domain/media.dart';

typedef Json = Map<String, dynamic>;
typedef Label = List<String>;

enum QuestionKind { choice, binary, essay }

class Question {
  final QuestionKind kind;
  bool get valid =>
      prompt.trim().isNotEmpty &&
      (kind == QuestionKind.essay
          ? options.isEmpty && correct == -1
          : options.length >= 2 &&
                (kind != QuestionKind.binary || options.length == 2) &&
                options.every((v) => v.trim().isNotEmpty) &&
                options.map((v) => v.trim()).toSet().length == options.length &&
                correct >= 0 &&
                correct < options.length);
  Question(this.kind, this.prompt, List<String> choices, this.correct)
    : options = List.unmodifiable(choices);
  final String prompt;
  final List<String> options;
  final int correct;
  Question.fromJson(Json j)
    : kind = QuestionKind.values.byName(j['kind'] ?? 'choice'),
      prompt = j['prompt'],
      options = List<String>.unmodifiable(j['options']),
      correct = j['correct'];
  Json toJson() => {
    'kind': kind.name,
    'prompt': prompt,
    'options': options,
    'correct': correct,
  };
}

class Lesson {
  final List<MediaRef> media;
  final bool visible;
  final bool custom;
  MediaRef? get video =>
      media.where((m) => m.kind == MediaKind.video).firstOrNull;
  final String? videoName, task;
  final String id;
  final Label title, summary;
  final int seconds;
  final List<Question> questions;
  Lesson.fromJson(Json j)
    : media = List.unmodifiable(
        (j['media'] as List? ?? []).map((v) => MediaRef.fromJson(v)),
      ),
      visible = j['visible'] ?? (j['questions'] as List).isNotEmpty,
      custom = j['custom'] ?? false,
      videoName = j['videoName'],
      task = j['task'],
      id = j['id'],
      title = Label.unmodifiable(j['title']),
      summary = Label.unmodifiable(j['summary']),
      seconds = j['seconds'],
      questions = List.unmodifiable(
        (j['questions'] as List).map((q) => Question.fromJson(q)),
      );
  Json toJson() => {
    'id': id,
    'title': title,
    'summary': summary,
    'visible': visible,
    'custom': custom,
    'media': media.map((m) => m.toJson()).toList(),
    if (videoName != null) 'videoName': videoName,
    if (task != null) 'task': task,
    'seconds': seconds,
    'questions': questions.map((q) => q.toJson()).toList(),
  };
}

class Course {
  final String? plan;
  final String id, teacher;
  final Label title;
  final Track track;
  final List<Stage> stages;
  final double rating;
  final int price;
  final List<Lesson> lessons;
  Course.fromJson(Json j)
    : plan = j['plan'],
      id = j['id'],
      teacher = j['teacher'],
      title = Label.unmodifiable(j['title']),
      track = Track.values.byName(j['track']),
      stages = List.unmodifiable(
        (j['stages'] as List).map((s) => Stage.values.byName(s)),
      ),
      rating = (j['rating'] as num).toDouble(),
      price = j['price'],
      lessons = List.unmodifiable(
        (j['lessons'] as List).map((l) => Lesson.fromJson(l)),
      );
  int get seconds => lessons.fold(0, (sum, l) => sum + l.seconds);
  bool matches(String search, Stage? level, Track? path) {
    final term = search.trim().toLowerCase();
    return (level == null || stages.contains(level)) &&
        (path == null || track == path) &&
        [...title, teacher].any((s) => s.toLowerCase().contains(term));
  }

  Json toJson() => {
    'id': id,
    'title': title,
    'track': track.name,
    'stages': stages.map((s) => s.name).toList(),
    'teacher': teacher,
    'rating': rating,
    'price': price,
    if (plan != null) 'plan': plan,
    'lessons': lessons.map((l) => l.toJson()).toList(),
  };
}

typedef Leader = ({String name, int points});

class Catalog {
  final List<Course> courses;
  final List<Leader> leaders;
  final DateTime starts;
  final Course _upcoming;
  Course get upcoming => find(_upcoming.id) ?? _upcoming;
  Catalog._(this.courses, this.leaders, this.starts, this._upcoming);
  Catalog.withCourses(Catalog source, List<Course> published)
    : this._(
        UnmodifiableListView(published),
        source.leaders,
        source.starts,
        source.upcoming,
      );
  factory Catalog.fromJson(Json j, DateTime now) {
    final courses = (j['courses'] as List)
        .map((row) => Course.fromJson(row))
        .toList();
    final session = j['session'];
    final today = DateTime(now.year, now.month, now.day, session['hour']);
    final leaders = <Leader>[
      for (final row in j['leaders'])
        (name: row['name'], points: row['points']),
    ];
    return Catalog._(
      List.unmodifiable(courses),
      List.unmodifiable(leaders),
      today.isAfter(now)
          ? today
          : DateTime(today.year, today.month, today.day + 1, today.hour),
      courses.firstWhere((c) => c.id == session['course']),
    );
  }
  Course? find(String? id) => courses.where((c) => c.id == id).firstOrNull;
  Course suggest(Account user) => courses.firstWhere(
    (c) => c.track == user.track && c.stages.contains(user.stage),
    orElse: () => courses.firstWhere(
      (c) => c.track == user.track,
      orElse: () => courses.first,
    ),
  );
}
