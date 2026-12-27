import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import 'controller.dart';

class TimeBankPage extends StatelessWidget {
  final CommunityView view;
  final SubmitAction send;
  const TimeBankPage(this.view, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final hours = view.member.volunteerHours(view.data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Section(t.timeBank),
        Panel(
          child: Column(
            spacing: 12,
            children: [
              const Icon(
                Icons.volunteer_activism_outlined,
                size: 44,
                color: gold,
              ),
              Text(
                '${t.hoursDonated} • $hours / ${Eligibility.certificateHours}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Meter((hours / Eligibility.certificateHours).clamp(0, 1)),
              Text(t.volunteerRule),
            ],
          ),
        ),
        if (hours >= Eligibility.certificateHours)
          Panel(
            dark: true,
            child: Column(
              spacing: 14,
              children: [
                const Icon(Icons.workspace_premium, color: gold, size: 60),
                Text(
                  t.certificate,
                  style: const TextStyle(
                    color: gold,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  view.eligibility.account.name,
                  style: const TextStyle(color: Colors.white, fontSize: 20),
                ),
                Text(
                  t.awardNote,
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                SelectableText(
                  'VOL-${view.member.code}',
                  style: const TextStyle(color: gold),
                ),
              ],
            ),
          ),
        for (final v in view.data.volunteer)
          Panel(
            child: Column(
              spacing: 12,
              children: [
                Text(
                  context.label(v.title),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text('${t.hoursDonated} • ${v.value}'),
                OutlinedButton(
                  onPressed: view.member.hours.contains(v.id)
                      ? null
                      : () => send(LogTeaching(v.id)),
                  child: Text(
                    view.member.hours.contains(v.id) ? t.done : t.logHours,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class TrainingPage extends StatelessWidget {
  final CommunityView view;
  final SubmitAction send;
  const TrainingPage(this.view, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(t.training),
        Panel(
          dark: true,
          child: Column(
            spacing: 10,
            children: [
              Text(t.earnings, style: const TextStyle(color: Colors.white)),
              Text(
                '${view.member.earnings(view.data)} ${t.currency}',
                style: const TextStyle(
                  color: gold,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${t.average} • ${view.eligibility.learning.progress.average}%',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        Text(t.trainingRule),
        Text(t.demoOnly),
        Section(t.trainingTitle),
        Tiles([for (final offer in view.data.jobs) JobCard(offer, view, send)]),
      ],
    );
  }
}

class JobCard extends StatelessWidget {
  final Offer offer;
  final CommunityView view;
  final SubmitAction send;
  const JobCard(this.offer, this.view, this.send, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final stage = view.member.jobs[offer.id];
    final enabled =
        stage != JobStage.credited &&
        (stage != null || view.eligibility.outstanding);
    final action = switch (stage) {
      null => t.applyTraining,
      JobStage.review => t.simulateReview,
      JobStage.accepted => t.finishTraining,
      JobStage.credited => t.paidTraining,
    };
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            '${t.client} • ${context.label(offer.title)}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          Text(context.label(offer.description)),
          Text(
            '${offer.value} ${t.currency}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (stage == JobStage.review) Text(t.pendingReview),
          if (stage == JobStage.accepted) Text(t.accepted),
          FilledButton(
            onPressed: enabled ? () => send(AdvanceJob(offer.id, stage)) : null,
            child: Text(action, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}
