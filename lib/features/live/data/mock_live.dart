import 'package:url_launcher/url_launcher.dart';

import '../domain/live.dart';
import '../../learning/domain/catalog.dart';

class MockLiveRepository implements LiveRepository {
  @override
  List<LiveSession> get sessions => [..._sessions, ...?scheduled?.call()];
  final List<LiveSession> _sessions;
  List<LiveSession> Function()? scheduled;
  final Future<bool> Function(Uri) open;
  MockLiveRepository(
    List rows,
    Catalog catalog, {
    Future<bool> Function(Uri)? launch,
    bool includeAttendance = true,
  }) : open =
           launch ??
           ((url) => launchUrl(url, mode: LaunchMode.externalApplication)),
       _sessions = List.unmodifiable(
         rows.map(
           (j) => LiveSession(
             j['id'],
             catalog.find(j['course'])!,
             catalog.starts.add(Duration(hours: j['hours'])),
             j['recording'],
             j['url'] == null ? null : Uri.parse(j['url']),
             includeAttendance && j['attended'] == true,
           ),
         ),
       );
  final _requests = <String, DateTime>{};
  @override
  DateTime? proposal(String id) => _requests[id];
  @override
  Future<bool> requestChange(String id, DateTime time) async {
    final session = sessions.where((e) => e.id == id).firstOrNull;
    final now = DateTime.now();
    if (session == null ||
        !session.starts.isAfter(now) ||
        !time.isAfter(now) ||
        session.starts.difference(time).inMinutes == 0 ||
        _requests.containsKey(id)) {
      return false;
    }
    _requests[id] = time;
    return true;
  }

  @override
  Future<bool> join(LiveSession session) async {
    final uri = session.url;
    if (!session.canJoin(DateTime.now()) ||
        uri == null ||
        uri.scheme != 'https' ||
        !(uri.host == 'zoom.us' || uri.host.endsWith('.zoom.us'))) {
      return false;
    }
    try {
      return await open(uri);
    } catch (_) {
      return false;
    }
  }
}
