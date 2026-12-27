import '../../learning/domain/catalog.dart';
import '../../auth/domain/auth.dart';
import '../../live/domain/live.dart';

class Teacher {
  final String id;
  final int years, students;
  final List<Course> courses;
  const Teacher(this.id, this.years, this.students, this.courses);
  String get name => courses.first.teacher;
  double get rating => courses.first.rating;
  bool matches(String query, Track? track, bool best) =>
      name.contains(query.trim()) &&
      (!best || rating >= 4.8) &&
      courses.any((c) => track == null || c.track == track);
}

class FeedbackScore {
  final int clarity, punctuality, interaction;
  final String comment;
  const FeedbackScore(
    this.clarity,
    this.punctuality,
    this.interaction,
    this.comment,
  );
  bool get valid =>
      [clarity, punctuality, interaction].every((n) => n >= 1 && n <= 5) &&
      comment.length <= 500;
  Json toJson() => {
    'clarity': clarity,
    'punctuality': punctuality,
    'interaction': interaction,
    'comment': comment,
  };
}

abstract interface class TeacherRepository {
  List<Teacher> get teachers;
  String? get selected;
  Future<bool> select(String id);
  FeedbackScore? ratingFor(String session);
  Future<bool> rate(LiveSession session, FeedbackScore score);
}
