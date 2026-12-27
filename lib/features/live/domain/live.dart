import '../../learning/domain/catalog.dart';

class LiveSession {
  final String id;
  final Course course;
  final DateTime starts;
  final String? recording;
  final Uri? url;
  final bool attended;
  const LiveSession(
    this.id,
    this.course,
    this.starts,
    this.recording,
    this.url,
    this.attended,
  );
  DateTime get ends => starts.add(const Duration(hours: 1));
  bool completedAttendance(DateTime now) => attended && !now.isBefore(ends);
  bool canRate(DateTime now) => completedAttendance(now);
  bool canJoin(DateTime now) => url != null && now.isBefore(ends);
}

abstract interface class LiveRepository {
  List<LiveSession> get sessions;
  DateTime? proposal(String id);
  Future<bool> requestChange(String id, DateTime time);
  Future<bool> join(LiveSession session);
}
