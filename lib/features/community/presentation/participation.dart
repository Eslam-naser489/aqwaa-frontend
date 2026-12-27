import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import 'controller.dart';

class AmbassadorsPage extends StatefulWidget {
  final CommunityView view;
  final SubmitAction send;
  const AmbassadorsPage(this.view, this.send, {super.key});
  @override
  State<AmbassadorsPage> createState() => _AmbassadorsPageState();
}

class _AmbassadorsPageState extends State<AmbassadorsPage> {
  String invite = '';
  Future<void> share(bool copy) async {
    final code = widget.view.member.code;
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (copy) {
        await Clipboard.setData(ClipboardData(text: code));
        messenger.showSnackBar(SnackBar(content: Text(t.copied)));
      } else {
        final box = context.findRenderObject()! as RenderBox;
        await SharePlus.instance.share(
          ShareParams(
            text: '${t.invite} $code',
            sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.failure)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final m = widget.view.member;
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(t.ambassadors),
        Panel(
          child: Column(
            spacing: 12,
            children: [
              const Icon(Icons.campaign_outlined, color: gold, size: 48),
              Text(t.ambassadorHint),
              if (!m.ambassador)
                FilledButton(
                  onPressed: () => widget.send(const BecomeAmbassador()),
                  child: Text(t.become),
                )
              else ...[
                Text(t.yourCode),
                SelectableText(
                  m.code,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => share(true),
                      icon: const Icon(Icons.copy),
                      label: Text(t.copyCode),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => share(false),
                      icon: const Icon(Icons.share_outlined),
                      label: Text(t.shareCode),
                    ),
                  ],
                ),
                Text('${t.referrals} • ${widget.view.referrals}'),
              ],
              TextButton(
                onPressed: () =>
                    context.push('/student/rankings?tab=referrals'),
                child: Text(t.rankings),
              ),
            ],
          ),
        ),
        Panel(
          child: m.invitedBy != null
              ? Text('${t.codeUsed} • ${m.invitedBy}')
              : Column(
                  spacing: 12,
                  children: [
                    TextField(
                      onChanged: (v) => invite = v,
                      decoration: InputDecoration(labelText: t.enterCode),
                      textDirection: TextDirection.ltr,
                    ),
                    Text(
                      '${t.sampleCode} • ${widget.view.data.students.first.code}',
                    ),
                    FilledButton(
                      onPressed: () => widget.send(AcceptInvite(invite)),
                      child: Text(t.applyCode),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class TournamentPage extends StatelessWidget {
  final CommunityView view;
  final SubmitAction send;
  const TournamentPage(this.view, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      spacing: 16,
      children: [
        Section(t.tournaments),
        for (final cup in view.data.cups) CupCard(cup, view, send),
      ],
    );
  }
}

class CupCard extends StatelessWidget {
  final Cup cup;
  final CommunityView view;
  final SubmitAction send;
  const CupCard(this.cup, this.view, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final round = view.member.rounds[cup.id];
    final total = cup.courses.length;
    final question = round == null || round >= total
        ? null
        : cup.challenge(view.eligibility.learning.catalog, round);
    return Panel(
      child: Column(
        spacing: 12,
        children: [
          const Icon(Icons.emoji_events_rounded, color: gold, size: 40),
          Text(
            context.label(cup.title),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (round == null) ...[
            Text('${t.rounds} • $total'),
            FilledButton(
              onPressed: () => send(JoinCup(cup.id)),
              child: Text(t.enterCup),
            ),
          ] else if (question != null) ...[
            Meter(round / total),
            Text('${t.round} ${round + 1} / $total'),
            Text(
              question.prompt,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Wrap(
              spacing: 12,
              children: [
                for (final (i, answer) in question.options.indexed)
                  OutlinedButton(
                    onPressed: () => send(Answer(cup.id, round, i)),
                    child: Text(answer, textDirection: TextDirection.ltr),
                  ),
              ],
            ),
          ] else ...[
            const Meter(1),
            Text(t.cupDone),
          ],
        ],
      ),
    );
  }
}
