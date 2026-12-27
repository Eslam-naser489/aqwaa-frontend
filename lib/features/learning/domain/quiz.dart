import 'catalog.dart';

class QuizAttempt {
  final List<Question> questions;
  QuizAttempt(this.questions);
  int _index = 0, _right = 0;
  int? _answer;
  int get index => _index;
  int? get answer => _answer;
  Question get question => questions[_index];
  bool get last => _index == questions.length - 1;
  int get percent => (_right * 100 / questions.length).round();
  void choose(int option) {
    if (_answer != null) return;
    _answer = option;
    if (option == question.correct) _right++;
  }

  void next() {
    if (_answer == null || last) return;
    _answer = null;
    _index++;
  }
}
