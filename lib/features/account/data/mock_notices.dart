import '../domain/notices.dart';

class MockNotices implements NoticeRepository {
  @override
  final List<Notice> items;
  MockNotices(List rows)
    : items = List.unmodifiable(rows.map((row) => Notice.fromJson(row)));
  final _seen = <String>{};
  bool _enabled = true;
  @override
  bool get enabled => _enabled;
  @override
  int get unread => items.where((n) => !seen(n.id)).length;
  @override
  bool seen(String id) => _seen.contains(id);
  @override
  Future<bool> markRead({String? id}) async {
    if (id == null) {
      _seen.addAll(items.map((e) => e.id));
    } else if (items.any((e) => e.id == id)) {
      _seen.add(id);
    } else {
      return false;
    }
    return true;
  }

  @override
  Future<bool> setEnabled(bool enabled) async {
    _enabled = enabled;
    return true;
  }
}
