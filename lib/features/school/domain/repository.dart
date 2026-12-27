import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';
import '../../billing/domain/payment.dart';
import 'models.dart';
import '../../assessment/domain/repository.dart';
import '../../content/domain/media.dart';

abstract interface class SchoolRepository implements AssessmentRepository {
  bool saveContent(
    String course,
    String? lesson,
    String title,
    String body,
    List<MediaRef> media,
  );
  bool publishLesson(String course, String lesson, bool visible);
  bool changeQuestion(
    String course,
    String lesson,
    int index,
    Question? replacement,
  );
  bool get storageFailed;
  Future<void> flush();
  Account get user;
  bool get canOpenSections;
  Person? get self;
  Platform get settings;
  List<Person> people(Role role);
  List<CourseRecord> get courses;
  List<Work> get assignments;
  List<Mail> get messages;
  List<ReviewRow> get reviews;
  List<Meeting> get meetings;
  Map<String, int> get payouts;
  List<Plan> get plans;
  String? subscription(String student);
  Pupil? status(String id);
  Label? lessonTitle(String id);
  Family get family;
  List<int> get revenue;
  int get studentCount;
  int get teacherCount;
  int get courseCount;
  bool link(String id);
  bool setReports(bool enabled, String phone);
  bool savePerson(Role role, String? id, String name, String email);
  bool setAccess(String id, Access access);
  bool remove(String id);
  bool configure(Platform settings);
  bool reprice(String id, int value);
  bool subscribe(String student, String? plan);
  bool saveCourse(String? id, CourseInput input, {String? owner});
  bool addLesson(String course, String title, String filename);
  bool addQuestion(String course, String lesson, Question question);
  bool assign(String course, String lesson, String text);
  bool schedule(Meeting meeting);
  bool mark(Work work, int score, String note);
  bool reply(String student, String text);
}
