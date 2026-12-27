import '../../learning/domain/catalog.dart';
import '../../live/domain/live.dart';
import '../domain/teachers.dart';

class MockTeacherRepository implements TeacherRepository {
  @override
  List<Teacher> get teachers => directory?.call() ?? _teachers;
  final List<Teacher> _teachers;
  List<Teacher> Function()? directory;
  void Function(String, FeedbackScore)? onRating;
  final _ratings = <String, FeedbackScore>{};
  String? _selected;
  @override
  String? get selected => _selected;
  MockTeacherRepository(List rows, Catalog catalog)
    : _teachers = List.unmodifiable(
        rows.map(
          (j) => Teacher(
            j['id'],
            j['years'],
            j['students'],
            List.unmodifiable(
              (j['courses'] as List).map((id) => catalog.find(id)!),
            ),
          ),
        ),
      );
  @override
  Future<bool> select(String id) async {
    if (!teachers.any((t) => t.id == id)) return false;
    _selected = id;
    return true;
  }

  @override
  FeedbackScore? ratingFor(String session) => _ratings[session];
  @override
  Future<bool> rate(LiveSession session, FeedbackScore score) async {
    if (!session.canRate(DateTime.now()) ||
        !score.valid ||
        _ratings.containsKey(session.id)) {
      return false;
    }
    _ratings[session.id] = score;
    onRating?.call(session.course.id, score);
    return true;
  }
}
