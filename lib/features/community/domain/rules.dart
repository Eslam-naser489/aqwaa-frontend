import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/domain/progress.dart';
import '../../live/domain/live.dart';
import 'models.dart';

class Eligibility {
  static const trainingMinimum = 85;
  static const certificateHours = 5;
  final Account account;
  final Dashboard learning;
  final List<LiveSession> sessions;
  const Eligibility(this.account, this.learning, this.sessions);
  List<Course> get path =>
      learning.catalog.courses.where((c) => c.track == account.track).toList();
  bool get graduated =>
      path.isNotEmpty && path.every((c) => learning.progress.fraction(c) == 1);
  bool get outstanding =>
      learning.progress.scores.isNotEmpty &&
      learning.progress.exactAverage >= trainingMinimum;
}

class Ledger {
  final List<Entry> history;
  Ledger(
    Eligibility eligibility,
    Map<String, DateTime> spent,
    List<Offer> rewards,
    DateTime now,
  ) : history = List.unmodifiable(
        <Entry>[
          for (final item in eligibility.learning.progress.done.entries)
            (
              reason: Reason.lesson,
              id: item.key,
              amount: PointValues.lesson,
              date: item.value,
            ),
          for (final item in eligibility.learning.progress.passed.entries)
            (
              reason: Reason.quiz,
              id: item.key,
              amount: PointValues.quiz,
              date: item.value,
            ),
          for (final s in eligibility.sessions)
            if (s.completedAttendance(now))
              (
                reason: Reason.attendance,
                id: s.id,
                amount: PointValues.attendance,
                date: s.ends,
              ),
          for (final reward in rewards)
            if (spent.containsKey(reward.id))
              (
                reason: Reason.redemption,
                id: reward.id,
                amount: -reward.value,
                date: spent[reward.id]!,
              ),
        ]..sort((a, b) => b.date.compareTo(a.date)),
      );
  int get balance => history.fold(0, (sum, e) => sum + e.amount);
  int earned(DateTime now, int days) => history
      .where(
        (e) =>
            e.amount > 0 &&
            !e.date.isBefore(day(now, 1 - days)) &&
            !e.date.isAfter(now),
      )
      .fold(0, (sum, e) => sum + e.amount);
}

class Member {
  final String code;
  const Member(
    this.code, {
    this.ambassador = false,
    this.invitedBy,
    this.spent = const {},
    this.rounds = const {},
    this.hours = const {},
    this.bookings = const {},
    this.jobs = const {},
  });
  final bool ambassador;
  final String? invitedBy;
  final Map<String, DateTime> spent;
  final Map<String, int> rounds;
  final Set<String> hours;
  final Map<Track, Booking> bookings;
  final Map<String, JobStage> jobs;
  Member copy({
    bool? ambassador,
    String? invitedBy,
    Map<String, DateTime>? spent,
    Map<String, int>? rounds,
    Set<String>? hours,
    Map<Track, Booking>? bookings,
    Map<String, JobStage>? jobs,
  }) => Member(
    code,
    ambassador: ambassador ?? this.ambassador,
    invitedBy: invitedBy ?? this.invitedBy,
    spent: Map.unmodifiable(spent ?? this.spent),
    rounds: Map.unmodifiable(rounds ?? this.rounds),
    hours: Set.unmodifiable(hours ?? this.hours),
    bookings: Map.unmodifiable(bookings ?? this.bookings),
    jobs: Map.unmodifiable(jobs ?? this.jobs),
  );
  int volunteerHours(CommunityCatalog data) => data.volunteer
      .where((v) => hours.contains(v.id))
      .fold(0, (sum, v) => sum + v.value);
  int earnings(CommunityCatalog data) => data.jobs
      .where((j) => jobs[j.id] == JobStage.credited)
      .fold(0, (sum, j) => sum + j.value);
}

sealed class ActionRequest {
  const ActionRequest();
}

class Redeem extends ActionRequest {
  final String id;
  const Redeem(this.id);
}

class BecomeAmbassador extends ActionRequest {
  const BecomeAmbassador();
}

class AcceptInvite extends ActionRequest {
  final String code;
  const AcceptInvite(this.code);
}

class JoinCup extends ActionRequest {
  final String id;
  const JoinCup(this.id);
}

class Answer extends ActionRequest {
  final String id;
  final int round, option;
  const Answer(this.id, this.round, this.option);
}

class LogTeaching extends ActionRequest {
  final String id;
  const LogTeaching(this.id);
}

class Book extends ActionRequest {
  final Party party;
  final String name, phone, email;
  const Book(this.party, this.name, this.phone, this.email);
}

class AdvanceJob extends ActionRequest {
  final String id;
  final JobStage? expected;
  const AdvanceJob(this.id, this.expected);
}

class CommunityView {
  final CommunityCatalog data;
  final Eligibility eligibility;
  final Member member;
  final DateTime now;
  final Map<String, int> invitations;
  final Ledger ledger;
  CommunityView(
    this.data,
    this.eligibility,
    this.member,
    this.now,
    this.invitations,
  ) : ledger = Ledger(eligibility, member.spent, data.rewards, now);
  int get referrals => invitations[member.code] ?? 0;
  List<Rank> ranks(Board board) {
    final mine = board == Board.referrals
        ? referrals
        : ledger.earned(now, board == Board.weekly ? 7 : 30);
    return <Rank>[
      for (final s in data.students)
        (
          name: s.name,
          value:
              s.score(board) +
              (board == Board.referrals ? (invitations[s.code] ?? 0) : 0),
          mine: false,
        ),
      (name: eligibility.account.name, value: mine, mine: true),
    ]..sort((a, b) {
      final diff = b.value.compareTo(a.value);
      return diff != 0 ? diff : a.name.compareTo(b.name);
    });
  }

  Member? transition(ActionRequest action, Set<String> codes) {
    final m = member;
    switch (action) {
      case Redeem(:final id):
        final offer = data.rewards.where((v) => v.id == id).firstOrNull;
        if (offer == null ||
            m.spent.containsKey(id) ||
            ledger.balance < offer.value) {
          return null;
        }
        return m.copy(spent: {...m.spent, id: now});
      case BecomeAmbassador():
        return m.ambassador ? null : m.copy(ambassador: true);
      case AcceptInvite():
        final code = action.code.trim().toUpperCase();
        if (m.invitedBy != null || code == m.code || !codes.contains(code)) {
          return null;
        }
        return m.copy(invitedBy: code);
      case JoinCup(:final id):
        if (m.rounds.containsKey(id) || !data.cups.any((v) => v.id == id)) {
          return null;
        }
        return m.copy(rounds: {...m.rounds, id: 0});
      case Answer(:final id, :final round, :final option):
        final cup = data.cups.where((v) => v.id == id).firstOrNull;
        if (cup == null ||
            m.rounds[id] != round ||
            round >= cup.courses.length ||
            cup.challenge(eligibility.learning.catalog, round).correct !=
                option) {
          return null;
        }
        return m.copy(rounds: {...m.rounds, id: round + 1});
      case LogTeaching(:final id):
        if (m.hours.contains(id) || !data.volunteer.any((v) => v.id == id)) {
          return null;
        }
        return m.copy(hours: {...m.hours, id});
      case Book():
        final track = eligibility.account.track;
        if (track == null ||
            !eligibility.graduated ||
            m.bookings.containsKey(track)) {
          return null;
        }
        final booking = Booking(
          action.name.trim(),
          action.phone.trim(),
          action.email.trim(),
          action.party,
          'GRAD-${m.code}-${track.index + 1}',
        );
        return booking.valid
            ? m.copy(bookings: {...m.bookings, track: booking})
            : null;
      case AdvanceJob(:final id, :final expected):
        if (expected != m.jobs[id] ||
            expected == JobStage.credited ||
            !data.jobs.any((v) => v.id == id)) {
          return null;
        }
        if (expected == null && !eligibility.outstanding) return null;
        final next = expected == null
            ? JobStage.review
            : expected == JobStage.review
            ? JobStage.accepted
            : JobStage.credited;
        return m.copy(jobs: {...m.jobs, id: next});
    }
  }
}
