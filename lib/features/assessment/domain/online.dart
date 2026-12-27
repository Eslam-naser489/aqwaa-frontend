typedef RecordData = Map<String, dynamic>;

class OnlineTask {
  final String id, courseId, course, title, kind, state;
  final String? lessonId;
  final int minutes, pass, maxAttempts;
  final DateTime? due;
  OnlineTask.from(RecordData j)
    : id = j['id'],
      courseId = j['courseId'],
      course = j['course'],
      title = j['title'],
      kind = j['kind'],
      state = j['state'],
      lessonId = j['lessonId'],
      minutes = j['minutes'],
      pass = j['pass'],
      maxAttempts = j['maxAttempts'],
      due = DateTime.tryParse(j['dueAt'] ?? '')?.toLocal();
  bool get open => state == 'open' && (due?.isAfter(DateTime.now()) ?? true);
}

class Attempt {
  final String id, task, title, course, student, kind, feedback, version;
  final int number, pass;
  final int? grade;
  final bool finished;
  final DateTime deadline;
  final List<String> answers;
  final List<RecordData> questions;
  Attempt.from(RecordData j)
    : id = j['id'],
      task = j['assessmentId'],
      title = j['title'],
      course = j['course'],
      student = j['student'],
      kind = j['kind'],
      feedback = j['feedback'],
      version = j['version'],
      number = j['number'],
      pass = j['pass'],
      grade = j['grade'],
      finished = j['finished'],
      deadline = DateTime.parse(j['deadline']).toLocal(),
      answers = List<String>.from(j['answers'] ?? []),
      questions = List<RecordData>.from(j['questions'] ?? []);
}

abstract interface class AssessmentRepository {
  Future<List<OnlineTask>> tasks();
  Future<List<Attempt>> results();
  Future<void> create(RecordData task);
  Future<void> change(String id, String state);
  Future<List<RecordData>> preview(String id);
  Future<Attempt> start(String id);
  Future<Attempt> answer(Attempt attempt, List<String> answers, bool submit);
  Future<Attempt> review(String id);
  Future<void> grade(Attempt attempt, int grade, String feedback);
}
