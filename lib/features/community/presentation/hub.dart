import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../domain/rules.dart';
import 'controller.dart';
import 'graduation.dart';
import 'opportunities.dart';
import 'participation.dart';
import 'rewards.dart';

const activityRoutes = [
  'community',
  'rewards',
  'rankings',
  'ambassadors',
  'tournaments',
  'graduation',
  'volunteer',
  'training',
];

class ActivityPage extends StatelessWidget {
  final Uri uri;
  final CommunityView view;
  final SubmitAction send;
  const ActivityPage(this.uri, this.view, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final page = uri.pathSegments.where((s) => s.isNotEmpty).last;
    return switch (page) {
      'rewards' => RewardsPage(view, send),
      'rankings' => RankingsPage(
        view,
        referrals: uri.queryParameters['tab'] == 'referrals',
      ),
      'ambassadors' => AmbassadorsPage(view, send),
      'tournaments' => TournamentPage(view, send),
      'graduation' => GraduationPage(view, send),
      'volunteer' => TimeBankPage(view, send),
      'training' => TrainingPage(view, send),
      _ => Column(
        spacing: 16,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Section(t.community),
          Panel(
            dark: true,
            onTap: () => context.push('/student/rewards'),
            child: Row(
              spacing: 14,
              children: [
                const Icon(Icons.stars_rounded, color: gold, size: 48),
                Expanded(
                  child: Text(
                    t.walletPoints,
                    style: const TextStyle(color: Colors.white, fontSize: 17),
                  ),
                ),
                Text(
                  '${view.ledger.balance}',
                  style: const TextStyle(
                    color: gold,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Tiles([
            for (final item in [
              (Icons.redeem_rounded, t.rewards, '/student/rewards'),
              (Icons.leaderboard_outlined, t.rankings, '/student/rankings'),
              (Icons.campaign_outlined, t.ambassadors, '/student/ambassadors'),
              (
                Icons.emoji_events_outlined,
                t.tournaments,
                '/student/tournaments',
              ),
              (Icons.school_outlined, t.graduation, '/student/graduation'),
              (Icons.collections_bookmark_outlined, t.gallery, '/gallery'),
              (
                Icons.volunteer_activism_outlined,
                t.timeBank,
                '/student/volunteer',
              ),
              (Icons.work_outline, t.training, '/student/training'),
            ])
              Panel(
                onTap: () => context.push(item.$3),
                child: Row(
                  spacing: 12,
                  children: [
                    Icon(item.$1, color: gold, size: 32),
                    Expanded(
                      child: Text(
                        item.$2,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
          ], minWidth: 290),
        ],
      ),
    };
  }
}
