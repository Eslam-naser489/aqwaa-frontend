import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../../learning/domain/progress.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import 'controller.dart';

class RewardsPage extends StatelessWidget {
  final CommunityView view;
  final SubmitAction send;
  const RewardsPage(this.view, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final balance = view.ledger.balance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Panel(
          dark: true,
          child: Column(
            spacing: 8,
            children: [
              const Icon(Icons.stars_rounded, size: 48, color: gold),
              Text(t.walletPoints, style: const TextStyle(color: Colors.white)),
              Text(
                '$balance',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: gold,
                ),
              ),
              FilledButton(
                onPressed: () => context.push('/student/rankings'),
                child: Text(t.rankings),
              ),
            ],
          ),
        ),
        Section(t.earn),
        Panel(
          child: Column(
            children: [
              for (final pair in [
                (t.earnLesson, PointValues.lesson),
                (t.earnQuiz, PointValues.quiz),
                (t.earnLive, PointValues.attendance),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(pair.$1),
                  trailing: Text(
                    '+${pair.$2}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
        Section(t.rewards),
        Text(t.rewardsNote),
        Tiles([
          for (final reward in view.data.rewards)
            RewardTile(view, reward, send),
        ], minWidth: 260),
        Section(t.history),
        if (view.ledger.history.isEmpty) Text(t.noHistory),
        for (final e in view.ledger.history)
          Panel(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_title(context, e)),
              subtitle: Text(DateFormat.yMMMd(t.localeName).format(e.date)),
              trailing: Text(
                '${e.amount > 0 ? '+' : ''}${e.amount}',
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }

  String _title(BuildContext context, Entry e) {
    final t = context.t;
    if (e.reason == Reason.redemption) {
      return context.label(
        view.data.rewards.firstWhere((r) => r.id == e.id).title,
      );
    }
    if (e.reason == Reason.attendance) {
      return '${t.earnLive} • ${context.label(view.eligibility.sessions.firstWhere((s) => s.id == e.id).course.title)}';
    }
    final lesson = view.eligibility.learning.catalog.courses
        .expand((c) => c.lessons)
        .where((l) => l.id == e.id)
        .firstOrNull;
    return '${e.reason == Reason.quiz ? t.earnQuiz : t.earnLesson} • ${lesson == null ? e.id : context.label(lesson.title)}';
  }
}

class RewardTile extends StatelessWidget {
  final CommunityView view;
  final Offer reward;
  final SubmitAction send;
  const RewardTile(this.view, this.reward, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final used = view.member.spent.containsKey(reward.id);
    final missing = reward.value - view.ledger.balance;
    return Panel(
      child: Column(
        spacing: 10,
        children: [
          Icon(
            switch (reward.id) {
              'book' => Icons.menu_book,
              'discount' => Icons.local_offer_outlined,
              _ => Icons.card_giftcard,
            },
            color: gold,
            size: 34,
          ),
          Text(
            context.label(reward.title),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text('${reward.value} ${t.points}'),
          if (used)
            SelectableText(
              '${view.member.code}-${reward.id.toUpperCase()}',
              textDirection: TextDirection.ltr,
            ),
          FilledButton(
            onPressed: used || missing > 0
                ? null
                : () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(context.label(reward.title)),
                        content: Text(
                          '${t.redeem} • ${reward.value} ${t.points}',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(t.cancel),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(t.redeem),
                          ),
                        ],
                      ),
                    );
                    if (yes == true && context.mounted) {
                      await send(Redeem(reward.id));
                    }
                  },
            child: Text(
              used
                  ? t.redeemed
                  : missing > 0
                  ? '${t.shortfall} $missing'
                  : t.redeem,
            ),
          ),
        ],
      ),
    );
  }
}

class RankingsPage extends StatefulWidget {
  final CommunityView view;
  final bool referrals;
  const RankingsPage(this.view, {super.key, this.referrals = false});
  @override
  State<RankingsPage> createState() => _RankingsPageState();
}

class _RankingsPageState extends State<RankingsPage> {
  late Board board = widget.referrals ? Board.referrals : Board.weekly;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final list = widget.view.ranks(board);
    final rank = list.indexWhere((r) => r.mine) + 1;
    return Column(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(t.rankings),
        Wrap(
          spacing: 8,
          children: [
            for (final b in Board.values)
              ChoiceChip(
                selected: b == board,
                label: Text([t.weekly, t.monthlyBoard, t.referrals][b.index]),
                onSelected: (_) => setState(() => board = b),
              ),
          ],
        ),
        if (board != Board.referrals) Text(t.leaderHint),
        Panel(
          dark: true,
          child: Text(
            '${t.myRank}   $rank / ${list.length}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: gold,
            ),
          ),
        ),
        Panel(
          child: Column(
            children: [
              for (final (i, r) in list.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: i < 3 ? gold : navy,
                    foregroundColor: i < 3 ? navy : Colors.white,
                    child: Text('${i + 1}'),
                  ),
                  selected: r.mine,
                  selectedTileColor: gold.withValues(alpha: .15),
                  title: Text(r.name),
                  trailing: Text(
                    '${r.value}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
