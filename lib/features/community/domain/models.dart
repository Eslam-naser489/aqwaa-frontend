import '../../learning/domain/catalog.dart';
import '../../auth/domain/auth.dart';

class Offer {
  final String id;
  final Label title, description;
  final int value;
  Offer.fromJson(Json row)
    : id = row['id'],
      title = Label.unmodifiable(row['title']),
      description = Label.unmodifiable(row['text'] ?? row['title']),
      value = row['value'];
  Json toJson() => {
    'id': id,
    'title': title,
    'text': description,
    'value': value,
  };
}

class Project {
  final List<Label> samples;
  final String id, author;
  final Track track;
  final Label title, description;
  Project.fromJson(Json j)
    : samples = List.unmodifiable(
        (j['samples'] as List).map((pair) => Label.unmodifiable(pair)),
      ),
      id = j['id'],
      author = j['author'],
      track = Track.values.byName(j['track']),
      title = Label.unmodifiable(j['title']),
      description = Label.unmodifiable(j['text']);
  Json toJson() => {
    'id': id,
    'author': author,
    'samples': samples,
    'track': track.name,
    'title': title,
    'text': description,
  };
}

class Cup {
  final String id;
  final Label title;
  final List<String> courses;
  Cup.fromJson(Json j)
    : id = j['id'],
      title = Label.unmodifiable(j['title']),
      courses = List<String>.unmodifiable(j['courses']);
  Question challenge(Catalog catalog, int index) {
    final course = catalog.find(courses[index])!;
    final lesson = course.lessons[index % course.lessons.length];
    return lesson.questions[index % lesson.questions.length];
  }

  Json toJson() => {'id': id, 'title': title, 'courses': courses};
}

enum Board { weekly, monthly, referrals }

class Competitor {
  final String name, code;
  final int week, month, referrals;
  Competitor.fromJson(Json j)
    : name = j['name'],
      code = j['code'],
      week = j['week'],
      month = j['month'],
      referrals = j['referrals'];
  int score(Board board) => switch (board) {
    Board.weekly => week,
    Board.monthly => month,
    Board.referrals => referrals,
  };
  Json toJson() => {
    'name': name,
    'code': code,
    'week': week,
    'month': month,
    'referrals': referrals,
  };
}

class CommunityCatalog {
  final List<Offer> rewards, volunteer, jobs;
  final List<Competitor> students;
  final List<Cup> cups;
  final List<Project> gallery;
  static List<T> _parse<T>(List rows, T Function(Json) parse) =>
      List.unmodifiable(rows.cast<Json>().map(parse));
  CommunityCatalog.fromJson(Json j)
    : rewards = _parse(j['rewards'], Offer.fromJson),
      volunteer = _parse(j['volunteer'], Offer.fromJson),
      jobs = _parse(j['jobs'], Offer.fromJson),
      students = _parse(j['students'], Competitor.fromJson),
      cups = _parse(j['cups'], Cup.fromJson),
      gallery = _parse(j['gallery'], Project.fromJson);
}

enum Party {
  online(149),
  inPerson(499);

  final int price;
  const Party(this.price);
}

class Booking {
  final String name, phone, email, reference;
  final Party party;
  const Booking(this.name, this.phone, this.email, this.party, this.reference);
  static bool validName(String name) => name.trim().length >= 2;
  static bool validPhone(String phone) =>
      RegExp(r'^\+?[0-9٠-٩]{8,15}$').hasMatch(phone.trim());
  static bool validEmail(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());
  bool get valid => validName(name) && validEmail(email) && validPhone(phone);
}

enum JobStage { review, accepted, credited }

enum Reason { lesson, quiz, attendance, redemption }

typedef Entry = ({Reason reason, String id, int amount, DateTime date});
typedef Rank = ({String name, int value, bool mine});
