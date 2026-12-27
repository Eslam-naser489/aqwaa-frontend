import '../../learning/domain/catalog.dart';
import 'exam.dart';

abstract interface class AssessmentRepository {
  List<BankItem> get bank;
  List<Exam> get exams;
  List<Sitting> get attempts;
  bool saveItem(String course, String? id, Question question);
  bool removeItem(String id);
  bool saveExam(
    String course,
    String? id,
    String title,
    int minutes,
    int pass,
    int limit,
    List<String> ids,
  );
  bool publishExam(String id, bool open);
  bool deleteDraft(String id);
  Sitting? startExam(String id);
  bool respond(String attempt, String item, String value);
  bool finishExam(String attempt);
  bool gradeEssays(String attempt, Map<String, int> marks);
}
