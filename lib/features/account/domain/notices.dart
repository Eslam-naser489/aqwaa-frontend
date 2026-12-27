import '../../learning/domain/catalog.dart';

enum NoticeTarget { live, progress, rewards }

class Notice {
  final String id;
  final Label title;
  final NoticeTarget target;
  Notice.fromJson(Json data)
    : id = data['id'],
      title = Label.unmodifiable(data['title']),
      target = NoticeTarget.values.byName(data['target']);
  Json toJson() => {'id': id, 'title': title, 'target': target.name};
}

abstract interface class NoticeRepository {
  List<Notice> get items;
  bool get enabled;
  int get unread;
  bool seen(String id);
  Future<bool> markRead({String? id});
  Future<bool> setEnabled(bool enabled);
}
