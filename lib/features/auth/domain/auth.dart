import '../../../core/config.dart';

enum Role { student, parent, teacher, admin }

enum Signup {
  student(Role.student),
  teacher(Role.teacher),
  parent(Role.parent);

  final Role role;
  const Signup(this.role);
  String get path => '/register/${role.name}';
  static Signup? fromPath(String path) =>
      values.where((item) => item.path == path).firstOrNull;
  static bool permits(Role role) => values.any((item) => item.role == role);
}

enum Stage { primary, middle, secondary, university, graduate }

enum Track { school, coding, languages, career }

class Account {
  final String name, email, phone;
  final String? id, childId, childName;
  final bool approved;
  final Role role;
  final Stage? stage;
  final Track? track;
  const Account(
    this.name,
    this.email,
    this.phone,
    this.role, {
    this.stage,
    this.track,
    this.id,
    this.approved = false,
    this.childId,
    this.childName,
  });
  Account.preferences(Account user, Stage level, Track path)
    : this(
        user.name,
        user.email,
        user.phone,
        user.role,
        stage: level,
        track: path,
        id: user.id,
        approved: user.approved,
        childId: user.childId,
        childName: user.childName,
      );
  factory Account.fromJson(Map<String, dynamic> j) => Account(
    j['name'],
    j['email'],
    j['phone'],
    Role.values.byName(j['role']),
    stage: j['stage'] == null ? null : Stage.values.byName(j['stage']),
    track: j['track'] == null ? null : Track.values.byName(j['track']),
    id: j['id'],
    approved: j['approved'] == true,
    childId: j['childId'],
    childName: j['childName'],
  );
  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'phone': phone,
    'role': role.name,
    'stage': stage?.name,
    'track': track?.name,
    if (id != null) 'id': id,
    if (approved) 'approved': true,
    if (childId != null) 'childId': childId,
    if (childName != null) 'childName': childName,
  };
}

abstract interface class AuthRepository {
  Future<Result<Account>> login(String email, String password);
  Future<Result<Account>> demo(Role role);
  Future<Result<Account>> register(Account account, String password);
  Future<Result<bool>> requestCode(String email);
  Future<Result<bool>> reset(String email, String code, String password);
  Future<Result<Account>> save(Account account);
}
